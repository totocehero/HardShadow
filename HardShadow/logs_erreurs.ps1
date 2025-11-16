# VOIR LES VRAIES ERREURS DU DRIVER
# Executer en PowerShell ADMINISTRATEUR

Write-Host "=== LOGS SYSTEME - DERNIERS EVENEMENTS ===" -ForegroundColor Cyan

# Tous les evenements System recents
Write-Host "`nDerniers evenements System:" -ForegroundColor Yellow
Get-WinEvent -LogName System -MaxEvents 20 | 
    Where-Object { 
        $_.TimeCreated -gt (Get-Date).AddMinutes(-10) -and 
        ($_.Message -like "*HardShadow*" -or $_.Message -like "*577*" -or $_.Message -like "*acces*")
    } | 
    Format-Table TimeCreated, Id, LevelDisplayName, Message -Wrap -AutoSize

# Service Control Manager
Write-Host "`nService Control Manager:" -ForegroundColor Yellow
Get-WinEvent -LogName System -MaxEvents 50 | 
    Where-Object { 
        $_.ProviderName -eq "Service Control Manager" -and 
        $_.TimeCreated -gt (Get-Date).AddMinutes(-10)
    } | 
    Format-Table TimeCreated, Message -Wrap

# Code Integrity
Write-Host "`nCode Integrity:" -ForegroundColor Yellow
Get-WinEvent -LogName System -MaxEvents 50 -ErrorAction SilentlyContinue | 
    Where-Object { 
        $_.ProviderName -like "*CodeIntegrity*" -and 
        $_.TimeCreated -gt (Get-Date).AddMinutes(-10)
    } | 
    Format-Table TimeCreated, Message -Wrap

pause
pause