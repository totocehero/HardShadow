# ============================================================================
# REINSTALLATION COMPLETE DU DRIVER HARDSHADOW
# ============================================================================
# Executer en PowerShell ADMINISTRATEUR
# ============================================================================

if (-not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "Ce script doit etre execute en ADMINISTRATEUR!" -ForegroundColor Red
    pause
    exit
}

Write-Host "============================================================================" -ForegroundColor Cyan
Write-Host "REINSTALLATION COMPLETE DU DRIVER HARDSHADOW" -ForegroundColor Cyan
Write-Host "============================================================================" -ForegroundColor Cyan

$driverPath = "C:\Windows\System32\drivers\HardShadow.sys"
$sourcePath = ".\build\HardShadow.sys"
$serviceName = "HardShadow"

# ============================================================================
# ETAPE 1: VERIFICATION DU FICHIER SOURCE
# ============================================================================

Write-Host "`n[1/7] Verification du fichier source..." -ForegroundColor Yellow

if (-not (Test-Path $sourcePath)) {
    Write-Host "ERREUR: $sourcePath introuvable!" -ForegroundColor Red
    Write-Host "Compilez d'abord votre driver." -ForegroundColor Yellow
    pause
    exit
}

$sourceHash = Get-FileHash $sourcePath -Algorithm SHA256
Write-Host "Fichier source present" -ForegroundColor Green
Write-Host "Hash: $($sourceHash.Hash)" -ForegroundColor Cyan

# ============================================================================
# ETAPE 2: ARRET ET SUPPRESSION DU SERVICE
# ============================================================================

Write-Host "`n[2/7] Arret et suppression du service existant..." -ForegroundColor Yellow

sc.exe stop $serviceName 2>&1 | Out-Null
Start-Sleep -Seconds 2
sc.exe delete $serviceName 2>&1 | Out-Null
Start-Sleep -Seconds 2

Write-Host "Service nettoye" -ForegroundColor Green

# ============================================================================
# ETAPE 3: SUPPRESSION DE L'ANCIEN DRIVER
# ============================================================================

Write-Host "`n[3/7] Suppression de l'ancien driver..." -ForegroundColor Yellow

if (Test-Path $driverPath) {
    try {
        takeown /F $driverPath /A 2>&1 | Out-Null
        icacls $driverPath /grant "BUILTIN\Administrators:(F)" /C 2>&1 | Out-Null
        Remove-Item $driverPath -Force -ErrorAction Stop
        Write-Host "Ancien driver supprime" -ForegroundColor Green
    } catch {
        Write-Host "Erreur lors de la suppression: $($_.Exception.Message)" -ForegroundColor Red
        Write-Host "Tentative de remplacement direct..." -ForegroundColor Yellow
    }
}

# ============================================================================
# ETAPE 4: COPIE DU NOUVEAU DRIVER
# ============================================================================

Write-Host "`n[4/7] Copie du nouveau driver..." -ForegroundColor Yellow

Copy-Item $sourcePath $driverPath -Force

if (Test-Path $driverPath) {
    $newHash = Get-FileHash $driverPath -Algorithm SHA256
    Write-Host "Driver copie avec succes" -ForegroundColor Green
    Write-Host "Hash: $($newHash.Hash)" -ForegroundColor Cyan
    
    if ($newHash.Hash -eq $sourceHash.Hash) {
        Write-Host "[OK] Les fichiers correspondent!" -ForegroundColor Green
    } else {
        Write-Host "[!] ATTENTION: Les hashes ne correspondent pas!" -ForegroundColor Red
    }
} else {
    Write-Host "ERREUR: Echec de la copie!" -ForegroundColor Red
    pause
    exit
}

# ============================================================================
# ETAPE 5: SIGNATURE DU DRIVER
# ============================================================================

Write-Host "`n[5/7] Signature du driver..." -ForegroundColor Yellow

$cert = Get-ChildItem Cert:\CurrentUser\My | Where-Object { $_.Subject -eq "CN=HardShadow Test Cert" } | Sort-Object NotBefore -Descending | Select-Object -First 1

if (-not $cert) {
    Write-Host "ERREUR: Certificat introuvable!" -ForegroundColor Red
    Write-Host "Executez d'abord le script de signature." -ForegroundColor Yellow
    pause
    exit
}

Write-Host "Certificat trouve: $($cert.Thumbprint)" -ForegroundColor Green

$signResult = Set-AuthenticodeSignature -FilePath $driverPath -Certificate $cert

if ($signResult.Status -eq "Valid") {
    Write-Host "Driver signe avec succes!" -ForegroundColor Green
} else {
    Write-Host "Status de signature: $($signResult.Status)" -ForegroundColor Yellow
}

# ============================================================================
# ETAPE 6: CONFIGURATION DES PERMISSIONS ET DEFENDER
# ============================================================================

Write-Host "`n[6/7] Configuration de la securite..." -ForegroundColor Yellow

takeown /F $driverPath /A 2>&1 | Out-Null
icacls $driverPath /grant "NT AUTHORITY\SYSTEM:(F)" /C 2>&1 | Out-Null
icacls $driverPath /grant "BUILTIN\Administrators:(F)" /C 2>&1 | Out-Null
Write-Host "Permissions du fichier configurees" -ForegroundColor Green

Write-Host "Desactivation de Windows Defender..." -ForegroundColor Yellow
try {
    Set-MpPreference -DisableRealtimeMonitoring $true -ErrorAction Stop
    Write-Host "Windows Defender desactive" -ForegroundColor Green
} catch {
    Write-Host "Impossible de desactiver Defender automatiquement" -ForegroundColor Yellow
    Write-Host "Desactivez-le manuellement dans Securite Windows" -ForegroundColor Yellow
    Write-Host "Appuyez sur une touche une fois fait..." -ForegroundColor Cyan
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

Add-MpPreference -ExclusionPath $driverPath -ErrorAction SilentlyContinue
Write-Host "Exception ajoutee dans Defender" -ForegroundColor Green

# ============================================================================
# ETAPE 7: CREATION ET DEMARRAGE DU SERVICE
# ============================================================================

Write-Host "`n[7/7] Creation et demarrage du service..." -ForegroundColor Yellow

$createResult = sc.exe create $serviceName type= kernel binPath= "\SystemRoot\System32\drivers\HardShadow.sys" 2>&1

if ($LASTEXITCODE -ne 0) {
    Write-Host "ERREUR creation service: $createResult" -ForegroundColor Red
    pause
    exit
}

Write-Host "Service cree" -ForegroundColor Green

$sddl = "D:(A;;CCLCSWRPWPDTLOCRRC;;;SY)(A;;CCDCLCSWRPWPDTLOCRSDRCWDWO;;;BA)(A;;CCLCSWLOCRRC;;;IU)(A;;CCLCSWLOCRRC;;;SU)"
sc.exe sdset $serviceName $sddl 2>&1 | Out-Null

Write-Host "Demarrage du driver..." -ForegroundColor Yellow
$result = sc.exe start $serviceName 2>&1

if ($LASTEXITCODE -eq 0) {
    Write-Host "`n============================================================================" -ForegroundColor Green
    Write-Host "          SUCCES !!! DRIVER CHARGE ET FONCTIONNEL !!!" -ForegroundColor Green
    Write-Host "============================================================================" -ForegroundColor Green
    
    Write-Host "`nStatut du service:" -ForegroundColor Cyan
    sc.exe query $serviceName
    
    Write-Host "`nInformations:" -ForegroundColor Cyan
    Get-Service -Name $serviceName | Format-List Name, Status, StartType
    
    Write-Host "`nPour reactiver Windows Defender plus tard:" -ForegroundColor Yellow
    Write-Host "Set-MpPreference -DisableRealtimeMonitoring `$false" -ForegroundColor White
    
} else {
    Write-Host "`n============================================================================" -ForegroundColor Red
    Write-Host "ECHEC DU DEMARRAGE - Code erreur: $LASTEXITCODE" -ForegroundColor Red
    Write-Host "============================================================================" -ForegroundColor Red
    Write-Host $result -ForegroundColor Red
    
    if ($LASTEXITCODE -eq 5) {
        Write-Host "`nErreur 5 = Acces refuse" -ForegroundColor Yellow
        Write-Host "Solutions:" -ForegroundColor Yellow
        Write-Host "1. Desactivez COMPLETEMENT Windows Defender" -ForegroundColor White
        Write-Host "2. Desactivez tout antivirus tiers" -ForegroundColor White
        Write-Host "3. Redemarrez Windows" -ForegroundColor White
    }
    
    if ($LASTEXITCODE -eq 577) {
        Write-Host "`nErreur 577 = Signature invalide" -ForegroundColor Yellow
        Write-Host "REDEMARREZ Windows" -ForegroundColor White
    }
    
    if ($LASTEXITCODE -eq 1058) {
        Write-Host "`nErreur 1058 = Service desactive" -ForegroundColor Yellow
        Write-Host "sc.exe config $serviceName start= demand" -ForegroundColor White
    }
}

Write-Host "`n============================================================================" -ForegroundColor Cyan

pause