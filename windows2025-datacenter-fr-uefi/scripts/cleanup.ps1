# cleanup.ps1 - allège l'image avant le sysprep final.
# S'appuie sur disk_discard=unmap (virtio-scsi) : le TRIM/ReTrim propage l'UNMAP
# au qcow2, qui libère les blocs -> image plus petite, sans outil externe.
$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'

Write-Host 'Desactivation de l''hibernation (hiberfil.sys)...'
& powercfg /h off 2>$null

Write-Host 'Nettoyage du composant store WinSxS (StartComponentCleanup /ResetBase)...'
& Dism.exe /Online /Quiet /Cleanup-Image /StartComponentCleanup /ResetBase

Write-Host 'Purge du cache Windows Update...'
Stop-Service wuauserv, bits -Force -ErrorAction SilentlyContinue
Remove-Item 'C:\Windows\SoftwareDistribution\Download\*' -Recurse -Force -ErrorAction SilentlyContinue

Write-Host 'Purge des fichiers temporaires et logs (hors fichiers Packer)...'
Get-ChildItem 'C:\Windows\Temp', 'C:\Windows\Logs', "$env:TEMP" -Force -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -notlike 'packer-*' } |
    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
Clear-RecycleBin -Force -ErrorAction SilentlyContinue

Write-Host 'Compactage de l''espace libre (defrag + ReTrim -> UNMAP qcow2)...'
Optimize-Volume -DriveLetter C -Defrag -ReTrim -ErrorAction SilentlyContinue
