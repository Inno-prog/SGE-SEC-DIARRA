@echo off
cd /d "%~dp0backend"
node src/index.js >> "%~dp0logs\backend.log" 2>&1
