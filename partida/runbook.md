# Runbook — Disco del servidor al 95 % (veteninario)

Sistema: veteninario, la veterinaria publicada en http://veteninario.localhost:8393
(servicios `app`, `db`, `proxy` y `registro` del proyecto Compose `reto-veteninario`).
Todos los comandos se ejecutan desde `partida/`. Servidor de referencia: CachyOS (Arch Linux).

## Síntoma

- Alerta o reporte: el disco del servidor está al 95 % o más.
- Lo que puede notar el personal de la veterinaria: la app no guarda registros nuevos, responde
  lento o con error 500/502, o PostgreSQL deja de aceptar escrituras (`No space left on device`).
- Riesgo: con el disco lleno PostgreSQL puede detenerse y los respaldos restic fallan.

## Verificación

Confirmar el problema antes de borrar nada.

1. Uso del disco: `df -h /` y `df -h "$(docker info --format '{{.DockerRootDir}}')"`.
   Resultado esperado: confirmar si la partición llena es la de Docker o la del sistema.
2. Quién ocupa el espacio en Docker: `docker system df` y `docker system df -v | grep reto-veteninario`.
3. Directorios grandes del sistema: `sudo du -xh --max-depth=1 / 2>/dev/null | sort -h | tail -15`.
4. Estado del sistema: `docker compose ps` (¿`app` sigue `healthy`?) y
   `curl -s --resolve veteninario.localhost:8393:127.0.0.1 http://veteninario.localhost:8393/api/health`.
5. Base de datos: `docker compose exec db pg_isready` y
   `docker compose logs --since 30m db | grep -i "space"`.
6. Logs de la app: `docker inspect --format '{{json .HostConfig.LogConfig}}' $(docker compose ps -q app)`
   debe mostrar `max-size 20m` y `max-file 2`; si no, los logs pueden ser los que llenan el disco.

## Acciones

En orden, de menor a mayor riesgo. Después de cada paso repetir `df -h /`.

1. **Respaldo primero** (si la base todavía responde), con el rol de solo lectura:
   `docker compose exec -T db pg_dump -U respaldo_veteninario -Fc veteninario | restic_ backup --stdin --stdin-filename veteninario.dump --tag antes-limpieza`.
   Si restic falla por falta de espacio, copiar el volcado a otro disco o equipo.
2. **Caché de construcción de Docker**: `docker builder prune -f`. Esperado: libera espacio sin
   tocar imágenes en uso ni volúmenes.
3. **Contenedores detenidos e imágenes colgantes**: `docker container prune -f` y
   `docker image prune -f` (solo imágenes sin etiqueta). No usar `docker system prune -a --volumes`:
   borra volúmenes y podría eliminar la base de la veterinaria.
4. **Imágenes viejas del sistema**: conservar `1.0.0` (versión en producción y destino de rollback)
   y la última publicada. Borrar solo etiquetas que no se usan, de una en una, con `docker image rm`.
5. **Registros del sistema operativo (CachyOS)**: `sudo journalctl --disk-usage` y
   `sudo journalctl --vacuum-size=200M`.
6. **Caché de paquetes de pacman (CachyOS)**: `sudo paccache -rk2` (paquete `pacman-contrib`)
   para conservar solo dos versiones de cada paquete.
7. **Respaldos restic antiguos**: aplicar la política de retención, nunca borrar todo:
   `restic_ forget --keep-daily 7 --keep-weekly 4 --prune`.
8. Si `app` quedó caída: `docker compose up -d --wait app` y correr `bash script/smoke-test.sh`.

## Escalamiento

- Si después de las acciones el disco sigue por encima del 90 %, o si PostgreSQL ya no arranca
  o reporta datos dañados: escalar al nivel 2 (administración de infraestructura) para ampliar el
  disco o mover volúmenes. No restaurar ni borrar volúmenes sin esa autorización.
- Información que se entrega: salida de `df -h`, `docker system df -v`, `docker compose ps`,
  últimas líneas de `docker compose logs db app`, qué acciones se hicieron y a qué hora, y el
  ID del último snapshot restic válido.
- Si se perdieron registros de mascotas, avisar al responsable del servicio de la veterinaria.

## Cierre

- `df -h /` por debajo del 80 %.
- `docker compose ps` con `app` y `db` en `healthy`; `bash script/smoke-test.sh` con
  "todas las pruebas pasaron" y `mascotas` con el mismo número de filas que antes del incidente.
- `restic_ snapshots` muestra un respaldo nuevo y `restic_ check` no reporta errores.
- Registrar el incidente: hora de inicio y fin, causa (qué llenó el disco), acciones y espacio
  liberado; abrir una tarea para que no se repita (por ejemplo, revisión semanal de `docker system df`).

`restic_` es la función de la misión 6:
`restic_() { docker run --rm -i --user "$(id -u):$(id -g)" -v "$PWD/respaldos:/r" --env-file .env restic/restic:0.19.1 --no-cache -r /r/restic "$@"; }`
