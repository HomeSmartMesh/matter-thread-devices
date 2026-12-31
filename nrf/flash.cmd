@echo off
rem Runs flash.ps1 without a change of the PowerShell settings. Usage: flash.cmd light-3f7a
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0flash.ps1" %*
