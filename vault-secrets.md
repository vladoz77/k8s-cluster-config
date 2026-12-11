## Подготовка Vault

Vault (`https://vault.int.devhomelab.site:8200`) должен быть распечатан, а секреты записаны.
Значения секретов в git не хранятся.

### Секреты (KV v2, mount `kv`)

| Путь | Поле | Что это | Куда попадает |
|---|---|---|---|
| `kv/dev/k8s/cert-manager/tsig` | `tsig_secret` | TSIG-ключ DNS-сервера | `cert-manager/tsig-secret`, ключ `secret` |
| `kv/dev/k8s/argocd/user` | `password-hash` | bcrypt-хеш пароля `vlad` | `argocd/argocd-secret`, ключ `accounts.vlad.password` |
| `kv/dev/k8s/argocd/user` | `password-mtime` | время смены пароля (RFC3339, UTC) | `argocd/argocd-secret`, ключ `accounts.vlad.passwordMtime` |

TSIG:

```bash
 vault kv put kv/dev/k8s/cert-manager/tsig tsig_secret='<TSIG_KEY>'
```

Пользователь Argo CD:

```bash
 vault kv put kv/dev/k8s/argocd/user \
  password-hash="$(argocd account bcrypt --password '<PASSWORD>')" \
  password-mtime="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
```

Пробел в начале команды не даёт ей попасть в историю
(zsh: `setopt HIST_IGNORE_SPACE`, bash: `HISTCONTROL=ignorespace`).

### Доступ для ESO

Политика:

```bash
vault policy write eso-dev - <<'EOF'
path "kv/data/dev/k8s/*" {
  capabilities = ["read"]
}
EOF
```

Kubernetes auth (mount `dev`). Выполняется после создания кластера, так как нужны адрес API и CA:

```bash
vault auth enable -path=dev kubernetes

vault write auth/dev/config \
  kubernetes_host="https://<API_SERVER>:6443" \
  kubernetes_ca_cert=@ca.crt

vault write auth/dev/role/eso \
  bound_service_account_names=eso \
  bound_service_account_namespaces=external-secrets \
  audience=vault \
  token_policies=eso-dev \
  token_ttl=1h
```

`token_reviewer_jwt` не задаётся: Vault проверяет токен им же самим, поэтому у ServiceAccount `eso`
есть `system:auth-delegator`, а в `ClusterSecretStore` указаны две audience
(для API-сервера и для роли Vault). Долгоживущий токен хранить не нужно.

### Проверка

```bash
kubectl get clustersecretstore vault
kubectl get externalsecret -A
```