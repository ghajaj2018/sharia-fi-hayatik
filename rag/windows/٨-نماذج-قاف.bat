@echo off
title Qaf Samples for Sheikh Waheed
cd /d "%~dp0.."
if not exist "docker-compose.yml" if exist "D:\smart\rag\docker-compose.yml" cd /d "D:\smart\rag"
if not exist "docker-compose.yml" (
  echo [!] Run this file from the folder D:\smart\rag\windows
  pause
  exit /b
)
echo ===== Asking Qaf 15 sample questions - please wait about 2 minutes =====
docker compose exec -T api python -m app.samples_push
echo.
echo ===== DONE - take a photo of this window =====
pause
