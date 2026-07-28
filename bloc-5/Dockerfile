# builder stage: only installs dependencies into /install, then gets thrown
# away below — no compiler or build tool ever reaches the shipped image
FROM python:3.11-slim AS builder
WORKDIR /app
# requirements before source: this layer is cached by Docker and only
# rebuilt when a dependency changes, not on every code edit
COPY requirements.txt .
RUN pip install --no-cache-dir --prefix=/install -r requirements.txt

# fresh, minimal base for the image that actually ships — "slim" means no
# docs, no build tooling, so a smaller image and a smaller attack surface
FROM python:3.11-slim
WORKDIR /app
COPY --from=builder /install /usr/local
COPY src/ src/
COPY models/ models/
# dedicated, unprivileged user: a container runs as root by default, so
# whoever breaks out of the API would inherit root too, without this
RUN adduser --disabled-password --gecos "" apiuser \
    && mkdir -p /app/data \
    && chown -R apiuser /app/data
USER apiuser
EXPOSE 8000
CMD ["uvicorn", "src.serve.app:app", "--host", "0.0.0.0", "--port", "8000"]
