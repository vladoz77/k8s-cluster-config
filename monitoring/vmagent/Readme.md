# vmagent

## Назначение

Собирает метрики Kubernetes и отправляет их в `vminsert` через remote write.

## Архитектура

```mermaid
flowchart TD
    Config["kubernetes-scrape-config ConfigMap"] --> Agent["vmagent"]
    K8s["Kubernetes metrics"] --> Agent
    Agent --> Insert["vminsert :8480"]
    Agent --> Route["vmagent HTTPRoute"]
```

## Локальный запуск

```bash
kubectl apply -f bootstrap/monitoring.yaml
kubectl get applications -n argocd vmagent vmagent-manifest
```

## Переменные окружения

Конфигурация Helm включает поддержку env flags с префиксом `VM_`.
Конкретный манифест не задаёт явные переменные приложения.

| Имя | Обязательность | Дефолт | Описание |
|---|---|---|---|
| `N/A` | Нет | `N/A` | Явные переменные окружения не заданы |

## Деплой

- Chart: `victoria-metrics-agent`, версия `0.54.0`;
- namespace: `monitoring`;
- sync-wave: `2` для ConfigMap, `3` для chart;
- replicaCount: `1`;
- listen address: `:8429`;
- scrape interval: `15s`;
- remote write: `http://vminsert.monitoring.svc.cluster.local.:8480/insert/0/prometheus/api/v1/write`;
- адрес: `https://vmagent.app.int.devhomelab.site`.

Проверка:

```bash
kubectl get pods,svc -n monitoring -l app.kubernetes.io/name=vmagent
kubectl get configmap kubernetes-scrape-config -n monitoring
kubectl logs -n monitoring deploy/vmagent --tail=100
```

## Частые ошибки

| Ошибка | Проверка |
|---|---|
| Targets пустые | ConfigMap и mount `/configs/*.yaml` |
| Remote write errors | Доступность vminsert и DNS |
| Kubernetes API scrape 401/403 | RBAC vmagent |
| kube-proxy/kube-controller metrics отсутствуют | Настройки control-plane и порты из конфигурации |
