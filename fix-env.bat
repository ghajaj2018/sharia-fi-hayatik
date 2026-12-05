@echo off
title Smart Search Server - Fix the keys file
if exist "%ProgramFiles%\Docker\Docker\resources\bin\docker.exe" set "PATH=%ProgramFiles%\Docker\Docker\resources\bin;%PATH%"
cd /d "D:\smart\rag"
echo.
echo ===== FIX THE KEYS FILE (D:\smart\rag\.env) =====
echo The GitHub key was written on the same line as the Gemini key.
echo This puts each key on its own line. Nothing is shown, nothing is sent.
echo.
if not exist ".env" (
  echo [!] The file D:\smart\rag\.env was not found. Take a photo of this screen and send it.
  pause
  exit /b
)
copy /y ".env" ".env.backup" >nul
powershell -NoProfile -Command "$f='D:\smart\rag\.env'; $t=[IO.File]::ReadAllText($f); $t=$t -replace '([^\r\n])(GITHUB_TOKEN=)', ('$1'+[Environment]::NewLine+'$2'); $t=$t -replace '([^\r\n])(GEMINI_API_KEY=)', ('$1'+[Environment]::NewLine+'$2'); $lines=@($t -split '\r?\n' | Where-Object {$_.Trim() -ne ''}); Set-Content -Path $f -Value $lines -Encoding ASCII; foreach($x in $lines){$p=$x.Split('=',2); if($p.Count -eq 2){Write-Host ('   ' + $p[0] + ' : ' + $p[1].Length + ' letters')}}"
echo.
echo [1] Done. Above: each key name and its length only.
echo [2] Restarting the server with the fixed keys...
docker compose up -d --remove-orphans
echo.
echo [3] Waiting two minutes for the address to be published...
timeout /t 120 >nul
curl -s http://127.0.0.1:8000/health
echo.
echo.
echo ===== DONE. Send a photo of this window. =====
pause
