# IP pública por región (mapa: slug -> IP)
output "region_ips" {
  description = "IPs públicas agrupadas por región (clave = slug de región)"
  value       = { for r, inst in vultr_instance.node : r => inst.main_ip }
}

# Inventario estilo INI para Ansible (un host por región)
output "ansible_inventory" {
  description = "Inventario INI por región (un host por grupo)"
  value = join("\n", flatten([
    for r, inst in vultr_instance.node : [
      "[${r}]",
      inst.main_ip,
      ""
    ]
  ]))
}

# Lista plana de todas las IPs (útil para bucles rápidos)
output "all_ips" {
  description = "Todas las IPs públicas en una sola lista"
  value       = [for _, inst in vultr_instance.node : inst.main_ip]
}

# (Opcional) IDs de instancia por región
output "instance_ids" {
  description = "ID de cada instancia por región"
  value       = { for r, inst in vultr_instance.node : r => inst.id }
}

# (Opcional) ID de la SSH key creada
output "ssh_key_id" {
  description = "ID de la SSH key creada en Vultr"
  value       = vultr_ssh_key.this.id
}
