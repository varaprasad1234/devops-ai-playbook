FROM python:3.11-slim

WORKDIR /app

# Python environment
ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    HF_HOME=/models/huggingface \
    HOME=/home/appuser

# Install CPU-only PyTorch
RUN pip install --no-cache-dir torch \
    --index-url https://download.pytorch.org/whl/cpu

# Install application dependencies
COPY requirements.txt .

RUN pip install --no-cache-dir -r requirements.txt

# Create non-root user and model cache directory
RUN useradd --create-home --uid 10001 appuser && \
    mkdir -p /models/huggingface && \
    chown -R 10001:10001 /app /models

# Copy application
COPY --chown=10001:10001 app/ ./app/

# Run application as non-root
USER 10001

EXPOSE 8000

CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
