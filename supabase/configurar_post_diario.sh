#!/usr/bin/env bash
# Guarda el token de GitHub del post diario en el Vault de Supabase y programa
# el cron que lanza «Post diario» cada mañana (supabase/post_diario.sql).
#
# Uso:
#   supabase/configurar_post_diario.sh
#
# Antes, crea el token en GitHub:
#   github.com/settings/personal-access-tokens/new
#   - Repository access: Only select repositories → jadrdev/gasolineras_can
#   - Permissions → Repository permissions → Actions: Read and write
#   - Caducidad: la que quieras (al caducar, vuelve a ejecutar este script).
#
# El token se pide sin mostrarlo por pantalla. Se puede repetir: sustituye el
# token anterior.

set -euo pipefail

PROJECT_REF=dhfemojxqsfrfnedhede

cd "$(dirname "$0")/.."

read -r -s -p "Pega el token de GitHub (no se verá) y pulsa Intro: " TOKEN
echo
if [[ ! "$TOKEN" =~ ^(github_pat_|ghp_)[A-Za-z0-9_]+$ ]]; then
  echo "Eso no parece un token de GitHub." >&2
  exit 1
fi

echo "1/3 Comprobando que el token puede ver el flujo…"
STATUS=$(curl -s -o /dev/null -w '%{http_code}' \
  -H "Authorization: Bearer $TOKEN" -H "Accept: application/vnd.github+json" \
  https://api.github.com/repos/jadrdev/gasolineras_can/actions/workflows/post-diario.yml)
if [[ "$STATUS" != 200 ]]; then
  echo "GitHub respondió $STATUS: revisa el repositorio y el permiso Actions del token." >&2
  exit 1
fi

SQL_FILE="$(mktemp)"
trap 'rm -f "$SQL_FILE"' EXIT

# La terminal de Claude marca la sesión como agente y entonces la CLI no pide
# confirmación: no cambia nada pero sale con 0. --agent no hace que pregunte,
# y después se comprueba en la base que el cambio está hecho.
consulta() {
  supabase db query --agent no --remote="$PROJECT_REF" -f "$1"
}
comprobar() {  # $1: consulta que devuelve filas si todo está bien; $2: qué falta
  if ! supabase db query --agent no --read-only -o json --remote="$PROJECT_REF" "$1" 2>/dev/null \
      | tr -d ' \n' | grep -q '\[{'; then
    echo "No se ha guardado $2 en Supabase." >&2
    exit 1
  fi
}

echo "2/3 Guardando el token en el Vault (te pedirá confirmar)…"
cat >"$SQL_FILE" <<SQL
do \$\$
declare existing uuid;
begin
  select id into existing from vault.secrets where name = 'github_post_diario_token';
  if existing is null then
    perform vault.create_secret('$TOKEN', 'github_post_diario_token');
  else
    perform vault.update_secret(existing, '$TOKEN');
  end if;
end
\$\$;
SQL
consulta "$SQL_FILE"
comprobar "select 1 from vault.secrets where name = 'github_post_diario_token'" "el token"

echo "3/3 Programando el cron post-diario (te pedirá confirmar)…"
consulta supabase/post_diario.sql
comprobar "select 1 from cron.job where jobname = 'post-diario'" "el cron post-diario"

echo "Listo: Supabase lanzará «Post diario» a las 9:07 y a las 10:07 UTC."
