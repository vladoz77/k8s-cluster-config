# Grafana

## Назначение

Визуализирует метрики и dashboards Kubernetes через VictoriaMetrics.

## Архитектура

```mermaid
flowchart LR
    VM["vmselect"] --> Grafana["Grafana"]
    Alert["Alertmanager"] --> Grafana
    Gateway["Envoy Gateway"] --> Grafana
    Vault["Vault"] --> ESO["External Secrets"]
    ESO --> Admin["grafana-admin Secret"]
```

## Локальный запуск

```bash
kubectl apply -f bootstrap/monitoring.yaml
kubectl get application -n argocd grafana
```

## Переменные окружения

| Имя | Обязательность | Дефолт | Описание |
|---|---|---|---|
| `N/A` | Нет | `N/A` | Переменные окружения не используются |

## Деплой

- Chart: `grafana`, версия `15.5.3`;
- namespace: `monitoring`;
- sync-wave: `4`;
- адрес: `https://grafana.app.int.devhomelab.site`;
- datasource: `vmselect.monitoring.svc.cluster.local:8481`;
- storage: `1Gi`, StorageClass `local-path`;
- секрет: Vault `dev/k8s/monitoring/grafana/admin-user`.

Проверка:

```bash
kubectl get pods,pvc -n monitoring -l app.kubernetes.io/name=grafana
kubectl get externalsecret grafana-admin -n monitoring
kubectl get httproute -n monitoring
```

## Частые ошибки

| Ошибка | Проверка |
|---|---|
| Grafana не получает datasource | Доступность VMSelect и DNS |
| Login недоступен | ExternalSecret `grafana-admin` и поля Vault |
| PVC Pending | StorageClass `local-path` |
| Route недоступен | Envoy Gateway и hostname |
