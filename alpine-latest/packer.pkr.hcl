packer {
  required_plugins {
    qemu = {
      version = ">= 1.1.0"
      source  = "github.com/hashicorp/qemu"
    }
  }
}

variable "password" {
  type    = string
  default = ""
}

variable "dir" {
  type    = string
  default = ""
}

variable "vm" {
  type    = string
  default = ""
}

# Fournis par ./build (dernière Alpine stable) ; valeurs par défaut = ancienne version figée
# Provided by ./build (latest Alpine stable); defaults = older pinned version
variable "iso_url" {
  type    = string
  default = "https://dl-cdn.alpinelinux.org/alpine/v3.24/releases/x86_64/alpine-virt-3.24.4-x86_64.iso"
}

variable "iso_checksum" {
  type    = string
  default = "file:https://dl-cdn.alpinelinux.org/alpine/v3.24/releases/x86_64/alpine-virt-3.24.4-x86_64.iso.sha256"
}

variable "alpine_branch" {
  type    = string
  default = "v3.24"
}

source "qemu" "alpine" {
  boot_command = [
    "root<enter><wait>",
    "ifconfig eth0 up && udhcpc -i eth0<enter><wait5>",
    "wget http://{{ .HTTPIP }}:{{ .HTTPPort }}/answer<enter><wait>",
    "setup-alpine -f answer<enter><wait60>",
    "${var.password}<enter><wait>",
    "${var.password}<enter><wait20>",
    "<wait>no<enter><wait30>",
    "<wait>y<enter><wait120>",
    "reboot<enter><wait120>",
    "root<enter><wait20>",
    "${var.password}<enter><wait>",
    "rc-service sshd stop<enter><wait20>",
    "echo 'PermitRootLogin yes' >> /etc/ssh/sshd_config<enter>",
    "rc-service sshd start<enter><wait10>"
  ]
  boot_wait        = "60s"
  cpus             = 4
  disk_interface   = "virtio"
  disk_size        = "750M"
  disk_compression = true
  format           = "qcow2"
  headless         = true
  iso_checksum     = var.iso_checksum
  iso_url          = var.iso_url
  net_device       = "virtio-net"
  output_directory = "./images"
  shutdown_command = "poweroff"
  ssh_password     = var.password
  http_directory   = "./httpdir"
  ssh_timeout      = "6000s"
  ssh_username     = "root"
  vm_name          = "${var.vm}.qcow2"
  vnc_bind_address = "0.0.0.0"
}

build {
  sources = ["source.qemu.alpine"]

  provisioner "shell" {
    environment_vars = ["ROOT_PASSWORD=${var.password}", "ALPINE_BRANCH=${var.alpine_branch}"]
    script           = "./setup.sh"
  }
}
