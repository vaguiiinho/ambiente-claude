#!/usr/bin/env bash
# Uso (na VPS): bash deploy.sh <X.Y.Z> <namespace-docker-hub> <nome-do-app>
#
# Ordem: valida -> baixa imagens -> backup do banco -> migrations -> sobe a versão nova.
# Se algo falhar até as migrations, os containers antigos continuam no ar.
# Nunca usa `down` nem `-v`: o volume do banco não é tocado.
set -euo pipefail

export APP_VERSION="${1:-}" DOCKER_NAMESPACE="${2:-}" APP_NAME="${3:-}"
KEEP_BACKUPS=10

log() { printf '\n==> %s\n' "$*"; }
die() { echo "ERRO: $*" >&2; exit 1; }

[[ "$APP_VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "versão inválida: '$APP_VERSION'"
[[ "$DOCKER_NAMESPACE" =~ ^[a-z0-9]+$ ]] || die "namespace inválido (use o usuário do Docker Hub em minúsculas)"
[[ "$APP_NAME" =~ ^[a-z0-9][a-z0-9-]*$ ]] || die "nome do app inválido: '$APP_NAME'"
cd "$(dirname "$(readlink -f "$0")")"

set_env() { # grava CHAVE=valor no .env (valores já validados acima)
  if grep -q "^$1=" .env; then
    sed -i "s/^$1=.*/$1=$2/" .env
  else
    printf '\n%s=%s\n' "$1" "$2" >> .env
  fi
}

# --- 1. validação ---
[ -f .env ] || die ".env não encontrado em $(pwd)"
current_app=$(sed -n 's/^APP_NAME=//p' .env)
[ -z "$current_app" ] || [ "$current_app" = "$APP_NAME" ] \
  || die "APP_NAME mudou de '$current_app' para '$APP_NAME': o banco subiria vazio"

if [ -f docker-compose.yml.new ]; then
  log "Validando o compose novo"
  docker compose -f docker-compose.yml.new config -q
  if [ -f docker-compose.yml ]; then cp docker-compose.yml docker-compose.yml.bak; fi
  mv docker-compose.yml.new docker-compose.yml
fi
[ -f docker-compose.yml ] || die "docker-compose.yml não encontrado"

# --- 2. imagens ---
log "Baixando as imagens $APP_VERSION"
docker compose pull api web

# --- 3. backup ---
if [ -n "$(docker compose ps -q --status running postgres)" ]; then
  mkdir -p backups
  backup="backups/$(date -u +%Y%m%dT%H%M%SZ)-antes-de-$APP_VERSION.sql.gz"
  log "Backup do banco em $backup"
  # Variáveis expandidas DENTRO do container: a senha não passa pela linha de comando do host.
  # shellcheck disable=SC2016
  (umask 077; docker compose exec -T postgres \
    sh -c 'pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" --no-owner' < /dev/null | gzip > "$backup.tmp")
  mv "$backup.tmp" "$backup"
  # shellcheck disable=SC2012 # nomes gerados acima, sem espaços
  ls -1t backups/*.sql.gz | tail -n +$((KEEP_BACKUPS + 1)) | xargs -r rm --
else
  log "Postgres não está rodando: backup pulado (primeiro deploy?)"
fi

# --- 4. migrations ---
set_env APP_NAME "$APP_NAME" # já aqui: é neste passo que o volume do banco é criado
log "Aplicando as migrations"
docker compose run --rm -T api npx prisma migrate deploy < /dev/null

# --- 5. sobe a versão nova ---
set_env DOCKER_NAMESPACE "$DOCKER_NAMESPACE"
set_env APP_VERSION "$APP_VERSION"

log "Subindo $APP_VERSION"
if ! docker compose up -d --wait --wait-timeout 300; then
  docker compose ps >&2 || true
  docker compose logs --tail 80 api web >&2 || true
  die "os containers não ficaram saudáveis"
fi
docker compose ps

# Remove só as imagens antigas DESTE projeto; as que estão em uso são mantidas pelo Docker.
for app in api web; do
  docker image ls "$DOCKER_NAMESPACE/$APP_NAME-$app" --format '{{.Repository}}:{{.Tag}}' \
    | grep -vE ":(${APP_VERSION//./\\.}|latest)$" | xargs -r docker rmi > /dev/null 2>&1 || true
done

log "Deploy $APP_VERSION concluído"
