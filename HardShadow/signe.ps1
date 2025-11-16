# ============================================================================
# SIGNATURE DRIVER HARDSHADOW
# ============================================================================
# Exécuter en PowerShell ADMINISTRATEUR
# ============================================================================

Write-Host "============================================================================" -ForegroundColor Cyan
Write-Host "SIGNATURE DU DRIVER" -ForegroundColor Cyan
Write-Host "============================================================================" -ForegroundColor Cyan

$driverPath = "C:\Windows\System32\drivers\HardShadow.sys"
$sourcePath = ".\build\HardShadow.sys"

# Copier le driver
if (-not (Test-Path $driverPath)) {
	Write-Host "`n[1/4] copie du drivers ..." -ForegroundColor Yellow
	if (Test-Path $sourcePath) {
		Copy-Item $sourcePath $driverPath -Force
		Write-Host "Driver copie" -ForegroundColor Green
	}else{
		Write-Host "❌ $sourcePath absent "
		return	
	}
}else{
	Write-Host "`n[1/4] $driverPath déjà existant  ..." -ForegroundColor Yellow
}
$certPath = ".\HardShadowCert.cer"
$cert = Get-PfxCertificate -FilePath $certPath	


if (-not (Test-Path $certPath)) {
	Write-Host "`n[2/4] Creation certificat..." -ForegroundColor Yellow
	$cert = New-SelfSignedCertificate `
			-Type CodeSigning `
			-Subject "CN=HardShadow Test Cert" `
			-KeyUsage DigitalSignature `
			-CertStoreLocation "Cert:\CurrentUser\My" `
			-NotAfter (Get-Date).AddYears(10)
	Export-Certificate -Cert $cert -FilePath $certPath | Out-Null
	Import-Certificate -FilePath $certPath -CertStoreLocation "Cert:\LocalMachine\Root" | Out-Null
	Import-Certificate -FilePath $certPath -CertStoreLocation "Cert:\LocalMachine\TrustedPublisher" | Out-Null
}else{
	Write-Host "`n[2/4] récupération du  certificat..." -ForegroundColor Yellow
	$cert = Get-ChildItem Cert:\CurrentUser\My |
        Where-Object { $_.Subject -eq "CN=HardShadow Test Cert" } |
        Sort-Object NotBefore -Descending |
        Select-Object -First 1
}

if (-not $cert.HasPrivateKey) {
    Write-Host "❌ Ce certificat ne peut pas signer."
    return
}

if ($cert.EnhancedKeyUsageList.FriendlyName -notcontains "Code Signing") {
    Write-Host "❌ Le certificat n'est pas un certificat de signature de code."
    return
}else{
	Write-Host "Le certificat est bien un certificat de signature de code."
}


$signature = Get-AuthenticodeSignature -FilePath $driverPath
if ($signature.Status -eq "NotSigned") {
	Write-Host "n[3/4] Signature du driver..." -ForegroundColor Yellow
	Set-AuthenticodeSignature -FilePath $driverPath -Certificate $cert -TimestampServer "http://timestamp.digicert.com"
}else{
	Write-Host "n[3/4] driver déjà signé ..." -ForegroundColor Yellow
}

$signature = Get-AuthenticodeSignature -FilePath $driverPath
if ( ($signature.Status -eq "Valid") -and ($signature.SignerCertificate.Thumbprint -eq $cert.Thumbprint) ) {
    Write-Host "`nLe driver est déjà signé avec le bon certificat." -ForegroundColor Yellow
} else {
    Write-Host "`nLe driver n'est pas signé avec le bon certificat ou pas du tout." -ForegroundColor Red
}



# Récupérer le thumbprint du certificat utilisé pour signer
$thumb = (Get-AuthenticodeSignature C:\Windows\System32\drivers\HardShadow.sys).SignerCertificate.Thumbprint

Write-Host "Thumbprint du certificat signataire : $thumb" -ForegroundColor Cyan

# Vérifier dans TrustedPublisher
Write-Host "`n--- TrustedPublisher (Local Machine) ---" -ForegroundColor Yellow
Get-ChildItem Cert:\LocalMachine\TrustedPublisher | 
    Where-Object { $_.Thumbprint -eq $thumb } | 
    Format-List Subject, Thumbprint, NotAfter, EnhancedKeyUsageList

# Vérifier dans Root
Write-Host "`n--- Root (Local Machine) ---" -ForegroundColor Yellow
Get-ChildItem Cert:\LocalMachine\Root | 
    Where-Object { $_.Thumbprint -eq $thumb } | 
    Format-List Subject, Thumbprint, NotAfter, EnhancedKeyUsageList
	
	

# 1) Check the driver signature
Get-AuthenticodeSignature C:\Windows\System32\drivers\HardShadow.sys | Format-List *

# (If Windows SDK is installed)
& "C:\Users\Administrator\.nuget\packages\microsoft.windows.sdk.cpp\10.0.26100.1\c\bin\10.0.26100.0\x64\signtool.exe" verify /v /kp C:\Windows\System32\drivers\HardShadow.sys

# 2) Check Secure Boot / test-signing state
try { Confirm-SecureBootUEFI } catch { "Confirm-SecureBootUEFI not available on this system" }
bcdedit /enum | Select-String -Pattern "testsigning"

# 3) Inspect System event logs around your start attempt (look for CodeIntegrity or Service Control Manager)
#Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Microsoft-Windows-CodeIntegrity'; StartTime=(Get-Date).AddMinutes(-30)} -MaxEvents 50
#Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Service Control Manager'; StartTime=(Get-Date).AddMinutes(-30)} -MaxEvents 50

# 4) Service and security descriptor
sc.exe qc HardShadow
sc.exe sdshow HardShadow

# 5) File ACL / ownership
Get-Acl C:\Windows\System32\drivers\HardShadow.sys | Format-List
icacls C:\Windows\System32\drivers\HardShadow.sys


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
    
}


pause

([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
