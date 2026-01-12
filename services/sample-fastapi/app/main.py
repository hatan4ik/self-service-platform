from fastapi import FastAPI

app = FastAPI(title="Sample FastAPI", version="0.1.0")

@app.get("/healthz")
def healthz():
    return {"status": "ok"}

@app.get("/v1/hello")
def hello(name: str = "world"):
    return {"message": f"hello, {name}"}
