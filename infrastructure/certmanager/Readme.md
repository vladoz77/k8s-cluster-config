# cert-manager

## Назначение

Выпускает ACME-сертификаты через step-ca и DNS-01 RFC2136. В репозитории
используется для wildcard-сертификата Gateway.

## Архитектура

```mermaid
sequenceDiagram
    participant CM as cert-manager
    participant ESO as External Secrets
    participant Vault as Vault
    participant DNS as RFC2136 DNS
    participant CA as step-ca
    ESO->>Vault: Получить TSIG-секрет
    ESO->>CM: Создать Kubernetes Secret tsig-secret
    CM->>CA: Запрос ACME-сертификата
    CM->>DNS: Обновить DNS-01 TXT-запись
    CA-->>CM: Выпущенный сертификат
```

## Локальный запуск

```bash
kubectl apply -f bootstrap/infrastucture.yaml
kubectl get applications -n argocd cert-manager cert-manager-manifest
```

## Переменные окружения

| Имя | Обязательность | Дефолт | Описание |
|---|---|---|---|
| `N/A` | Нет | `N/A` | Переменные окружения не используются |

## Деплой

- Chart: `cert-manager`, версия `v1.20.2`;
- namespace: `cert-manager`;
- sync-wave: `3` для chart, `7` для манифестов;
- ACME: `https://ca.int.devhomelab.site:9000/acme/acme/directory`;
- DNS: `10.10.0.254:53`;
- TSIG: Vault `kv/dev/k8s/cert-manager/tsig`, поле `tsig_secret`.

Проверка:

```bash
kubectl get pods -n cert-manager
kubectl get clusterissuer step-ca
kubectl get externalsecret,secret -n cert-manager
kubectl get certificate -A
```

## Частые ошибки

| Ошибка | Проверка |
|---|---|
| `ClusterIssuer` не Ready | Доступность step-ca и Vault |
| `Secret not found: tsig-secret` | ExternalSecret и ESO |
| DNS-01 не проходит | TSIG имя/алгоритм и доступ к DNS-серверу |
| Сертификат не готов | `kubectl describe certificate ...` и логи cert-manager |
