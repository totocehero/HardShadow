# DESACTIVATION COMPLETE ET DEFINITIVE DE VBS/HVCI
# Executer en PowerShell ADMINISTRATEUR

Write-Host "================================================================" -ForegroundColor Cyan
Write-Host "DESACTIVATION COMPLETE VBS/HVCI/CREDENTIAL GUARD" -ForegroundColor Cyan
Write-Host "================================================================" -ForegroundColor Cyan

# 1. HVCI (Hypervisor-protected Code Integrity)
Write-Host "`n[1/8] Desactivation HVCI..." -ForegroundColor Yellow
$hvciPath = "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity"
if (-not (Test-Path $hvciPath)) {
    New-Item -Path $hvciPath -Force | Out-Null
}
Set-ItemProperty -Path $hvciPath -Name "Enabled" -Value 0 -Type DWord
Write-Host "HVCI desactive" -ForegroundColor Green

# 2. VBS (Virtualization Based Security)
Write-Host "`n[2/8] Desactivation VBS..." -ForegroundColor Yellow
$vbsPath = "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard"
Set-ItemProperty -Path $vbsPath -Name "EnableVirtualizationBasedSecurity" -Value 0 -Type DWord -ErrorAction SilentlyContinue
Set-ItemProperty -Path $vbsPath -Name "RequirePlatformSecurityFeatures" -Value 0 -Type DWord -ErrorAction SilentlyContinue
Write-Host "VBS desactive" -ForegroundColor Green

# 3. Credential Guard
Write-Host "`n[3/8] Desactivation Credential Guard..." -ForegroundColor Yellow
Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Lsa" -Name "LsaCfgFlags" -Value 0 -Type DWord
Write-Host "Credential Guard desactive" -ForegroundColor Green

# 4. Device Guard Locked
Write-Host "`n[4/8] Suppression du verrou Device Guard..." -ForegroundColor Yellow
Remove-ItemProperty -Path $vbsPath -Name "Locked" -ErrorAction SilentlyContinue
Write-Host "Verrou supprime" -ForegroundColor Green

# 5. Configuration speciale pour empecher le demarrage auto
Write-Host "`n[5/8] Configuration avancee..." -ForegroundColor Yellow
Set-ItemProperty -Path $vbsPath -Name "ConfigureSystemGuardLaunch" -Value 0 -Type DWord -ErrorAction SilentlyContinue
Write-Host "SystemGuard desactive" -ForegroundColor Green

# 6. Desactivation via bcdedit
Write-Host "`n[6/8] Configuration BCDEdit..." -ForegroundColor Yellow
bcdedit /set hypervisorlaunchtype off 2>&1 | Out-Null
Write-Host "Hypervisor launch desactive" -ForegroundColor Green

# 7. Desactiver Hyper-V si installe
Write-Host "`n[7/8] Verification Hyper-V..." -ForegroundColor Yellow
$hyperv = Get-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-Hypervisor -ErrorAction SilentlyContinue
if ($hyperv -and $hyperv.State -eq "Enabled") {
    Write-Host "Desactivation d'Hyper-V..." -ForegroundColor Yellow
    Disable-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-All -NoRestart -ErrorAction SilentlyContinue | Out-Null
    Disable-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-Hypervisor -NoRestart -ErrorAction SilentlyContinue | Out-Null
    Write-Host "Hyper-V desactive" -ForegroundColor Green
} else {
    Write-Host "Hyper-V non installe ou deja desactive" -ForegroundColor Green
}

# 8. Suppression des politiques Code Integrity (si presentes)
Write-Host "`n[8/8] Verification politiques Code Integrity..." -ForegroundColor Yellow
$ciPolicy = "C:\Windows\System32\CodeIntegrity\SIPolicy.p7b"
if (Test-Path $ciPolicy) {
    Write-Host "Politique CI detectee, necessaire de la supprimer manuellement" -ForegroundColor Yellow
} else {
    Write-Host "Aucune politique CI" -ForegroundColor Green
}

# Verification finale
Write-Host "`n================================================================" -ForegroundColor Cyan
Write-Host "VERIFICATION DES PARAMETRES" -ForegroundColor Cyan
Write-Host "================================================================" -ForegroundColor Cyan

$hvci = Get-ItemProperty -Path $hvciPath -Name "Enabled" -ErrorAction SilentlyContinue
$vbs = Get-ItemProperty -Path $vbsPath -Name "EnableVirtualizationBasedSecurity" -ErrorAction SilentlyContinue

W