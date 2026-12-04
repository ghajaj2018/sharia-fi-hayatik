@echo off
title Smart Search Server - Update and Test
if exist "%ProgramFiles%\Docker\Docker\resources\bin\docker.exe" set "PATH=%ProgramFiles%\Docker\Docker\resources\bin;%PATH%"
echo.
echo ===== UPDATE THE SMART SEARCH SERVER =====
echo (No WinRAR needed. Your Gemini key is kept.)
echo.
echo [1] Downloading the latest version...
set "U=https://github.com/ghajaj2018/sharia-fi-hayatik/raw/laptop/smart-server.zip"
del "%TEMP%\smart-server.zip" >nul 2>&1
curl -L -f -sS --ssl-no-revoke -o "%TEMP%\smart-server.zip" "%U%"
if errorlevel 1 powershell -NoProfile -Command "[Net.ServicePointManager]::SecurityProtocol='Tls12'; Invoke-WebRequest -UseBasicParsing '%U%' -OutFile $env:TEMP'\smart-server.zip'"
if not exist "%TEMP%\smart-server.zip" (
  echo [!] Download failed. Check the internet, then run this file again.
  pause
  exit /b
)
echo [2] Putting the files in D:\smart ...
tar -xf "%TEMP%\smart-server.zip" -C D:\
if errorlevel 1 (
  echo [!] Extract failed. Take a photo of this screen and send it.
  pause
  exit /b
)
cd /d "D:\smart\rag"
docker info >nul 2>&1
if errorlevel 1 (
  echo [!] Docker Desktop is not running. Open it, wait for "Engine running", then run this file again.
  pause
  exit /b
)
echo [3] Restarting the server with the new version...
docker compose --profile tunnel up -d --build
if errorlevel 1 (
  echo [!] Restart failed. Take a photo of this screen and send it.
  pause
  exit /b
)
echo [4] Waiting for the server...
set /a n=0
:wait
set /a n+=1
curl -s -f http://127.0.0.1:8000/docs >nul 2>&1
if errorlevel 1 (
  if %n% GEQ 60 (
    echo [!] Server not ready. Take a photo of this screen and send it.
    pause
    exit /b
  )
  timeout /t 5 >nul
  goto wait
)
echo.
curl -s http://127.0.0.1:8000/health
echo.
echo.
echo ===== DONE - Alhamdulillah. The test page opens now. =====
start http://127.0.0.1:8000/ask
pause
