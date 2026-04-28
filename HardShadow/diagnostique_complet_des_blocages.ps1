# DIAGNOSTIC ULTRA-COMPLET POST-REBOOT
# Executer en PowerShell ADMINISTRATEUR

Write-Host "=== DIAGNOSTIC ULTRA-COMPLET ===" -ForegroundColor Cyan

# 1. Memory Integrity (HVCI) - Verification approfondie
Write-Host "`n[1] Memory Integrity (HVCI) - Verification multi-points:" -ForegroundColor Yellow

# Point A : Registre
$hvciReg = Get-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity" -Name "Enabled" -ErrorAction SilentlyContinue
Write-Host "  Registre Enabled: $($hvciReg.Enabled)" -ForegroundColor $(if ($hvciReg.Enabled -eq 0) { "Green" } else { "Red" })

# Point B : WMI
try {
    $hvciStatus = Get-CimInstance -ClassName Win32_DeviceGuard -Namespace root\Microsoft\Windows\DeviceGuard -ErrorAction SilentlyContinue
    if ($hvciStatus) {
        Write-Host "  SecurityServicesRunning: $($hvciStatus.SecurityServicesRunning)" -ForegroundColor Cyan
        Write-Host "  VirtualizationBasedSecurityStatus: $($hvciStatus.VirtualizationBasedSecurityStatus)" -ForegroundColor Cyan
        
        if ($hvciStatus.SecurityServicesRunning -contains 2) {
            Write-Host "  [X] HVCI est TOUJOURS ACTIF en memoire!" -ForegroundColor Red
        } else {
            Write-Host "  [OK] HVCI inactif en memoire" -ForegroundColor Green
        }
    }
} catch {
    Write-Host "  Impossible de verifier WMI DeviceGuard" -ForegroundColor Yellow
}

# Point C : msinfo32 suggestion
Write-Host "  Verification manuelle: msinfo32 > Résumé système > Sécurité basée sur la virtualisation" -ForegroundColor Cyan

# 2. Credential Guard
Write-Host "`n[2] Credential Guard:" -ForegroundColor Yellow
$credGuard = Get-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Lsa" -Name "LsaCfgFlags" -ErrorAction SilentlyContinue
if ($credGuard -and $credGuard.LsaCfgFlags -ne 0) {
    Write-Host "  [!] ACTIVE (LsaCfgFlags: $($credGuard.LsaCfgFlags))" -ForegroundColor Yellow
    Write-Host "      Pour desactiver: Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' -Name 'LsaCfgFlags' -Value 0" -ForegroundColor Cyan
} else {
    Write-Host "  [OK] Desactive" -ForegroundColor Green
}

# 3. Device Guard
Write-Host "`n[3] Device Guard Policy:" -ForegroundColor Yellow
$dgPolicy = Get-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard" -ErrorAction SilentlyContinue
if ($dgPolicy) {
    Write-Host "  EnableVirtualizationBasedSecurity: $($dgPolicy.EnableVirtualizationBasedSecurity)" -ForegroundColor Cyan
    Write-Host "  RequirePlatformSecurityFeatures: $($dgPolicy.RequirePlatformSecurityFeatures)" -ForegroundColor Cyan
}

# 4. Code Integrity Policy
Write-Host "`n[4] Code Integrity Policies:" -ForegroundColor Yellow
$ciPolicies = Get-ChildItem "C:\Windows\System32\CodeIntegrity\SIPolicy.p7b" -ErrorAction SilentlyContinue
if ($ciPolicies) {
    Write-Host "  [!] Politique de Code Integrity detectee!" -ForegroundColor Red
    Write-Host "      Fichier: $($ciPolicies.FullName)" -ForegroundColor Yellow
} else {
    Write-Host "  [OK] Aucune politique CI detectee" -ForegroundColor Green
}

# 5. Driver Signature
Write-Host "`n[5] Signature du driver:" -ForegroundColor Yellow
$driverPath = "C:\Windows\System32\drivers\HardShadow.sys"
if (Test-Path $driverPath) {
    $sig = Get-AuthenticodeSignature $driverPath
    Write-Host "  Status: $($sig.Status)" -ForegroundColor $(if ($sig.Status -eq "Valid") { "Green" } else { "Red" })
    Write-Host "  Signer: $($sig.SignerCertificate.Subject)" -ForegroundColor Cyan
} else {
    Write-Host "  [X] Driver absent!" -ForegroundColor Red
}

# 6. Test Signing
Write-Host "`n[6] Test Signing:" -ForegroundColor Yellow
$ts = bcdedit /enum | Select-String "testsigning"
Write-Host "  $ts" -ForegroundColor Cyan

# 7. Permissions du fichier
Write-Host "`n[7] Permissions du driver:" -ForegroundColor Yellow
if (Test-Path $driverPath) {
    $acl = Get-Acl $driverPath
    Write-Host "  Proprietaire: $($acl.Owner)" -ForegroundColor Cyan
    Write-Host "  Acces SYSTEM: $(($acl.Access | Where-Object { $_.IdentityReference -like '*SYSTEM*' }).FileSystemRights)" -ForegroundColor Cyan
}

# 8. Logs evenements detailles
Write-Host "`n[8] Derniers logs kernel (tous types):" -ForegroundColor Yellow
Get-WinEvent -LogName System -MaxEvents 100 | 
    Where-Object { 
        $_.TimeCreated -gt (Get-Date).AddMinutes(-5) -and
        ($_.Message -like "*HardShadow*" -or 
         $_.Message -like "*driver*" -or 
         $_.ProviderName -eq "Microsoft-Windows-Kernel-General" -or
         $_.Id -eq 219)
    } | 
    Select-Object -First 10 |
    Format-Table TimeCreated, Id, ProviderName, Message -Wrap

# 9. Apparmor / antivirus tiers
Write-Host "`n[9] Antivirus actifs:" -ForegroundColor Yellow
Get-CimInstance -Namespace root/SecurityCenter2 -ClassName AntivirusProduct -ErrorAction SilentlyContinue | 
    Format-Table displayName, productState

Write-Host "`n=== RECOMMANDATIONS ===" -ForegroundColor Cyan
Write-Host "Si HVCI est toujours actif en memoire (SecurityServicesRunning contient 2):" -ForegroundColor Yellow
Write-Host "  1. Ouvrez 'msinfo32' et verifiez 'Securite basee sur la virtualisation'" -ForegroundColor White
Write-Host "  2. Dans le BIOS, desactivez 'Intel VT-x' ou 'AMD-V' temporairement" -ForegroundColor White
Write-Host "  3. Ou utilisez: Disable-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-Hypervisor" -ForegroundColor White

pause