# VictoriaMetrics Cluster

## Назначение

Хранит и обслуживает метрики через компоненты `vmstorage`, `vminsert`
и `vmselect`.

## Архитектура

```mermaid
flowchart LR
    Agent["vmagent"] --> Insert["vminsert"]
    Insert --> Storage["vmstorage ×3"]
    Select["vmselect ×2"] --> Storage
    Grafana["Grafana"] --> Select
    Alert["vmalert"] --> Select
```

## Локальный запуск

```bash
kubectl apply -f bootstrap/monitoring.yaml
kubectl get application -n argocd vmcluster
```

## Переменные окружения

| Имя | Обязательность | Дефолт | Описание |
|---|---|---|---|
| `N/A` | Нет | `N/A` | Переменные окружения не используются |

## Деплой

- Chart: `victoria-metrics-cluster`, версия `0.57.0`;
- namespace: `monitoring`;
- sync-wave: `1`;
- vmstorage: 3 replica, PVC `20Gi`, retention `30d`;
- vminsert: 2 replica;
- vmselect: 2 replica;
- replicationFactor: `2`;
- адрес VMSelect: `https://vm.app.int.devhomelab.site`.

Проверка:

```bash
kubectl get pods,pvc,svc -n monitoring
kubectl get hpa -n monitoring
kubectl get pvc -n monitoring
```

## Частые ошибки

| Ошибка | Проверка |
|---|---|
| vmstorage PVC Pending | StorageClass `local-path` и свободное место ноды |
| Insert работает, но данные не читаются | vmselect/vmstorage replicas и replicationFactor |
| Disk pressure | Retention и размер PVC |
| Route недоступен | Envoy Gateway и hostname `vm.app.int.devhomelab.site` |
