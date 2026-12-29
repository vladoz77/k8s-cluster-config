#!/usr/bin/env bash
set -e

# Check dependencies
for cmd in vault kubectl; do
  command -v "$cmd" >/dev/null 2>&1 || {
    echo "ERROR: $cmd is not installed"
    exit 1
  }
done

# Check Vault
echo "Checking Vault..."
vault status >/dev/null || {
  echo "ERROR: Vault is unavailable"
  exit 1
}

# Check Kubernetes
echo "Checking Kubernetes..."
kubectl cluster-info >/dev/null 2>&1 || {
  echo "ERROR: Kubernetes cluster is unavailable"
  exit 1
}

# Kubernetes API
K8S_API=$(kubectl config view --raw --minify \
  -o jsonpath='{.clusters[0].cluster.server}')

# Kubernetes CA
kubectl config view --raw --minify \
  -o jsonpath='{.clusters[0].cluster.certificate-authority-data}' \
  | base64 -d > ca.crt

# Vault policy
echo "Configuring Vault policy..."
vault policy write eso-dev - <<'EOF'
path "kv/data/dev/k8s/*" {
  capabilities = ["read"]
}
EOF

# Enable Kubernetes auth
echo "Enabling Kubernetes auth..."
vault auth enable -path=dev kubernetes 2>/dev/null || true

# Configure Kubernetes auth
echo "Configuring Kubernetes auth..."
vault write auth/dev/config \
  kubernetes_host="$K8S_API" \
  kubernetes_ca_cert=@ca.crt

# Configure ESO role
echo "Configuring ESO role..."
vault write auth/dev/role/eso \
  bound_service_account_names=eso \
  bound_service_account_namespaces=external-secrets \
  audience=vault \
  token_policies=eso-dev \
  token_ttl=1h

rm -f ca.crt

echo "Vault ESO configuration completed!"
