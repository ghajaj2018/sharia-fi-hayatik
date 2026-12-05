FROM python:3.11-slim
WORKDIR /srv
# نسخة المعالج (CPU) من PyTorch: أصغر بكثير، وتكفي اللابتوب
RUN pip install --no-cache-dir torch --index-url https://download.pytorch.org/whl/cpu
# برنامج النفق (Cloudflare) داخل الخادم نفسه، يديره الخادم ويعيد تشغيله إذا علِق أو انتهى عنوانه
COPY get_cloudflared.py .
RUN python get_cloudflared.py
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY app ./app
ENV PYTHONUNBUFFERED=1
EXPOSE 8000
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
