# trust-manager

Раздаёт корневой сертификат HomeLab CA по namespace, чтобы приложения доверяли
внутренним TLS-сервисам (Vault, step-ca и другим).

## Файлы

| Файл | Sync-wave | Назначение |
|---|---|---|
| `trustmanager-application.yaml` | 4 | чарт `trust-manager` 0.22.1 в `cert-manager` |
| `trustmanager-manifest-application.yaml` | 5 | синхронизирует `manifests/` |
| `manifests/step-ca-root.yaml` | | ConfigMap с корневым сертификатом (действует до ноября 2036) |
| `manifests/ca-bundle.yaml` | | `Bundle` `trust-ca` |

Зависит от cert-manager (волна 3).

## Как это работает

`cert-manager/step-ca-root` (`root_ca.crt`) → `Bundle` `trust-ca` →
ConfigMap `trust-ca` с ключом `trust-bundle.pem` во всех namespace.

Источник лежит в `cert-manager`, потому что это trust namespace trust-manager.
Корневой сертификат не секрет, его можно хранить в git. Приватный ключ CA сюда не попадает.

## Кто использует

- ESO: `ClusterSecretStore` `vault` (`caProvider`);
- Argo CD: repo-server.

Bundle содержит только внутренний корень. Если приложение заменяет им системное
хранилище и ходит также на публичные адреса, добавьте в `sources` `- useDefaultCAs: true`.

## Смена корневого CA

1. Добавьте новый сертификат в `root_ca.crt` рядом со старым.
2. Перезапустите приложения, которые читают bundle только при старте или через `subPath`.
3. Обновите `caBundle` в `certmanager/manifests/cluster-issuer.yaml` (можно тоже оба корня).
4. Переведите step-ca и сервисы на новый корень, затем удалите старый.

## Проверка

```bash
kubectl get bundle trust-ca                  # SYNCED: True
kubectl get configmap trust-ca -A
kubectl logs -n cert-manager deploy/trust-manager --tail=100
```