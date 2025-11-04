#!/usr/bin/env bash
# restart_promtail.sh
# Script para reiniciar Promtail eliminando el positions.yaml

set -euo pipefail

POS_FILE="$HOME/cowrie-observ/promtail-data/positions.yaml"

echo "🧹 Eliminando archivo de posiciones: $POS_FILE"
if [[ -f "$POS_FILE" ]]; then
    rm -f "$POS_FILE"
    echo "✅ Archivo eliminado correctamente."
else
    echo "ℹ️ No existe el archivo, nada que eliminar."
fi

echo "🚀 Levantando contenedores con Docker Compose..."
docker compose up -d

echo "✅ Promtail reiniciado correctamente."
