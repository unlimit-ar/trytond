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
2. Crear `.env` con `TRYTOND_DB=<nombre_base>` (opcional: `TRYTOND_REPLICAS=3`).
3. Poner los módulos propios en `modules/` y `modules_ar/` (se instalan con pip en el build).
4. `docker compose up -d --build`

`trytond-update` corre una sola vez `trytond-admin --all` antes de levantar las
instancias: actualiza los módulos activados y refresca la lista de módulos. Los
módulos nuevos quedan disponibles pero no activados. Para activar uno:

``` bash
docker compose run --rm trytond-update trytond-admin -d $TRYTOND_DB -u <modulo> --activate-dependencies
```
