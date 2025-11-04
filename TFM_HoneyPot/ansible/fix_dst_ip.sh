#!/bin/bash
# fix_dst_ip_batch_docker172_with_country.sh
# - Sustituye dst_ip si es 172.16.0.0/12 por la IP pública del host
# - Añade/actualiza "dst_country_name" (país de la IP pública) tras "dst_ip"
# - Solo bash+sed, sin jq; sin salida por pantalla

set -euo pipefail

DIR="/home/ubuntu/cowrie"

# IP pública y país (via ifconfig.co). Sin eco.
PUBLIC_IP="$(curl -4 -s https://ifconfig.me || true)"
COUNTRY="$(curl -4 -s https://ifconfig.co/country || true)"
# Limpia posibles retornos de carro / espacios
PUBLIC_IP="${PUBLIC_IP//$'\r'/}"; PUBLIC_IP="${PUBLIC_IP//$'\n'/}"
COUNTRY="${COUNTRY//$'\r'/}"; COUNTRY="${COUNTRY//$'\n'/}"
[[ -z "$COUNTRY" ]] && COUNTRY="Unknown"

shopt -s nullglob
for f in "$DIR"/*.json; do
  tmp="${f}.tmp"

  # 1) Reemplaza dst_ip si es 172.16.0.0/12 por la IP pública
  sed -E 's/"dst_ip":"172\.(1[6-9]|2[0-9]|3[0-1])\.[0-9]{1,3}\.[0-9]{1,3}"/"dst_ip":"'"$PUBLIC_IP"'"/' "$f" > "$tmp"

  # 2) Si ya existe dst_country_name, actualizarlo; si no, insertarlo justo tras dst_ip
  if grep -q '"dst_country_name":"' "$tmp"; then
    sed -E -i 's/"dst_country_name":"[^"]*"/"dst_country_name":"'"$COUNTRY"'"/' "$tmp"
  else
    sed -E -i 's/("dst_ip":"[^"]+")/\1,"dst_country_name":"'"$COUNTRY"'"/' "$tmp"
  fi

  mv "$tmp" "$f"
done
