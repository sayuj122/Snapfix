from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from snapfix.api.routes import router

app = FastAPI(title="SnapFix API", version="0.1.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(router)


@app.get("/")
async def health():
    rust_available = False
    try:
        from snapfix import snapfix_rs
        rust_available = True
    except ImportError:
        pass

    return {
        "status": "ok",
        "rust_engine": rust_available,
    }
