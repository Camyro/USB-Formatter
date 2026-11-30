@echo off
title USB Formatter - C1 Studios
cd /d "%~dp0"

echo.
echo ==========================================
echo  USB FORMATTER - C1 Studios
echo  Formata pendrive: 1 particao FAT32, letra auto
echo ==========================================
echo.

REM Verifica se ja e admin
net session >nul 2>&1
if %errorLevel% == 0 (
    echo [OK] Ja esta rodando como Administrador
    echo.
) else (
    echo [INFO] Solicitando elevacao de Administrador...
    echo.
    powershell.exe -NoProfile -ExecutionPolicy Bypass -Command ^
        "Start-Process powershell.exe -Verb RunAs -ArgumentList '-NoProfile -ExecutionPolicy Bypass -File \"%~dp0USB-Formatter.ps1\"' -Wait"
    echo.
    echo [FIM] Processo finalizado.
    pause
    exit /b
)

REM Se chegou aqui, ja e admin - roda direto
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0USB-Formatter.ps1"

echo.
echo [FIM] Pressione qualquer tecla para sair...
pause