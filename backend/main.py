from contextlib import asynccontextmanager
from fastapi import FastAPI, HTTPException, UploadFile, File
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
import uvicorn
import os
from dotenv import load_dotenv

from app.core.config import settings
from app.api.v1.api import api_router
from app.core.database import init_db
from app.core.init_admin import ensure_admin_exists

# Загрузка переменных окружения
load_dotenv()


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Lifespan events для инициализации и очистки"""
    # Startup
    await init_db()
    # Автоматическое создание администратора, если его нет
    await ensure_admin_exists()
    yield
    # Shutdown (если нужно что-то очистить)


# Создание FastAPI приложения
app = FastAPI(
    title="Pharmacy API",
    description="API для онлайн-аптеки с визуальным распознаванием лекарств",
    version="1.0.0",
    docs_url="/docs",
    redoc_url="/redoc",
    lifespan=lifespan,
)

# Настройка CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # В проде заменить на конкретные домены
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Подключение роутеров
app.include_router(api_router, prefix="/api/v1")


@app.get("/")
async def root():
    """Корневой эндпоинт"""
    return {
        "message": "Pharmacy API",
        "version": "1.0.0",
        "docs": "/docs"
    }


@app.get("/health")
async def health_check():
    """Проверка здоровья приложения"""
    return {"status": "healthy"}


if __name__ == "__main__":
    uvicorn.run(
        "main:app",
        host="0.0.0.0",
        port=8000,
        reload=True,
        log_level="info"
    )
