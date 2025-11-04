#!/usr/bin/env bash
# SCRIPT2_LanzarAnsible.sh (fix: no capturar stdout del play; usar log path conocido)
# Ejecuta 3 playbooks mostrando TASKs en vivo, reintenta hosts con fallo,
# valida PLAY RECAP y fuerza modo DEBUG si no se ven TASKs.

set -euo pipefail

# === Salida Ansible ===
export ANSIBLE_STDOUT_CALLBACK=default
export ANSIBLE_FORCE_COLOR=1
export ANSIBLE_LOAD_CALLBACK_PLUGINS=1
export ANSIBLE_CALLBACKS_ENABLED=profile_tasks
export ANSIBLE_DISPLAY_OK_HOSTS=true
export ANSIBLE_DISPLAY_SKIPPED_HOSTS=true
export ANSIBLE_HOST_KEY_CHECKING=false

ANSIBLE_EXTRA_FLAGS="${ANSIBLE_EXTRA_FLAGS:-}"

# === Rutas base ===
PROJECT_DIR="$(pwd)"
ANSIBLE_DIR="./"
INVENTORY="./hosts.ini"

# === Playbooks ===
PLAYBOOKS=(
  "${ANSIBLE_DIR}/01_install_docker.yml"
  "${ANSIBLE_DIR}/02_install_nodejs.yml"
  "${ANSIBLE_DIR}/03_configure_cowrie.yml"
)

RETRIES="${RETRIES:-3}"

LOG_DIR="${ANSIBLE_DIR}/logs"
mkdir -p "${LOG_DIR}"

# --- Checks ---
command -v ansible-playbook >/dev/null 2>&1 || { echo "❌ Falta 'ansible-playbook'"; exit 2; }
[[ -d "${ANSIBLE_DIR}" ]] || { echo "❌ No existe dir Ansible: ${ANSIBLE_DIR}"; exit 3; }
[[ -f "${INVENTORY}"   ]] || { echo "❌ No existe inventario: ${INVENTORY}"; exit 4; }
for pb in "${PLAYBOOKS[@]}"; do [[ -f "$pb" ]] || { echo "❌ Falta playbook: $pb"; exit 5; }; done

timestamp(){ date +"%Y%m%d-%H%M%S"; }

# --- Ejecuta un playbook mostrando salida en vivo y guardando en log (NO devuelve nada) ---
run_play() {
  local play="$1"          # ruta playbook
  local limit_hosts="$2"   # lista "h1,h2" o vacío
  local debug_mode="$3"    # "1" para callback=debug y -vvv
  local log="$4"           # ruta de log ya calculada

  echo
  echo "==================================================================="
  echo "🧭 FASE: $(basename "${play}")"
  echo "🗂️  INVENTARIO: ${INVENTORY}"
  [[ -n "${limit_hosts}" ]] && echo "🎯 LIMIT (reintento en): ${limit_hosts}"
  [[ "${debug_mode}" = "1" ]] && echo "🛠️  MODO DEBUG: callback=debug, -vvv"
  echo "📝 LOG: ${log}"
  echo "==================================================================="
  echo

  local cbk_flags=() verb_flags=()
  if [[ "${debug_mode}" = "1" ]]; then
    cbk_flags=( -e "ansible_stdout_callback=debug" )
    verb_flags=( -vvv )
  fi

  set -o pipefail
  if [[ -n "${limit_hosts}" ]]; then
    # Mostramos en terminal y guardamos al fichero
    stdbuf -oL -eL ansible-playbook -i "${INVENTORY}" "${play}" --limit "${limit_hosts}" \
      ${ANSIBLE_EXTRA_FLAGS} "${verb_flags[@]}" "${cbk_flags[@]}" 2>&1 | tee "${log}"
  else
    stdbuf -oL -eL ansible-playbook -i "${INVENTORY}" "${play}" \
      ${ANSIBLE_EXTRA_FLAGS} "${verb_flags[@]}" "${cbk_flags[@]}" 2>&1 | tee "${log}"
  fi
}

# --- Utilidades sobre el log ---
have_play_recap() { grep -qE '^PLAY RECAP' "$1"; }
saw_tasks()       { grep -qE '^TASK \[' "$1"; }

extract_bad_hosts() {
  local log="$1"
  awk '
    BEGIN { inrec=0 }
    /PLAY RECAP/ { inrec=1; next }
    inrec && NF {
      host=$1; sub(/:$/, "", host)
      if ($0 ~ /failed=[1-9][0-9]*/ || $0 ~ /unreachable=[1-9][0-9]*/) print host
    }
  ' "${log}" 2>/dev/null \
  | sed 's/\x1B\[[0-9;]*[A-Za-z]//g' \
  | sort -u | paste -sd, - || true
}

# --- Inicio ---
total_phases="${#PLAYBOOKS[@]}"
echo "📍 Proyecto: ${PROJECT_DIR}"
echo "📦 Ansible dir: ${ANSIBLE_DIR}"
echo "🔁 Reintentos máximos: ${RETRIES}"
echo

phase=0
for play in "${PLAYBOOKS[@]}"; do
  phase=$((phase+1))
  echo
  echo "==================== 🚀 EJECUTANDO FASE ${phase}/${total_phases} ===================="

  attempt=0
  limit_hosts=""
  debug_once=0

  while : ; do
    ts="$(timestamp)"
    LOG_FILE="${LOG_DIR}/$(basename "${play%.*}")_${ts}.log"

    run_play "${play}" "${limit_hosts}" "${debug_once}" "${LOG_FILE}"

    # Validaciones del log
    if ! have_play_recap "${LOG_FILE}"; then
      if [[ "${debug_once}" = "0" ]]; then
        echo "⚠️  No se detectó 'PLAY RECAP'. Reintentando en MODO DEBUG…"
        debug_once=1
        continue
      else
        echo "❌ Sin 'PLAY RECAP' ni en modo DEBUG. Revisa inventario/patrón/ansible.cfg."
        echo "ℹ️  Últimas 50 líneas:"
        tail -n 50 "${LOG_FILE}" || true
        exit 1
      fi
    fi

    if ! saw_tasks "${LOG_FILE}"; then
      if [[ "${debug_once}" = "0" ]]; then
        echo "⚠️  No se han visto líneas 'TASK ['. Reintentando en MODO DEBUG…"
        debug_once=1
        continue
      else
        echo "⚠️  Sin 'TASK [' incluso en DEBUG. Continuamos, pero revisa callbacks/ansible.cfg."
      fi
    fi

    bad_hosts="$(extract_bad_hosts "${LOG_FILE}")"

    if [[ -z "${bad_hosts}" ]]; then
      echo "✅ $(basename "${play}"): TODOS los hosts completados."
      break
    fi

    if (( attempt >= RETRIES )); then
      echo "❌ $(basename "${play}"): persisten hosts con error tras ${RETRIES} reintentos → ${bad_hosts}"
      exit 1
    fi

    ((attempt++))
    echo "🔄 Reintento ${attempt}/${RETRIES} → $(basename "${play}") solo en: ${bad_hosts}"
    limit_hosts="${bad_hosts}"
    debug_once=0
  done

  echo "🏁 FASE ${phase}/${total_phases} completada."
done

echo
echo "🎉 Los 3 playbooks han finalizado (TASKs visibles en vivo)."
