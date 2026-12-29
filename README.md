# trytond
Trytond docker. 


configuracion del pg_hba.conf

``` bash
# local   all             all                                     peer
local   all             all                                     scram-sha-256
# IPv4 local connections:
host    all             all             127.0.0.1/32            scram-sha-256
host    all             all             172.28.0.2/32           scram-sha-256
host    all             all             0.0.0.0/0               scram-sha-256
```

## Uso

1. `cp trytond.conf.example trytond.conf` y completar credenciales.
2. `cp .env.example .env` y ajustar `TRYTOND_DB` (y `TRYTOND_REPLICAS` si hace falta).
3. Poner los módulos propios en `modules/` y `modules_ar/` (se instalan con pip en el build).
4. Si Postgres corre en otro contenedor del host: `cp docker-compose.override.yml.example docker-compose.override.yml`
   y ajustar la red. Cada entorno mantiene su override (no se versiona).
5. `docker compose up -d --build`. nginx queda en `NGINX_BIND_ADDRESS:NGINX_PORT` (por defecto `127.0.0.1:8080`).

SAO (cliente web) se descarga de downloads.tryton.org en el build de la imagen
`nginx-sao` (`Dockerfile.sao`). Por defecto usa la última 8.0.x (`SAO_VERSION=last`);
para actualizarlo: `docker compose build nginx-sao && docker compose up -d nginx-sao`.

`trytond-update` (`ejecutables/trytond-init.sh`) corre una sola vez antes de levantar
las instancias. Si la base no existe la crea, y si está vacía la inicializa con el
usuario `admin` (`TRYTOND_ADMIN_PASSWORD` obligatoria, `TRYTOND_ADMIN_EMAIL` opcional).
Con la base ya inicializada corre `trytond-admin --all`: actualiza los módulos activados y refresca la lista de módulos. Los
módulos nuevos quedan disponibles pero no activados. Para activar uno:

``` bash
docker compose run --rm trytond-update trytond-admin -d $TRYTOND_DB -u <modulo> --activate-dependencies
```
