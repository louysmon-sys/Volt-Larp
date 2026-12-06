@echo off
chcp 65001 >nul
title VOLT-Larp - Toolbox
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0bin\volt-tools.ps1" -Menu
pause
