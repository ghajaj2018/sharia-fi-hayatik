@echo off
chcp 65001 >nul
title منظومة البحث الذكي - تطبيق الشريعة في حياتك
cd /d "%~dp0.."

echo.
echo ===== منظومة البحث الذكي: التشغيل =====
echo.

where docker >nul 2>&1
if errorlevel 1 (
  echo [!] برنامج Docker Desktop غير مثبت.
  echo     سيفتح الآن موقع التنزيل: نزّله وثبّته، ثم أعد تشغيل الجهاز، ثم شغّل هذا الملف مرة أخرى.
  start https://www.docker.com/products/docker-desktop/
  pause
  exit /b
)

docker info >nul 2>&1
if errorlevel 1 (
  echo [!] برنامج Docker Desktop مثبت لكنه غير مفتوح.
  echo     افتحه من قائمة ابدأ وانتظر حتى يظهر "Engine running" ثم شغّل هذا الملف مرة أخرى.
  pause
  exit /b
)

if not exist ".env" (
  copy ".env.example" ".env" >nul
  echo [1] سيفتح الآن ملف المفاتيح .env في المفكرة:
  echo     ضع مفتاح Gemini بعد GEMINI_API_KEY=  ومفتاح GitHub بعد GITHUB_TOKEN=
  echo     ثم احفظ (Ctrl+S) وأغلق المفكرة، ثم شغّل هذا الملف مرة أخرى.
  notepad ".env"
  pause
  exit /b
)

echo [2] تشغيل البرامج (المرة الأولى تنزّل نحو ٢ جيجابايت وقد تستغرق ٢٠ إلى ٤٠ دقيقة)...
docker compose --profile tunnel up -d --build
if errorlevel 1 (
  echo [!] تعذّر التشغيل. صوّر هذه الشاشة وأرسلها.
  pause
  exit /b
)

echo [3] انتظار جاهزية الواجهة...
set /a n=0
:wait
set /a n+=1
curl -s -f http://127.0.0.1:8000/health >nul 2>&1
if errorlevel 1 (
  if %n% GEQ 60 (
    echo [!] الواجهة لم تجهز بعد. صوّر هذه الشاشة وأرسلها.
    docker compose logs --tail 30 api
    pause
    exit /b
  )
  timeout /t 10 >nul
  goto wait
)

if not exist "windows\library-ready.txt" (
  echo [4] تنزيل المكتبة الجاهزة: الآيات والتفسير والأحاديث والأبواب (مرة واحدة)...
  docker compose exec -T api python -m app.restore
  if errorlevel 1 (
    echo [!] تعذّر تنزيل المكتبة. صوّر هذه الشاشة وأرسلها.
    pause
    exit /b
  )
  echo done> "windows\library-ready.txt"
)

echo.
echo [5] حالة المنظومة:
curl -s http://127.0.0.1:8000/health
echo.
echo.
echo ===== تمّ بحمد الله =====
echo المنظومة تعمل الآن، وتعود وحدها كلما فُتح الجهاز وفُتح Docker Desktop.
echo لا تغلق الجهاز ولا تجعله ينام إن أردت أن يصل إليه التطبيق.
pause
