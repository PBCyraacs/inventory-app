# An image with the code and the checking tools, so the tests run the same on the laptop and in Jenkins.
FROM python:3.12-slim
WORKDIR /app
COPY requirements.txt requirements-dev.txt ./
RUN pip install --no-cache-dir -r requirements-dev.txt
COPY . .
# PYTHONPATH: lets the tests import main.py.
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=/app
