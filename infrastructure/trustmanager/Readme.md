# trust-manager

## Назначение

Распространяет корневой CA step-ca по namespace через trust bundle
`trust-ca`.

## Архитектура

```mermaid
flowchart LR
    Root["step-ca-root ConfigMap"] --> Bundle["trust-manager Bundle"]
    Bundle --> Trust["trust-ca ConfigMap"]
    Trust --> ESO["External Secrets"]
    Trust --> Pods["Рабочие workloads"]
```

## Локальный запуск

```bash
kubectl apply -f bootstrap/infrastucture.yaml
kubectl get applications -n argocd trust-manager trust-manager-manifest
```

## Переменные окружения

| Имя | Обязательность | Дефолт | Описание |
|---|---|---|---|
| `N/A` | Нет | `N/A` | Переменные окружения не используются |

## Деплой

- Chart: `trust-manager`, версия `0.22.1`;
- namespace: `cert-manager`;
- sync-wave: `4` для chart, `5` для Bundle;
- исходный ConfigMap: `step-ca-root/root_ca.crt`;
- результат: `trust-ca/trust-bundle.pem`.

Проверка:

```bash
kubectl get pods -n cert-manager
kubectl get bundle trust-ca
kubectl get configmap trust-ca -n external-secrets
```

## Частые ошибки

| Ошибка | Проверка |
|---|---|
| ESO не доверяет Vault | ConfigMap `trust-ca` в `external-secrets` |
| Bundle не создан | Наличие source ConfigMap `step-ca-root` |
| Ошибка корневого сертификата | Актуальность PEM-контента и namespace |
