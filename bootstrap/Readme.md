# Bootstrap

## Назначение

Первичное развёртывание Argo CD и создание root Applications для
инфраструктуры и monitoring.

## Архитектура

```mermaid
flowchart TD
    Helm["Helm/values bootstrap"] --> Argo["Argo CD"]
    Argo --> Infra["infrastructure Application"]
    Argo --> Monitor["monitoring Application"]
    Infra --> Components["Infrastructure-компоненты"]
    Monitor --> Monitoring["Monitoring-компоненты"]
```

## Локальный запуск

```bash
helm repo add argo https://argoproj.github.io/argo-helm
helm repo update
helm upgrade --install argocd argo/argo-cd \
  --namespace argocd \
  --create-namespace \
  --values bootstrap/argocd-bootstrap.yaml

kubectl apply -f bootstrap/infrastucture-project.yaml
kubectl apply -f bootstrap/monitoring-project.yaml
kubectl apply -f bootstrap/infrastucture.yaml
kubectl apply -f bootstrap/monitoring.yaml
```

## Переменные окружения

| Имя | Обязательность | Дефолт | Описание |
|---|---|---|---|
| `N/A` | Нет | `N/A` | Переменные окружения не используются |

## Деплой

- Начальный chart: `argo-cd`, namespace `argocd`;
- bootstrap NodePort: `30080`;
- root Applications: `infrustructure`, `monitoring`;
- имена файлов проекта пишутся без второй буквы `t` в `infrastucture`.

Проверка:

```bash
kubectl get applications -n argocd
kubectl get appprojects -n argocd
```

## Частые ошибки

| Ошибка | Проверка |
|---|---|
| Application не создаётся | Проверить namespace `argocd` и применённые Project-манифесты |
| `Project not found` | Применить `infrastucture-project.yaml` или `monitoring-project.yaml` |
| Argo CD недоступен | Проверить NodePort `30080` и pod `argocd-server` |
