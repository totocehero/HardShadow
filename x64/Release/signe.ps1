# ============================================================================
# SIGNATURE DRIVER HARDSHADOW
# ============================================================================
# Exécuter en PowerShell ADMINISTRATEUR
# ============================================================================

Write-Host "============================================================================" -ForegroundColor Cyan
Write-Host "SIGNATURE DU DRIVER" -ForegroundColor Cyan
Write-Host "============================================================================" -ForegroundColor Cyan

$driverPath = "C:\Windows\System32\drivers\HardShadow.sys"
$sourcePath = "C:\Users\Administrator\source\repos\HardShadowKdmf\x64\Release\HardShadow.sys"

# Copier le driver
if (Test-Path $sourcePath) {
    Copy-Item $sourcePath $driverPath -Force
    Write-Host "Driver copie" -ForegroundColor Green
}

Write-Host "`n[1/4] Creation certificat..." -ForegroundColor Yellow
$cert = New-SelfSignedCertificate `
    -Type CodeSigning `
    -Subject "CN=HardShadow Test Cert" `
    -KeyUsage DigitalSignature `
    -CertStoreLocation "Cert:\CurrentUser\My" `
    -NotAfter (Get-Date).AddYears(10)

Write-Host "[2/4] Installation certificat..." -ForegroundColor Yellow
$certPath = "C:\HardShadowCert.cer"
Export-Certificate -Cert $cert -FilePath $certPath | Out-Null
Import-Certificate -FilePath $certPath -CertStoreLocation "Cert:\LocalMachine\Root" | Out-Null
Import-Certificate -FilePath $certPath -CertStoreLocation "Cert:\LocalMachine\TrustedPublisher" | Out-Null

Write-Host "[3/4] Signature du driver..." -ForegroundColor Yellow
Set-AuthenticodeSignature -FilePath $driverPath -Certificate $cert -TimestampServer "http://timestamp.digicert.com"

Write-Host "[4/4] Test de chargement..." -ForegroundColor Yellow
sc.exe delete HardShadow 2>&1 | Out-Null
Start-Sleep -Seconds 2
sc.exe create HardShadow type= kernel binPath= "\SystemRoot\System32\drivers\HardShadow.sys" | Out-Null
$result = sc.exe start HardShadow 2>&1

if ($LASTEXITCODE -eq 0) {
    Write-Host "`nSUCCES !!! Driver charge!" -ForegroundColor Green
    sc.exe query HardShadow
} else {
    Write-Host "`nECHEC: $result" -ForegroundColor Red
    Write-Host "La signature ne suffit pas. Passez a l'Option 2." -ForegroundColor Yellow
}
pause