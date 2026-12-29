# Argo CD

## Назначение

Реализует GitOps-синхронизацию и управляет собственным Application.

## Архитектура

```mermaid
flowchart LR
    Git["Git-репозиторий"] --> Repo["Argo repo-server"]
    Repo --> Controller["Argo controller"]
    Controller --> Cluster["Kubernetes cluster"]
    Vault["Vault"] --> ESO["External Secrets"]
    ESO --> Secret["argocd-secret"]
```

## Локальный запуск

Начальную установку выполняют из каталога `bootstrap`:

```bash
helm upgrade --install argocd argo/argo-cd \
  --namespace argocd \
  --create-namespace \
  --values bootstrap/argocd-bootstrap.yaml
kubectl apply -f bootstrap/infrastucture.yaml
```

## Переменные окружения

| Имя | Обязательность | Дефолт | Описание |
|---|---|---|---|
| `N/A` | Нет | `N/A` | Переменные окружения не используются |

## Деплой

- Chart: `argo-cd`, версия `10.20.0`;
- образ: `quay.io/argoproj/argocd:v3.6.3`;
- namespace: `argocd`;
- sync-wave: `9`;
- admin отключён;
- пользователь: `vlad`;
- адрес: `https://argocd.app.int.devhomelab.site`;
- пароль берётся из Vault `kv/dev/k8s/argocd/user`.

Проверка:

```bash
kubectl get applications -n argocd
kubectl get externalsecret argocd-accounts -n argocd
```

## Частые ошибки

| Ошибка | Проверка |
|---|---|
| Не удаётся войти под `vlad` | ExternalSecret `argocd-accounts` и Vault |
| Пользователь перезаписан старым паролем | ESO мержит значение из Vault |
| Gateway/CRD отсутствуют | Это компонент работает после создания Gateway и ESO |
