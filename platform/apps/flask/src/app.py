from flask import Flask
import os
app = Flask(__name__)

@app.get("/")
def index():
    return "Flask Sample — Air-Gap Platform"

@app.get("/healthz")
def health():
    return "ok", 200

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=int(os.environ.get("APP_PORT", "5000")))
