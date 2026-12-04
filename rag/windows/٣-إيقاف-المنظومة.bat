@echo off
title Smart Search Server - Stop
cd /d "%~dp0.."
if not exist "docker-compose.yml" if exist "D:\smart\rag\docker-compose.yml" cd /d "D:\smart\rag"
if not exist "docker-compose.yml" (
  echo [!] Run this file from the folder D:\smart\rag\windows  - not from inside WinRAR.
  pause
  exit /b
)
if exist "%ProgramFiles%\Docker\Docker\resources\bin\docker.exe" set "PATH=%ProgramFiles%\Docker\Docker\resources\bin;%PATH%"
echo Stopping the smart search server (nothing is deleted)...
docker compose --profile tunnel stop
pause
