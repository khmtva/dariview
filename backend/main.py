from contextlib import asynccontextmanager
from fastapi import FastAPI, HTTPException, UploadFile, File
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
import uvicorn
import os
import re
from dotenv import load_dotenv
from rapidfuzz import process, utils
from loguru import logger

from app.core.config import settings
from app.api.v1.api import api_router
from app.api import admin as admin_router
from app.core.database import init_db
from app.core.init_admin import ensure_admin_exists

load_dotenv()

KNOWN_MEDICINES = ["Но-шпа", "АЦЦ", "Анальгин", "Нурофен", "Парацетамол", "Аспирин"]

@asynccontextmanager
async def lifespan(app: FastAPI):
    # Просто запускаем инициализацию базы, а она уже сама всё синхронизирует внутри!
    await init_db()
    await ensure_admin_exists()
    yield

app = FastAPI(
    title="Pharmacy API",
    version="1.0.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# 📁 ТВОЁ ИСПРАВЛЕНИЕ ТЕПЕРЬ ТУТ: Идеальный путь к папке картинок!
current_dir = os.path.dirname(os.path.abspath(__file__))
uploads_path = os.path.join(current_dir, "app", "uploads")

# Если сервер запущен из другой директории и путь "app/uploads" не создался, подстрахуемся:
if not os.path.exists(uploads_path):
    uploads_path = os.path.join(current_dir, "uploads")

logger.info(f"📁 Сервер успешно подключил папку картинок по пути: {uploads_path}")
app.mount("/uploads", StaticFiles(directory=uploads_path), name="uploads")

# Подключаем роутеры приложения
app.include_router(api_router, prefix="/api/v1")

@app.get("/api/v1/clean-text")
async def clean_ocr_text(text: str):
    """Исправляет ошибки OCR типа 'Нош-bra' -> 'Но-шпа'"""
    if not text:
        return {"original": text, "cleaned": text}
    cleaned = text.strip()
    match = process.extractOne(cleaned, KNOWN_MEDICINES, processor=utils.default_process)
    if match and match[1] > 60:
        cleaned = match[0]
    return {"original": text, "cleaned": cleaned}

@app.get("/")
async def root():
    return {"status": "working", "message": "Pharmacy App Backend API"}

if __name__ == "__main__":
    uvicorn.run(app, host="0.0.0.0", port=8008)