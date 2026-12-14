@echo off
title Smart Search Server - Qaf Key
if exist "%ProgramFiles%\Docker\Docker\resources\bin\docker.exe" set "PATH=%ProgramFiles%\Docker\Docker\resources\bin;%PATH%"
cd /d "D:\smart\rag"
echo.
echo ===== PUT THE QAF KEY (qaf.ai : Settings - API) =====
echo It lets the app search the heritage books of Qaf. Your other keys are kept.
echo The key is saved only on this laptop. Do not send it to anyone.
echo.
echo Click inside this black window, press Ctrl+V, then press Enter.
echo.
set "K="
set /p "K=Qaf key: "
if "%K%"=="" (
  echo [!] Nothing was pasted. Run this file again.
  pause
  exit /b
)
powershell -NoProfile -Command "$f='D:\smart\rag\.env'; $l=@(); if(Test-Path $f){$l=@(Get-Content $f | Where-Object {$_ -notmatch '^QAF_API_KEY='})}; $l+=('QAF_API_KEY='+$env:K); Set-Content -Path $f -Value $l -Encoding ASCII"
set "K="
cls
echo.
echo [1] Key saved. Restarting the server...
docker compose up -d --remove-orphans
echo.
echo [2] Waiting one minute for the server...
timeout /t 70 >nul
curl -s http://127.0.0.1:8000/health
echo.
echo.
echo ===== DONE. Send a photo of the line above. =====
pause
