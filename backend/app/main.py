from contextlib import asynccontextmanager
from fastapi import FastAPI, HTTPException, UploadFile, File
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
import uvicorn
import os
import re
from dotenv import load_dotenv
from rapidfuzz import process, utils # Библиотека для умного поиска

from app.core.config import settings
from app.api.v1.api import api_router
from app.api import admin as admin_router
from app.core.database import init_db
from app.core.init_admin import ensure_admin_exists

load_dotenv()

# Список известных брендов для автоисправления (добавляй сюда новые)
KNOWN_MEDICINES = ["Но-шпа", "АЦЦ", "Анальгин", "Нурофен", "Парацетамол", "Аспирин"]

@asynccontextmanager
async def lifespan(app: FastAPI):
    await init_db()
    await ensure_admin_exists()
    yield

app = FastAPI(
    title="Pharmacy API",
    version="1.0.0",
    lifespan=lifespan,
)

# CORS configuration: restrict origins in production via CORS_ORIGINS env var.
# Default allows localhost for development. Set CORS_ORIGINS to a comma-separated
# list of allowed origins in production (e.g. "https://myapp.com,https://admin.myapp.com").
import os as _os
_cors_origins_env = _os.getenv("CORS_ORIGINS", "http://localhost:3000,http://localhost:8008,http://127.0.0.1:8008")
_cors_origins = [o.strip() for o in _cors_origins_env.split(",") if o.strip()]
app.add_middleware(
    CORSMiddleware,
    allow_origins=_cors_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Настройка статики для картинок (АЦЦ.png и другие)
current_dir = os.path.dirname(os.path.abspath(__file__))
uploads_path = os.path.join(current_dir, "uploads")
if not os.path.exists(uploads_path):
    os.makedirs(uploads_path)
app.mount("/uploads", StaticFiles(directory=uploads_path), name="uploads")

# --- НОВЫЙ ЭНДПОИНТ ДЛЯ УМНОЙ ОЧИСТКИ ТЕКСТА ---
@app.get("/api/v1/clean-text")
async def clean_ocr_text(text: str):
    """Исправляет ошибки OCR типа 'Нош-bra' -> 'Но-шпа'"""
    if not text:
        return {"original": text, "cleaned": text}
    
    # 1. Убираем лишние символы и пробелы
    cleaned = text.strip()
    
    # 2. Пытаемся найти ближайшее совпадение из списка известных лекарств
    # Если сходство больше 60%, заменяем на правильное название
    match = process.extractOne(cleaned, KNOWN_MEDICINES, processor=utils.default_process)
    
    if match and match[1] > 60:
        cleaned = match[0]
    
    return {
        "original": text,
        "cleaned": cleaned,
        "confidence": match[1] if match else 0
    }

app.include_router(api_router, prefix="/api/v1")
app.include_router(admin_router.router)

if __name__ == "__main__":
    uvicorn.run("app.main:app", host="0.0.0.0", port=8008, reload=True)
