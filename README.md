# Kubernetes Cluster Config

GitOps-конфигурация Kubernetes-кластера. Argo CD разворачивает инфраструктурные
и monitoring-компоненты из этого репозитория, а External Secrets Operator
подставляет секреты из Vault в Kubernetes Secret.

## Назначение

Репозиторий содержит декларативную конфигурацию для:

- установки и самоуправления Argo CD;
- сетевой и инфраструктурной части кластера;
- сертификатов и TLS-публикации сервисов;
- сбора метрик и визуализации через VictoriaMetrics и Grafana;
- синхронизации секретов из Vault через External Secrets Operator.

Секретные значения не хранятся в Git. Конфигурационные ссылки на Vault и
параметры развёртывания хранятся в YAML-файлах.

## Архитектура

Запросы для HTTP/HTTPS-трафика принимаются Envoy Gateway. Для VIP
`LoadBalancer` используется MetalLB. Сертификаты выпускаются cert-manager,
а цепочка доверия распространяется trust-manager. Метрики собираются
vmagent и сохраняются в VictoriaMetrics, а Grafana читает их из VMSelect.

```mermaid
flowchart TD
    Git["Git-репозиторий"]
    Argo["Argo CD"]
    Root["Root Applications"]
    Vault["Vault<br/>kv/dev/k8s/*"]
    ESO["External Secrets Operator"]
    Gateway["Envoy Gateway"]
    MetalLB["MetalLB"]
    Cert["cert-manager"]
    Trust["trust-manager"]
    Apps["Infrastructure и Monitoring"]
    Metrics["vmagent → VictoriaMetrics"]
    Grafana["Grafana"]

    Git -->|"Application manifests"| Argo
    Argo --> Root
    Root -->|"sync"| Apps
    Vault -->|"Kubernetes auth"| ESO
    ESO -->|"создание Kubernetes Secret"| Apps
    Cert -->|"ExternalSecret для TSIG"| ESO
    Trust -->|"trust-ca"| ESO
    MetalLB --> Gateway
    Gateway -->|"HTTP/HTTPS"| Apps
    Metrics --> Grafana
```

Основные каталоги:

| Путь | Назначение |
|---|---|
| `bootstrap/` | первичная установка Argo CD, AppProjects и root Applications |
| `infrastructure/` | Argo CD, MetalLB, Envoy Gateway, cert-manager, trust-manager, ESO и другие компоненты |
| `monitoring/` | Grafana, VictoriaMetrics и компоненты сбора метрик |
| `vault-secrets.md` | инструкция по настройке Vault и записью секретов |

Из-за sync-wave ресурсы разворачиваются последовательно. Число wave не является
аргументом запуска: оно задаётся аннотациями `argocd.argoproj.io/sync-wave`
в манифестах `*-application.yaml`.

## Локальный запуск

Для работы нужны `kubectl`, `helm`, доступ к Kubernetes-кластеру и настроенный
контекст `kubectl`. Репозиторий не запускается как локальное приложение:
локальная машина используется только для установки Helm-чарта и применения
root Applications.

1. Проверьте доступ к кластеру:

   ```bash
   kubectl cluster-info
   kubectl get nodes
   ```

2. Установите Argo CD начальным Helm-чартом:

   ```bash
   helm repo add argo https://argoproj.github.io/argo-helm
   helm repo update
   helm upgrade --install argocd argo/argo-cd \
     --namespace argocd \
     --create-namespace \
     --values bootstrap/argocd-bootstrap.yaml
   ```

   Bootstrap-конфигурация задаёт NodePort `30080` для ранней публикации
   Argo CD. Это временная точка доступа до развёртывания Gateway.

3. Примените AppProjects и корневые Applications:

   ```bash
   kubectl apply -f bootstrap/infrastucture-project.yaml
   kubectl apply -f bootstrap/monitoring-project.yaml
   kubectl apply -f bootstrap/infrastucture.yaml
   kubectl apply -f bootstrap/monitoring.yaml
   ```

4. Проверьте синхронизацию:

   ```bash
   kubectl get applications -n argocd
   kubectl get clustersecretstores.external-secrets.io
   kubectl get externalsecrets.external-secrets.io -A
   ```

## Переменные окружения

Приложения запускаются через Helm-чарт или Kubernetes-манифесты. В репозитории
нет файла `.env` и переменных окружения, которые требуются пользователю для
команд локального запуска.

| Имя | Обязательность | Дефолт | Описание |
|---|---|---|---|
| `N/A` | Нет | `N/A` | Переменные окружения не используются на уровне этого репозитория |

Параметры развёртывания задаются YAML-файлами и Helm values. Секреты передаются
через Vault и External Secrets, а не через переменные окружения или Git.

## Деплой

### Предварительные условия

- Vault должен быть распечатан и доступен по
  `https://vault.int.devhomelab.site:8200`.
- В Vault должен существовать Kubernetes auth mount `dev`.
- Должны быть доступны Kubernetes API-сервер и DNS.
- Для публикуемого wildcard-домена должна быть настроена DNS-зона
  `*.app.int.devhomelab.site`.

### Настройка Vault

Перед деплоем ESO выполните настройку, описанную в
[`vault-secrets.md`](vault-secrets.md), и создайте необходимые KV-секреты:

| Путь Vault | Поля |
|---|---|
| `dev/k8s/cert-manager/tsig` | `tsig_secret` |
| `dev/k8s/argocd/user` | `password-hash`, `password-mtime` |
| `dev/k8s/monitoring/grafana/admin-user` | `grafana-user`, `grafana-password` |

После пересоздания кластера повторно обновите `auth/dev/config`, поскольку
CA нового кластера изменится.

### Публикация

- Gateway слушает порты `80` и `443`.
- В репозитории VIP для Gateway задан как `192.168.2.150`.
- Argo CD публикуется по `https://argocd.app.int.devhomelab.site`.
- Grafana публикуется по `https://grafana.app.int.devhomelab.site`.

Изменения разворачиваются автоматически после появления новых коммитов:
root Applications включают `prune: true` и `selfHeal: true`.

Для ручной проверки синхронизации через Argo CD CLI:

```bash
argocd app get infrustructure
argocd app get monitoring
argocd app sync infrustructure
argocd app sync monitoring
```

Названия приложений сохранены согласно именам в файлах
`bootstrap/infrastucture.yaml` и `bootstrap/monitoring.yaml`.

## Частые ошибки

| Ошибка | Проверка и действие |
|---|---|
| Argo CD Application не создаётся | Проверьте, что Helm-релиз установлен в namespace `argocd`; выполните `kubectl get applications -n argocd` |
| `Project not found` или Application отклонён проектом | Проверьте, что применены `bootstrap/infrastucture-project.yaml` и `bootstrap/monitoring-project.yaml` |
| `ClusterSecretStore/vault` имеет статус Invalid или Unknown | Проверьте доступность Vault, ConfigMap `trust-ca` в namespace `external-secrets` и конфигурацию `auth/dev/config` |
| `x509: certificate signed by unknown authority` | Проверьте синхронизацию trust-manager и наличие ключа `trust-bundle.pem` в ConfigMap `trust-ca` |
| `permission denied` при чтении Vault-секрета | Проверьте policy `eso-dev`, mount `kv`, роль `eso` и реальный путь секрета в ExternalSecret |
| `Vault is sealed` | Распечатайте Vault с действующими unseal-ключами |
| Пересоздан кластер и ESO не авторизуется | Повторно установите CA кластера в `auth/dev/config` |
| Kubernetes Secret не появляется | Выполните `kubectl describe externalsecret <name> -n <namespace>` и проверьте `kubectl logs -n external-secrets deploy/external-secrets --tail=100` |
| Сервис не получает внешний IP | Проверьте пул адресов MetalLB и наличие диапазона, в который входит VIP Gateway |
| TLS-сертификат не готов | Проверьте секрет TSIG в Vault и состояние `ClusterIssuer`, `Certificate` и Pod/log cert-manager |
| Gateway или HTTPRoute не получает маршрут | Проверьте namespace, `GatewayClass`, секцию listener и секцию `parentRefs` маршрута |

Полезные команды диагностики:

```bash
kubectl get applications -n argocd
kubectl get pods -A
kubectl get externalsecrets.external-secrets.io -A
kubectl get clustersecretstores.external-secrets.io
kubectl get certificates,clusterissuers -A
kubectl get gateway,httproute -A
kubectl get svc -A
```
