#!/bin/sh
# Inicializa o actualiza la base de Tryton. Lo ejecuta el servicio trytond-update.
#
# - Si la base no existe, la crea.
# - Si la base está vacía, la inicializa con el usuario admin:
#   TRYTOND_ADMIN_PASSWORD (obligatoria en ese caso) y TRYTOND_ADMIN_EMAIL (opcional).
# - Si ya está inicializada, actualiza los módulos activados (--all). La password y
#   el mail del admin no se tocan: se cambian desde Tryton o con
#   trytond-admin -d <base> --password / --email.
set -eu

: "${TRYTOND_DB:?Definí TRYTOND_DB}"

# Crea la base si falta y devuelve su estado: "nueva" o "existente".
estado=$(python - <<'EOF'
import os, sys, time
from trytond import config
config.update_etc()
from trytond import backend

name = os.environ['TRYTOND_DB']

# Espera a que Postgres acepte conexiones (por ejemplo, en un arranque en frío)
for intento in range(30):
    try:
        database = backend.Database()
        database.connect()
        conn = database.get_connection(autocommit=True)
        break
    except Exception as e:
        error = ' '.join(str(e).split())[:300]
        print(f'Esperando a Postgres: {e.__class__.__name__}: {error}', file=sys.stderr)
        time.sleep(2)
else:
    sys.exit(f'No se pudo conectar a Postgres: {error}')

try:
    cur = conn.cursor()
    cur.execute('SELECT 1 FROM pg_database WHERE datname = %s', (name,))
    if not cur.fetchone():
        print(f'Creando la base "{name}"', file=sys.stderr)
        database.create(conn, name)
finally:
    database.put_connection(conn)
    database.close()

db = backend.Database(name)
db.connect()
print('existente' if db.test() else 'nueva')
EOF
)

if [ "$estado" = "nueva" ]; then
    if [ -z "${TRYTOND_ADMIN_PASSWORD:-}" ]; then
        echo "La base \"$TRYTOND_DB\" no está inicializada: definí TRYTOND_ADMIN_PASSWORD en .env" >&2
        exit 1
    fi
    echo "Inicializando la base \"$TRYTOND_DB\""
    passfile=$(mktemp)
    trap 'rm -f "$passfile"' EXIT
    printf '%s\n' "$TRYTOND_ADMIN_PASSWORD" > "$passfile"
    set -- -d "$TRYTOND_DB" --all -v
    if [ -n "${TRYTOND_ADMIN_EMAIL:-}" ]; then
        set -- "$@" --email "$TRYTOND_ADMIN_EMAIL"
    fi
    # Sin --email, trytond pregunta el mail por stdin: la línea vacía = sin mail
    printf '\n' | TRYTONPASSFILE="$passfile" trytond-admin "$@"
else
    echo "Actualizando los módulos de la base \"$TRYTOND_DB\""
    trytond-admin -d "$TRYTOND_DB" --all -v
fi
