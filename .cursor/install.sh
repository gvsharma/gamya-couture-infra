#!/usr/bin/env bash
# Idempotent Cloud Agent setup for gamya-couture-infra (Terraform IaC).
#
# Installs the Terraform version pinned by CI and pre-fetches providers/modules
# for every stack so that `terraform validate` works offline (no AWS creds).
# Real `plan`/`apply` run in GitHub Actions via OIDC, not here.
set -euo pipefail

# Keep in sync with TF_VERSION in .github/workflows/terraform.yml
TF_VERSION="1.9.8"

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

# Use sudo only when needed and available (build pods may already run as root).
as_root() {
  if [ "$(id -u)" -eq 0 ]; then
    "$@"
  elif command -v sudo >/dev/null 2>&1; then
    sudo "$@"
  else
    "$@"
  fi
}

install_terraform() {
  local want="$1"
  if command -v terraform >/dev/null 2>&1 && terraform version | grep -q "Terraform v${want}$"; then
    echo "Terraform v${want} already installed."
    return 0
  fi
  echo "Installing Terraform v${want}..."
  local tmp
  tmp="$(mktemp -d)"
  curl -fsSL -o "${tmp}/terraform.zip" \
    "https://releases.hashicorp.com/terraform/${want}/terraform_${want}_linux_amd64.zip"
  unzip -o -q "${tmp}/terraform.zip" -d "${tmp}"
  as_root install -m 0755 "${tmp}/terraform" /usr/local/bin/terraform
  rm -rf "${tmp}"
  terraform version
}

install_terraform "${TF_VERSION}"

# Pre-fetch providers/modules for each stack. -backend=false skips the S3 remote
# state so no AWS credentials are required during environment setup.
for stack in environments/dev environments/prod bootstrap github-oidc; do
  echo "== terraform init (${stack}) =="
  terraform -chdir="${stack}" init -backend=false -input=false -no-color
done

echo "gamya-couture-infra environment setup complete."
