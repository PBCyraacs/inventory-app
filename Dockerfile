# Recipe for one image that holds the whole app: React page, Python API and Postgres.

# Stage 1: build the React page. Only the finished files are kept; Node is left behind.
FROM node:26-slim AS frontend
WORKDIR /build
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci
COPY frontend/ ./
RUN npm run build

# Stage 2: the image that runs. It starts from the official Postgres image and adds Python.
FROM postgres:16
RUN apt-get update \
    && apt-get install -y --no-install-recommends python3-venv \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY requirements.txt ./
RUN python3 -m venv .venv && .venv/bin/pip install --no-cache-dir -r requirements.txt
COPY main.py outside.py start.sh ./
COPY --from=frontend /build/dist frontend/dist

# The Postgres image runs these by itself, in order, but only when the database is brand new.
COPY schema.sql /docker-entrypoint-initdb.d/1-schema.sql
COPY seed.sql /docker-entrypoint-initdb.d/2-seed.sql

# The database login, and how main.py finds it. The database can only be reached from inside the container.
ENV POSTGRES_USER=inventory POSTGRES_PASSWORD=inventory POSTGRES_DB=inventory
ENV DATABASE_URL="host=localhost dbname=inventory user=inventory password=inventory"

EXPOSE 8000
ENTRYPOINT []
CMD ["bash", "start.sh"]
