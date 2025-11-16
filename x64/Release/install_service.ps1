# Vérifier si admin
if (-NOT ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "ERREUR: Executez ce script en tant qu'administrateur!" -ForegroundColor Red
    pause
    exit
}

$driverPath = "C:\Users\Administrator\source\repos\HardShadowKdmf\x64\Release\HardShadow.sys"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Installation HardShadow Driver" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# 1. Vérifier que le fichier existe
Write-Host "`n[1/7] Verification du fichier..." -ForegroundColor Yellow
if (-not (Test-Path $driverPath)) {
    Write-Host "ERREUR: Le fichier $driverPath n'existe pas!" -ForegroundColor Red
    pause
    exit
}
Write-Host "OK - Fichier trouve" -ForegroundColor Green

# 2. Arrêter le service existant
Write-Host "`n[2/7] Arret du service existant..." -ForegroundColor Yellow
Stop-Service -Name HardShadow -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2

# 3. Supprimer le service existant
Write-Host "`n[3/7] Suppression du service existant..." -ForegroundColor Yellow
sc.exe delete HardShadow | Out-Null
Start-Sleep -Seconds 1

# 4. Désactiver Windows Defender temporairement
Write-Host "`n[4/7] Desactivation temporaire de Windows Defender..." -ForegroundColor Yellow
try {
    Set-MpPreference -DisableRealtimeMonitoring $true -ErrorAction Stop
    Write-Host "OK - Windows Defender desactive" -ForegroundColor Green
} catch {
    Write-Host "Attention: Impossible de desactiver Defender (continuez quand meme)" -ForegroundColor Yellow
}

# 5. Ajouter exclusion Defender
Write-Host "`n[5/7] Ajout exclusion Defender..." -ForegroundColor Yellow
try {
    Add-MpPreference -ExclusionPath "C:\Users\Administrator\source\repos\HardShadowKdmf\x64\Release\" -ErrorAction Stop
    Write-Host "OK - Exclusion ajoutee" -ForegroundColor Green
} catch {
    Write-Host "Attention: Impossible d'ajouter l'exclusion" -ForegroundColor Yellow
}

# 6. Corriger les permissions
Write-Host "`n[6/7] Correction des permissions..." -ForegroundColor Yellow
icacls $driverPath /grant "Administrators:F" | Out-Null
icacls $driverPath /grant "SYSTEM:F" | Out-Null
Write-Host "OK - Permissions corrigees" -ForegroundColor Green

# 7. Créer le service
Write-Host "`n[7/7] Creation et demarrage du service..." -ForegroundColor Yellow
$createResult = sc.exe create HardShadow type= kernel binPath= $driverPath
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERREUR lors de la creation du service:" -ForegroundColor Red
    Write-Host $createResult -ForegroundColor Red
    pause
    exit
}
Write-Host "OK - Service cree" -ForegroundColor Green

# 8. Démarrer le service
Start-Sleep -Seconds 1
$startResult = sc.exe start HardShadow

if ($LASTEXITCODE -eq 0) {
    Write-Host "`n========================================" -ForegroundColor Green
    Write-Host "DRIVER CHARGE AVEC SUCCES !" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Green
    Write-Host "`nStatut du service:" -ForegroundColor Cyan
    sc.exe query HardShadow
    Write-Host "`nOuvrez DebugView (en admin) pour voir les logs" -ForegroundColor Cyan
    Write-Host "Filtre: 'HardShadow'" -ForegroundColor Cyan
} else {
    Write-Host "`n========================================" -ForegroundColor Red
    Write-Host "ERREUR lors du demarrage !" -ForegroundColor Red
    Write-Host "========================================" -ForegroundColor Red
    Write-Host $startResult -ForegroundColor Red
    Write-Host "`nStatut du service:" -ForegroundColor Yellow
    sc.exe query HardShadow
    Write-Host "`nConsultez l'Event Viewer pour plus de details:" -ForegroundColor Yellow
    Write-Host "Windows Logs > System > Recherchez 'Service Control Manager'" -ForegroundColor Yellow
}

pause