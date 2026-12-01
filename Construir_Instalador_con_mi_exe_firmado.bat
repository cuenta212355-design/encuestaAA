@echo off
title Emmanuel Optimizer - Instalador con mi exe firmado
cd /d "%~dp0"
if not exist "%~dp0dist\EmmanuelOptimizer.exe" (
  echo Pon tu EmmanuelOptimizer.exe firmado en la carpeta dist y vuelve a ejecutar esto.
  pause
  exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Build.ps1" -UseExe
echo.
pause
