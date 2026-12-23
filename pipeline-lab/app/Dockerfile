FROM python:3.12-slim
WORKDIR /app
RUN apt-get update && apt-get upgrade -y && rm -rf /var/lib/apt/lists/*
COPY requirements.txt .
RUN python -m pip install --no-cache-dir --upgrade pip \
    && python -m pip install --no-cache-dir -r requirements.txt && python -m pip uninstall -y pip
COPY app.py .
ARG APP_VERSION=dev
ENV APP_VERSION=${APP_VERSION} PYTHONDONTWRITEBYTECODE=1
USER 10001
EXPOSE 8000
CMD ["python","-m","flask","--app","app","run","--host","0.0.0.0","--port","8000"]
