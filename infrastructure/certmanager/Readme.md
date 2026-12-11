# cert-manager

Выпускает внутренние сертификаты через ACME в step-ca с проверкой DNS-01 (RFC2136).

## Файлы

| Файл | Sync-wave | Назначение |
|---|---|---|
| `certmanager-application.yaml` | 3 | чарт `cert-manager` v1.20.2 с CRD и поддержкой Gateway API |
| `certmanager-manifest-application.yaml` | 7 | синхронизирует `manifests/` |
| `manifests/tsig-external-secret.yaml` | | TSIG-ключ из Vault |
| `manifests/cluster-issuer.yaml` | | `ClusterIssuer` `step-ca` |

Приложений два, потому что `ClusterIssuer` и `ExternalSecret` нельзя создать раньше их CRD.

## Зависимости

- Gateway API CRD (нужны уже при старте cert-manager);
- ESO и `ClusterSecretStore` `vault`;
- step-ca: `https://ca.int.devhomelab.site:9000`;
- DNS-сервер `10.10.0.254:53` с TSIG-ключом `cert-manager` (HMAC-SHA256)
  и разрешёнными для него динамическими обновлениями зоны.

## Секрет

| Vault | Kubernetes |
|---|---|
| `kv/dev/k8s/cert-manager/tsig`, поле `tsig_secret` | `cert-manager/tsig-secret`, ключ `secret` |

```bash
 vault kv put kv/dev/k8s/cert-manager/tsig tsig_secret='<TSIG_KEY>'
```

Значение должно совпадать с ключом на DNS-сервере. Secret лежит в namespace `cert-manager`,
потому что именно там `ClusterIssuer` ищет свои секреты.

## Использование

```yaml
apiVersion: cert-manager.io/v1
kind: Certificate
metadata:
  name: example
  namespace: default
spec:
  secretName: example-tls
  dnsNames:
    - example.app.int.devhomelab.site
  issuerRef:
    name: step-ca
    kind: ClusterIssuer
```

## CA

`caBundle` в `cluster-issuer.yaml` это корневой сертификат HomeLab CA (действует до ноября 2036).
Он нужен, чтобы cert-manager доверял TLS step-ca. При смене корня обновите его здесь
и в `trustmanager/manifests/step-ca-root.yaml`.

## Проверка

```bash
kubectl get externalsecret tsig-secret -n cert-manager
kubectl get clusterissuer step-ca
kubectl get certificate,certificaterequest,order,challenge -A
kubectl logs -n cert-manager deploy/cert-manager --tail=100
```

## Если challenge висит в `pending`

- `kubectl describe challenge <name> -n <namespace>` покажет причину.
- Ошибка TSIG: проверьте имя ключа, алгоритм и значение.
- Не проходит проверка распространения TXT-записи: укажите cert-manager внутренний DNS
  в values чарта:

```yaml
extraArgs:
  - --dns01-recursive-nameservers=10.10.0.254:53
  - --dns01-recursive-nameservers-only
```