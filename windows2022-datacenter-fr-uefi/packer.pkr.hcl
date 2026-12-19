packer {
  required_plugins {
    qemu = {
      version = ">= 1.1.0"
      source  = "github.com/hashicorp/qemu"
    }
  }
}

variable "autounattend" {
  type    = string
  default = "./answer_files/2022/Autounattend.xml"
}

variable "dir" {
  type    = string
  default = ""
}

variable "disk_size" {
  type    = string
  default = "61440"
}

variable "memory" {
  type    = string
  default = "8192"
}

variable "iso_checksum" {
  type    = string
  default = ""
}

variable "iso_url" {
  type    = string
  default = ""
}

variable "restart_timeout" {
  type    = string
  default = "5m"
}

variable "virtio_win_iso" {
  type    = string
  default = ""
}

variable "winrm_timeout" {
  type    = string
  default = "2h"
}

variable "vm_name" {
  type    = string
  default = ""
}

source "qemu" "windows2022" {
  accelerator      = "kvm"
  boot_wait        = "1s"
  boot_command     = ["<wait2><enter>"]
  communicator     = "winrm"
  cpus             = 4
  disk_size        = var.disk_size
  disk_compression = true
  disk_interface   = "virtio"
  format           = "qcow2"
  floppy_files = [
    var.autounattend,
    "${var.dir}/scripts/disable-screensaver.ps1",
    "${var.dir}/scripts/force-mkdir.psm1",
    "${var.dir}/scripts/enable-winrm.ps1",
    "${var.dir}/scripts/disable-winrm.ps1",
    "${var.dir}/scripts/microsoft-updates.bat",
    "${var.dir}/scripts/sysprep.bat",
    "${var.dir}/scripts/win-updates.ps1"
  ]
  headless         = true
  iso_checksum     = var.iso_checksum
  iso_url          = var.iso_url
  memory           = var.memory
  output_directory = "${var.dir}/images"
  qemuargs = [
    ["-drive", "if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd"],
    ["-drive", "file=${var.dir}/images/{{ .Name }},if=virtio,cache=writeback,discard=ignore,format=qcow2,index=1"],
    ["-drive", "file=${var.iso_url},media=cdrom,index=2"],
    ["-drive", "file=${var.virtio_win_iso},media=cdrom,index=3"]
  ]
  shutdown_command = "a:/sysprep.bat"
  vm_name          = "${var.vm_name}.qcow2"
  winrm_port       = "5985"
  winrm_password   = "PasswOrd4g"
  winrm_username   = "administrateur"
  net_device       = "virtio-net"
  vnc_port_max     = 5980
  vnc_port_min     = 5900
  vnc_bind_address = "0.0.0.0"
  winrm_timeout    = var.winrm_timeout
}

build {
  sources = ["source.qemu.windows2022"]

  provisioner "windows-shell" {
    execute_command = "{{ .Vars }} cmd /c \"{{ .Path }}\""
    scripts         = ["${var.dir}/scripts/enable-rdp.bat"]
  }

  provisioner "powershell" {
    scripts = ["${var.dir}/scripts/removeappx.ps1"]
  }

  provisioner "powershell" {
    scripts = ["${var.dir}/scripts/debloat-windows.ps1"]
  }

  provisioner "windows-restart" {
    restart_timeout = var.restart_timeout
  }

  provisioner "windows-shell" {
    execute_command = "{{ .Vars }} cmd /c \"{{ .Path }}\""
    scripts = [
      "${var.dir}/scripts/set-winrm-automatic.bat",
      "${var.dir}/scripts/uac-enable.bat",
      "${var.dir}/scripts/compile-dotnet-assemblies.bat",
      "${var.dir}/scripts/dis-updates.bat",
      "${var.dir}/scripts/compact.bat"
    ]
  }
}
