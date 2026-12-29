# Prometheus Node Exporter

## Назначение

Экспортирует системные метрики Linux-хостов нод Kubernetes.

## Архитектура

```mermaid
flowchart LR
    Node["Kubernetes Node"] --> Exporter["node-exporter"]
    Exporter --> Agent["vmagent"]
    Agent --> Insert["vminsert"]
```

## Локальный запуск

```bash
kubectl apply -f bootstrap/monitoring.yaml
kubectl get application -n argocd node-exporter
```

## Переменные окружения

| Имя | Обязательность | Дефолт | Описание |
|---|---|---|---|
| `N/A` | Нет | `N/A` | Переменные окружения не используются |

## Деплой

- Chart: `prometheus-node-exporter`, версия `6.0.0`;
- namespace: `monitoring`;
- sync-wave: `1`;
- metrics port annotation: `prometheus.io/port: "9100"`.

Проверка:

```bash
kubectl get pods,svc -n monitoring -l app.kubernetes.io/name=node-exporter
kubectl get daemonset -n monitoring node-exporter
```

## Частые ошибки

| Ошибка | Проверка |
|---|---|
| Метрики одной ноды отсутствуют | DaemonSet pod на конкретной ноде |
| vmagent не scrape | Endpoint port `metrics` и annotation |
| Host filesystem метрики неполные | Монтирование host-файлов и права Pod |
