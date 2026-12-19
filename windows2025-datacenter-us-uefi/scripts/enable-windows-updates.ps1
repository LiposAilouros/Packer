# enable-windows-updates.ps1 - réactive Windows Update en fin de build.
# On restaure UNIQUEMENT la configuration posée par disable-windows-updates.ps1 :
# aucun scan ni installation n'est déclenché ici, pour ne PAS créer d'état
# "pending" qui ferait échouer le sysprep. Les MAJ reprendront après déploiement.
$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'

$auPath = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'
if (Test-Path $auPath) {
    # NoAutoUpdate : 0 = activé (défaut)
    Set-ItemProperty -Path $auPath -Name NoAutoUpdate -Value 0 -Type DWord -Force
    # AUOptions : 4 = téléchargement + installation planifiée automatiques
    Set-ItemProperty -Path $auPath -Name AUOptions -Value 4 -Type DWord -Force
}

# Rétablir Delivery Optimization à son défaut (1 = PCs du réseau local).
$do = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DeliveryOptimization\Config'
if (Test-Path $do) {
    Set-ItemProperty -Path $do -Name DODownloadMode -Value 1 -Type DWord -Force
}

# Service en démarrage manuel (défaut) sans le démarrer : pas de scan avant sysprep.
Set-Service -Name wuauserv -StartupType Manual -ErrorAction SilentlyContinue
