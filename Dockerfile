FROM python:3.12-alpine3.24 AS builder

WORKDIR /build
COPY requirements.txt .

RUN python -m venv /opt/venv \
    && /opt/venv/bin/python -m pip install --no-cache-dir -r requirements.txt \
    && /opt/venv/bin/python -m pip check

FROM python:3.12-alpine3.24 AS runtime

ENV PATH="/opt/venv/bin:$PATH" \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    NEXANOTES_DB=/data/nexanotes.db

RUN apk upgrade --no-cache \
    && addgroup -S -g 10001 nexanotes \
    && adduser -S -D -H -u 10001 -G nexanotes nexanotes \
    && mkdir -p /data \
    && chown 10001:10001 /data

WORKDIR /app
COPY --from=builder /opt/venv /opt/venv
COPY app/ ./app/
COPY wsgi.py .

USER 10001:10001
EXPOSE 5000

HEALTHCHECK --interval=30s --timeout=3s --start-period=10s \
    CMD python -c "from urllib.request import urlopen; urlopen('http://127.0.0.1:5000/health', timeout=2).close()"

CMD ["gunicorn", "--bind", "0.0.0.0:5000", "wsgi:app"]
