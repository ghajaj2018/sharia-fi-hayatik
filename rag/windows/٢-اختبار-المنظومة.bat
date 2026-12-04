@echo off
title Smart Search Server - Test
cd /d "%~dp0.."
echo ===== SERVER STATUS =====
curl -s http://127.0.0.1:8000/health
echo.
echo.
echo The Arabic test page will open in the browser.
start http://127.0.0.1:8000/ask
pause
