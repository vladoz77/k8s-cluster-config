# MetalLB

Выдаёт внешние IP сервисам типа `LoadBalancer` в режиме L2.

## Файлы

| Файл | Sync-wave | Назначение |
|---|---|---|
| `metallb-application.yaml` | 1 | чарт `metallb` v0.16.1, FRR отключён |
| `metallb-manifest-application.yaml` | 2 | синхронизирует `manifests/` |
| `manifests/ippaddresspool.yaml` | | пул `192.168.2-pool` |
| `manifests/l2advertisment.yaml` | | `L2Advertisement` `192.168.2-l2` |

## Сеть

- Пул адресов: `192.168.2.150-192.168.2.200`.
- Эти адреса должны быть в одной L2-сети с нодами, вне диапазона DHCP и не заняты.
- `L2Advertisement` без `spec` анонсирует все пулы.
- За каждый IP отвечает одна нода. При её отказе адрес переезжает на другую,
  но трафик сервиса между нодами в L2-режиме не балансируется на уровне ARP.
- Если kube-proxy работает в режиме IPVS, нужен `strictARP: true`.

BGP не используется, поэтому FRR отключён.

## Фиксированный IP

DNS-запись `*.app.int.devhomelab.site` указывает на IP Gateway, поэтому его лучше закрепить.

```yaml
spec:
  infrastructure:
    annotations:
      metallb.io/loadBalancerIPs: 192.168.2.150
```

## Проверка

```bash
kubectl get pods -n metallb-system
kubectl get ipaddresspool,l2advertisement -n metallb-system
kubectl get svc -A | grep LoadBalancer
kubectl logs -n metallb-system -l app.kubernetes.io/component=speaker --tail=100
```

Если сервис в `<pending>`, проверьте пул и логи контроллера. Если IP выдан,
но недоступен, проверьте L2-сеть и `arping <IP>` с соседней машины.