## Подготовка Vault

Vault (`https://vault.int.devhomelab.site:8200`) должен быть распечатан, а секреты записаны.
Значения секретов в git не хранятся.

## Настройка Vault

Выполняется после создания кластера. **После пересоздания кластера** повторите
`auth/dev/config`: CA кластера будет новым.

```bash
vault policy write eso-dev - <<'EOF'
path "kv/data/dev/k8s/*" {
  capabilities = ["read"]
}
EOF

vault auth enable -path=dev kubernetes   # только один раз

kubectl config view --raw --minify \
  -o jsonpath='{.clusters[0].cluster.certificate-authority-data}' | base64 -d > ca.crt

vault write auth/dev/config \
  kubernetes_host="https://192.168.2.11:6443" \
  kubernetes_ca_cert=@ca.crt

vault write auth/dev/role/eso \
  bound_service_account_names=eso \
  bound_service_account_namespaces=external-secrets \
  audience=vault \
  token_policies=eso \
  token_ttl=1h
```

### Секреты (KV v2, mount `kv`)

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

Пользователь Grafana:

```bash
vault kv put /kv/dev/k8s/monitoring/grafana/admin-user \
grafana-user=admin \
grafana-password='<PASSWORD>'
```

```