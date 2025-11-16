# VERIFICATION DE L'INTEGRITE DU DRIVER

$driverPath = "C:\Windows\System32\drivers\HardShadow.sys"
$sourcePath = ".\build\HardShadow.sys"

Write-Host "`n=== VERIFICATION DE L'INTEGRITE ===" -ForegroundColor Cyan

if (Test-Path $driverPath) {
    $driverHash = Get-FileHash $driverPath -Algorithm SHA256
    Write-Host "Hash du driver installe:" -ForegroundColor Yellow
    Write-Host $driverHash.Hash -ForegroundColor Cyan
}

if (Test-Path $sourcePath) {
    $sourceHash = Get-FileHash $sourcePath -Algorithm SHA256
    Write-Host "`nHash du driver source:" -ForegroundColor Yellow
    Write-Host $sourceHash.Hash -ForegroundColor Cyan
    
    if ($driverHash.Hash -eq $sourceHash.Hash) {
        Write-Host "`n[OK] Les fichiers sont identiques" -ForegroundColor Green
    } else {
        Write-Host "`n[!] Les fichiers sont differents! Recopie necessaire" -ForegroundColor Red
    }
}

# Verifier la signature
Write-Host "`nSignature:" -ForegroundColor Yellow
$sig = Get-AuthenticodeSignature $driverPath
Write-Host "Status: $($sig.Status)" -ForegroundColor Cyan
Write-Host "SignerCertificate: $($sig.SignerCertificate.Subject)" -ForegroundColor Cyan

pause