# ThreatHone – Red de Honeypots para enriquecimiento y validación de IPs

Este repositorio contiene la infraestructura utilizada para desplegar honeypots Cowrie en múltiples VPS, recolectar logs, procesarlos y centralizarlos en un servidor maestro para visualización y análisis.

## Contenido del repositorio

### Terraform
Código Terraform para desplegar VPS en Vultr, crear claves, generar inventario Ansible dinámico y preparar máquinas remotas.

### Ansible
Playbooks para provisionar los servidores:
- instalación de Docker / NodeJS
- configuración de Cowrie
- ejecución de scripts de post-procesado y subida de logs a Supabase

### Scripts JavaScript (.mjs)
Scripts Node para:
- subir logs JSON al bucket Supabase
- descargar logs (uno / varios) desde Supabase

### Scripts Bash (.sh)
Automatización completa del pipeline:
- iniciar limpieza Promtail + docker master
- lanzar Terraform
- ejecutar Ansible
- finalizar despliegue

### Master stack (servidor central)
Ficheros YAML usados en el servidor maestro para:
- VictoriaLogs
- Promtail
- Grafana

## Flujo simplificado del proyecto

1. Terraform despliega los VPS Cowrie en Vultr.
2. Ansible configura cada instancia y levanta Docker (Cowrie).
3. Scripts Node procesan logs JSON y los suben a Supabase.
4. El servidor master recibe logs con Promtail y los almacena en VictoriaLogs.
5. Grafana permite visualizar ataques, IPs, países, credenciales y patrones.

## Requisitos generales

- Terraform >= 1.6
- Ansible >= 2.15
- Docker y Docker Compose instalados
- NodeJS >= 20 (para scripts .mjs)
- Cuenta Supabase con bucket configurado

## Diagrama de arquitectura (ASCII)

```text
┌────────────────────┐           ┌────────────────┐
│ Attacker Bots /    │  SSH/Tel  │ VPS Honeypots  │
│ Internet Global    ├──────────▶│ (Cowrie)       │
└────────────────────┘           └───────┬────────┘
                                         │ JSON logs
                                         ▼
                               ┌─────────────────────┐
                               │ Supabase Bucket     │
                               │ (Storage)           │
                               └─────────┬───────────┘
                                         │ download / post-process
                                         ▼
                          ┌───────────────────────────────┐
                          │ Servidor Master (Docker Stack) │
                          │  - Promtail (parseo/ingesta)   │
                          │  - VictoriaLogs                │
                          │  - Grafana                     │
                          └─────────────┬─────────────────┘
                                        ▼
                               ┌─────────────────┐
                               │ Dashboard TFM    │
                               │ (visualización)  │
                               └─────────────────┘
