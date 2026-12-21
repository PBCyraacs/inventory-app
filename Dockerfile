# Recipe for the app image: the React page and the Python API. The database runs in its own container
# (see docker-compose.yml), so this image holds no Postgres and no passwords.

# Stage 1: build the React page. Only the finished files are kept; Node is left behind.
FROM node:26-slim AS frontend
WORKDIR /build
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci
COPY frontend/ ./
RUN npm run build

# Stage 2: the image that runs: Python, the API and the built page.
FROM python:3.12-slim
WORKDIR /app
COPY requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt
COPY main.py outside.py ./
COPY --from=frontend /build/dist frontend/dist

# DATABASE_URL is not set here: it is given when the container starts (docker-compose.yml).
EXPOSE 8000
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
