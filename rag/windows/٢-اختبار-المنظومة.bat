@echo off
chcp 65001 >nul
title اختبار البحث الذكي
cd /d "%~dp0.."
echo ===== حالة المنظومة =====
curl -s http://127.0.0.1:8000/health
echo.
echo.
echo ستفتح صفحة التجربة في المتصفح: اختر POST /search ثم Try it out واكتب سؤالك.
start http://127.0.0.1:8000/docs
pause
