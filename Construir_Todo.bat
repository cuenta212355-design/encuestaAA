@echo off
title Emmanuel Optimizer - Construir instalador
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Build.ps1"
echo.
pause
