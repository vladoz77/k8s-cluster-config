# Metrics Server

## Назначение

Предоставляет CPU/memory метрики kubelet для `kubectl top` и HPA.

## Архитектура

```mermaid
flowchart LR
    Kubelet["kubelet"] --> Metrics["Metrics Server"]
    Metrics --> Kubectl["kubectl top"]
    Metrics --> HPA["HorizontalPodAutoscaler"]
```

## Локальный запуск

```bash
kubectl apply -f bootstrap/infrastucture.yaml
kubectl get application -n argocd metrics-server
```

## Переменные окружения

| Имя | Обязательность | Дефолт | Описание |
|---|---|---|---|
| `N/A` | Нет | `N/A` | Переменные окружения не используются |

## Деплой

- Chart: `metrics-server`, версия `3.13.1`;
- namespace: `kube-system`;
- sync-wave: `1`;
- аргумент: `--kubelet-insecure-tls`.

Проверка:

```bash
kubectl get pods -n kube-system -l app.kubernetes.io/name=metrics-server
kubectl top nodes
kubectl top pods -A
```

## Частые ошибки

| Ошибка | Проверка |
|---|---|
| `MetricsAPI not available` | Логи metrics-server и доступность kubelet |
| Kubelet TLS ошибка | Аргумент `--kubelet-insecure-tls` и network |
