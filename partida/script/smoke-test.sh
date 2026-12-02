#!/usr/bin/env bash
# Prueba de humo del sistema de veterinaria (veteninario).
#
# La API de la app base solo expone /api/health, /api/version y /api/libros: no hay
# endpoint de mascotas. Por eso las operaciones de API se prueban sobre /api/libros y la
# tabla mascotas se revisa directamente en la base (solo lectura).
#
# Uso (desde partida/):
#   bash script/smoke-test.sh
#   bash script/smoke-test.sh http://veteninario.localhost:8393
#   VERSION_ESPERADA=1.0.0 bash script/smoke-test.sh
#
# Sale con 0 si todas las pruebas pasan y 1 si alguna falla.

set -u

SLUG="veteninario"
PUERTO="8393"
BASE="${1:-http://$SLUG.localhost:$PUERTO}"
# curl antiguo no resuelve *.localhost: se fuerza a 127.0.0.1 (como una línea de /etc/hosts).
CURL_OPTS="${CURL_OPTS:---resolve $SLUG.localhost:$PUERTO:127.0.0.1}"
VERSION_ESPERADA="${VERSION_ESPERADA:-}"
MIN_MASCOTAS="${MIN_MASCOTAS:-5}"
fallos=0

cd "$(dirname "$0")/.." || exit 1   # partida/, para usar docker compose

revisar() { # $1 descripción, $2 esperado, $3 obtenido
    if [ "$2" = "$3" ]; then
        echo "OK    $1"
    else
        echo "FALLA $1 (esperado $2, obtenido $3)"
        fallos=$((fallos + 1))
    fi
}

codigo() { curl -s $CURL_OPTS -o /dev/null -w '%{http_code}' "$@"; }
cuerpo() { curl -s $CURL_OPTS "$@"; }
sql() { docker compose exec -T db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -qtAX -v ON_ERROR_STOP=1' ; }

# 1. Disponibilidad a través del proxy (Caddy) con el nombre del sistema.
revisar "frontend responde 200 por el proxy"  200 "$(codigo "$BASE/")"
revisar "health responde 200"                 200 "$(codigo "$BASE/api/health")"
estado=$(cuerpo "$BASE/api/health" | sed -nE 's/.*"status":"([^"]*)".*/\1/p')
revisar "health informa status ok"            ok  "$estado"

# 2. Versión desplegada.
revisar "version responde 200"                200 "$(codigo "$BASE/api/version")"
version=$(cuerpo "$BASE/api/version" | sed -nE 's/.*"version":"([^"]*)".*/\1/p')
echo "INFO  versión desplegada: ${version:-desconocida}"
if [ -n "$VERSION_ESPERADA" ]; then
    revisar "versión es la esperada"           "$VERSION_ESPERADA" "$version"
fi

# 3. Operaciones reales de la API (/api/libros) y validación de datos incorrectos.
revisar "listado de libros responde 200"      200 "$(codigo "$BASE/api/libros")"
isbn="979$(date +%s%N | tail -c 11)"
libro="{\"isbn\":\"$isbn\",\"titulo\":\"smoke-test\",\"autor\":\"smoke-test\",\"anio\":2024}"
revisar "crear libro devuelve 201"            201 "$(codigo -X POST -H 'Content-Type: application/json' -d "$libro" "$BASE/api/libros")"
revisar "ISBN duplicado devuelve 409"         409 "$(codigo -X POST -H 'Content-Type: application/json' -d "$libro" "$BASE/api/libros")"
revisar "datos inválidos devuelven 422"       422 "$(codigo -X POST -H 'Content-Type: application/json' -d '{"isbn":"1"}' "$BASE/api/libros")"

# Limpieza: la API no tiene DELETE, así que el libro de prueba se borra por su ISBN aleatorio.
borrados=$(echo "DELETE FROM libros WHERE isbn = '$isbn' AND titulo = 'smoke-test' RETURNING 1" | sql | grep -c 1)
revisar "limpieza del libro de prueba"        1 "$borrados"

# 4. Integridad de los datos del dominio (tabla mascotas, solo lectura).
n_mascotas=$(echo "SELECT count(*) FROM mascotas" | sql)
if [ "${n_mascotas:-0}" -ge "$MIN_MASCOTAS" ] 2>/dev/null; then
    echo "OK    mascotas tiene $n_mascotas filas (mínimo $MIN_MASCOTAS)"
else
    echo "FALLA mascotas tiene ${n_mascotas:-?} filas (mínimo $MIN_MASCOTAS)"
    fallos=$((fallos + 1))
fi
invalidas=$(echo "SELECT count(*) FROM mascotas WHERE nombre = '' OR especie = '' OR edad < 0" | sql)
revisar "mascotas sin datos inválidos"        0 "$invalidas"
revisar "migración 002 registrada"            1 "$(echo "SELECT count(*) FROM schema_migrations WHERE version LIKE '002\_%'" | sql)"

echo
if [ "$fallos" -eq 0 ]; then
    echo "RESULTADO: todas las pruebas pasaron."
else
    echo "RESULTADO: $fallos prueba(s) fallaron."
fi
[ "$fallos" -eq 0 ]
