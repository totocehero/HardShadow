# DIAGNOSTIC COMPLET DES BLOCAGES DE DRIVER
# Executer en PowerShell ADMINISTRATEUR

Write-Host "=== DIAGNOSTIC COMPLET ===" -ForegroundColor Cyan

# 1. Memory Integrity (HVCI)
Write-Host "`n[1] Memory Integrity (HVCI):" -ForegroundColor Yellow
$hvci = Get-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity" -Name "Enabled" -ErrorAction SilentlyContinue
if ($hvci -and $hvci.Enabled -eq 1) {
    Write-Host "  [X] ACTIVE - DESACTIVEZ-LE!" -ForegroundColor Red
} else {
    Write-Host "  [OK] Desactive" -ForegroundColor Green
}

# 2. VBS (Virtualization Based Security)
Write-Host "`n[2] Virtualization Based Security:" -ForegroundColor Yellow
$vbs = Get-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard" -Name "EnableVirtualizationBasedSecurity" -ErrorAction SilentlyContinue
if ($vbs -and $vbs.EnableVirtualizationBasedSecurity -eq 1) {
    Write-Host "  [!] ACTIVE" -ForegroundColor Yellow
} else {
    Write-Host "  [OK] Desactive" -ForegroundColor Green
}

# 3. Secure Boot
Write-Host "`n[3] Secure Boot:" -ForegroundColor Yellow
try {
    $sb = Confirm-SecureBootUEFI
    if ($sb) {
        Write-Host "  [!] ACTIVE" -ForegroundColor Yellow
    } else {
        Write-Host "  [OK] Desactive" -ForegroundColor Green
    }
} catch {
    Write-Host "  [OK] Non supporte ou desactive" -ForegroundColor Green
}

# 4. Test Signing
Write-Host "`n[4] Test Signing:" -ForegroundColor Yellow
$testSigning = bcdedit /enum | Select-String -Pattern "testsigning.*Yes"
if ($testSigning) {
    Write-Host "  [OK] Active" -ForegroundColor Green
} else {
    Write-Host "  [X] Inactif" -ForegroundColor Red
}

# 5. Windows Defender Real-Time Protection
Write-Host "`n[5] Windows Defender Real-Time:" -ForegroundColor Yellow
$defender = Get-MpPreference
if ($defender.DisableRealtimeMonitoring) {
    Write-Host "  [OK] Desactive" -ForegroundColor Green
} else {
    Write-Host "  [X] ACTIVE - DESACTIVEZ-LE!" -ForegroundColor Red
}

# 6. Driver Signature Enforcement
Write-Host "`n[6] Driver Signature Enforcement:" -ForegroundColor Yellow
$dse = bcdedit /enum | Select-String -Pattern "nointegritychecks"
if ($dse) {
    Write-Host "  [OK] Desactive" -ForegroundColor Green
} else {
    Write-Host "  [!] Active (normal avec test-signing)" -ForegroundColor Yellow
}

Write-Host "`n=== RECOMMANDATIONS ===" -ForegroundColor Cyan
Write-Host "Si Memory Integrity est ACTIVE:" -ForegroundColor Yellow
Write-Host "  1. Securite Windows > Securite des appareils > Isolation du noyau" -ForegroundColor White
Write-Host "  2. Desactiver 'Integrite de la memoire'" -ForegroundColor White
Write-Host "  3. Redemarrer Windows" -ForegroundColor White
Write-Host "  4. Relancer le chargement du driver" -ForegroundColor White

pause