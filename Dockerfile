# Recipe for the two images we build: "web" (Nginx and the React page) and "app" (the Python API).
# docker-compose.yml picks one with "target". The database runs from the official Postgres image,
# so nothing here holds Postgres or any passwords.

# Stage 1: build the React page. Only the finished files are kept; Node is left behind.
FROM node:26-slim AS frontend
WORKDIR /build
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci
COPY frontend/ ./
RUN npm run build

# Image "web": Nginx, its settings and the built page.
FROM nginx:1.30-alpine AS web
COPY nginx/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=frontend /build/dist /usr/share/nginx/html

# Image "app": Python and the API.
FROM python:3.12-slim AS app
WORKDIR /app
COPY requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt
COPY main.py outside.py ./

# DATABASE_URL is not set here: it is given when the container starts (docker-compose.yml).
EXPOSE 8000
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
