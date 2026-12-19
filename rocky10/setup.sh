#!/bin/sh
set -eux

# S'assurer que cloud-init et l'agent invité sont activés
# Make sure cloud-init and the guest agent are enabled
systemctl enable cloud-init cloud-init-local cloud-config cloud-final qemu-guest-agent

# Mise à jour puis nettoyage du cache paquets (réduit la taille du qcow2)
# Update, then clean the package cache (smaller qcow2)
dnf -y upgrade
dnf -y clean all
rm -rf /var/cache/dnf/*

# --- Nettoyage « template » : transformer la VM en image cloud propre ---
# Réinitialiser cloud-init pour qu'il s'exécute à neuf au premier boot d'un clone
# --- Template cleanup: turn the VM into a clean cloud image ---
# Reset cloud-init so it runs from scratch at a clone's first boot
cloud-init clean --logs || true

# Retirer les identifiants uniques (régénérés sur chaque instance)
# Remove unique identifiers (regenerated on each instance)
: > /etc/machine-id
rm -f /var/lib/dbus/machine-id
# Clés d'hôte SSH régénérées au prochain démarrage
# SSH host keys are regenerated at next boot
rm -f /etc/ssh/ssh_host_*
# Règles réseau persistantes éventuelles
# Any persistent network rules
rm -f /etc/udev/rules.d/70-persistent-net.rules

# Vider les logs et l'historique
# Clear logs and history
find /var/log -type f -exec truncate -s 0 {} \;
rm -f /root/.bash_history

# --- Verrouillage des identifiants (DERNIÈRE étape du build) ---------------
# Le mot de passe root "packer" ne servait qu'au provisioning Packer. Sur le
# qcow2 final, aucune connexion par mot de passe : cloud-init injecte
# l'utilisateur et sa clé SSH au premier boot.
# --- Credential lock (LAST build step) -----------------------------------
# The "packer" root password was only for Packer provisioning. On the
# final qcow2, no password login: cloud-init injects
# the user and their SSH key at first boot.
passwd -l root

