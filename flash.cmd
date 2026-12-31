@echo off
rem Flashes a board from Windows: .\flash light or .\flash button
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\flash.ps1" %*
