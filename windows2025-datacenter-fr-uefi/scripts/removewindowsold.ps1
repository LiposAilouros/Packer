$path = Join-Path $env:SystemDrive "Windows.old"

if (Test-Path $path) {
    & takeown.exe /F $path /A /R /D Y | Out-Null
    & icacls.exe $path /grant "*S-1-5-32-544:F" /T /C /Q | Out-Null
    Remove-Item -Path $path -Recurse -Force -ErrorAction SilentlyContinue
}

exit 0
