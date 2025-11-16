# ============================================================================
# SOLUTION FINALE HARDSHADOW - Avec redémarrage automatique
# ============================================================================
# Exécuter en PowerShell ADMINISTRATEUR
# ============================================================================

param(
    [switch]$PostReboot
)

$ErrorActionPreference = "SilentlyContinue"

Write-Host "============================================================================" -ForegroundColor Cyan
Write-Host "SOLUTION FINALE - HardShadow Driver" -ForegroundColor Cyan
Write-Host "============================================================================" -ForegroundColor Cyan

# Vérifier admin
if (-NOT ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "ERREUR: Executez en ADMINISTRATEUR!" -ForegroundColor Red
    pause
    exit
}

$scriptPath = $MyInvocation.MyCommand.Path

# ============================================================================
# PHASE 1 : AVANT REDEMARRAGE
# ============================================================================
if (-not $PostReboot) {
    Write-Host "`nPHASE 1 : Configuration des politiques Code Integrity" -ForegroundColor Yellow
    Write-Host "============================================================================" -ForegroundColor Cyan
    
    # Vérifier l'état actuel
    $deviceGuard = Get-CimInstance -ClassName Win32_DeviceGuard -Namespace root\Microsoft\Windows\DeviceGuard
    
    if ($deviceGuard.CodeIntegrityPolicyEnforcementStatus -eq 1) {
        Write-Host "`n[!] CodeIntegrityPolicyEnforcementStatus est a 1 (BLOQUE)" -ForegroundColor Red
        Write-Host "[!] Configuration des registres et preparation du redemarrage..." -ForegroundColor Yellow
        
        # Désactiver TOUTES les politiques CI
        Write-Host "`n[1/5] Desactivation EnforcementMode..." -ForegroundColor Yellow
        Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\CI" -Name "EnforcementMode" -Value 0 -Force
        
        Write-Host "[2/5] Activation PolicyAuditMode (Config)..." -ForegroundColor Yellow
        if (-not (Test-Path "HKLM:\SYSTEM\CurrentControlSet\Control\CI\Config")) {
            New-Item -Path "HKLM:\SYSTEM\CurrentControlSet\Control\CI\Config" -Force | Out-Null
        }
        New-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\CI\Config" -Name "PolicyAuditMode" -Value 1 -PropertyType DWORD -Force | Out-Null
        
        Write-Host "[3/5] Activation PolicyAuditMode (Policy)..." -ForegroundColor Yellow
        New-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy" -Name "PolicyAuditMode" -Value 1 -PropertyType DWORD -Force | Out-Null
        
        Write-Host "[4/5] Configuration boot options..." -ForegroundColor Yellow
        bcdedit /set "{current}" loadoptions "DISABLE_INTEGRITY_CHECKS" | Out-Null
        bcdedit /set "{current}" hypervisorlaunchtype off | Out-Null
        
        Write-Host "[5/5] Configuration du script post-reboot..." -ForegroundColor Yellow
        
        # Créer une tâche planifiée pour relancer le script après reboot
        $action = New-ScheduledTaskAction -Execute "PowerShell.exe" -Argument "-ExecutionPolicy Bypass -NoProfile -File `"$scriptPath`" -PostReboot"
        $trigger = New-ScheduledTaskTrigger -AtLogOn
        $principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest
        $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
        
        Unregister-ScheduledTask -TaskName "HardShadowPostReboot" -Confirm:$false -ErrorAction SilentlyContinue
        Register-ScheduledTask -TaskName "HardShadowPostReboot" -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force | Out-Null
        
        Write-Host "`nOK - Tout est configure!" -ForegroundColor Green
        
        Write-Host "`n============================================================================" -ForegroundColor Cyan
        Write-Host "REDEMARRAGE REQUIS" -ForegroundColor Cyan
        Write-Host "============================================================================" -ForegroundColor Cyan
        Write-Host "`nLe systeme doit redemarrer pour appliquer les changements CI." -ForegroundColor Yellow
        Write-Host "Apres le redemarrage, ce script se relancera automatiquement" -ForegroundColor Yellow
        Write-Host "pour charger le driver HardShadow." -ForegroundColor Yellow
        
        Write-Host "`nRedemarrer MAINTENANT? (O/N)" -ForegroundColor Yellow
        $reboot = Read-Host
        
        if ($reboot -eq "O" -or $reboot -eq "o") {
            Write-Host "`nRedemarrage dans 5 secondes..." -ForegroundColor Yellow
            Start-Sleep -Seconds 5
            Restart-Computer -Force
        } else {
            Write-Host "`nRedemarrez manuellement." -ForegroundColor Yellow
            Write-Host "Le script se lancera automatiquement apres le reboot." -ForegroundColor Yellow
            pause
        }
        exit
    } else {
        Write-Host "`n[OK] CodeIntegrityPolicyEnforcementStatus deja a 0!" -ForegroundColor Green
        Write-Host "On peut charger le driver directement..." -ForegroundColor Green
        # Continue vers la phase 2
    }
}

# ============================================================================
# PHASE 2 : APRES REDEMARRAGE - Chargement du driver
# ============================================================================
Write-Host "`nPHASE 2 : Chargement du driver HardShadow" -ForegroundColor Yellow
Write-Host "============================================================================" -ForegroundColor Cyan

# Supprimer la tâche planifiée
Unregister-ScheduledTask -TaskName "HardShadowPostReboot" -Confirm:$false -ErrorAction SilentlyContinue

# Vérifier que CI est bien en mode permissif maintenant
$deviceGuard = Get-CimInstance -ClassName Win32_DeviceGuard -Namespace root\Microsoft\Windows\DeviceGuard

Write-Host "`n[Verification] CodeIntegrityPolicyEnforcementStatus = $($deviceGuard.CodeIntegrityPolicyEnforcementStatus)" -ForegroundColor Gray

if ($deviceGuard.CodeIntegrityPolicyEnforcementStatus -eq 1) {
    Write-Host "`n[ERREUR] CodeIntegrityPolicyEnforcementStatus toujours a 1!" -ForegroundColor Red
    Write-Host "Le redemarrage n'a pas suffi." -ForegroundColor Red
    Write-Host "`nDernieres options:" -ForegroundColor Yellow
    Write-Host "1. Verifier que Secure Boot est DESACTIVE dans le BIOS" -ForegroundColor Cyan
    Write-Host "2. Essayer de demarrer en Safe Mode" -ForegroundColor Cyan
    Write-Host "3. Signer le driver avec un certificat" -ForegroundColor Cyan
    pause
    exit
}

Write-Host "[OK] Code Integrity est maintenant en mode permissif!" -ForegroundColor Green

# Copier le driver
Write-Host "`n[1/4] Copie du driver..." -ForegroundColor Yellow
$sourcePath = "C:\Users\Administrator\source\repos\HardShadowKdmf\x64\Release\HardShadow.sys"
$destPath = "C:\Windows\System32\drivers\HardShadow.sys"

if (Test-Path $sourcePath) {
    Copy-Item $sourcePath $destPath -Force
    Write-Host "OK - Driver copie" -ForegroundColor Green
} else {
    Write-Host "ERREUR - Fichier source introuvable!" -ForegroundColor Red
    pause
    exit
}

# Permissions
Write-Host "`n[2/4] Configuration permissions..." -ForegroundColor Yellow
icacls $destPath /reset | Out-Null
icacls $destPath /grant "NT AUTHORITY\SYSTEM:(F)" | Out-Null
icacls $destPath /grant "BUILTIN\Administrators:(F)" | Out-Null
Write-Host "OK - Permissions OK" -ForegroundColor Green

# Recréer le service
Write-Host "`n[3/4] Recreation du service..." -ForegroundColor Yellow
sc.exe stop HardShadow 2>&1 | Out-Null
Start-Sleep -Seconds 2
sc.exe delete HardShadow 2>&1 | Out-Null
Start-Sleep -Seconds 1
sc.exe create HardShadow type= kernel start= demand binPath= "\SystemRoot\System32\drivers\HardShadow.sys" | Out-Null
Write-Host "OK - Service cree" -ForegroundColor Green

# Démarrer
Write-Host "`n[4/4] Demarrage du driver..." -ForegroundColor Yellow
$startResult = sc.exe start HardShadow 2>&1

if ($LASTEXITCODE -eq 0) {
    Write-Host "`n============================================================================" -ForegroundColor Green
    Write-Host "    SUCCES !!! LE DRIVER EST CHARGE !!!" -ForegroundColor Green
    Write-Host "============================================================================" -ForegroundColor Green
    
    Write-Host "`nStatut:" -ForegroundColor Cyan
    sc.exe query HardShadow
    
    Write-Host "`n============================================================================" -ForegroundColor Cyan
    Write-Host "PROCHAINES ETAPES" -ForegroundColor Cyan
    Write-Host "============================================================================" -ForegroundColor Cyan
    Write-Host "`n1. Telechargez DebugView:" -ForegroundColor Yellow
    Write-Host "   https://live.sysinternals.com/Dbgview.exe" -ForegroundColor Gray
    
    Write-Host "`n2. Lancez DebugView EN ADMINISTRATEUR" -ForegroundColor Yellow
    Write-Host "   - Capture > Capture Kernel (cocher)" -ForegroundColor Gray
    Write-Host "   - Capture > Enable Verbose Kernel Output (cocher)" -ForegroundColor Gray
    Write-Host "   - Edit > Filter > Include: HardShadow" -ForegroundColor Gray
    
    Write-Host "`n3. Vous devriez voir apparaitre:" -ForegroundColor Yellow
    Write-Host "   [HardShadow] ################################################" -ForegroundColor Gray
    Write-Host "   [HardShadow] ###   DEMARRAGE DU DRIVER HARDSHADOW       ###" -ForegroundColor Gray
    Write-Host "   [HardShadow] ################################################" -ForegroundColor Gray
    
    Write-Host "`n4. Pour tester le blocage:" -ForegroundColor Yellow
    Write-Host "   Renommez n'importe quel .exe en 'pdf.exe' et essayez de le lancer" -ForegroundColor Gray
    Write-Host "   Il devrait etre bloque avec 'Access Denied'" -ForegroundColor Gray
    
} else {
    Write-Host "`n============================================================================" -ForegroundColor Red
    Write-Host "ECHEC DU DEMARRAGE" -ForegroundColor Red
    Write-Host "============================================================================" -ForegroundColor Red
    Write-Host $startResult -ForegroundColor Red
    sc.exe query HardShadow
}

Write-Host "`n"
pause