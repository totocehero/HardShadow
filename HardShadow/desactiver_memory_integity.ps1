# DESACTIVER MEMORY INTEGRITY / HVCI
# Executer en PowerShell ADMINISTRATEUR

Write-Host "=== DESACTIVATION DE MEMORY INTEGRITY (HVCI) ===" -ForegroundColor Cyan

# Verifier l'etat actuel
Write-Host "`nEtat actuel de HVCI:" -ForegroundColor Yellow
$hvci = Get-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity" -Name "Enabled" -ErrorAction SilentlyContinue

if ($hvci -and $hvci.Enabled -eq 1) {
    Write-Host "Memory Integrity: ACTIVE (c'est probablement le probleme!)" -ForegroundColor Red
} else {
    Write-Host "Memory Integrity: Desactive ou non supporte" -ForegroundColor Green
}

# Desactiver HVCI
Write-Host "`nDesactivation de Memory Integrity..." -ForegroundColor Yellow
try {
    Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity" -Name "Enabled" -Value 0 -ErrorAction Stop
    Write-Host "SUCCES: Memory Integrity desactive" -ForegroundColor Green
    Write-Host "REDEMARRAGE REQUIS pour appliquer les changements" -ForegroundColor Yellow
} catch {
    Write-Host "Erreur: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "Desactivez-le manuellement via Securite Windows" -ForegroundColor Yellow
}

# Verifier aussi VBS (Virtualization Based Security)
Write-Host "`nVerification de VBS:" -ForegroundColor Yellow
$vbs = Get-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard" -Name "EnableVirtualizationBasedSecurity" -ErrorAction SilentlyContinue

if ($vbs -and $vbs.EnableVirtualizationBasedSecurity -eq 1) {
    Write-Host "VBS: ACTIVE" -ForegroundColor Yellow
} else {
    Write-Host "VBS: Desactive" -ForegroundColor Green
}

Write-Host "`n=== ACTIONS REQUISES ===" -ForegroundColor Cyan
Write-Host "1. Redemarrez Windows" -ForegroundColor White
Write-Host "2. Relancez le script de chargement du driver" -ForegroundColor White

pause