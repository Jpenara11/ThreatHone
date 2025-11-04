terraform {
  required_version = ">= 1.6.0"
  required_providers {
    vultr = {
      source  = "vultr/vultr"
      version = "~> 2.22"
    }
  }
}


########################################
# Provider
########################################

provider "vultr" {
  api_key = var.vultr_api_key
}

########################################
# SSH key creada desde tu clave pública
########################################

resource "vultr_ssh_key" "this" {
  name    = var.ssh_key_name
  ssh_key = var.ssh_public_key
}

########################################
# Configuración del Firewall
########################################

resource "vultr_firewall_group" "basic" {
  description = "basic-ssh-http-https"
}

resource "vultr_firewall_rule" "allow_ssh_1" {
  firewall_group_id = vultr_firewall_group.basic.id
  protocol          = "tcp"
  ip_type           = "v4"
  subnet            = "0.0.0.0"
  subnet_size       = 0
  port              = "22"
}

resource "vultr_firewall_rule" "allow_ssh_2" {
  firewall_group_id = vultr_firewall_group.basic.id
  protocol          = "tcp"
  ip_type           = "v4"
  subnet            = "0.0.0.0"
  subnet_size       = 0
  port              = "4522"
}

resource "vultr_firewall_rule" "allow_telnet" {
  firewall_group_id = vultr_firewall_group.basic.id
  protocol          = "tcp"
  ip_type           = "v4"
  subnet            = "0.0.0.0"
  subnet_size       = 0
  port              = "23"
}

resource "vultr_firewall_rule" "allow_http" {
  firewall_group_id = vultr_firewall_group.basic.id
  protocol          = "tcp"
  ip_type           = "v4"
  subnet            = "0.0.0.0"
  subnet_size       = 0
  port              = "80"
}

resource "vultr_firewall_rule" "allow_https" {
  firewall_group_id = vultr_firewall_group.basic.id
  protocol          = "tcp"
  ip_type           = "v4"
  subnet            = "0.0.0.0"
  subnet_size       = 0
  port              = "443"
}

########################################
# cloud-init común
########################################

locals {
  user_data_common = <<-EOF
    #cloud-config
    package_update: true
    package_upgrade: false
    packages:
      - openssh-server
      - curl
      - htop
      - ufw

    ssh_pwauth: false

    users:
      - name: ubuntu
        gecos: Ubuntu User
        groups: [sudo]
        shell: /bin/bash
        sudo: "ALL=(ALL) NOPASSWD:ALL"
        lock_passwd: true

    write_files:
      - path: /etc/ssh/sshd_config.d/99-cloud.cfg
        permissions: '0644'
        content: |
          PasswordAuthentication no
          PermitRootLogin prohibit-password
      - path: /etc/ssh/sshd_config.d/10-port-4522.conf
        permissions: '0644'
        content: |
          # Puerto SSH real
          Port 4522

    runcmd:
      # Copiar clave pública de root a ubuntu (si existiera)
      - mkdir -p /home/ubuntu/.ssh
      - if [ -f /root/.ssh/authorized_keys ]; then cp /root/.ssh/authorized_keys /home/ubuntu/.ssh/authorized_keys; fi
      - chown -R ubuntu:ubuntu /home/ubuntu/.ssh
      - chmod 700 /home/ubuntu/.ssh
      - chmod 600 /home/ubuntu/.ssh/authorized_keys || true

      # Firewall: abrir 4522 (SSH real), 22 (honeypot futuro) y servicios web
      - ufw allow 4522/tcp
      - ufw allow 22/tcp
      - ufw allow 23/tcp
      - ufw allow 80/tcp
      - ufw allow 443/tcp
      - ufw --force enable

      # Activar ssh y aplicar configuración (probar sintaxis -> recarga)
      - systemctl enable ssh || true
      - /usr/sbin/sshd -t && (systemctl reload ssh || systemctl reload sshd) || (systemctl restart ssh || systemctl restart sshd)
  EOF
}

########################################
# 1 instancia por región
########################################
resource "vultr_instance" "node" {
  for_each          = toset(var.regions)

  region            = each.key
  plan              = var.plan
  os_id             = var.os_id

  label             = "${each.key}-01"
  hostname          = "${each.key}-01"

  enable_ipv6       = true
  firewall_group_id = vultr_firewall_group.basic.id
  

  ssh_key_ids       = [vultr_ssh_key.this.id]
  user_data         = local.user_data_common
}

########################################
# INVENTARIO ANSIBLE (añadir aquí)
########################################

locals {
  ansible_user               = "ubuntu"
  ansible_port               = 4522
  ansible_private_key_file   = "./SSH_KEYS_TFM.pk"

  eu_regions      = ["fra","waw","lhr","cdg","mad"]
  america_regions = ["ewr","yto","mex","sao"]
  asia_regions    = ["del","bom","nrt","icn","sgp","tlv-il"]
  oceania_regions = ["syd-au"]
  africa_regions  = ["jnb"]

  all_hosts = {
    for name, inst in vultr_instance.node :
    name => {
      ansible_host             = inst.main_ip
      ansible_user             = local.ansible_user
      ansible_port             = local.ansible_port
      ansible_private_key_file = local.ansible_private_key_file
    }
    if try(length(inst.main_ip) > 0, false)
  }

  eu = {
    for name, h in local.all_hosts :
    name => h if contains(local.eu_regions, name)
  }
  america = {
    for name, h in local.all_hosts :
    name => h if contains(local.america_regions, name)
  }
  asia = {
    for name, h in local.all_hosts :
    name => h if contains(local.asia_regions, name)
  }
  oceania = {
    for name, h in local.all_hosts :
    name => h if contains(local.oceania_regions, name)
  }
  africa = {
    for name, h in local.all_hosts :
    name => h if contains(local.africa_regions, name)
  }
}

resource "local_file" "ansible_inventory" {
  filename = "${path.module}/ansible/hosts.ini"
  content  = templatefile("${path.module}/hosts.ini.tmpl", {
    eu      = local.eu
    america = local.america
    asia    = local.asia
    oceania = local.oceania
    africa  = local.africa
  })
}
