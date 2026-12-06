@echo off
chcp 65001 >nul
title VOLT-Larp
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0bin\volt.ps1" %*
if errorlevel 1 (
  echo.
  echo [VOLT] Le lanceur s'est termine avec une erreur. Voyez logs\volt.log
)
pause
