# Local Path Provisioner

Динамически создаёт PersistentVolume в локальной директории ноды.

## Файлы

| Файл | Sync-wave | Назначение |
|---|---|---|
| `localpathprovisioner-manifest-application.yaml` | 1 | синхронизирует `manifests/` |
| `manifests/localpathprovision.yaml` | | RBAC, Deployment (`v0.0.37`), StorageClass, ConfigMap |

## Параметры

| Параметр | Значение |
|---|---|
| Namespace | `local-path-storage` |
| StorageClass | `local-path` |
| Путь на нодах | `/opt/local-path-provisioner` |
| `volumeBindingMode` | `WaitForFirstConsumer` (том создаётся на ноде, куда назначен под) |
| `reclaimPolicy` | `Delete` (удаление PVC удаляет данные) |

## Ограничения

- Данные лежат на одной ноде и не реплицируются. Под с таким томом привязан к этой ноде,
  при её потере теряются и данные. Нужны резервные копии.
- Размер из PVC не ограничивает фактическое использование диска.

## Использование

```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: example
spec:
  storageClassName: local-path
  accessModes: ["ReadWriteOnce"]
  resources:
    requests:
      storage: 1Gi
```

PVC остаётся в `Pending`, пока его не использует хотя бы один под. Это ожидаемо.

## Проверка

```bash
kubectl get pods -n local-path-storage
kubectl get storageclass
kubectl get pvc,pv -A
kubectl logs -n local-path-storage deploy/local-path-provisioner --tail=100
```