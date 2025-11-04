#!/bin/bash
# SCRIPT3_DestruirTerraform.sh
# Automatiza la destrucción de la infraestructura Terraform (init, plan -destroy, apply)
# y elimina el plan temporal una vez completado.

set -euo pipefail

PLAN_FILE="tfplan_destroy.out"

echo "💣 Iniciando proceso de destrucción con Terraform..."
echo

# 1️⃣ Inicialización
echo "🚀 Inicializando Terraform..."
terraform init

# 2️⃣ Plan de destrucción
echo
echo "🧩 Generando plan de destrucción..."
terraform plan -destroy -out="${PLAN_FILE}"

# 3️⃣ Confirmación del usuario
echo
read -rp "⚠️  ¿Deseas proceder con la destrucción completa de los recursos? (escribe 'SI' para continuar): " confirm
if [[ "${confirm}" != "SI" ]]; then
  echo "❌ Operación cancelada por el usuario."
  exit 0
fi

# 4️⃣ Aplicar destrucción
echo
echo "🔥 Ejecutando 'terraform apply' con plan de destrucción..."
terraform apply "${PLAN_FILE}"

# 5️⃣ Eliminación del plan temporal
if [[ -f "${PLAN_FILE}" ]]; then
  echo
  echo "🧹 Eliminando plan temporal de destrucción (${PLAN_FILE})..."
  rm -f "${PLAN_FILE}"
fi

# 6️⃣ Resultado final
echo
echo "✅ Todos los recursos han sido eliminados correctamente."
echo "🏁 Proceso de destrucción finalizado."
