@echo off
title Smart Search Server - Test
cd /d "%~dp0.."
if not exist "docker-compose.yml" if exist "D:\smart\rag\docker-compose.yml" cd /d "D:\smart\rag"
if not exist "docker-compose.yml" (
  echo [!] Run this file from the folder D:\smart\rag\windows  - not from inside WinRAR.
  pause
  exit /b
)
echo ===== SERVER STATUS =====
curl -s http://127.0.0.1:8000/health
echo.
echo.
echo The Arabic test page will open in the browser.
start http://127.0.0.1:8000/ask
pause
