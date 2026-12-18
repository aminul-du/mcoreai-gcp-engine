from fastapi import FastAPI
import json, pathlib

app = FastAPI(title="MCore Sovereign Python 3.14 Engine")
CFG = pathlib.Path("/app/sovereign-config.json")

@app.get("/health")
def health():
    return {"status": "ok", "service": "py-engine", "python": "3.14"}

@app.get("/strategy")
def strategy():
    return json.loads(CFG.read_text()) if CFG.exists() else {"error": "config-missing"}
