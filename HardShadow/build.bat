@echo off
setlocal enableextensions enabledelayedexpansion
set BUILD_DIR=build\
set LOGFILE=%BUILD_DIR%Build.log

md %BUILD_DIR%

echo ========================================== > %LOGFILE%
echo   HARD_SHADOW DRIVER BUILD (NuGet WDK)     >> %LOGFILE%
echo ========================================== >> %LOGFILE%

echo.
echo [INFO] Création du log : %LOGFILE%

echo --- CONFIGURATION WDK --- >> %LOGFILE%

set WDKBASE=C:\Users\Administrator\.nuget\packages\microsoft.windows.wdk.x64\10.0.26100.6584\c

set INCLUDE=%WDKBASE%\Include\10.0.26100.0\km;%INCLUDE%
set LIB=%WDKBASE%\Lib\10.0.26100.0\km\x64;%LIB%

echo INCLUDE = %INCLUDE% >> %LOGFILE%
echo LIB     = %LIB%     >> %LOGFILE%

echo [INFO] Compilation...
echo --- COMPILATION OUTPUT --- >> %LOGFILE%

cl.exe /nologo /W3 /EHsc ^
    /D_AMD64_ /D_WIN64 /DDEBUG ^
    /I "%WDKBASE%\Include\10.0.26100.0\km" ^
    /Fa"%BUILD_DIR%HardShadow.asm" ^
    /Fo"%BUILD_DIR%HardShadow.obj" ^
    /c HardShadow.c >> %LOGFILE% 2>&1

if %errorlevel% neq 0 (
    echo [ERREUR] Compilation échouée. Voir Build.log
    exit /b 1
)

echo.
echo [INFO] Link du driver...
echo --- LINKER OUTPUT --- >> %LOGFILE%

link.exe /nologo /driver /subsystem:native /nodefaultlib ^
    /entry:DriverEntry ^
    /out:"%BUILD_DIR%HardShadow.sys" ^
    "%BUILD_DIR%HardShadow.obj" ^
    ntoskrnl.lib hal.lib >> %LOGFILE% 2>&1

if %errorlevel% neq 0 (
    echo [ERREUR] Link échoué. Voir Build.log
    exit /b 1
)

echo.
echo ============================ >> %LOGFILE%
echo  BUILD TERMINE : HardShadow.sys >> %LOGFILE%
echo ============================ >> %LOGFILE%

echo [OK] Driver généré : HardShadow.sys
echo [OK] Log complet : %LOGFILE%

exit /b 0
