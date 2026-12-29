# Envoy Gateway

## Назначение

Предоставляет входящий HTTP/HTTPS-трафик через Gateway API и TLS-сертификат
для wildcard-доменов.

## Архитектура

```mermaid
flowchart TD
    DNS["DNS"] --> LB["MetalLB VIP"]
    LB --> GW["Envoy Gateway :80/:443"]
    GW --> Route["HTTPRoute"]
    Cert["cert-manager"] --> TLS["wildcard-app-tls"]
    TLS --> GW
```

## Локальный запуск

```bash
kubectl apply -f bootstrap/infrastucture.yaml
kubectl get applications -n argocd envoy-gateway envoy-gateway-crds envoy-gateway-manifest
```

## Переменные окружения

| Имя | Обязательность | Дефолт | Описание |
|---|---|---|---|
| `N/A` | Нет | `N/A` | Переменные окружения не используются |

## Деплой

- Chart: `gateway-helm`, версия `v1.8.0`;
- CRD chart: `gateway-crds-helm`, версия `v1.8.0`;
- namespace: `envoy-gateway-system`;
- listeners: `HTTP :80`, `HTTPS :443`;
- hostname HTTPS: `*.app.int.devhomelab.site`;
- TLS secret: `wildcard-app-tls`;
- VIP: `192.168.2.150`.

Проверка:

```bash
kubectl get gatewayclass,gateway,httproute -A
kubectl get certificate -n envoy-gateway-system
kubectl get secret wildcard-app-tls -n envoy-gateway-system
```

## Частые ошибки

| Ошибка | Проверка |
|---|---|
| `GatewayClass` не найден | Синхронизация CRD и приложения `envoy-gateway-crds` |
| Route не связан с Gateway | Совпадение namespace, listener `sectionName` и `parentRefs` |
| `Certificate` не готов | Состояние cert-manager и ClusterIssuer `step-ca` |
| VIP недоступен | MetalLB pool и аннотация Gateway |
