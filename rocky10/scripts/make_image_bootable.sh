#!/bin/bash

# Licensed under the Apache License, Version 2.0 (the "License"); you may not use this
# file except in compliance with the License. You may obtain a copy of the License at
# http://www.apache.org/licenses/LICENSE-2.0
# Unless required by applicable law or agreed to in writing, software distributed under
# the License is distributed on an "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF
# ANY KIND, either express or implied. See the License for the specific language
# governing permissions and limitations under the License.

#########################################################################
# Rocky Linux 10 - rend l'image générique bootable sur le matériel cible.
# Exécuté DANS le système fraîchement déployé (pas de chroot nécessaire),
# typiquement au déploiement baremetal OVHcloud (BYOI).
# Rocky Linux 10 - makes the generic image bootable on the target hardware.
# Run INSIDE the freshly deployed system (no chroot needed),
# typically at OVHcloud bare-metal deployment (BYOI).
#########################################################################

set -euo pipefail

# --- Console / Serial-over-LAN --------------------------------------------
# Récupère les paramètres console= depuis le cmdline du rescue et les propage
# à GRUB pour conserver l'accès série sur le serveur cible.
# Read the console= parameters from the rescue cmdline and pass them
# to GRUB to keep serial access on the target server.
console_parameters="$(grep -Po '\bconsole=\S+' /proc/cmdline | paste -s -d" " || true)"
if [ -n "${console_parameters}" ]; then
    if ! grep '^GRUB_CMDLINE_LINUX="' /etc/default/grub | grep -qF "${console_parameters}"; then
        sed -Ei "s/(^GRUB_CMDLINE_LINUX=.*)\"\$/\1 ${console_parameters}\"/" /etc/default/grub
    fi
fi

# --- (Ré)installation de GRUB selon le firmware ---------------------------
# --- GRUB (re)install depending on firmware ------------------------------
if [ -d /sys/firmware/efi ]; then
    echo "INFO - GRUB configuré pour un boot UEFI"
    dnf -y install grub2-efi-x64 grub2-efi-x64-modules shim-x64 efibootmgr || true
    # Sur EL, le boot UEFI passe par shim (déjà en place) : on régénère la
    # configuration GRUB (BootLoaderSpec) plutôt que de réinstaller GRUB.
    # On EL, UEFI boot goes through shim (already in place): regenerate the
    # GRUB configuration (BootLoaderSpec) instead of reinstalling GRUB.
    grub2-mkconfig -o /boot/efi/EFI/rocky/grub.cfg
    grub2-mkconfig -o /boot/grub2/grub.cfg
else
    echo "INFO - GRUB configuré pour un boot legacy (BIOS)"
    dnf -y install grub2-pc grub2-pc-modules || true
    # Installe GRUB sur le(s) disque(s) physique(s) portant /boot.
    # Install GRUB on the physical disk(s) holding /boot.
    read -r bootDevice _ < <(findmnt -A -c -e -l -n -T /boot/ -o SOURCE,FSTYPE)
    realBootDevices="$(lsblk -n -p -b -l -o TYPE,NAME "${bootDevice}" -s | awk '$1 == "disk" && !seen[$2]++ {print $2}')"
    for dev in ${realBootDevices}; do
        grub2-install --target=i386-pc "${dev}"
    done
    grub2-mkconfig -o /boot/grub2/grub.cfg
fi

# --- machine-id unique pour ce serveur ------------------------------------
# --- unique machine-id for this server -----------------------------------
rm -f /etc/machine-id
systemd-machine-id-setup

# --- Régénère l'initramfs pour le matériel cible --------------------------
# --- Rebuild the initramfs for the target hardware ------------------------
dracut -f --regenerate-all

# --- Auto-nettoyage -------------------------------------------------------
# --- Self-cleanup ---------------------------------------------------------
rm -rf /root/.ovh/
