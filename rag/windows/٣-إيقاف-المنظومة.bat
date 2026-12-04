@echo off
title Smart Search Server - Stop
cd /d "%~dp0.."
if exist "%ProgramFiles%\Docker\Docker\resources\bin\docker.exe" set "PATH=%ProgramFiles%\Docker\Docker\resources\bin;%PATH%"
echo Stopping the smart search server (nothing is deleted)...
docker compose --profile tunnel stop
pause
