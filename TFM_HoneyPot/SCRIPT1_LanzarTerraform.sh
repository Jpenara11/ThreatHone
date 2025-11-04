#!/bin/bash
# terraform_run.sh
# Automatiza Terraform init, plan y apply

set -e  # Detiene el script si hay errores

echo "🚀 Inicializando Terraform..."
terraform init

echo "🧮 Generando plan..."
terraform plan -out=tfplan.out

echo "✅ Aplicando plan..."
terraform apply tfplan.out

echo "🎉 Despliegue completado correctamente."
