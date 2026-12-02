# Ficha de misión — veteninario

| Dato | Valor |
|---|---|
| Dominio | veteninario |
| Identificador (slug) | `veteninario` |
| Base de datos | `veteninario` |
| Usuario dueño de la base | `veteninario_app` |
| Contraseña de la base | está en `compose.yaml` (misión 6: sácala de ahí) |
| Tu app a través del proxy | http://veteninario.localhost:8393 |
| Marcador web | http://marcador.localhost:8393 |
| Registro de imágenes | `localhost:9393` |
| Rol de respaldo (misión 6) | `respaldo_veteninario` |
| Repositorio restic (misión 6) | `respaldos/restic` (contraseña: `RESTIC_PASSWORD` en `.env`) |
| Rotación de logs (misión 8) | `max-size: 20m`, `max-file: 2` |
| Incidente del runbook (misión 8) | el disco del servidor está al 95 % |
