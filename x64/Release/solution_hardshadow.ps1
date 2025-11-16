# ============================================================================
# SOLUTION AUTOMATIQUE - CodeIntegrityPolicyEnforcementStatus
# ============================================================================
# Exécuter en PowerShell ADMINISTRATEUR
# ============================================================================

Write-Host "============================================================================" -ForegroundColor Cyan
Write-Host "CORRECTION CodeIntegrityPolicyEnforcement + Chargement HardShadow" -ForegroundColor Cyan
Write-Host "============================================================================" -ForegroundColor Cyan

# Vérifier admin
if (-NOT ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "ERREUR: Executez en ADMINISTRATEUR!" -ForegroundColor Red
    pause
    exit
}

# ============================================================================
# ETAPE 1 : Désactiver TOUTES les politiques CI strictes
# ============================================================================
Write-Host "`n[1/6] Desactivation des politiques Code Integrity..." -ForegroundColor Yellow

# EnforcementMode à 0 (déjà fait normalement, mais on force)
Write-Host "  - EnforcementMode..." -ForegroundColor Gray
Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\CI" -Name "EnforcementMode" -Value 0 -Force -ErrorAction SilentlyContinue

# PolicyAuditMode à 1 (mode permissif)
Write-Host "  - PolicyAuditMode..." -ForegroundColor Gray
reg add "HKLM\SYSTEM\CurrentControlSet\Control\CI\Config" /v "PolicyAuditMode" /t REG_DWORD /d 1 /f | Out-Null

# Désactiver complètement l'enforcement des politiques au niveau boot
Write-Host "  - Boot options..." -ForegroundColor Gray
bcdedit /set "{current}" loadoptions "DISABLE_INTEGRITY_CHECKS" | Out-Null
bcdedit /set "{current}" hypervisorlaunchtype off | Out-Null

# Désactiver les politiques WDAC supplémentaires
Write-Host "  - Politiques WDAC..." -ForegroundColor Gray
reg add "HKLM\SYSTEM\CurrentControlSet\Control\CI\Policy" /v "PolicyAuditMode" /t REG_DWORD /d 1 /f | Out-Null

Write-Host "OK - Politiques configurees" -ForegroundColor Green

# ============================================================================
# ETAPE 2 : Vérifier si redémarrage nécessaire
# ============================================================================
Write-Host "`n[2/6] Verification si redemarrage necessaire..." -ForegroundColor Yellow

$deviceGuard = Get-CimInstance -ClassName Win32_DeviceGuard -Namespace root\Microsoft\Windows\DeviceGuard -ErrorAction SilentlyContinue

if ($deviceGuard.CodeIntegrityPolicyEnforcementStatus -eq 1) {
    Write-Host "  CodeIntegrityPolicyEnforcementStatus toujours a 1" -ForegroundColor Red
    Write-Host "  REDEMARRAGE REQUIS pour appliquer les changements" -ForegroundColor Yellow
    
    Write-Host "`n============================================================================" -ForegroundColor Cyan
    Write-Host "REDEMARRAGE NECESSAIRE" -ForegroundColor Cyan
    Write-Host "============================================================================" -ForegroundColor Cyan
    Write-Host "`nLes modifications de Code Integrity necessitent un redemarrage." -ForegroundColor Yellow
    Write-Host "Apres le redemarrage, relancez ce script pour charger le driver." -ForegroundColor Yellow
    Write-Host "`nVoulez-vous redemarrer MAINTENANT? (O/N)" -ForegroundColor Yellow
    $reboot = Read-Host
    
    if ($reboot -eq "O" -or $reboot -eq "o") {
        Write-Host "`nRedemarrage dans 5 secondes..." -ForegroundColor Yellow
        Start-Sleep -Seconds 5
        Restart-Computer -Force
        exit
    } else {
        Write-Host "`nRedemarrez manuellement puis relancez ce script." -ForegroundColor Yellow
        pause
        exit
    }
} else {
    Write-Host "  CodeIntegrityPolicyEnforcementStatus OK (deja a 0)" -ForegroundColor Green
    Write-Host "  Pas de redemarrage necessaire, on continue..." -ForegroundColor Green
}

# ============================================================================
# ETAPE 3 : Copier le driver
# ============================================================================
Write-Host "`n[3/6] Copie du driver..." -ForegroundColor Yellow

$sourcePath = "C:\Users\Administrator\source\repos\HardShadowKdmf\x64\Release\HardShadow.sys"
$destPath = "C:\Windows\System32\drivers\HardShadow.sys"

if (Test-Path $sourcePath) {
    Copy-Item $sourcePath $destPath -Force
    Write-Host "OK - Driver copie dans System32\drivers" -ForegroundColor Green
} else {
    Write-Host "ERREUR - Fichier source introuvable!" -ForegroundColor Red
    pause
    exit
}

# ============================================================================
# ETAPE 4 : Permissions
# ============================================================================
Write-Host "`n[4/6] Configuration des permissions..." -ForegroundColor Yellow

icacls $destPath /reset | Out-Null
icacls $destPath /grant "NT AUTHORITY\SYSTEM:(F)" | Out-Null
icacls $destPath /grant "BUILTIN\Administrators:(F)" | Out-Null
icacls $destPath /setintegritylevel High | Out-Null

Write-Host "OK - Permissions configurees" -ForegroundColor Green

# ============================================================================
# ETAPE 5 : Recréer le service
# ============================================================================
Write-Host "`n[5/6] Recreation du service..." -ForegroundColor Yellow

# Arrêter et supprimer l'ancien
sc.exe stop HardShadow 2>&1 | Out-Null
Start-Sleep -Seconds 2
sc.exe delete HardShadow 2>&1 | Out-Null
Start-Sleep -Seconds 1

# Créer le nouveau
$createResult = sc.exe create HardShadow type= kernel start= demand binPath= "\SystemRoot\System32\drivers\HardShadow.sys" 2>&1

if ($LASTEXITCODE -eq 0) {
    Write-Host "OK - Service cree" -ForegroundColor Green
} else {
    Write-Host "ERREUR lors de la creation:" -ForegroundColor Red
    Write-Host $createResult -ForegroundColor Red
    pause
    exit
}

# ============================================================================
# ETAPE 6 : Démarrer le service
# ============================================================================
Write-Host "`n[6/6] Demarrage du driver..." -ForegroundColor Yellow
Start-Sleep -Seconds 1

$startResult = sc.exe start HardShadow 2>&1

if ($LASTEXITCODE -eq 0) {
    Write-Host "`n============================================================================" -ForegroundColor Green
    Write-Host "SUCCES TOTAL !!!" -ForegroundColor Green
    Write-Host "============================================================================" -ForegroundColor Green
    Write-Host "`nLe driver HardShadow est maintenant CHARGE et ACTIF!" -ForegroundColor Green
    Write-Host "`nStatut du service:" -ForegroundColor Cyan
    sc.exe query HardShadow
    
    Write-Host "`n============================================================================" -ForegroundColor Cyan
    Write-Host "PROCHAINES ETAPES" -ForegroundColor Cyan
    Write-Host "============================================================================" -ForegroundColor Cyan
    Write-Host "1. Ouvrez DebugView (en ADMINISTRATEUR)" -ForegroundColor Yellow
    Write-Host "   - Capture > Capture Kernel (cocher)" -ForegroundColor Gray
    Write-Host "   - Capture > Enable Verbose Kernel Output (cocher)" -ForegroundColor Gray
    Write-Host "   - Edit > Filter/Highlight > Include: HardShadow" -ForegroundColor Gray
    Write-Host "`n2. Vous devriez voir les logs du driver apparaitre" -ForegroundColor Yellow
    Write-Host "`n3. Testez en essayant de lancer un executable nomme 'pdf.exe'" -ForegroundColor Yellow
    Write-Host "   (il devrait etre bloque avec Access Denied)" -ForegroundColor Yellow
    
} else {
    Write-Host "`n============================================================================" -ForegroundColor Red
    Write-Host "ECHEC DU DEMARRAGE" -ForegroundColor Red
    Write-Host "============================================================================" -ForegroundColor Red
    Write-Host $startResult -ForegroundColor Red
    
    Write-Host "`nStatut du service:" -ForegroundColor Yellow
    sc.exe query HardShadow
    
    Write-Host "`nSi l'erreur persiste:" -ForegroundColor Yellow
    Write-Host "1. Un REDEMARRAGE est probablement necessaire" -ForegroundColor Cyan
    Write-Host "2. Consultez Event Viewer: eventvwr.msc" -ForegroundColor Cyan
    Write-Host "3. Verifiez que Secure Boot est bien desactive dans le BIOS" -ForegroundColor Cyan
}

Write-Host "`n"
pause