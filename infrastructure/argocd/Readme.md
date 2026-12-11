# Argo CD

Argo CD управляет сам собой: Application `argocd` берёт чарт `argo-cd` 10.20.0 (образ `v3.6.3`)
и `values.yaml` из этого репозитория. Sync-wave `9`.

## Файлы

| Файл | Назначение |
|---|---|
| `argocd-application.yaml` | self-managed Application |
| `values.yaml` | настройки чарта и дополнительные объекты (`extraObjects`) |

## Зависимости

К моменту синхронизации должны быть готовы:

- Gateway API CRD и Gateway `envoy-gateway`;
- ESO и `ClusterSecretStore` `vault`;
- ConfigMap `trust-ca` в namespace `argocd` (внутренний CA для repo-server);
- секрет `kv/dev/k8s/argocd/user` в Vault.

При первой установке, пока этих CRD нет, `values.yaml` с `extraObjects` применять нельзя.

## Доступ

| Адрес | Listener |
|---|---|
| `https://argocd.app.int.devhomelab.site` | `https` |
| `argocd.devhomelab.site` | `http` |

TLS завершается не в `argocd-server` (он запущен с `--insecure`).

## Пользователи

Встроенный `admin` отключён. Используется локальный пользователь `vlad`
с правами `role:admin` (вход по паролю и API-токены).

```bash
argocd login argocd.app.int.devhomelab.site --username vlad --grpc-web
argocd account generate-token --account vlad
```

## Пароль

ESO берёт bcrypt-хеш из Vault и добавляет его в `argocd-secret` (`creationPolicy: Merge`,
остальные ключи не меняются).

| Поле в Vault `kv/dev/k8s/argocd/user` | Ключ в `argocd-secret` |
|---|---|
| `password-hash` | `accounts.vlad.password` |
| `password-mtime` | `accounts.vlad.passwordMtime` |

Смена пароля (пробел в начале не даёт команде попасть в историю):

```bash
 vault kv put kv/dev/k8s/argocd/user \
  password-hash="$(argocd account bcrypt --password '<PASSWORD>')" \
  password-mtime="$(date -u +%Y-%m-%dT%H:%M:%SZ)"

kubectl annotate externalsecret argocd-accounts -n argocd \
  force-sync="$(date +%s)" --overwrite
```

Не меняйте пароль через UI или `argocd account update-password`: ESO перезапишет его значением из Vault.

## Проверка

```bash
kubectl get externalsecret argocd-accounts -n argocd
kubectl get secret argocd-secret -n argocd -o json | jq '.data | keys'
```

## Замечания

- `trust-ca` смонтирован через `subPath`, поэтому после смены CA нужен
  `kubectl rollout restart deployment argocd-repo-server -n argocd`.
- Если не получается войти под `vlad`: временно поставьте `admin.enabled: "true"` в `values.yaml`
  и сделайте push. Пароль `admin` берётся из `admin.password` в `argocd-secret`.