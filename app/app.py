"""Visit counter backed by Redis. Deployed with Terraform (Docker provider)."""
import os
import socket

import redis
from flask import Flask, jsonify

REDIS_HOST = os.getenv("REDIS_HOST", "redis")
REDIS_PORT = int(os.getenv("REDIS_PORT", "6379"))

app = Flask(__name__)


def get_redis():
    return redis.Redis(host=REDIS_HOST, port=REDIS_PORT, socket_connect_timeout=2, decode_responses=True)


@app.route("/")
def index():
    """Increments the visit counter stored in Redis and returns it."""
    visits = get_redis().incr("visits")
    return jsonify(message="Persistent visit counter", visits=int(visits), container=socket.gethostname())


@app.route("/health")
def health():
    """Healthy only when Redis answers a PING."""
    try:
        ok = bool(get_redis().ping())
    except redis.exceptions.RedisError:
        ok = False
    return jsonify(status="healthy" if ok else "degraded", redis=ok), (200 if ok else 503)


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
