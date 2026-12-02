# Informe Operación Go-Live — veteninario

- Slug: `veteninario`
- Inicio: 2026-12-02 13:22 · Informe: 2026-12-02 16:32
- XP: 1100 · Nivel: Guardián del Go-Live
- RTO del jefe: 0 min 42 s
- Huella de la base: e8e1591aad1b55d6
- Volumen de datos creado: 2026-12-02T15:37:10-05:00

| # | Misión | Semana | Superada | Pistas |
|---|---|---|---|---|
| 1 | Reconocimiento | S1 | 2026-12-02 13:28 | 0 |
| 2 | Datos del dominio | S2 | 2026-12-02 14:01 | 0 |
| 3 | Liberación | S4 | 2026-12-02 15:11 | 0 |
| 4 | Dominio y proxy | S3 | 2026-12-02 15:48 | 0 |
| 5 | Configuración y pruebas | S5 | 2026-12-02 16:23 | 0 |
| 6 | Seguridad y respaldo | S6 | 2026-12-02 16:24 | 0 |
| 7 | Despliegue con rollback | S7 | 2026-12-02 16:26 | 0 |
| 8 | Mantenimiento | S8 | 2026-12-02 16:29 | 0 |
| 9 | Jefe final | S1-S8 | 2026-12-02 16:30 | 0 |

## Insignias

- 🛰️ Explorador
- 🧬 Arquitecto de datos
- 📦 Liberador
- 🌐 Domador de DNS
- 🩺 Médico de guardia
- 🔐 Guardián de secretos
- ⏪ Viajero en el tiempo
- 🧰 Mecánico
- 👾 Matajefes
- 🎯 Francotirador (3 misiones sin pistas)
- ⚡ Relámpago (jefe en menos de 10 min)
- 🔎 Auditor (auditoría de dependencias)
- 📓 Cronista (bitácora completa)

## Bitácora — veteninaria

Escribe en cada sección al menos 15 palabras **tuyas** sobre lo que hiciste, con datos de tu
dominio. Las líneas que empiezan con `>` son la guía y no cuentan. `./reto verificar` no da
por superada una misión con su sección vacía.

### Misión 1 — Reconocimiento

> ¿Tu máquina cumple los requisitos? ¿Qué recurso es el más justo y qué pasaría con el sistema de tu dominio en temporada alta?

Mi máquina cumple con todos los requisitos de hardware, a excepción del requisito de software relacionado con el sistema operativo, ya que utilizo CachyOS, una distribución basada en Arch Linux.

El recurso más limitado es la memoria RAM. Se estima que el sistema puede funcionar con 6 GB de RAM en condiciones normales y requerir hasta 12 GB durante temporadas de alta demanda.

En el dominio de la veterinaria, durante temporadas altas podría aumentar la cantidad de registros de mascotas, consultas y citas veterinarias simultáneas. Esto incrementaría el consumo de recursos y podría generar lentitud en el sistema, mayores tiempos de respuesta y posibles problemas de rendimiento si la memoria RAM disponible resulta insuficiente.

```bash
Resultado de reconocimiento de requisitos del sistema
REQUISITO          ESPERADO               ENCONTRADO             ESTADO
------------------------------------------------------------------------
Procesadores       >= 1                   12                     CUMPLE
RAM (MB)           >= 1024                7150                   CUMPLE
Disco libre (GB)   >= 10 en /             34                     CUMPLE
Arquitectura       x86_64 aarch64         x86_64                 CUMPLE
Sistema operativo  ubuntu >= 22.04        cachyos 0              NO CUMPLE
Docker             >= 24.0                29.9.2                 CUMPLE
Puerto 80          libre                  libre                  CUMPLE
Puerto 443         libre                  libre                  CUMPLE

RESULTADO: 1 requisito(s) no se cumplen.
```


### Misión 2 — Datos del dominio

> ¿Qué tabla creaste y por qué es la entidad central de tu dominio? ¿Cómo comprobarías que una migración real no perdió filas?

Creé la tabla mascotas, que es la entidad central del dominio de la veterinaria, porque almacena la información principal de los animales, como su nombre, especie, raza, edad, propietario y fecha de registro. A partir de esta entidad se pueden relacionar otros servicios, como citas veterinarias, historiales clínicos, vacunas y tratamientos.

### Misión 3 — Liberación

> ¿Qué trampa encontraste al construir o arrancar la versión 1.0.0? ¿Cómo la diagnosticaste?

La trampa que encontré estaba en la configuración del *Dockerfile* de la aplicación. La imagen base estaba definida como *reto-base:lastest*, una etiqueta incorrecta que impedía construir la versión *1.0.0* de la aplicación.

Diagnostiqué el problema revisando los mensajes de error generados por Docker Compose, consultando las imágenes disponibles mediante *docker images* y buscando las referencias a *reto-base* dentro del repositorio con el comando *grep*.

Finalmente, identifiqué que la etiqueta correcta era *reto-base:1*, según las instrucciones de la misión, y corregí la configuración del *Dockerfile*. También determiné que era necesario construir primero la imagen base antes de construir y ejecutar la aplicación de la veterinaria.

### Misión 4 — Dominio y proxy

> ¿Qué estaba mal en el proxy? ¿Qué nombre de dominio real usarías para tu sistema y qué registro DNS crearías?

El error se encontraba en la configuración del Caddyfile, específicamente en el dominio http://veteninario.locahost, donde la palabra localhost estaba mal escrita. Esto impedía acceder correctamente a la aplicación a través del proxy inverso.

Después de corregir el dominio a http://veteninario.localhost, ejecuté el siguiente comando para recargar la configuración de Caddy sin detener el contenedor:

finalmente para verificar el funcionamiento, tuve que ejecutar en la consola de comando

```bash
docker compose exec proxy caddy reload --config /etc/caddy/Caddyfile
```
y por ultimo, verificamos que el proxy inverso este correctamente, tuve que ejecutar en la consola de comando lo siguiente con curl

```bash
curl --resolve veteninario.localhost:8393:127.0.0.1 http://veteninario.localhost:8393/api/health
donde me da una respuesta:
{"status":"ok","version":"1.0.0"}
```


### Misión 5 — Configuración y pruebas

> ¿Por qué el contenedor no estaba sano? ¿Qué prueba de humo agregarías para tu dominio?

El contenedor de la aplicación aparecía como unhealthy. Antes había probado cambiar el puerto del healthcheck (estaba usando el 8393 del proxy en vez del 8000 interno) y pasarlo a CMD-SHELL, pero seguía fallando. Con `docker inspect --format '{{json .State.Health}}'` vi el motivo real: cada intento terminaba con `/bin/sh: 1: curl: not found`. La imagen de la app se basa en `python:3.13-slim` y no trae curl ni wget; lo comprobé dentro del contenedor y solo estaba python.

La solución fue quitar el bloque `healthcheck:` del servicio `app` en `compose.yaml`, para que Docker use el `HEALTHCHECK` que ya trae la imagen: un `python -c` con `urllib` que consulta `http://127.0.0.1:8000/api/health` desde dentro del contenedor. Si la API responde con error (por ejemplo 503 cuando la base no está disponible) urllib lanza una excepción y el chequeo falla. Después de `docker compose up -d --wait app` el contenedor quedó healthy.

La prueba de humo oficial de la app de referencia pasó completa contra http://veteninario.localhost:8393 y su salida está en `evidencias/smoke.txt`. Mi script `script/smoke-test.sh` consultaba `/api/mascotas`, que no existe (respondía 404 y 405), porque la tabla mascotas está en la base pero la API solo expone health, version y libros. Lo corregí para usar los endpoints reales, borrar el libro de prueba que crea y revisar en la base que mascotas tenga al menos 5 filas válidas. Para mi veterinaria agregaría una prueba que confirme que no se pierden mascotas después de cada despliegue, y más adelante, si se crea el endpoint, el registro de una mascota y el rechazo de una edad negativa.

### Misión 6 — Seguridad y respaldo

> ¿Dónde quedó la contraseña y por qué ahí? ¿Por qué el rol de respaldo no puede escribir? ¿Cada cuánto respaldarías los datos de tu dominio?

La contraseña de la base estaba escrita dos veces en `compose.yaml` (en `POSTGRES_PASSWORD` y dentro de `DATABASE_URL`). La pasé a `.env` como `POSTGRES_PASSWORD` y en `compose.yaml` dejé `${POSTGRES_PASSWORD}`, sin cambiarla, porque la base ya se había creado con ella. Ahí queda mejor porque `.env` no se versiona y `compose.yaml` sí se puede compartir; además le dejé permisos 600 para que solo mi usuario lo lea. Comprobé con `docker compose config` que la configuración seguía siendo válida y los contenedores no tuvieron que recrearse.

Creé el rol `respaldo_veteninario` con LOGIN, sin superusuario, y le di solo SELECT sobre tablas y secuencias (también por defecto para tablas futuras). No puede escribir porque solo se usa para sacar copias: si alguien roba esa credencial puede leer los datos de las mascotas, pero no borrarlos ni modificarlos. Lo probé de verdad: el rol leyó las 5 mascotas y el INSERT respondió `permission denied for table mascotas`.

El respaldo lo hice con `pg_dump -Fc` usando ese rol y lo guardé cifrado con restic en `respaldos/restic`. No me quedé con que "se creó el archivo": corrí `restic check --read-data` sin errores y restauré el snapshot en una base temporal aparte. Las huellas (filas y md5 por tabla) de producción y de la copia fueron iguales: 3 libros, 5 mascotas y 2 migraciones. Para una veterinaria respaldaría al menos una vez al día al cierre de la jornada, y antes de cada despliegue, porque cada día se registran mascotas y consultas nuevas.


### Misión 7 — Despliegue con rollback

> ¿Qué falló en la 1.0.1? ¿Cuánto tardaste en volver a la 1.0.0 y cómo lo harías más rápido la próxima vez?

Antes de desplegar dejé evidencia del estado estable (1.0.0, imagen `veteninario:1.0.0`, migraciones 001 y 002) e hice un respaldo restic con la etiqueta `pre-1.0.1`. Luego etiqueté la 1.0.0 como `localhost:9393/veteninario:1.0.0` y la subí al registro. Copié `003_mejora.sql` a `migraciones/`, cambié en `.env` la IMAGEN al registro y APP_VERSION a 1.0.1, y construí, publiqué y desplegué. El registro quedó con las dos etiquetas.

La 1.0.1 falló al arrancar. En `docker compose logs app` vi `psycopg.errors.SyntaxError: syntax error at or near "NUL"`: la migración 003 dice `NOT NUL` en vez de `NOT NULL`. La app aplica las migraciones al iniciar, así que el contenedor salió con código 3 y el proxy empezó a responder 502 Bad Gateway; mi prueba de humo también falló. Como la migración corre dentro de una transacción, la base no cambió: no se registró la 003, libros no tiene la columna editorial y las 5 mascotas seguían ahí. No corregí la entrega porque es del equipo de desarrollo; lo correcto es devolverla.

Para el rollback volví APP_VERSION a 1.0.0, saqué la 003 de `migraciones/`, quité solo la etiqueta local de la 1.0.0 para obligar a que se descargara del registro y corrí `docker compose pull app` y `docker compose up -d --wait app`. El rollback en sí tardó 7 segundos y, contando desde el despliegue fallido con el diagnóstico, unos 83 segundos. La huella de la base fue igual a la de antes, así que no tuve que restaurar el respaldo. Para hacerlo más rápido, probaría las migraciones en una base de prueba antes de construir la imagen y tendría el rollback en un script, para no editar `.env` a mano en medio del incidente.


### Misión 8 — Mantenimiento

> ¿Por qué esos límites de logs? ¿Qué tarea de mantenimiento programarías cada semana para tu sistema?

Configuré en el servicio `app` el driver `json-file` con `max-size: "20m"` y `max-file: "2"`, los valores de mi ficha. Como la rotación solo se aplica al crear el contenedor, lo recreé con `docker compose up -d app` y lo comprobé con `docker inspect`. Con esos límites los logs de la app de la veterinaria ocupan como máximo unos 40 MB: se guarda suficiente historial para diagnosticar un fallo reciente, como el de la 1.0.1, sin que los logs llenen el disco, que es justo el incidente de mi runbook (disco al 95 %).

También hice una revisión de mantenimiento y guardé la salida en `evidencias/m8-revision-mantenimiento.txt`: los cuatro contenedores arriba, la app y la base healthy, consumo bajo de CPU y RAM, el disco del equipo al 74 %, la base de 7.7 MB y `restic check` sin errores. Encontré errores en los logs de db y proxy, pero al revisarlos uno por uno vi que eran de mis propias pruebas: los 409 de la prueba de humo, el INSERT rechazado al rol de respaldo, la migración 003 y los 502 mientras la 1.0.1 estaba caída. No pude ver el tamaño del archivo de log porque está en `/var/lib/docker` y solo lo lee root. No usé `docker system prune -a --volumes` porque en este equipo hay otros proyectos y podía borrar volúmenes. En el bonus, `pip-audit` no encontró vulnerabilidades conocidas en las dependencias.

Cada semana programaría revisar `docker system df` y `df -h`, comprobar el último respaldo con `restic check` y una restauración de prueba, y correr `pip-audit` para que la app de la veterinaria no quede con dependencias vulnerables.


### Misión 9 — Jefe final

> ¿Cuánto fue tu RTO? ¿Cuántos datos habrías perdido si el respaldo fuera de ayer? ¿Qué cambiarías del plan de respaldo?

Antes de invocar al jefe revisé que todas las misiones siguieran bien y, como pide la misión, hice un respaldo nuevo (snapshot `a240e22e`, etiqueta `pre-jefe`) para que tuviera los datos actuales: 3 libros, 5 mascotas y 2 migraciones. El jefe vació las tablas `libros` y `mascotas`; lo comprobé con un conteo y ambas quedaron en 0.

Para recuperar, detuve la app para que nadie escribiera en la base, saqué el volcado con `restic dump a240e22e veteninario.dump` y se lo pasé a `pg_restore --clean --if-exists` con el usuario dueño de la base (no con el rol de respaldo, que solo puede leer). Volví a arrancar la app, quedó healthy y la huella de cada tabla (filas y md5) fue igual a la de antes del ataque. Las 5 mascotas volvieron con sus mismos datos y el rol de respaldo conservó sus permisos.

Mi RTO, medido por `./reto verificar` desde el ataque hasta la verificación, fue de 0 min 42 s. Fue rápido porque el respaldo era de un minuto antes, ya había probado la misma restauración en una base aparte en la misión 6 y la base de la veterinaria es pequeña (unos 8 KB de volcado).

Si el respaldo fuera de ayer habría perdido todo lo registrado hoy en la veterinaria: mascotas nuevas y cambios del día. En esta partida no hubo registros nuevos entre respaldos, pero en producción eso sería información real perdida. Por eso cambiaría el plan: respaldo automático cada pocas horas en horario de atención y otro antes de cada despliegue, una copia del repositorio restic fuera del servidor y una restauración de prueba programada cada semana.


Sello: 31155c96414d868611277eebf84a4b57
