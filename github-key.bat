@echo off
title Smart Search Server - GitHub Key
if exist "%ProgramFiles%\Docker\Docker\resources\bin\docker.exe" set "PATH=%ProgramFiles%\Docker\Docker\resources\bin;%PATH%"
cd /d "D:\smart\rag"
echo.
echo ===== PUT THE GITHUB KEY =====
echo It lets the laptop tell the app its address. Your Gemini key is kept.
echo.
echo Click inside this black window, press Ctrl+V, then press Enter.
echo.
set "K="
set /p "K=GitHub key: "
if "%K%"=="" (
  echo [!] Nothing was pasted. Run this file again.
  pause
  exit /b
)
powershell -NoProfile -Command "$f='D:\smart\rag\.env'; $l=@(); if(Test-Path $f){$l=@(Get-Content $f | Where-Object {$_ -notmatch '^GITHUB_TOKEN='})}; $l+=('GITHUB_TOKEN='+$env:K); Set-Content -Path $f -Value $l -Encoding ASCII"
set "K="
cls
echo.
echo [1] Key saved. Restarting the server...
docker compose up -d --remove-orphans
echo.
echo [2] Waiting one minute for the address to be published...
timeout /t 70 >nul
curl -s http://127.0.0.1:8000/health
echo.
echo.
echo ===== DONE. Send a photo of the line above. =====
pause
