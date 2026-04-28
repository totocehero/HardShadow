@echo off
setlocal enabledelayedexpansion

echo ========================================== 
echo   HARD_SHADOW DRIVER BUILD (WDK Local)     
echo ========================================== 

REM ========================================
REM CONFIGURATION WDK LOCAL
REM ========================================

set "WDK_VERSION=10.0.22621.0"
set "MSVC_VERSION=14.40.33807"

set "WDK_ROOT=C:\Program Files (x86)\Windows Kits\10"
set "MSVC_ROOT=C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Tools\MSVC\%MSVC_VERSION%"

REM Chemins d'inclusion
set "WDK_INC=%WDK_ROOT%\Include\%WDK_VERSION%"
set "INCLUDE=%WDK_INC%\km;%MSVC_ROOT%\include;%WDK_INC%\shared;%WDK_INC%\ucrt"

REM Chemins de bibliotheques
set "WDK_LIB=%WDK_ROOT%\Lib\%WDK_VERSION%"
set "LIB=%WDK_LIB%\km\x64;%MSVC_ROOT%\lib\x64;%WDK_LIB%\ucrt\x64"

echo --- CONFIGURATION WDK --- 
echo INCLUDE = %INCLUDE% 
echo LIB     = %LIB%     
echo.

REM ========================================
REM COMPILATION
REM ========================================

echo --- COMPILATION OUTPUT --- 

cl.exe /c ^
    /D_AMD64_ ^
    /DAMD64 ^
    /D_WIN64 ^
    /DSTD_CALL ^
    /DDEPRECATE_DDK_FUNCTIONS=1 ^
    /DMSC_NOOPT ^
    /DNTDDI_VERSION=NTDDI_WIN10_CO ^
    /D_WIN32_WINNT=0x0A00 ^
    /DWINVER=0x0A00 ^
    /DWINNT=1 ^
    /DNTVERSION=0x0A00 ^
    /kernel ^
    /Zp8 ^
    /Gy ^
    /W3 ^
    /Gz ^
    /Gm- ^
    /Zc:wchar_t- ^
    /Zc:inline ^
    /fp:precise ^
    /GS ^
    /Zc:forScope ^
    /GR- ^
    /analyze- ^
    /errorReport:queue ^
    /Fo"build\HardShadow.obj" ^
    /Fd"build\HardShadow.pdb" ^
    HardShadow.c

if %ERRORLEVEL% NEQ 0 (
    echo.
    echo ====================================
    echo [ERREUR] Compilation echouee
    echo ====================================
    pause
    exit /b 1
)

echo.
echo --- LINK OUTPUT --- 

link.exe ^
    /DRIVER ^
    /NOLOGO ^
    /SUBSYSTEM:NATIVE ^
    /MACHINE:X64 ^
    /ENTRY:DriverEntry ^
    /OUT:"build\HardShadow.sys" ^
    /PDB:"build\HardShadow.pdb" ^
    /LIBPATH:"%WDK_LIB%\km\x64" ^
    /LIBPATH:"%MSVC_ROOT%\lib\x64" ^
    ntoskrnl.lib ^
    hal.lib ^
    wdmsec.lib ^
    build\HardShadow.obj

if %ERRORLEVEL% NEQ 0 (
    echo.
    echo ====================================
    echo [ERREUR] Link echoue
    echo ====================================
    pause
    exit /b 1
)

echo.
echo ====================================
echo [SUCCES] Driver compile avec succes
echo ====================================
echo Fichier: build\HardShadow.sys
echo.

pause