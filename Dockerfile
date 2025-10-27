# Stage 1: builder (build wheels to avoid compiling inside final image)
FROM python:3.11-slim AS builder
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1
WORKDIR /app

# system deps for building some packages (e.g. psycopg2)
RUN apt-get update && \
    apt-get install -y --no-install-recommends build-essential gcc libpq-dev curl && \
    rm -rf /var/lib/apt/lists/*

COPY requirements.txt /app/requirements.txt
RUN python -m pip install --upgrade pip setuptools wheel
RUN pip wheel --no-cache-dir --no-deps -r requirements.txt -w /wheels

# Stage 2: final runtime image
FROM python:3.11-slim
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1
WORKDIR /app

# runtime deps (smaller than build)
RUN apt-get update && \
    apt-get install -y --no-install-recommends libpq5 && \
    rm -rf /var/lib/apt/lists/*

# copy wheels and install
COPY --from=builder /wheels /wheels
COPY requirements.txt /app/requirements.txt
RUN pip install --no-cache /wheels/*

# copy project files
COPY . /app

# add non-root user for better security in production
RUN useradd -m -r appuser && chown -R appuser:appuser /app
USER appuser

# make entrypoint script executable (entrypoint will be run as appuser)
RUN [ "bash", "-lc", "chmod +x /app/entrypoint.sh" ]

EXPOSE 8000
ENTRYPOINT ["/app/entrypoint.sh"]
