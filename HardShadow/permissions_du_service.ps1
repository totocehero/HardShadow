# MODIFIER LES PERMISSIONS DU SERVICE
# Executer en PowerShell ADMINISTRATEUR

$serviceName = "HardShadow"

Write-Host "`n=== MODIFICATION DES PERMISSIONS DU SERVICE ===" -ForegroundColor Cyan

# Arreter et supprimer le service existant
sc.exe stop $serviceName 2>&1 | Out-Null
sc.exe delete $serviceName 2>&1 | Out-Null
Start-Sleep -Seconds 2

# Recreer avec un descripteur de securite plus permissif
Write-Host "Creation du service avec permissions etendues..." -ForegroundColor Yellow

sc.exe create $serviceName type= kernel binPath= "\SystemRoot\System32\drivers\HardShadow.sys"

# Modifier le descripteur de securite (SDDL)
# D: = DACL
# (A;;CCLCSWRPWPDTLOCRRC;;;SY) = SYSTEM Full Control
# (A;;CCDCLCSWRPWPDTLOCRSDRCWDWO;;;BA) = Admins Full Control
$sddl = "D:(A;;CCLCSWRPWPDTLOCRRC;;;SY)(A;;CCDCLCSWRPWPDTLOCRSDRCWDWO;;;BA)(A;;CCLCSWLOCRRC;;;IU)(A;;CCLCSWLOCRRC;;;SU)"
sc.exe sdset $serviceName $sddl

Write-Host "Permissions du service modifiees" -ForegroundColor Green

# Afficher les permissions
Write-Host "`nPermissions actuelles du service:" -ForegroundColor Yellow
sc.exe sdshow $serviceName

pause