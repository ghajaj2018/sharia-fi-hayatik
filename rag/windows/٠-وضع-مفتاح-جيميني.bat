@echo off
title Smart Search Server - Gemini Key
cd /d "%~dp0.."
if not exist "docker-compose.yml" if exist "D:\smart\rag\docker-compose.yml" cd /d "D:\smart\rag"
if not exist "docker-compose.yml" (
  echo [!] Run this file from the folder D:\smart\rag\windows  - not from inside WinRAR.
  pause
  exit /b
)
echo.
echo ===== PUT THE GEMINI KEY =====
echo.
echo 1) Copy the NEW key from aistudio.google.com/apikey  (copy icon)
echo 2) Click inside this black window, press Ctrl+V, then press Enter.
echo    (The key will not be shown to anyone. It is saved only on this laptop.)
echo.
set "K="
set /p "K=Key: "
if "%K%"=="" (
  echo [!] Nothing was pasted. Run this file again.
  pause
  exit /b
)
powershell -NoProfile -Command "$f='.env'; $l=@(); if(Test-Path $f){$l=@(Get-Content $f | Where-Object {$_ -notmatch '^GEMINI_API_KEY='})}; $l+=('GEMINI_API_KEY='+$env:K); Set-Content -Path $f -Value $l -Encoding ASCII"
set "K="
cls
echo.
echo ===== DONE: the key is saved in the .env file =====
echo Now run  1-Start  file.
pause
