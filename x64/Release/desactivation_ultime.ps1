# ============================================================================
# DESACTIVATION ULTIME - TOUTES POLITIQUES CI
# ============================================================================
# Exécuter en PowerShell ADMINISTRATEUR
# ============================================================================

Write-Host "============================================================================" -ForegroundColor Cyan
Write-Host "DESACTIVATION ULTIME CODE INTEGRITY" -ForegroundColor Cyan
Write-Host "============================================================================" -ForegroundColor Cyan

# Vérifier admin
if (-NOT ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "ERREUR: Executez en ADMINISTRATEUR!" -ForegroundColor Red
    pause
    exit
}

Write-Host "`nCette operation va DESACTIVER TOUTES les protections Code Integrity." -ForegroundColor Yellow
Write-Host "Continuer? (O/N)" -ForegroundColor Yellow
$confirm = Read-Host

if ($confirm -ne "O" -and $confirm -ne "o") {
    exit
}

# ============================================================================
# PARTIE 1 : REGISTRES
# ============================================================================
Write-Host "`n[REGISTRES] Configuration..." -ForegroundColor Yellow

$regConfigs = @(
    @{Path="HKLM:\SYSTEM\CurrentControlSet\Control\CI"; Name="EnforcementMode"; Value=0},
    @{Path="HKLM:\SYSTEM\CurrentControlSet\Control\CI\Config"; Name="VulnerableDriverBlocklistEnable"; Value=0},
    @{Path="HKLM:\SYSTEM\CurrentControlSet\Control\CI\Config"; Name="PolicyAuditMode"; Value=1},
    @{Path="HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy"; Name="VerifiedAndReputablePolicyState"; Value=0},
    @{Path="HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy"; Name="PolicyAuditMode"; Value=1},
    @{Path="HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard"; Name="EnableVirtualizationBasedSecurity"; Value=0},
    @{Path="HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard"; Name="RequirePlatformSecurityFeatures"; Value=0},
    @{Path="HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity"; Name="Enabled"; Value=0},
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeviceGuard"; Name="EnableVirtualizationBasedSecurity"; Value=0},
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeviceGuard"; Name="RequirePlatformSecurityFeatures"; Value=0},
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeviceGuard"; Name="HypervisorEnforcedCodeIntegrity"; Value=0}
)

foreach ($config in $regConfigs) {
    if (-not (Test-Path $config.Path)) {
        New-Item -Path $config.Path -Force | Out-Null
    }
    
    try {
        New-ItemProperty -Path $config.Path -Name $config.Name -Value $config.Value -PropertyType DWORD -Force | Out-Null
        Write-Host "  OK - $($config.Path)\$($config.Name) = $($config.Value)" -ForegroundColor Green
    } catch {
        Set-ItemProperty -Path $config.Path -Name $config.Name -Value $config.Value -Force | Out-Null
        Write-Host "  OK - $($config.Path)\$($config.Name) = $($config.Value)" -ForegroundColor Green
    }
}

# ============================================================================
# PARTIE 2 : BCDEDIT
# ============================================================================
Write-Host "`n[BCDEDIT] Configuration boot..." -ForegroundColor Yellow

$bcdeditCommands = @(
    '/set "{current}" loadoptions DISABLE_INTEGRITY_CHECKS',
    '/set "{current}" nx AlwaysOff',
    '/set "{current}" hypervisorlaunchtype off',
    '/set "{current}" disableelamdrivers Yes',
    '/set testsigning on',
    '/set nointegritychecks on'
)

foreach ($cmd in $bcdeditCommands) {
    $result = cmd /c "bcdedit $cmd 2>&1"
    if ($LASTEXITCODE -eq 0 -or $result -match "successfully") {
        Write-Host "  OK - bcdedit $cmd" -ForegroundColor Green
    } else {
        Write-Host "  ?? - bcdedit $cmd (peut-etre deja configure)" -ForegroundColor Yellow
    }
}

# ============================================================================
# PARTIE 3 : SUPPRESSION DES POLITIQUES CI DEPLOYEES
# ============================================================================
Write-Host "`n[POLITIQUES] Suppression des politiques CI deployees..." -ForegroundColor Yellow

$ciPolicyPath = "$env:SystemRoot\System32\CodeIntegrity\CiPolicies\Active"
if (Test-Path $ciPolicyPath) {
    $policies = Get-ChildItem -Path $ciPolicyPath -Filter "*.cip" -ErrorAction SilentlyContinue
    if ($policies) {
        Write-Host "  Trouvé $($policies.Count) politique(s) active(s)" -ForegroundColor Yellow
        foreach ($policy in $policies) {
            try {
                Remove-Item -Path $policy.FullName -Force
                Write-Host "  OK - Supprime: $($policy.Name)" -ForegroundColor Green
            } catch {
                Write-Host "  !! - Impossible de supprimer: $($policy.Name)" -ForegroundColor Red
            }
        }
    } else {
        Write-Host "  Aucune politique deployee" -ForegroundColor Gray
    }
} else {
    Write-Host "  Dossier politiques inexistant (normal)" -ForegroundColor Gray
}

# ============================================================================
# PARTIE 4 : DESACTIVER WINDOWS DEFENDER (SI POSSIBLE)
# ============================================================================
Write-Host "`n[DEFENDER] Tentative desactivation..." -ForegroundColor Yellow

try {
    Set-MpPreference -DisableRealtimeMonitoring $true -ErrorAction Stop
    Write-Host "  OK - Protection temps reel desactivee" -ForegroundColor Green
} catch {
    Write-Host "  ?? - Impossible (peut-etre gere par GPO)" -ForegroundColor Yellow
}

# ============================================================================
# VERIFICATION
# ============================================================================
Write-Host "`n[VERIFICATION] Etat actuel..." -ForegroundColor Yellow

$deviceGuard = Get-CimInstance -ClassName Win32_DeviceGuard -Namespace root\Microsoft\Windows\DeviceGuard -ErrorAction SilentlyContinue
if ($deviceGuard) {
    Write-Host "  CodeIntegrityPolicyEnforcementStatus: $($deviceGuard.CodeIntegrityPolicyEnforcementStatus)" -ForegroundColor Gray
    Write-Host "  VirtualizationBasedSecurityStatus: $($deviceGuard.VirtualizationBasedSecurityStatus)" -ForegroundColor Gray
}

# ============================================================================
# REDEMARRAGE
# ============================================================================
Write-Host "`n============================================================================" -ForegroundColor Cyan
Write-Host "CONFIGURATION TERMINEE" -ForegroundColor Cyan
Write-Host "============================================================================" -ForegroundColor Cyan

Write-Host "`nToutes les protections Code Integrity ont ete desactivees." -ForegroundColor Green
Write-Host "Un REDEMARRAGE est OBLIGATOIRE pour appliquer les changements." -ForegroundColor Yellow

Write-Host "`nApres le redemarrage:" -ForegroundColor Yellow
Write-Host "1. Verifier que CodeIntegrityPolicyEnforcementStatus = 0" -ForegroundColor Cyan
Write-Host "2. Charger le driver avec:" -ForegroundColor Cyan
Write-Host "   sc create HardShadow type= kernel binPath= '\SystemRoot\System32\drivers\HardShadow.sys'" -ForegroundColor Gray
Write-Host "   sc start HardShadow" -ForegroundColor Gray

Write-Host "`nRedemarrer MAINTENANT? (O/N)" -ForegroundColor Yellow
$reboot = Read-Host

if ($reboot -eq "O" -or $reboot -eq "o") {
    Write-Host "`nRedemarrage..." -ForegroundColor Yellow
    Start-Sleep -Seconds 3
    Restart-Computer -Force
} else {
    Write-Host "`nRedemarrez manuellement : shutdown /r /t 0" -ForegroundColor Yellow
    pause
}