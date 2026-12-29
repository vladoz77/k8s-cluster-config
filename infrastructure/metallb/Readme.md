# MetalLB

## Назначение

Предоставляет сервисам типа `LoadBalancer` внешние IPv4-адреса в режиме L2.

## Архитектура

```mermaid
flowchart LR
    Argo["Argo CD"] --> Chart["MetalLB Helm chart"]
    Argo --> Pool["IPAddressPool + L2Advertisement"]
    Pool --> Service["LoadBalancer Service"]
    Service --> Gateway["Envoy Gateway VIP"]
```

## Локальный запуск

Компонент разворачивается только через Argo CD:

```bash
kubectl apply -f bootstrap/infrastucture.yaml
kubectl get applications -n argocd metallb metallb-manifest
```

## Переменные окружения

| Имя | Обязательность | Дефолт | Описание |
|---|---|---|---|
| `N/A` | Нет | `N/A` | Переменные окружения не используются |

## Деплой

- Chart: `metallb`, версия `v0.16.1`;
- namespace: `metallb-system`;
- sync-wave: `1` для chart, `2` для манифестов;
- пул: `192.168.2.150-192.168.2.200`;
- VIP Gateway: `192.168.2.150`;
- FRR отключён.

Проверка:

```bash
kubectl get pods -n metallb-system
kubectl get ipaddresspool,l2advertisement -n metallb-system
kubectl get svc -A
```

## Частые ошибки

| Ошибка | Проверка |
|---|---|
| `LoadBalancer` в `Pending` | Наличие диапазона в пуле и логи MetalLB |
| IP не отвечает | Адрес вне DHCP, находится в L2-сети с нодами |
| Gateway получил не VIP из манифеста | Проверить аннотацию `metallb.io/loadBalancerIPs` |
