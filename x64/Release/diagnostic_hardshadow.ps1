# ============================================================================
# SCRIPT DE DIAGNOSTIC COMPLET - HardShadow Driver
# ============================================================================
# Exécuter en PowerShell ADMINISTRATEUR
# ============================================================================

$ErrorActionPreference = "SilentlyContinue"

# Couleurs pour la lisibilité
function Write-Section {
    param([string]$Text)
    Write-Host "`n============================================================================" -ForegroundColor Cyan
    Write-Host $Text -ForegroundColor Cyan
    Write-Host "============================================================================" -ForegroundColor Cyan
}

function Write-Check {
    param([string]$Text, [string]$Status, [string]$Color = "Yellow")
    Write-Host "  [$Status] " -NoNewline -ForegroundColor $Color
    Write-Host $Text
}

function Write-Good {
    param([string]$Text)
    Write-Check $Text "OK" "Green"
}

function Write-Bad {
    param([string]$Text)
    Write-Check $Text "!!" "Red"
}

function Write-Warn {
    param([string]$Text)
    Write-Check $Text "??" "Yellow"
}

# Vérifier les privilèges admin
if (-NOT ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "ERREUR: Ce script doit etre execute en ADMINISTRATEUR!" -ForegroundColor Red
    pause
    exit
}

$sourcePath = "C:\Users\Administrator\source\repos\HardShadowKdmf\x64\Release\HardShadow.sys"
$destPath = "C:\Windows\System32\drivers\HardShadow.sys"
$dumpbinPath = "C:\Program Files\Microsoft Visual Studio\2022\Professional\VC\Tools\MSVC\14.44.35207\bin\Hostx64\x64\dumpbin.exe"

Write-Section "DIAGNOSTIC COMPLET - HardShadow Driver"
Write-Host "Date: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" -ForegroundColor Gray
Write-Host "Machine: $env:COMPUTERNAME" -ForegroundColor Gray
Write-Host "OS: $(Get-CimInstance Win32_OperatingSystem | Select-Object -ExpandProperty Caption)" -ForegroundColor Gray

# ============================================================================
# 1. FICHIERS ET STRUCTURE
# ============================================================================
Write-Section "1. FICHIERS ET STRUCTURE DU DRIVER"

# Fichier source
if (Test-Path $sourcePath) {
    $sourceFile = Get-Item $sourcePath
    Write-Good "Fichier source existe: $sourcePath"
    Write-Host "    Taille: $($sourceFile.Length) bytes" -ForegroundColor Gray
    Write-Host "    Modifie: $($sourceFile.LastWriteTime)" -ForegroundColor Gray
} else {
    Write-Bad "Fichier source INTROUVABLE: $sourcePath"
}

# Fichier destination
if (Test-Path $destPath) {
    $destFile = Get-Item $destPath
    Write-Good "Fichier System32 existe: $destPath"
    Write-Host "    Taille: $($destFile.Length) bytes" -ForegroundColor Gray
    Write-Host "    Modifie: $($destFile.LastWriteTime)" -ForegroundColor Gray
} else {
    Write-Warn "Fichier System32 absent (normal si pas encore copie)"
}

# Vérification dumpbin
if (Test-Path $dumpbinPath) {
    Write-Good "dumpbin.exe disponible"
    if (Test-Path $sourcePath) {
        Write-Host "`n  Analyse du fichier .sys:" -ForegroundColor Yellow
        $dumpOutput = & $dumpbinPath /headers $sourcePath 2>&1 | Select-String "FILE TYPE|machine|subsystem"
        $dumpOutput | ForEach-Object { Write-Host "    $_" -ForegroundColor Gray }
        
        if ($dumpOutput -match "EXECUTABLE") { Write-Good "Type: EXECUTABLE IMAGE" }
        if ($dumpOutput -match "8664 machine") { Write-Good "Architecture: x64" }
        if ($dumpOutput -match "1 subsystem.*Native") { 
            Write-Good "Subsystem: Native (correct pour un driver)" 
        } else {
            Write-Bad "Subsystem: PAS Native (PROBLEME!)"
        }
    }
} else {
    Write-Warn "dumpbin.exe introuvable (verification manuelle impossible)"
}

# Permissions du fichier System32
if (Test-Path $destPath) {
    Write-Host "`n  Permissions du fichier:" -ForegroundColor Yellow
    $acl = Get-Acl $destPath
    $acl.Access | ForEach-Object {
        Write-Host "    $($_.IdentityReference): $($_.FileSystemRights)" -ForegroundColor Gray
    }
}

# ============================================================================
# 2. CONFIGURATION SYSTEME - BOOT
# ============================================================================
Write-Section "2. CONFIGURATION SYSTEME - BOOT"

$bcdeditOutput = bcdedit /enum | Out-String

# Test Signing
if ($bcdeditOutput -match "testsigning\s+Yes") {
    Write-Good "Test Signing: ACTIVE"
} else {
    Write-Bad "Test Signing: DESACTIVE (requis!)"
    Write-Host "    Solution: bcdedit /set testsigning on" -ForegroundColor Yellow
}

# No Integrity Checks
if ($bcdeditOutput -match "nointegritychecks\s+Yes") {
    Write-Good "No Integrity Checks: ACTIVE"
} else {
    Write-Warn "No Integrity Checks: DESACTIVE"
    Write-Host "    Solution: bcdedit /set nointegritychecks on" -ForegroundColor Yellow
}

# Load Options
if ($bcdeditOutput -match "loadoptions.*DISABLE_INTEGRITY_CHECKS") {
    Write-Good "Load Options: DISABLE_INTEGRITY_CHECKS present"
} else {
    Write-Warn "Load Options: DISABLE_INTEGRITY_CHECKS absent"
}

# Hypervisor Launch Type
if ($bcdeditOutput -match "hypervisorlaunchtype\s+Off") {
    Write-Good "Hypervisor Launch: OFF"
} elseif ($bcdeditOutput -match "hypervisorlaunchtype\s+Auto") {
    Write-Warn "Hypervisor Launch: AUTO (peut causer des problemes)"
    Write-Host "    Solution: bcdedit /set hypervisorlaunchtype off" -ForegroundColor Yellow
}

# ============================================================================
# 3. SECURE BOOT
# ============================================================================
Write-Section "3. SECURE BOOT (UEFI)"

try {
    $secureBootEnabled = Confirm-SecureBootUEFI
    if ($secureBootEnabled) {
        Write-Bad "Secure Boot: ACTIVE (bloque les drivers non-signes!)"
        Write-Host "    Solution: Desactiver dans le BIOS/UEFI" -ForegroundColor Yellow
    } else {
        Write-Good "Secure Boot: DESACTIVE"
    }
} catch {
    Write-Warn "Secure Boot: Impossible a verifier (systeme non-UEFI ou autre)"
}

# ============================================================================
# 4. CODE INTEGRITY POLICIES
# ============================================================================
Write-Section "4. CODE INTEGRITY POLICIES"

# Politique principale
$ciPolicy = Get-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy" -ErrorAction SilentlyContinue
if ($ciPolicy) {
    Write-Host "  Politiques CI trouvees:" -ForegroundColor Yellow
    
    if ($ciPolicy.VerifiedAndReputablePolicyState -eq 0) {
        Write-Good "VerifiedAndReputablePolicyState: 0 (desactive)"
    } else {
        Write-Bad "VerifiedAndReputablePolicyState: $($ciPolicy.VerifiedAndReputablePolicyState) (BLOQUE!)"
        Write-Host "    Solution: Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy' -Name 'VerifiedAndReputablePolicyState' -Value 0" -ForegroundColor Yellow
    }
    
    Write-Host "    EmodePolicyRequired: $($ciPolicy.EmodePolicyRequired)" -ForegroundColor Gray
    Write-Host "    SkuPolicyRequired: $($ciPolicy.SkuPolicyRequired)" -ForegroundColor Gray
}

# Configuration CI
$ciConfig = Get-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\CI\Config" -ErrorAction SilentlyContinue
if ($ciConfig) {
    if ($ciConfig.VulnerableDriverBlocklistEnable -eq 0) {
        Write-Good "VulnerableDriverBlocklist: DESACTIVE"
    } else {
        Write-Warn "VulnerableDriverBlocklist: ACTIVE"
    }
    
    if ($ciConfig.PolicyAuditMode -eq 1) {
        Write-Good "PolicyAuditMode: ACTIVE (mode permissif)"
    } else {
        Write-Warn "PolicyAuditMode: DESACTIVE (mode strict)"
    }
}

# Mode Enforcement
$ciEnforcement = Get-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\CI" -Name "EnforcementMode" -ErrorAction SilentlyContinue
if ($ciEnforcement) {
    if ($ciEnforcement.EnforcementMode -eq 0) {
        Write-Good "CI EnforcementMode: 0 (permissif)"
    } else {
        Write-Bad "CI EnforcementMode: $($ciEnforcement.EnforcementMode) (strict - PROBLEME!)"
        Write-Host "    Solution: Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\CI' -Name 'EnforcementMode' -Value 0" -ForegroundColor Yellow
    }
}

# ============================================================================
# 5. DEVICE GUARD / HVCI
# ============================================================================
Write-Section "5. DEVICE GUARD / HVCI"

try {
    $deviceGuard = Get-CimInstance -ClassName Win32_DeviceGuard -Namespace root\Microsoft\Windows\DeviceGuard
    
    Write-Host "  VirtualizationBasedSecurityStatus: $($deviceGuard.VirtualizationBasedSecurityStatus)" -ForegroundColor Gray
    
    if ($deviceGuard.CodeIntegrityPolicyEnforcementStatus -eq 0) {
        Write-Good "CodeIntegrityPolicyEnforcementStatus: 0 (desactive)"
    } elseif ($deviceGuard.CodeIntegrityPolicyEnforcementStatus -eq 1) {
        Write-Bad "CodeIntegrityPolicyEnforcementStatus: 1 (ACTIVE - BLOQUE!)"
        Write-Host "    Solution: Mettre en mode Audit" -ForegroundColor Yellow
    } elseif ($deviceGuard.CodeIntegrityPolicyEnforcementStatus -eq 2) {
        Write-Warn "CodeIntegrityPolicyEnforcementStatus: 2 (Mode Audit)"
    }
    
    if ($deviceGuard.SecurityServicesRunning -contains 2) {
        Write-Bad "HVCI (Hypervisor-protected Code Integrity): ACTIVE"
        Write-Host "    Solution: reg add 'HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' /v Enabled /t REG_DWORD /d 0 /f" -ForegroundColor Yellow
    } else {
        Write-Good "HVCI: DESACTIVE"
    }
    
    Write-Host "  SecurityServicesRunning: $($deviceGuard.SecurityServicesRunning)" -ForegroundColor Gray
    Write-Host "  SecurityFeaturesEnabled: $($deviceGuard.SecurityFeaturesEnabled)" -ForegroundColor Gray
} catch {
    Write-Warn "Impossible de recuperer les informations Device Guard"
}

# ============================================================================
# 6. WINDOWS DEFENDER
# ============================================================================
Write-Section "6. WINDOWS DEFENDER"

try {
    $defenderPrefs = Get-MpPreference
    
    if ($defenderPrefs.DisableRealtimeMonitoring) {
        Write-Good "Protection temps reel: DESACTIVEE"
    } else {
        Write-Warn "Protection temps reel: ACTIVE (peut bloquer)"
        Write-Host "    Solution: Set-MpPreference -DisableRealtimeMonitoring `$true" -ForegroundColor Yellow
    }
    
    if ($defenderPrefs.ExclusionPath -contains "C:\Windows\System32\drivers\HardShadow.sys" -or 
        $defenderPrefs.ExclusionPath -contains "C:\Windows\System32\drivers\") {
        Write-Good "Exclusion driver: CONFIGUREE"
    } else {
        Write-Warn "Exclusion driver: ABSENTE"
        Write-Host "    Solution: Add-MpPreference -ExclusionPath 'C:\Windows\System32\drivers\HardShadow.sys'" -ForegroundColor Yellow
    }
} catch {
    Write-Warn "Impossible de recuperer les preferences Defender (peut-etre desactive)"
}

# ============================================================================
# 7. SERVICE HARDSHADOW
# ============================================================================
Write-Section "7. SERVICE HARDSHADOW"

$serviceInfo = sc.exe query HardShadow 2>&1 | Out-String

if ($serviceInfo -match "FAILED 1060") {
    Write-Warn "Service: N'EXISTE PAS (normal si pas encore cree)"
} else {
    Write-Good "Service: EXISTE"
    
    if ($serviceInfo -match "STATE\s+:\s+4\s+RUNNING") {
        Write-Good "Etat: RUNNING (FONCTIONNE!)"
    } elseif ($serviceInfo -match "STATE\s+:\s+1\s+STOPPED") {
        Write-Warn "Etat: STOPPED"
    }
    
    if ($serviceInfo -match "WIN32_EXIT_CODE\s+:\s+0") {
        Write-Good "Code erreur: 0 (aucune erreur)"
    } else {
        $exitCode = [regex]::Match($serviceInfo, "WIN32_EXIT_CODE\s+:\s+(\d+)").Groups[1].Value
        Write-Bad "Code erreur: $exitCode"
        
        switch ($exitCode) {
            "5" { Write-Host "    = Access Denied (probleme de permissions/politiques)" -ForegroundColor Yellow }
            "577" { Write-Host "    = Signature invalide" -ForegroundColor Yellow }
            "1275" { Write-Host "    = Driver bloque par la politique" -ForegroundColor Yellow }
        }
    }
    
    Write-Host "`n  Details du service:" -ForegroundColor Yellow
    Write-Host $serviceInfo -ForegroundColor Gray
}

# ============================================================================
# 8. EVENT VIEWER - ERREURS RECENTES
# ============================================================================
Write-Section "8. EVENT VIEWER - ERREURS SERVICE"

try {
    $serviceErrors = Get-WinEvent -FilterHashtable @{LogName='System'; Id=7000,7001,7026,7031,7034} -MaxEvents 50 | 
        Where-Object {$_.Message -match 'HardShadow'} | 
        Select-Object -First 5
    
    if ($serviceErrors) {
        Write-Bad "Erreurs de service trouvees (5 dernieres):"
        $serviceErrors | ForEach-Object {
            Write-Host "`n    [$($_.TimeCreated)] ID: $($_.Id)" -ForegroundColor Yellow
            Write-Host "    $($_.Message)" -ForegroundColor Gray
        }
    } else {
        Write-Good "Aucune erreur recente du service HardShadow"
    }
} catch {
    Write-Warn "Impossible de lire l'Event Viewer"
}

# ============================================================================
# 9. CODE INTEGRITY LOGS
# ============================================================================
Write-Section "9. CODE INTEGRITY LOGS (OPERATIONAL)"

try {
    $ciLogs = Get-WinEvent -LogName 'Microsoft-Windows-CodeIntegrity/Operational' -MaxEvents 10
    
    if ($ciLogs) {
        Write-Host "  Derniers logs Code Integrity (10):" -ForegroundColor Yellow
        $ciLogs | ForEach-Object {
            $color = if ($_.Level -eq 2) { "Red" } elseif ($_.Level -eq 3) { "Yellow" } else { "Gray" }
            Write-Host "    [$($_.TimeCreated)] $($_.Message.Split("`n")[0])" -ForegroundColor $color
        }
    } else {
        Write-Good "Aucun log Code Integrity recent"
    }
} catch {
    Write-Warn "Impossible de lire les logs Code Integrity"
}

# ============================================================================
# 10. POLITIQUES CODE INTEGRITY ACTIVES
# ============================================================================
Write-Section "10. POLITIQUES CODE INTEGRITY ACTIVES"

try {
    $activePolicies = Get-WinEvent -LogName 'Microsoft-Windows-CodeIntegrity/Operational' -MaxEvents 100 | 
        Where-Object {$_.Message -match "Refreshed and activated"} | 
        Select-Object -First 5
    
    if ($activePolicies) {
        Write-Host "  Politiques actives detectees:" -ForegroundColor Yellow
        $activePolicies | ForEach-Object {
            if ($_.Message -match "policy \{([^}]+)\} (.+?)\. id") {
                $policyId = $matches[1]
                $policyName = $matches[2]
                Write-Host "    - $policyName" -ForegroundColor Gray
                Write-Host "      ID: {$policyId}" -ForegroundColor DarkGray
            }
        }
    }
} catch {
    Write-Warn "Impossible de recuperer les politiques actives"
}

# ============================================================================
# RESUME ET RECOMMANDATIONS
# ============================================================================
Write-Section "RESUME ET RECOMMANDATIONS"

$problems = @()
$solutions = @()

# Analyse des problèmes
if (-not (Test-Path $sourcePath)) {
    $problems += "Fichier source .sys introuvable"
}

if ($bcdeditOutput -notmatch "testsigning\s+Yes") {
    $problems += "Test Signing desactive"
    $solutions += "bcdedit /set testsigning on"
}

try {
    if (Confirm-SecureBootUEFI) {
        $problems += "Secure Boot active"
        $solutions += "Desactiver Secure Boot dans le BIOS/UEFI"
    }
} catch {}

if ($ciPolicy.VerifiedAndReputablePolicyState -ne 0) {
    $problems += "Politique VerifiedAndReputable active"
    $solutions += "Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy' -Name 'VerifiedAndReputablePolicyState' -Value 0 -Force"
    $solutions += "Puis redemarrer"
}

if ($deviceGuard.CodeIntegrityPolicyEnforcementStatus -eq 1) {
    $problems += "Code Integrity en mode Enforcement strict"
    $solutions += "Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\CI' -Name 'EnforcementMode' -Value 0 -Force"
    $solutions += "reg add 'HKLM\SYSTEM\CurrentControlSet\Control\CI\Config' /v PolicyAuditMode /t REG_DWORD /d 1 /f"
    $solutions += "Puis redemarrer"
}

if ($deviceGuard.SecurityServicesRunning -contains 2) {
    $problems += "HVCI (Hypervisor-protected Code Integrity) actif"
    $solutions += "reg add 'HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' /v Enabled /t REG_DWORD /d 0 /f"
    $solutions += "Puis redemarrer"
}

# Affichage du résumé
if ($problems.Count -eq 0) {
    Write-Host "`n  " -NoNewline
    Write-Host "AUCUN PROBLEME DETECTE!" -ForegroundColor Green
    Write-Host "`n  Le driver devrait pouvoir se charger. Si ce n'est pas le cas:" -ForegroundColor Yellow
    Write-Host "    1. Copier: copy '$sourcePath' '$destPath'" -ForegroundColor Cyan
    Write-Host "    2. Creer: sc create HardShadow type= kernel binPath= '\SystemRoot\System32\drivers\HardShadow.sys'" -ForegroundColor Cyan
    Write-Host "    3. Demarrer: sc start HardShadow" -ForegroundColor Cyan
} else {
    Write-Host "`n  " -NoNewline
    Write-Host "PROBLEMES DETECTES: $($problems.Count)" -ForegroundColor Red
    
    Write-Host "`n  Liste des problemes:" -ForegroundColor Yellow
    $problems | ForEach-Object { Write-Host "    - $_" -ForegroundColor Red }
    
    Write-Host "`n  SOLUTIONS A APPLIQUER (dans l'ordre):" -ForegroundColor Yellow
    $solutions | ForEach-Object { Write-Host "    $_" -ForegroundColor Cyan }
}

# ============================================================================
# GENERATION DU RAPPORT
# ============================================================================
Write-Section "SAUVEGARDE DU RAPPORT"

$reportPath = "C:\HardShadow_Diagnostic_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"
$transcript = Start-Transcript -Path $reportPath -Force
Stop-Transcript | Out-Null

Write-Good "Rapport sauvegarde: $reportPath"

Write-Host "`n"
Write-Host "============================================================================" -ForegroundColor Cyan
Write-Host "FIN DU DIAGNOSTIC" -ForegroundColor Cyan
Write-Host "============================================================================" -ForegroundColor Cyan
pause