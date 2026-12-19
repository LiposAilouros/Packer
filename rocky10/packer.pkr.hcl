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
  default = "packer"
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

source "qemu" "rocky10" {
  # GRUB : on édite l'entrée d'install (e), on descend jusqu'à la ligne noyau
  # (<down><down>), on va en fin de ligne avec Ctrl-E (emacs, fiable dans GRUB —
  # <end> ne marche pas), on ajoute le kickstart, puis Ctrl-X pour booter.
  # GRUB: edit the install entry (e), go down to the kernel line
  # (<down><down>), jump to end of line with Ctrl-E (emacs, reliable in GRUB —
  # <end> does not work), append the kickstart, then Ctrl-X to boot.
  boot_command = [
    "e",
    "<down><down>",
    "<leftCtrlOn>e<leftCtrlOff>",
    "<spacebar>inst.text",
    "<spacebar>net.ifnames=0",
    "<spacebar>inst.ks=http://{{ .HTTPIP }}:{{ .HTTPPort }}/ks.cfg",
    "<leftCtrlOn>x<leftCtrlOff>"
  ]
  boot_wait   = "10s"
  accelerator = "kvm"
  qemuargs = [
    # Rocky/EL 10 exige un CPU x86-64-v2 : le CPU qemu64 par défaut (v1) fait
    # planter la glibc ("CPU does not support x86-64-v2"). On passe le CPU hôte.
    # Rocky/EL 10 requires an x86-64-v2 CPU: the default qemu64 CPU (v1) makes
    # glibc crash ("CPU does not support x86-64-v2"). Pass the host CPU through.
    ["-cpu", "host"],
    ["-drive", "if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd"],
    ["-drive", "file=${var.dir}/images/{{ .Name }},if=virtio,cache=writeback,discard=ignore,format=qcow2,index=1"],
    ["-drive", "file=${var.iso_url},media=cdrom,index=2"]
  ]
  disk_interface   = "virtio"
  disk_size        = "20G"
  disk_compression = true
  cpus             = 4
  memory           = 4096
  format           = "qcow2"
  headless         = true
  iso_checksum     = var.iso_checksum
  iso_url          = var.iso_url
  net_device       = "virtio-net"
  output_directory = "images"
  shutdown_command = "poweroff"
  ssh_password     = var.password
  ssh_username     = "root"
  ssh_timeout      = "6000s"
  http_directory   = "http"
  vm_name          = "${var.vm_name}.qcow2"
  vnc_bind_address = "0.0.0.0"
}

build {
  sources = ["source.qemu.rocky10"]

  # 1) Dépose make_image_bootable.sh dans /root/.ovh/ pour le rendre bootable sur
  #    le matériel cible au déploiement baremetal OVHcloud (BYOI).
  # 1) Put make_image_bootable.sh in /root/.ovh/ to make the image bootable on
  #    the target hardware at OVHcloud bare-metal deployment (BYOI).
  provisioner "file" {
    source      = "${var.dir}/scripts/make_image_bootable.sh"
    destination = "/tmp/make_image_bootable.sh"
  }

  provisioner "shell" {
    inline = ["mkdir -p /root/.ovh/ && mv /tmp/make_image_bootable.sh /root/.ovh/ && chmod -R +x /root/.ovh/"]
  }

  # 2) Nettoyage template + verrouillage des identifiants (DOIT rester en dernier :
  #    setup.sh verrouille le mot de passe root, plus aucune auth par mot de passe
  #    ensuite — cloud-init devient le seul moyen d'accès).
  # 2) Template cleanup + credential lock (MUST stay last:
  #    setup.sh locks the root password, no password auth is possible
  #    afterwards — cloud-init becomes the only way in).
  provisioner "shell" {
    execute_command = "chmod +x {{ .Path }} && {{ .Path }}"
    script          = "${var.dir}/setup.sh"
  }
}
