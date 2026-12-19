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
  default = "s0m3password"
}

variable "dir" {
  type    = string
  default = ""
}

variable "vm_name" {
  type    = string
  default = ""
}

variable "iso_url" {
  type    = string
  default = ""
}

variable "iso_checksum" {
  type    = string
  default = ""
}

source "qemu" "debian" {
  boot_command = [
    "<wait100><wait><wait><wait>c<wait><wait><wait>",
    "linux /install.amd/vmlinuz ",
    "auto=true ",
    "url=http://{{ .HTTPIP }}:{{ .HTTPPort }}/preseed.cfg ",
    "hostname=debian ",
    "domain=domain.local ",
    "interface=auto ",
    "vga=788 noprompt quiet --<enter>",
    "initrd /install.amd/initrd.gz<enter>",
    "boot<enter>"
  ]
  boot_wait = "10s"
  qemuargs = [
    ["-drive", "if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd"],
    ["-drive", "file=${var.dir}/images/{{ .Name }},if=virtio,cache=writeback,discard=ignore,format=qcow2,index=1"],
    ["-drive", "file=${var.iso_url},media=cdrom,index=2"]
  ]
  disk_interface   = "virtio"
  disk_size        = "5G"
  disk_compression = true
  cpus             = 4
  format           = "qcow2"
  headless         = true
  iso_checksum     = var.iso_checksum
  iso_url          = var.iso_url
  net_device       = "virtio-net"
  output_directory = "images"
  shutdown_command = "shutdown now"
  ssh_password     = var.password
  http_directory   = "http"
  ssh_timeout      = "6000s"
  memory           = 4096
  ssh_username     = "root"
  vm_name          = "${var.vm_name}.qcow2"
  vnc_bind_address = "0.0.0.0"
}

build {
  sources = ["source.qemu.debian"]

  provisioner "shell" {
    execute_command = "chmod +x {{ .Path }} && sudo {{ .Path }}"
    script          = "${var.dir}/scripts/pre-install-baremetal.sh"
  }

  provisioner "file" {
    source      = "${var.dir}/scripts/make_image_bootable.sh"
    destination = "/tmp/make_image_bootable.sh"
  }

  provisioner "shell" {
    inline = ["sudo mkdir /root/.ovh/ && sudo mv /tmp/make_image_bootable.sh /root/.ovh/ && sudo chmod -R +x /root/.ovh/"]
  }
}
