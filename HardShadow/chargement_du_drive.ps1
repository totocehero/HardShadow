# ============================================================================
# CHARGEMENT DU DRIVER HARDSHADOW
# ============================================================================
# Executer en PowerShell ADMINISTRATEUR
# ============================================================================

# Verification admin
if (-not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "Ce script doit etre execute en ADMINISTRATEUR!" -ForegroundColor Red
    pause
    exit
}

Write-Host "============================================================================" -ForegroundColor Cyan
Write-Host "CHARGEMENT DU DRIVER HARDSHADOW" -ForegroundColor Cyan
Write-Host "============================================================================" -ForegroundColor Cyan

$driverPath = "C:\Windows\System32\drivers\HardShadow.sys"
$serviceName = "HardShadow"

# ============================================================================
# ETAPE 1: VERIFICATIONS PREALABLES
# ============================================================================

Write-Host "`n[1/5] Verifications prealables..." -ForegroundColor Yellow

# Verifier que le driver existe
if (-not (Test-Path $driverPath)) {
    Write-Host "ERREUR: Driver introuvable a $driverPath" -ForegroundColor Red
    Write-Host "Executez d'abord le script de signature." -ForegroundColor Yellow
    pause
    exit
}
Write-Host "  [OK] Driver present" -ForegroundColor Green

# Verifier la signature
$signature = Get-AuthenticodeSignature -FilePath $driverPath
if ($signature.Status -eq "Valid") {
    Write-Host "  [OK] Driver signe (Status: Valid)" -ForegroundColor Green
    Write-Host "       Certificat: $($signature.SignerCertificate.Subject)" -ForegroundColor Cyan
} else {
    Write-Host "  [!] Signature: $($signature.Status)" -ForegroundColor Yellow
}

# Verifier Test-Signing
$testSigning = bcdedit /enum | Select-String -Pattern "testsigning.*Yes"
if ($testSigning) {
    Write-Host "  [OK] Test-Signing: Active" -ForegroundColor Green
} else {
    Write-Host "  [X] Test-Signing: Inactif" -ForegroundColor Red
    Write-Host "      Executez: bcdedit /set testsigning on" -ForegroundColor Yellow
    Write-Host "      Puis redemarrez Windows" -ForegroundColor Yellow
}

# Verifier Secure Boot
try {
    $sb = Confirm-SecureBootUEFI
    if ($sb) {
        Write-Host "  [!] Secure Boot: Active (peut bloquer le chargement)" -ForegroundColor Yellow
    } else {
        Write-Host "  [OK] Secure Boot: Desactive" -ForegroundColor Green
    }
} catch {
    Write-Host "  [OK] Secure Boot: Non supporte ou desactive" -ForegroundColor Green
}

# ============================================================================
# ETAPE 2: ARRET DU SERVICE EXISTANT
# ============================================================================

Write-Host "`n[2/5] Arret du service existant..." -ForegroundColor Yellow

$existingService = Get-Service -Name $serviceName -ErrorAction SilentlyContinue

if ($existingService) {
    if ($existingService.Status -eq "Running") {
        Write-Host "  Arret du service..." -ForegroundColor Yellow
        sc.exe stop $serviceName | Out-Null
        Start-Sleep -Seconds 2
        
        $status = (Get-Service -Name $serviceName -ErrorAction SilentlyContinue).Status
        if ($status -eq "Stopped") {
            Write-Host "  [OK] Service arrete" -ForegroundColor Green
        } else {
            Write-Host "  [!] Service toujours en cours: $status" -ForegroundColor Yellow
        }
    } else {
        Write-Host "  [OK] Service deja arrete" -ForegroundColor Green
    }
} else {
    Write-Host "  [OK] Aucun service existant" -ForegroundColor Green
}

# ============================================================================
# ETAPE 3: SUPPRESSION DU SERVICE
# ============================================================================

Write-Host "`n[3/5] Suppression du service..." -ForegroundColor Yellow

if ($existingService) {
    sc.exe delete $serviceName 2>&1 | Out-Null
    Start-Sleep -Seconds 2
    
    $stillExists = Get-Service -Name $serviceName -ErrorAction SilentlyContinue
    if (-not $stillExists) {
        Write-Host "  [OK] Service supprime" -ForegroundColor Green
    } else {
        Write-Host "  [!] Service toujours present" -ForegroundColor Yellow
    }
} else {
    Write-Host "  [OK] Rien a supprimer" -ForegroundColor Green
}

# ============================================================================
# ETAPE 4: CREATION DU SERVICE
# ============================================================================

Write-Host "`n[4/5] Creation du service..." -ForegroundColor Yellow

$createResult = sc.exe create $serviceName type= kernel binPath= "\SystemRoot\System32\drivers\HardShadow.sys" 2>&1

if ($LASTEXITCODE -eq 0) {
    Write-Host "  [OK] Service cree avec succes" -ForegroundColor Green
} else {
    Write-Host "  [X] Echec de creation: $createResult" -ForegroundColor Red
}

# ============================================================================
# ETAPE 5: DEMARRAGE DU SERVICE
# ============================================================================

Write-Host "`n[5/5] Demarrage du service..." -ForegroundColor Yellow

$startResult = sc.exe start $serviceName 2>&1

if ($LASTEXITCODE -eq 0) {
    Write-Host "`n============================================================================" -ForegroundColor Green
    Write-Host "SUCCES !!! DRIVER CHARGE !!!" -ForegroundColor Green
    Write-Host "============================================================================" -ForegroundColor Green
    
    Write-Host "`nStatut du service:" -ForegroundColor Cyan
    sc.exe query $serviceName
    
    Write-Host "`nInformations du driver:" -ForegroundColor Cyan
    Get-Service -Name $serviceName | Format-List Name, DisplayName, Status, StartType
    
} else {
    Write-Host "`n============================================================================" -ForegroundColor Red
    Write-Host "ECHEC DU CHARGEMENT" -ForegroundColor Red
    Write-Host "============================================================================" -ForegroundColor Red
    
    Write-Host "`nMessage d'erreur:" -ForegroundColor Yellow
    Write-Host $startResult -ForegroundColor Red
    
    Write-Host "`nCode d'erreur: $LASTEXITCODE" -ForegroundColor Yellow
    
    # Diagnostics detailles
    Write-Host "`n--- DIAGNOSTICS ---" -ForegroundColor Cyan
    
    # Erreur 577 = Probleme de signature
    if ($LASTEXITCODE -eq 577) {
        Write-Host "`nErreur 577: Probleme de signature digitale" -ForegroundColor Red
        Write-Host "Solutions possibles:" -ForegroundColor Yellow
        Write-Host "  1. Verifiez que le certificat est dans TrustedPublisher" -ForegroundColor White
        Write-Host "  2. Verifiez que Test-Signing est active" -ForegroundColor White
        Write-Host "  3. Redemarrez Windows apres avoir active test-signing" -ForegroundColor White
        
        # Verifier les certificats
        Write-Host "`nVerification des certificats..." -ForegroundColor Cyan
        $thumb = $signature.SignerCertificate.Thumbprint
        
        $certRoot = Get-ChildItem Cert:\LocalMachine\Root -ErrorAction SilentlyContinue | Where-Object { $_.Thumbprint -eq $thumb }
        $certTrusted = Get-ChildItem Cert:\LocalMachine\TrustedPublisher -ErrorAction SilentlyContinue | Where-Object { $_.Thumbprint -eq $thumb }
        
        if ($certRoot) {
            Write-Host "  [OK] Certificat dans Root" -ForegroundColor Green
        } else {
            Write-Host "  [X] Certificat ABSENT de Root" -ForegroundColor Red
        }
        
        if ($certTrusted) {
            Write-Host "  [OK] Certificat dans TrustedPublisher" -ForegroundColor Green
        } else {
            Write-Host "  [X] Certificat ABSENT de TrustedPublisher" -ForegroundColor Red
            Write-Host "      Executez le script d'importation du certificat" -ForegroundColor Yellow
        }
    }
    
    # Erreur 1275 = Driver deja charge
    if ($LASTEXITCODE -eq 1275) {
        Write-Host "`nErreur 1275: Le driver est peut-etre deja charge" -ForegroundColor Yellow
        Write-Host "Verifiez avec: sc.exe query $serviceName" -ForegroundColor White
    }
    
    # Logs systeme
    Write-Host "`nDerniers evenements CodeIntegrity:" -ForegroundColor Cyan
    Get-WinEvent -FilterHashtable @{
        LogName='System'
        ProviderName='Microsoft-Windows-CodeIntegrity'
        StartTime=(Get-Date).AddMinutes(-5)
    } -MaxEvents 3 -ErrorAction SilentlyContinue | Format-Table TimeCreated, Message -Wrap
    
    Write-Host "`nDerniers evenements Service Control Manager:" -ForegroundColor Cyan
    Get-WinEvent -FilterHashtable @{
        LogName='System'
        ProviderName='Service Control Manager'
        StartTime=(Get-Date).AddMinutes(-5)
    } -MaxEvents 3 -ErrorAction SilentlyContinue | 
    Where-Object { $_.Message -like "*HardShadow*" } |
    Format-Table TimeCreated, Message -Wrap
}

Write-Host "`n============================================================================" -ForegroundColor Cyan

pause