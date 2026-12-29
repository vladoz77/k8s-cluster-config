# Local Path Provisioner

## Назначение

Создаёт `PersistentVolume` из локальных каталогов нод и объявляет StorageClass
`local-path` как StorageClass по умолчанию.

## Архитектура

```mermaid
flowchart LR
    PVC["PersistentVolumeClaim"] --> Provisioner["local-path-provisioner"]
    Provisioner --> PV["PersistentVolume"]
    PV --> Host["/opt/local-path-provisioner"]
```

## Локальный запуск

```bash
kubectl apply -f bootstrap/infrastucture.yaml
kubectl get application -n argocd localpathprovision-manifest
```

## Переменные окружения

| Имя | Обязательность | Дефолт | Описание |
|---|---|---|---|
| `POD_NAMESPACE` | Да | namespace Pod | Namespace для provisioner |
| `CONFIG_MOUNT_PATH` | Да | `/etc/config/` | Путь к конфигурации |
| `HEALTH_PORT` | Да | `8080` | Порт health/endpoints |

## Деплой

- namespace: `local-path-storage`;
- image: `docker.io/rancher/local-path-provisioner:v0.0.37`;
- StorageClass: `local-path`;
- reclaimPolicy: `Delete`;
- volumeBindingMode: `WaitForFirstConsumer`;
- базовый каталог ноды: `/opt/local-path-provisioner`.

Проверка:

```bash
kubectl get storageclass
kubectl get pods -n local-path-storage
kubectl get pvc,pv -A
```

## Частые ошибки

| Ошибка | Проверка |
|---|---|
| PVC остаётся Pending | Наличие StorageClass `local-path` и доступного узла |
| Provisioner не запускается | RBAC и ConfigMap `local-path-config` |
| Данные исчезли после удаления PVC | Для StorageClass установлен `reclaimPolicy: Delete` |
