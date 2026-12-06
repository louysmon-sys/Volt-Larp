@echo off
chcp 65001 >nul
title VOLT-Larp - Restauration
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0bin\volt.ps1" -Restore
pause
