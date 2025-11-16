@echo off
echo ==========================================
echo Installation HardShadow Driver
echo ==========================================
echo.

bcdedit /enum | Select-String "testsigning", "nointegritychecks"


:: Vérifier si on est admin
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo ERREUR: Ce script doit etre execute en ADMINISTRATEUR !
    echo Clic droit sur le fichier ^> Executer en tant qu'admin
    pause
    exit /b 1
)

:: Vérifier testsigning
echo [1/5] Verification du mode test signing...
bcdedit | findstr /C:"testsigning             Yes" >nul
if %errorlevel% neq 0 (
    echo Mode test signing DESACTIVE. Activation...
    bcdedit /set testsigning on
    if %errorlevel% neq 0 (
        echo ERREUR lors de l'activation du test signing
        pause
        exit /b 1
    )
    echo.
    echo ==========================================
    echo TEST SIGNING ACTIVE !
    echo VOUS DEVEZ REDEMARRER WINDOWS MAINTENANT
    echo ==========================================
    echo.
    echo Apres le redemarrage, relancez ce script.
    pause
    exit /b 0
) else (
    echo Mode test signing deja active.
)
echo.

:: Arrêter le service s'il existe
echo [2/5] Arret du service existant (si present)...
sc stop HardShadow >nul 2>&1
timeout /t 2 /nobreak >nul

:: Supprimer le service s'il existe
echo [3/5] Suppression du service existant (si present)...
sc delete HardShadow >nul 2>&1
timeout /t 1 /nobreak >nul

:: Créer le service
echo [4/5] Creation du service kernel...
sc create HardShadow type= kernel binPath= "C:\Users\Administrator\source\repos\HardShadowKdmf\x64\Release\HardShadow.sys"
if %errorlevel% neq 0 (
    echo ERREUR lors de la creation du service
    pause
    exit /b 1
)
echo Service cree avec succes.
echo.

:: Démarrer le service
echo [5/5] Demarrage du driver...
sc start HardShadow
if %errorlevel% neq 0 (
    echo.
    echo ==========================================
    echo ERREUR lors du demarrage du driver !
    echo ==========================================
    echo.
    echo Codes d'erreur possibles:
    echo - Erreur 577: Signature invalide (redemarrez apres activation testsigning)
    echo - Erreur 5: Acces refuse (verifiez les permissions)
    echo - Erreur 1275: Driver bloque par la strategie de groupe
    echo.
    sc query HardShadow
    echo.
    pause
    exit /b 1
)




echo.
echo ==========================================
echo DRIVER CHARGE AVEC SUCCES !
echo ==========================================
echo.
echo Verifications:
sc query HardShadow
echo.
echo Ouvrez DebugView (en admin) pour voir les logs
echo Filtre: "HardShadow"
echo.
echo Pour tester: essayez de lancer "pdf.exe" (devrait etre bloque)
echo.
pauses


