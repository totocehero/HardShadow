# VERIFICATION COMPLETE POST-REBOOT
Write-Host "=== VERIFICATION COMPLETE ===" -ForegroundColor Cyan

# 1. msinfo32 automatique
Write-Host "`n[1] Verification Device Guard (WMI)..." -ForegroundColor Yellow
try {
    $dg = Get-CimInstance -ClassName Win32_DeviceGuard -Namespace root\Microsoft\Windows\DeviceGuard -ErrorAction SilentlyContinue
    Write-Host "VirtualizationBasedSecurityStatus: $($dg.VirtualizationBasedSecurityStatus)" -ForegroundColor Cyan
    Write-Host "SecurityServicesRunning: $($dg.SecurityServicesRunning -join ', ')" -ForegroundColor Cyan
    
    if ($dg.SecurityServicesRunning -contains 2) {
        Write-Host "[X] HVCI ENCORE ACTIF!" -ForegroundColor Red
    } else {
        Write-Host "[OK] HVCI inactif" -ForegroundColor Green
    }
} catch {
    Write-Host "WMI DeviceGuard non disponible (OK si VBS desactive)" -ForegroundColor Yellow
}

# 2. Registre
Write-Host "`n[2] Registre..." -ForegroundColor Yellow
$hvci = Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity" -Name "Enabled" -ErrorAction SilentlyContinue
Write-Host "HVCI Enabled: $($hvci.Enabled)" -ForegroundColor $(if ($hvci.Enabled -eq 0) { "Green" } else { "Red" })

# 3. Hypervisor
Write-Host "`n[3] Hypervisor..." -ForegroundColor Yellow
$hypervisor = bcdedit /enum | Select-String "hypervisorlaunchtype"
Write-Host "$hypervisor" -ForegroundColor Cyan

Write-Host "`n[4] Ouvrez msinfo32 et verifiez 'Securite basee sur la virtualisation'" -ForegroundColor Yellow
Write-Host "Appuyez sur une touche apres avoir verifie..." -ForegroundColor Cyan
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")

Write-Host "`nQue dit msinfo32 pour 'Securite basee sur la virtualisation'?" -ForegroundColor Yellow
Write-Host "1 = Non en cours d'execution" -ForegroundColor Green
Write-Host "2 = En cours d'execution" -ForegroundColor Red
$msinfo = Read-Host "Votre reponse (1 ou 2)"

if ($msinfo -eq "2") {
    Write-Host "`n[X] VBS ENCORE ACTIF! Il faut aller dans le BIOS" -ForegroundColor Red
} else {
    Write-Host "`n[OK] VBS desactive" -ForegroundColor Green
}