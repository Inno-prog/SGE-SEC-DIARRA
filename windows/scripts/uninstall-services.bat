@echo off
set APP_DIR=%~dp0

net stop SGESecDiarraAPI 2>nul
net stop SGESecDiarraDB 2>nul

"%APP_DIR%nssm.exe" remove SGESecDiarraAPI confirm 2>nul
"%APP_DIR%nssm.exe" remove SGESecDiarraDB confirm 2>nul

echo Services desinstalles.
