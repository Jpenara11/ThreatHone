variable "vultr_api_key" {
  description = "API key de Vultr (si vacía, usa ENV VULTR_API_KEY)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "instance_count" {
  description = "Número de VPS en Frankfurt"
  type        = number
  default     = 1
}

variable "os_id" {
  description = "ID del sistema operativo (Debian 12 suele ser 542)"
  type        = number
  default     = 2284
}

variable "ssh_key_name" {
  description = "Nombre con el que se creará la SSH key en Vultr"
  type        = string
  default     = "jaime-tf"
}

variable "ssh_public_key" {
  description = "Contenido de tu clave pública SSH (línea completa: ssh-ed25519 o ssh-rsa ...)"
  type        = string
  sensitive   = true
}

variable "regions" {
  description = "Slugs de regiones donde desplegar (1 instancia por región)"
  type        = list(string)
  default = [
  # --- Europa ---
  "fra",     # Frankfurt
  "waw",     # Warsaw
  "lhr",     # London
  "cdg",     # Paris
  "mad",     # Madrid

  # --- América ---
  "ewr",     # New York / New Jersey
  "yto",     # Toronto
  "mex",     # Mexico City
  "sao",     # Sao Paulo

  # --- Asia ---
  "del",     # Delhi NCR
  "bom",     # Mumbai
  "nrt",     # Tokyo
  "icn",     # Seoul
  "sgp",     # Singapore
#  "tlv-il",  # Tel Aviv (Despliegue NO disponible en esta región OCT-25)

  # --- Oceanía ---
#  "syd-au",  # Sydney (Despliegue NO disponible en esta región OCT-25)

  # --- África ---
  "jnb"      # Johannesburg
]
}

variable "plan" {
  description = "Plan de Vultr (vc2-1c-1gb = 1 vCPU / 1 GB)"
  type        = string
  default     = "vc2-1c-1gb"
}

