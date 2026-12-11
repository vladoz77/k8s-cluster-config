# k8s-cluster-config

Автоматическая настройка Kubernetes-кластера по GitOps: Argo CD (app-of-apps)
разворачивает инфраструктурные компоненты и управляет самим собой. Секреты берутся из Vault.

## Компоненты

| Компонент | Назначение |
|---|---|
| [Argo CD](infrastructure/argocd/Readme.md) | GitOps |
| [MetalLB](infrastructure/metallb/Readme.md) | IP для `LoadBalancer` (L2) |
| [Envoy Gateway](infrastructure/gateway/Readme.md) | входящий трафик, Gateway API |
| [cert-manager](infrastructure/certmanager/Readme.md) | сертификаты от step-ca (DNS-01) |
| [trust-manager](infrastructure/trustmanager/Readme.md) | раздача корневого CA |
| [External Secrets](infrastructure/eso/Readme.md) | секреты из Vault |
| [Local Path Provisioner](infrastructure/localpathprovisioner/Readme.md) | локальные PersistentVolume |
| [Metrics Server](infrastructure/metrics-server/Readme.md) | `kubectl top`, HPA |

## Внешние зависимости

Эти сервисы работают вне кластера и должны быть доступны до бутстрапа:

| Сервис | Адрес |
|---|---|
| Vault | `https://vault.int.devhomelab.site:8200` |
| step-ca | `https://ca.int.devhomelab.site:9000` |
| DNS (RFC2136) | `10.10.0.254:53` |

## Порядок развёртывания

| Sync-wave | Что разворачивается |
|---|---|
| 1 | CRD Gateway, MetalLB, Local Path Provisioner, Metrics Server |
| 2 | пул адресов MetalLB |
| 3 | cert-manager |
| 4 | trust-manager, ESO, Envoy Gateway |
| 5 | `Bundle` `trust-ca` |
| 6 | `ClusterSecretStore` `vault` |
| 7 | TSIG-секрет, `ClusterIssuer` |
| 8 | `GatewayClass`, `Gateway`, wildcard-сертификат |
| 9 | Argo CD (self-managed) |

## Быстрый старт

1. Распечатайте Vault и запишите секреты (см. ниже).
2. Создайте кластер.
3. [Настройте в Vault доступ для ESO](infrastructure/eso/Readme.md#настройка-vault).
4. Запустите бутстрап по инструкции [bootstrap/Readme.md](bootstrap/Readme.md).
5. Направьте `*.app.int.devhomelab.site` на IP Gateway.

## Секреты в Vault

KV v2, mount `kv`.

| Путь | Поля | Используется |
|---|---|---|
| `dev/k8s/cert-manager/tsig` | `tsig_secret` | cert-manager (DNS-01) |
| `dev/k8s/argocd/user` | `password-hash`, `password-mtime` | пользователь Argo CD `vlad` |

Пробел в начале команды не даёт ей попасть в историю shell.

```bash
 vault kv put kv/dev/k8s/cert-manager/tsig tsig_secret='<TSIG_KEY>'

 vault kv put kv/dev/k8s/argocd/user \
  password-hash="$(argocd account bcrypt --password '<PASSWORD>')" \
  password-mtime="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
```

## Структура

```
bootstrap/          # первичная установка и корневое приложение
infrastructure/
  <компонент>/
    *-application.yaml   # Argo CD Application
    manifests/           # дополнительные ресурсы (если есть)
    Readme.md
```

## Проверка

```bash
kubectl get applications -n argocd          # Synced / Healthy
kubectl get clustersecretstore,clusterissuer
kubectl get gateway -n envoy-gateway-system
```

Вход в UI: `https://argocd.app.int.devhomelab.site`, пользователь `vlad`.