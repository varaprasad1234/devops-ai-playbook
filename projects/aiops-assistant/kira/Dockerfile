FROM python:3.11-slim

WORKDIR /app

ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    HOME=/home/appuser

# Install application dependencies

COPY requirements.txt .

RUN pip install --no-cache-dir -r requirements.txt

# Create non-root user

RUN useradd --create-home --uid 10001 appuser && \
    chown -R 10001:10001 /app

# Copy application

COPY --chown=10001:10001 app/ ./app/

USER 10001

EXPOSE 8501

CMD ["streamlit", "run", "app/app.py", \
     "--server.address=0.0.0.0", \
     "--server.port=8501", \
     "--server.headless=true"]
