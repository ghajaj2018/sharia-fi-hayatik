@echo off
title Open the Heritage Books Search to everyone
if exist "%ProgramFiles%\Docker\Docker\resources\bin\docker.exe" set "PATH=%ProgramFiles%\Docker\Docker\resources\bin;%PATH%"
cd /d "D:\smart\rag"
echo.
echo ===== OPEN THE HERITAGE BOOKS SEARCH (QAF) TO ALL USERS =====
echo Sheikh Waheed approved the samples. Your keys are kept.
echo.
powershell -NoProfile -Command "$f='D:\smart\rag\.env'; $l=@(); if(Test-Path $f){$l=@(Get-Content $f | Where-Object {$_ -notmatch '^TURATH_OPEN='})}; $l+='TURATH_OPEN=1'; Set-Content -Path $f -Value $l -Encoding ASCII"
echo [1] Saved. Restarting the server...
docker compose up -d --remove-orphans
echo.
echo [2] Waiting one minute for the server...
timeout /t 70 >nul
curl -s http://127.0.0.1:8000/health
echo.
echo.
echo ===== DONE. Send a photo of the line above. =====
pause
