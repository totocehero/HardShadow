# CORRECTION DES PERMISSIONS DU DRIVER
# Executer en PowerShell ADMINISTRATEUR

$driverPath = "C:\Windows\System32\drivers\HardShadow.sys"

Write-Host "`n=== CORRECTION DES PERMISSIONS ===" -ForegroundColor Cyan

# Prendre possession du fichier
Write-Host "`n[1/3] Prise de possession du fichier..." -ForegroundColor Yellow
takeown /F $driverPath /A
icacls $driverPath /grant Administrators:F
icacls $driverPath /grant SYSTEM:F

# Verifier les permissions
Write-Host "`n[2/3] Permissions actuelles:" -ForegroundColor Yellow
icacls $driverPath

# Appliquer les permissions standard d'un driver
Write-Host "`n[3/3] Application des permissions standard..." -ForegroundColor Yellow
icacls $driverPath /reset
icacls $driverPath /grant "NT SERVICE\TrustedInstaller:(F)"
icacls $driverPath /grant "NT AUTHORITY\SYSTEM:(F)"
icacls $driverPath /grant "BUILTIN\Administrators:(RX)"

Write-Host "`nPermissions corrigees" -ForegroundColor Green

pause