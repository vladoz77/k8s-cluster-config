# Metrics Server

Собирает CPU и память с kubelet и отдаёт их через Metrics API
(`kubectl top`, HPA). Историю не хранит и не заменяет мониторинг.

## Файлы

| Файл | Sync-wave | Назначение |
|---|---|---|
| `metrics-server-application.yaml` | 1 | чарт `metrics-server` 3.13.1 в `kube-system` |

## Параметры

| Параметр | Зачем |
|---|---|
| `--kubelet-insecure-tls` | не проверять сертификат kubelet (по умолчанию он самоподписанный) |
| `metrics.enabled: true` | доступ к метрикам самого metrics-server |

`--kubelet-insecure-tls` допустим в хомлабе, но не в production. Чтобы убрать флаг,
включите в kubelet `serverTLSBootstrap: true` и настройте одобрение serving CSR.

## Проверка

```bash
kubectl get deploy metrics-server -n kube-system
kubectl get apiservice v1beta1.metrics.k8s.io   # AVAILABLE: True
kubectl top nodes
kubectl top pods -A
kubectl logs -n kube-system deploy/metrics-server --tail=100
```