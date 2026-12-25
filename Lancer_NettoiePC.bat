@echo off
powershell -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0NettoiePC.ps1"
if errorlevel 1 pause
