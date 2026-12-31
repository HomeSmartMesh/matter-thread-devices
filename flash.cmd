@echo off
rem Flashes a dongle from Windows: .\flash light or .\flash button
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0nrf\flash.ps1" %*
