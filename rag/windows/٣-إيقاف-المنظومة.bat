@echo off
chcp 65001 >nul
cd /d "%~dp0.."
echo إيقاف منظومة البحث الذكي (لا يحذف شيئاً)...
docker compose --profile tunnel stop
pause
