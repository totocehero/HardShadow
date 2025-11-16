# DESACTIVER TEMPORAIREMENT WINDOWS DEFENDER REAL-TIME PROTECTION
# Executer en PowerShell ADMINISTRATEUR

Write-Host "`n=== DESACTIVATION TEMPORAIRE DE DEFENDER ===" -ForegroundColor Cyan

# Desactiver Real-Time Protection
Set-MpPreference -DisableRealtimeMonitoring $true

Write-Host "Real-Time Protection desactive temporairement" -ForegroundColor Green
Write-Host "ATTENTION: Reactiver apres vos tests!" -ForegroundColor Yellow

# Pour reactiver plus tard:
# Set-MpPreference -DisableRealtimeMonitoring $false

pause