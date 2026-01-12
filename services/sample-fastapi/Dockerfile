FROM python:3.11-slim

# Security: create non-root user
RUN useradd -u 10001 -m appuser

WORKDIR /app
COPY pyproject.toml /app/
RUN pip install --no-cache-dir -r <(python -c "import tomllib; d=tomllib.load(open('pyproject.toml','rb')); print('\n'.join(d['project']['dependencies']))")

COPY app /app/app

USER 10001
EXPOSE 8080
CMD ["python", "-m", "uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8080"]
