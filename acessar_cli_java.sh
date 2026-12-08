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

echo "Conectando ao CLI Java em $SSH_USER@$PUBLIC_IP..."
REMOTE_COMMAND='
set -e
set -a
. /etc/springbootapp.env
set +a
cd /home/ubuntu/Spring-Data-JPA-persistencia-dados-consultas
if [ ! -f target/screenmatch-0.0.1-SNAPSHOT.jar ]; then
  echo "JAR do CLI nao encontrado; verifique se a inicializacao da VM terminou." >&2
  exit 1
fi
exec java -jar target/screenmatch-0.0.1-SNAPSHOT.jar
'

ssh -t \
  -i "$SSH_KEY" \
  -o IdentitiesOnly=yes \
  -o StrictHostKeyChecking=accept-new \
  "$SSH_USER@$PUBLIC_IP" \
  "$REMOTE_COMMAND"
