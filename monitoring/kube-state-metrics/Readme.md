# kube-state-metrics

## Назначение

Экспортирует метрики состояния Kubernetes-объектов в формате Prometheus.

## Архитектура

```mermaid
flowchart LR
    K8s["Kubernetes API"] --> KSM["kube-state-metrics"]
    KSM --> Scrape["vmagent"]
    Scrape --> Insert["vminsert"]
```

## Локальный запуск

```bash
kubectl apply -f bootstrap/monitoring.yaml
kubectl get application -n argocd kube-state-metrics
```

## Переменные окружения

| Имя | Обязательность | Дефолт | Описание |
|---|---|---|---|
| `N/A` | Нет | `N/A` | Переменные окружения не используются |

## Деплой

- Chart: `kube-state-metrics`, версия `9.2.0`;
- namespace: `monitoring`;
- sync-wave: `1`;
- metrics service annotation: `prometheus.io/port: "8080"`.

Проверка:

```bash
kubectl get pods,svc -n monitoring -l app.kubernetes.io/name=kube-state-metrics
kubectl port-forward -n monitoring svc/kube-state-metrics 8080:8080
curl http://127.0.0.1:8080/metrics
```

## Частые ошибки

| Ошибка | Проверка |
|---|---|
| Метрики отсутствуют в VM | Job `kube-state-metrics` в vmagent |
| Pod не запускается | RBAC и доступ к Kubernetes API |
| `422` или пропущенные метрики | Логи chart-приложения и релевантные объекты |
