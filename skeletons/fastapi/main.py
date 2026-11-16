from fastapi import FastAPI

app = FastAPI(title="{{name}}")


@app.get("/")
def root() -> dict[str, str]:
    return {"name": "{{name}}"}


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


# Run with: fastapi dev main.py
