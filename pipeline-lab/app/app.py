import os

from flask import Flask, jsonify, url_for

APP_VERSION = os.environ.get("APP_VERSION", "dev")

app = Flask(__name__)


@app.get("/")
def index():
    return jsonify(service="demo-app", version=APP_VERSION, health_url=url_for("health"))


@app.get("/health")
def health():
    return jsonify(status="ok")
