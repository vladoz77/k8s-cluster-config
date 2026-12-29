# vmalert и Alertmanager

## Назначение

Выполняет alert rules и отправляет уведомления через Alertmanager. Правила
загружаются из ConfigMaps.

## Архитектура

```mermaid
flowchart LR
    Rules["Rule ConfigMaps"] --> Alert["vmalert"]
    VM["vmselect"] --> Alert
    Alert --> AM["Alertmanager"]
    Alert --> Insert["vminsert"]
    Gateway["Envoy Gateway"] --> Routes["Alert routes"]
```

## Локальный запуск

```bash
kubectl apply -f bootstrap/monitoring.yaml
kubectl get applications -n argocd vmalert vmalert-manifest
```

## Переменные окружения

| Имя | Обязательность | Дефолт | Описание |
|---|---|---|---|
| `N/A` | Нет | `N/A` | Переменные окружения не используются |

## Деплой

- Chart: `victoria-metrics-alert`, версия `0.55.0`;
- namespace: `monitoring`;
- sync-wave: `3` для rule ConfigMaps, `4` для chart;
- evaluation interval: `1m`;
- datasource: `vmselect.monitoring.svc.cluster.local.:8481`;
- remote write: `vminsert.monitoring.svc.cluster.local.:8480`;
- адрес правил: `https://rules.app.int.devhomelab.site`;
- адрес Alertmanager: `https://alertmanager.app.int.devhomelab.site`.

Проверка:

```bash
kubectl get pods,svc -n monitoring
kubectl get configmap -n monitoring '*rules'
kubectl logs -n monitoring deploy/vmalert --tail=100
```

## Частые ошибки

| Ошибка | Проверка |
|---|---|
| Правила не загружаются | ConfigMaps и glob `/rules/*/*.yaml` |
| Datasource недоступен | DNS/Service VMSelect |
| Alert не отправляется | Конфигурация Alertmanager и endpoint |
| Alert route недоступен | HTTPRoute и Envoy Gateway |
