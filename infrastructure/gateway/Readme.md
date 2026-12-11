# Envoy Gateway

Входная точка кластера на Gateway API. TLS завершается на Gateway wildcard-сертификатом от step-ca.

## Файлы

| Файл | Sync-wave | Назначение |
|---|---|---|
| `gateway-crd-application.yaml` | 1 | CRD Gateway API и Envoy Gateway (`gateway-crds-helm` v1.8.0) |
| `gateway-application.yaml` | 4 | контроллер (`gateway-helm` v1.8.0, `skipCrds: true`) |
| `gateway-manifest-application.yaml` | 8 | синхронизирует `manifests/` |
| `manifests/gatewayclass.yaml` | | `GatewayClass` `envoy-gateway-class` |
| `manifests/gateway.yaml` | | `Gateway` `envoy-gateway` |
| `manifests/cert.yaml` | | сертификат `*.app.int.devhomelab.site` |

CRD вынесены отдельно: они нужны уже при старте cert-manager (волна 3).
Для этого в `gateway-crd-application.yaml` должны быть включены
`crds.gatewayAPI.enabled` и `crds.envoyGateway.enabled`.

## Зависимости

- `ClusterIssuer` `step-ca` (cert-manager);
- MetalLB: выдаёт внешний IP для Gateway;
- DNS: `*.app.int.devhomelab.site` указывает на этот IP.

## Listeners

| Имя | Порт | Hostname | TLS |
|---|---|---|---|
| `http` | 80 | любой | нет |
| `https` | 443 | `*.app.int.devhomelab.site` | Secret `wildcard-app-tls` |

Маршруты принимаются из всех namespace. Wildcard покрывает только один уровень:
`argocd.app.int.devhomelab.site` подходит, `a.b.app.int.devhomelab.site` нет.

## Публикация приложения

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: example
  namespace: default
spec:
  parentRefs:
    - name: envoy-gateway
      namespace: envoy-gateway-system
      sectionName: https
  hostnames:
    - example.app.int.devhomelab.site
  rules:
    - backendRefs:
        - name: example
          port: 80
```

## Проверка

```bash
kubectl get crd | grep -E 'gateway\.(networking\.k8s\.io|envoyproxy\.io)'
kubectl get gatewayclass                       # ACCEPTED: True
kubectl get gateway -n envoy-gateway-system    # ADDRESS и PROGRAMMED: True
kubectl get certificate -n envoy-gateway-system
kubectl get httproute -A
kubectl logs -n envoy-gateway-system deploy/envoy-gateway --tail=100
```