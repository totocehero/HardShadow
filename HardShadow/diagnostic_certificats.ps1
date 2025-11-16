# DIAGNOSTIC CERTIFICAT
$thumb = "7CDC1054A9FFE2E0DDD5312B331FA872A9835024"

Write-Host "`n=== LOCALISATION DU CERTIFICAT ===" -ForegroundColor Cyan

# CurrentUser\My
$certUserMy = Get-ChildItem Cert:\CurrentUser\My | Where-Object { $_.Thumbprint -eq $thumb }
if ($certUserMy) {
    Write-Host "[OK] CurrentUser\My: PRESENT" -ForegroundColor Green
} else {
    Write-Host "[X] CurrentUser\My: ABSENT" -ForegroundColor Red
}

# LocalMachine\Root
$certRoot = Get-ChildItem Cert:\LocalMachine\Root | Where-Object { $_.Thumbprint -eq $thumb }
if ($certRoot) {
    Write-Host "[OK] LocalMachine\Root: PRESENT" -ForegroundColor Green
} else {
    Write-Host "[X] LocalMachine\Root: ABSENT (REQUIS!)" -ForegroundColor Red
}

# LocalMachine\TrustedPublisher
$certTrusted = Get-ChildItem Cert:\LocalMachine\TrustedPublisher | Where-Object { $_.Thumbprint -eq $thumb }
if ($certTrusted) {
    Write-Host "[OK] LocalMachine\TrustedPublisher: PRESENT" -ForegroundColor Green
} else {
    Write-Host "[X] LocalMachine\TrustedPublisher: ABSENT (REQUIS!)" -ForegroundColor Red
}

pause