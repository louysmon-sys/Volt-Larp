@echo off
chcp 65001 >nul
title VOLT-Larp - Publish
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0bin\publish.ps1"
pause
