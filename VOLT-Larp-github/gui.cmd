@echo off
chcp 65001 >nul
title VOLT-Larp v2
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0bin\volt-gui.ps1" %*
pause
