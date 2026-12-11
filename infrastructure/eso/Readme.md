# External Secrets Operator

Переносит секреты из Vault в Kubernetes Secret. В git остаются только ссылки на них.

## Файлы

| Файл | Sync-wave | Назначение |
|---|---|---|
| `eso-application.yaml` | 4 | чарт `external-secrets` 2.15.0 с CRD |
| `eso-manifest-application.yaml` | 6 | синхронизирует `manifests/` |
| `manifests/sa.yaml` | | ServiceAccount `eso` и `system:auth-delegator` |
| `manifests/cluster-secret-store.yaml` | | `ClusterSecretStore` `vault` |

## Зависимости

- Vault `https://vault.int.devhomelab.site:8200` распечатан и доступен из кластера;
- ConfigMap `trust-ca` в namespace `external-secrets` (ключ `trust-bundle.pem`, trust-manager);
- API-сервер кластера доступен с хоста Vault.

## Как проходит аутентификация

1. ESO запрашивает короткоживущий токен ServiceAccount `eso`.
2. Отправляет его в Vault (`auth/dev`, роль `eso`).
3. Vault проверяет токен через TokenReview API этим же токеном,
   поэтому нужен `system:auth-delegator`.

Долгоживущие токены нигде не хранятся.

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
  kubernetes_host="https://<API_SERVER>:6443" \
  kubernetes_ca_cert=@ca.crt

vault write auth/dev/role/eso \
  bound_service_account_names=eso \
  bound_service_account_namespaces=external-secrets \
  audience=vault \
  token_policies=eso \
  token_ttl=1h
```

## Использование

```yaml
apiVersion: external-secrets.io/v1
kind: ExternalSecret
metadata:
  name: example
  namespace: default
spec:
  refreshInterval: 1h
  secretStoreRef:
    kind: ClusterSecretStore
    name: vault
  target:
    name: example
  data:
    - secretKey: password
      remoteRef:
        key: dev/k8s/example/app   # без "kv/" и "data/"
        property: password
```

## Проверка

```bash
kubectl get clustersecretstore vault        # STATUS: Valid
kubectl get externalsecret -A               # STATUS: SecretSynced
kubectl describe clustersecretstore vault
kubectl logs -n external-secrets deploy/external-secrets --tail=100
```

| Ошибка | Что проверить |
|---|---|
| `x509: certificate signed by unknown authority` | ConfigMap `trust-ca` |
| `permission denied` при логине | роль, audience, `auth/dev/config` |
| `permission denied` при чтении | политику и путь секрета |
| `Vault is sealed` | выполнить unseal |