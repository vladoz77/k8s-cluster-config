# External Secrets Operator

## Назначение

Аутентифицируется в Vault через Kubernetes и синхронизирует KV-секреты в
Kubernetes Secrets.

## Архитектура

```mermaid
sequenceDiagram
    participant ESO as External Secrets
    participant SA as ServiceAccount eso
    participant Vault as Vault auth/dev
    participant K8s as Kubernetes Secret
    ESO->>SA: Получить audience-токен
    SA->>Vault: Kubernetes login
    Vault->>K8s: Проверить токен через TokenReview
    ESO->>Vault: Читать kv/dev/k8s/*
    Vault-->>ESO: Секрет
    ESO-->>K8s: ExternalSecret sync
```

## Локальный запуск

```bash
kubectl apply -f bootstrap/infrastucture.yaml
kubectl get applications -n argocd eso eso-manifest
```

## Переменные окружения

| Имя | Обязательность | Дефолт | Описание |
|---|---|---|---|
| `N/A` | Нет | `N/A` | Переменные окружения не используются |

## Деплой

- Chart: `external-secrets`, версия `2.15.0`;
- namespace: `external-secrets`;
- sync-wave: `4` для chart, `6` для манифестов;
- Vault: `https://vault.int.devhomelab.site:8200`;
- mount/path: `dev`, `kv`;
- role: `eso`;
- ServiceAccount: `eso`;
- audience: `vault` и Kubernetes API audience.

Проверка:

```bash
kubectl get clustersecretstore vault
kubectl get externalsecret -A
kubectl logs -n external-secrets deploy/external-secrets --tail=100
```

## Частые ошибки

| Ошибка | Проверка |
|---|---|
| `x509: certificate signed by unknown authority` | ConfigMap `trust-ca` и trust-manager |
| `permission denied` при login | mount `dev`, role `eso`, audience и `auth/dev/config` |
| `permission denied` при чтении | policy `eso-dev` и Vault path |
| `Vault is sealed` | Распечатать Vault |
| Кластер пересоздан | Повторно записать новый CA в `auth/dev/config` |
