from contextlib import asynccontextmanager
from fastapi import FastAPI, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
import uvicorn
import os
from dotenv import load_dotenv

from app.core.config import settings
from app.api.v1.api import api_router
from app.api import admin as admin_router
from app.core.database import init_db
from app.core.init_admin import ensure_admin_exists

# Загрузка переменных окружения
load_dotenv()

@asynccontextmanager
async def lifespan(app: FastAPI):
    """Lifespan events для инициализации и очистки"""
    await init_db()
    await ensure_admin_exists()
    yield

# Создание FastAPI приложения
app = FastAPI(
    title="Pharmacy API",
    description="API для онлайн-аптеки с визуальным распознаванием лекарств",
    version="1.0.0",
    docs_url="/docs",
    redoc_url="/redoc",
    lifespan=lifespan,
)

# CORS: restrict origins in production via CORS_ORIGINS env var.
_cors_origins_env = os.getenv("CORS_ORIGINS", "http://localhost:3000,http://localhost:8008,http://127.0.0.1:8008")
_cors_origins = [o.strip() for o in _cors_origins_env.split(",") if o.strip()]
app.add_middleware(
    CORSMiddleware,
    allow_origins=_cors_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Подключение роутеров
app.include_router(api_router, prefix="/api/v1")
app.include_router(admin_router.router)

# --- ИСПРАВЛЕНИЕ ПУТИ К КАРТИНКАМ ---
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
# Добавляем "app", так как твоя папка uploads лежит внутри backend/app/
uploads_path = os.path.join(BASE_DIR, "app", "uploads") 


# Проверка существования папки
if not os.path.exists(uploads_path):
    os.makedirs(uploads_path)

# Кастомный роут для uploads
@app.get("/uploads/{file_path:path}")
async def serve_upload(file_path: str):
    """Раздача файлов с корректными заголовками"""
    import urllib.parse
    decoded_path = urllib.parse.unquote(file_path)

    # Prevent path traversal attacks
    file_full_path = os.path.realpath(os.path.join(uploads_path, decoded_path))
    uploads_real = os.path.realpath(uploads_path)
    if not file_full_path.startswith(uploads_real + os.sep) and file_full_path != uploads_real:
        raise HTTPException(status_code=400, detail="Invalid file path")

    if os.path.exists(file_full_path) and os.path.isfile(file_full_path):
        return FileResponse(file_full_path)
    
    raise HTTPException(status_code=404, detail="File not found")

@app.get("/")
async def root():
    return {"message": "Pharmacy API", "version": "1.0.0"}

@app.get("/health")
async def health_check():
    return {"status": "healthy"}

if __name__ == "__main__":
    uvicorn.run(
        "main:app",
        host="0.0.0.0",
        port=8008,
        reload=True,
        log_level="info"
    )
