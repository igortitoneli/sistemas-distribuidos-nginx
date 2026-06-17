import os
import socket
import time
from datetime import datetime, timezone

from flask import Flask, jsonify, request


app = Flask(__name__)

INSTANCE_NAME = os.getenv("INSTANCE_NAME", socket.gethostname())
SERVICE_ROLE = os.getenv("SERVICE_ROLE", "servico")


def response_payload(route):
    return {
        "instance": INSTANCE_NAME,
        "role": SERVICE_ROLE,
        "hostname": socket.gethostname(),
        "route": route,
        "method": request.method,
        "time_utc": datetime.now(timezone.utc).isoformat(),
    }


@app.get("/")
def index():
    return jsonify(response_payload("/"))


@app.get("/health")
def health():
    return jsonify({"status": "ok", "instance": INSTANCE_NAME})


@app.get("/slow")
def slow():
    time.sleep(2)
    payload = response_payload("/slow")
    payload["message"] = "Esta resposta demorou 2 segundos no backend. Use cache para acelerar chamadas repetidas."
    return jsonify(payload)


@app.get("/info")
def info():
    payload = response_payload("/info")
    payload["client_ip_seen_by_app"] = request.headers.get("X-Forwarded-For", request.remote_addr)
    payload["proxy_host"] = request.headers.get("Host")
    return jsonify(payload)


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
