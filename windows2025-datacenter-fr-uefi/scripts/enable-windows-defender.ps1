# enable-windows-defender.ps1 - réactive Defender en fin de build.
# disable-windows-defender.ps1 le retire pour ne pas gêner le provisioning ;
# on le remet pour ne PAS livrer une image sans antivirus.
$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'

if (Get-Command Install-WindowsFeature -ErrorAction SilentlyContinue) {
    # Windows Server : la fonctionnalité avait été désinstallée
    Write-Host 'Réinstallation de Windows Defender (Windows Server)...'
    Install-WindowsFeature -Name Windows-Defender
} else {
    # Windows client : la protection avait juste été désactivée
    Write-Host 'Réactivation de Windows Defender (client)...'
    Set-MpPreference -DisableRealtimeMonitoring $false -ErrorAction SilentlyContinue
}
