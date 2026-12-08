#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

SSH_KEY="/Users/feliven/Documents/oci.key"
SSH_USER="ubuntu"

if [ ! -f "$SSH_KEY" ]; then
  echo "Chave SSH nao encontrada em: $SSH_KEY" >&2
  exit 1
fi

PUBLIC_IP=$(./obter_ip_vm.sh)

echo "Consultando $SSH_USER@$PUBLIC_IP..."
ssh -i "$SSH_KEY" -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new "$SSH_USER@$PUBLIC_IP" '
  echo "=== cloud-init ==="
  cloud-init status || true
  echo ""
  echo "=== jogoteca.service ==="
  if ! sudo systemctl status jogoteca --no-pager; then
    echo ""
    echo "=== ultimas linhas de /var/log/cloud-init-output.log ==="
    sudo tail -n 5 /var/log/cloud-init-output.log || true
  fi
'
