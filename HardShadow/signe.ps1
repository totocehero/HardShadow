# ============================================================================
# SIGNATURE DRIVER HARDSHADOW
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
Write-Host "SIGNATURE DU DRIVER" -ForegroundColor Cyan
Write-Host "============================================================================" -ForegroundColor Cyan

$driverPath = "C:\Windows\System32\drivers\HardShadow.sys"
$sourcePath = ".\build\HardShadow.sys"

# Copier le driver
if (-not (Test-Path $driverPath)) {
    Write-Host "`n[1/4] Copie du driver..." -ForegroundColor Yellow
    if (Test-Path $sourcePath) {
        Copy-Item $sourcePath $driverPath -Force
        Write-Host "Driver copie" -ForegroundColor Green
    } else {
        Write-Host "Erreur: $sourcePath absent" -ForegroundColor Red
        pause
        return    
    }
} else {
    Write-Host "`n[1/4] $driverPath deja existant..." -ForegroundColor Yellow
}

$certPath = ".\HardShadowCert.cer"

# Chercher un certificat existant
$existingCert = Get-ChildItem Cert:\CurrentUser\My | Where-Object { $_.Subject -eq "CN=HardShadow Test Cert" } | Sort-Object NotBefore -Descending | Select-Object -First 1

if (-not $existingCert) {
    Write-Host "`n[2/4] Creation du certificat..." -ForegroundColor Yellow
    
    # Creer le certificat avec les bonnes extensions
    $cert = New-SelfSignedCertificate -Type CodeSigningCert -Subject "CN=HardShadow Test Cert" -KeyUsage DigitalSignature -KeyAlgorithm RSA -KeyLength 2048 -CertStoreLocation "Cert:\CurrentUser\My" -NotAfter (Get-Date).AddYears(10) -TextExtension @("2.5.29.37={text}1.3.6.1.5.5.7.3.3")
    
    Write-Host "Certificat cree: $($cert.Thumbprint)" -ForegroundColor Green
    
    # Exporter le certificat
    Export-Certificate -Cert $cert -FilePath $certPath -Force | Out-Null
    Write-Host "Certificat exporte vers $certPath" -ForegroundColor Green
    
    # Importer dans Root avec gestion d'erreur
    try {
        Import-Certificate -FilePath $certPath -CertStoreLocation "Cert:\LocalMachine\Root" -ErrorAction Stop | Out-Null
        Write-Host "Certificat importe dans Root" -ForegroundColor Green
    } catch {
        Write-Host "Avertissement: Import dans Root - $($_.Exception.Message)" -ForegroundColor Yellow
    }
    
    # Importer dans TrustedPublisher
    try {
        Import-Certificate -FilePath $certPath -CertStoreLocation "Cert:\LocalMachine\TrustedPublisher" -ErrorAction Stop | Out-Null
        Write-Host "Certificat importe dans TrustedPublisher" -ForegroundColor Green
    } catch {
        Write-Host "Avertissement: Import dans TrustedPublisher - $($_.Exception.Message)" -ForegroundColor Yellow
    }
    
} else {
    Write-Host "`n[2/4] Utilisation du certificat existant..." -ForegroundColor Yellow
    $cert = $existingCert
    Write-Host "Certificat trouve: $($cert.Thumbprint)" -ForegroundColor Green
}

# Verification du certificat
if (-not $cert.HasPrivateKey) {
    Write-Host "Ce certificat n'a pas de cle privee!" -ForegroundColor Red
    pause
    return
}

Write-Host "`nVerification des proprietes du certificat:" -ForegroundColor Cyan
Write-Host "  - Subject: $($cert.Subject)"
Write-Host "  - Thumbprint: $($cert.Thumbprint)"
Write-Host "  - HasPrivateKey: $($cert.HasPrivateKey)"
Write-Host "  - NotAfter: $($cert.NotAfter)"

# Verification Code Signing (plus robuste)
$hasCodeSigning = $false
if ($cert.Extensions | Where-Object { $_.Oid.Value -eq "2.5.29.37" }) {
    $hasCodeSigning = $true
    Write-Host "  - Code Signing: OUI" -ForegroundColor Green
} else {
    Write-Host "  - Code Signing: Extension manquante" -ForegroundColor Yellow
}

# Signature du driver
Write-Host "`n[3/4] Signature du driver..." -ForegroundColor Yellow
$signature = Get-AuthenticodeSignature -FilePath $driverPath

if ($signature.Status -eq "NotSigned") {
    Write-Host "Signature en cours..." -ForegroundColor Yellow
    $signResult = Set-AuthenticodeSignature -FilePath $driverPath -Certificate $cert -TimestampServer "http://timestamp.digicert.com"
    if ($signResult.Status -eq "Valid") {
        Write-Host "Driver signe avec succes" -ForegroundColor Green
    } else {
        Write-Host "Echec de la signature: $($signResult.Status)" -ForegroundColor Red
    }
} else {
    Write-Host "Driver deja signe (Status: $($signature.Status))" -ForegroundColor Yellow
}

# Verification finale de la signature
$signature = Get-AuthenticodeSignature -FilePath $driverPath
Write-Host "`nStatut de la signature: $($signature.Status)" -ForegroundColor Cyan

if ($signature.Status -eq "Valid") {
    Write-Host "Signature VALIDE" -ForegroundColor Green
} else {
    Write-Host "Signature: $($signature.Status)" -ForegroundColor Yellow
}

# Diagnostics
Write-Host "`n============================================================================" -ForegroundColor Cyan
Write-Host "DIAGNOSTICS" -ForegroundColor Cyan
Write-Host "============================================================================" -ForegroundColor Cyan

$thumb = $signature.SignerCertificate.Thumbprint
Write-Host "`nThumbprint du certificat signataire: $thumb" -ForegroundColor Yellow

# Test chargement
Write-Host "`n[4/4] Test de chargement du driver..." -ForegroundColor Yellow
sc.exe delete HardShadow 2>&1 | Out-Null
Start-Sleep -Seconds 2
sc.exe create HardShadow type= kernel binPath= "\SystemRoot\System32\drivers\HardShadow.sys" | Out-Null

$result = sc.exe start HardShadow 2>&1

if ($LASTEXITCODE -eq 0) {
    Write-Host "`nSUCCES !!! Driver charge !" -ForegroundColor Green
    sc.exe query HardShadow
} else {
    Write-Host "`nECHEC du chargement:" -ForegroundColor Red
    Write-Host $result -ForegroundColor Red
    
    Write-Host "`nVerifications supplementaires:" -ForegroundColor Yellow
    Write-Host "1. Test-signing active?"
    bcdedit /enum | Select-String -Pattern "testsigning"
    
    Write-Host "`n2. Secure Boot?"
    try { 
        $sb = Confirm-SecureBootUEFI
        Write-Host "Secure Boot: $sb"
    } catch { 
        Write-Host "Secure Boot: Non disponible ou desactive"
    }
}

pause