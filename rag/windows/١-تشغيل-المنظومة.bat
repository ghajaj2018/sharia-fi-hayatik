@echo off
title Smart Search Server - Sharia Fi Hayatik
cd /d "%~dp0.."
if not exist "docker-compose.yml" if exist "D:\smart\rag\docker-compose.yml" cd /d "D:\smart\rag"
if not exist "docker-compose.yml" (
  echo [!] Run this file from the folder D:\smart\rag\windows  - not from inside WinRAR.
  pause
  exit /b
)
if exist "%ProgramFiles%\Docker\Docker\resources\bin\docker.exe" set "PATH=%ProgramFiles%\Docker\Docker\resources\bin;%PATH%"

echo.
echo ===== SMART SEARCH SERVER: START =====
echo.

where docker >nul 2>&1
if errorlevel 1 (
  echo [!] STEP 0 FAILED: Docker Desktop is NOT installed.
  echo     Install it, restart the laptop, then run this file again.
  start https://www.docker.com/products/docker-desktop/
  pause
  exit /b
)

docker info >nul 2>&1
if errorlevel 1 (
  echo [!] STEP 0 FAILED: Docker Desktop is installed but NOT running.
  echo     Open Docker Desktop, wait for "Engine running", then run this file again.
  pause
  exit /b
)

if not exist ".env" (
  copy ".env.example" ".env" >nul
  echo [1] Notepad will open the keys file.
  echo     Paste the Gemini key right after  GEMINI_API_KEY=
  echo     Save with Ctrl+S, close Notepad, then run this file again.
  notepad ".env"
  pause
  exit /b
)

echo [2] Starting the server. First time downloads about 2 GB: 20 to 40 minutes. Do not close.
docker compose --profile tunnel up -d --build
if errorlevel 1 (
  echo [!] STEP 2 FAILED. Take a photo of this screen and send it.
  pause
  exit /b
)

echo [3] Waiting for the server to be ready...
set /a n=0
:wait
set /a n+=1
curl -s -f http://127.0.0.1:8000/docs >nul 2>&1
if errorlevel 1 (
  if %n% GEQ 60 (
    echo [!] STEP 3 FAILED: server not ready. Take a photo of this screen and send it.
    docker compose logs --tail 15 api
    pause
    exit /b
  )
  timeout /t 10 >nul
  goto wait
)

if not exist "windows\library-ready.txt" (
  echo [4] Downloading the ready library, one time only: about 120 MB...
  docker compose exec -T api python -m app.restore
  if errorlevel 1 (
    echo [!] STEP 4 FAILED. Take a photo of this screen and send it.
    pause
    exit /b
  )
  echo done> "windows\library-ready.txt"
)

echo.
echo [5] Server status:
curl -s http://127.0.0.1:8000/health
echo.
echo.
echo ===== DONE - Alhamdulillah =====
echo The server is running. Keep the laptop on and awake.
pause
