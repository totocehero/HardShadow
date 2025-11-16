# IMPORTATION AUTOMATIQUE DU CERTIFICAT
# Executer en PowerShell ADMINISTRATEUR

Write-Host "`n=== IMPORTATION DU CERTIFICAT DANS TRUSTEDPUBLISHER ===" -ForegroundColor Cyan

# Recuperation automatique du certificat
Write-Host "`n[1/4] Recherche du certificat..." -ForegroundColor Yellow

$cert = Get-ChildItem Cert:\CurrentUser\My | 
    Where-Object { $_.Subject -eq "CN=HardShadow Test Cert" } | 
    Sort-Object NotBefore -Descending | 
    Select-Object -First 1

if (-not $cert) {
    Write-Host "ERREUR: Certificat 'HardShadow Test Cert' introuvable dans CurrentUser\My" -ForegroundColor Red
    Write-Host "Executez d'abord le script de signature." -ForegroundColor Yellow
    pause
    exit
}

$thumb = $cert.Thumbprint
Write-Host "Certificat trouve:" -ForegroundColor Green
Write-Host "  - Subject: $($cert.Subject)" -ForegroundColor Cyan
Write-Host "  - Thumbprint: $thumb" -ForegroundColor Cyan
Write-Host "  - Expiration: $($cert.NotAfter)" -ForegroundColor Cyan

# Importer dans Root
Write-Host "`n[2/4] Import dans LocalMachine\Root..." -ForegroundColor Yellow
try {
    $storeRoot = New-Object System.Security.Cryptography.X509Certificates.X509Store("Root", "LocalMachine")
    $storeRoot.Open("ReadWrite")
    
    $existing = $storeRoot.Certificates | Where-Object { $_.Thumbprint -eq $thumb }
    if (-not $existing) {
        $storeRoot.Add($cert)
        Write-Host "SUCCES: Certificat ajoute dans Root" -ForegroundColor Green
    } else {
        Write-Host "INFO: Certificat deja present dans Root" -ForegroundColor Green
    }
    
    $storeRoot.Close()
} catch {
    Write-Host "ECHEC: $($_.Exception.Message)" -ForegroundColor Red
}

# Importer dans TrustedPublisher
Write-Host "`n[3/4] Import dans LocalMachine\TrustedPublisher..." -ForegroundColor Yellow
try {
    $storeTrusted = New-Object System.Security.Cryptography.X509Certificates.X509Store("TrustedPublisher", "LocalMachine")
    $storeTrusted.Open("ReadWrite")
    
    $existing = $storeTrusted.Certificates | Where-Object { $_.Thumbprint -eq $thumb }
    if (-not $existing) {
        $storeTrusted.Add($cert)
        Write-Host "SUCCES: Certificat ajoute dans TrustedPublisher" -ForegroundColor Green
    } else {
        Write-Host "INFO: Certificat deja present dans TrustedPublisher" -ForegroundColor Green
    }
    
    $storeTrusted.Close()
} catch {
    Write-Host "ECHEC: $($_.Exception.Message)" -ForegroundColor Red
}

# Verification finale
Write-Host "`n[4/4] Verification..." -ForegroundColor Yellow

$certRoot = Get-ChildItem Cert:\LocalMachine\Root | Where-Object { $_.Thumbprint -eq $thumb }
$certTrusted = Get-ChildItem Cert:\LocalMachine\TrustedPublisher | Where-Object { $_.Thumbprint -eq $thumb }

Write-Host "`n=== ETAT FINAL ===" -ForegroundColor Cyan

if ($certRoot) {
    Write-Host "[OK] LocalMachine\Root: PRESENT" -ForegroundColor Green
} else {
    Write-Host "[X] LocalMachine\Root: ABSENT" -ForegroundColor Red
}

if ($certTrusted) {
    Write-Host "[OK] LocalMachine\TrustedPublisher: PRESENT" -ForegroundColor Green
} else {
    Write-Host "[X] LocalMachine\TrustedPublisher: ABSENT" -ForegroundColor Red
}

if ($certRoot -and $certTrusted) {
    Write-Host "`nTOUT EST OK! Le driver peut maintenant etre charge." -ForegroundColor Green
} else {
    Write-Host "`nATTENTION: Configuration incomplete" -ForegroundColor Red
}

pause