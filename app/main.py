import os
from fastapi import FastAPI, HTTPException

app = FastAPI(title="Self-Healing DevSecOps Demo")

@app.get("/")
def read_root():
    return {
        "service": "vibe-guard-api",
        "version": os.getenv("APP_VERSION", "1.0.0"),
        "status": "online"
    }

@app.get("/health")
def health_check():
    # Simulate a toggleable failure for testing auto-rollback
    if os.getenv("SIMULATE_CRASH", "false").lower() == "true":
        raise HTTPException(status_code=500, detail="Simulated critical failure")
    return {"status": "healthy"}