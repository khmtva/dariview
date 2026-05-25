from motor.motor_asyncio import AsyncIOMotorClient
from pymongo import MongoClient
import redis
from typing import Optional
from loguru import logger
import asyncio
from .config import settings

# MongoDB соединения
motor_client = AsyncIOMotorClient(settings.mongodb_url)
sync_client = MongoClient(settings.mongodb_url)

# Базы данных
async_db = motor_client.pharmacy_db
sync_db = sync_client.pharmacy_db

# Redis соединение (опционально)
redis_client: Optional[redis.Redis] = None
try:
    redis_client = redis.from_url(settings.redis_url, decode_responses=True)
    redis_client.ping()  # Проверка соединения
    logger.info("Redis connection established")
except Exception:
    redis_client = None
    logger.warning("Redis not available, caching disabled")


async def get_db():
    """Получение асинхронной базы данных MongoDB"""
    return async_db


def get_sync_db():
    """Получение синхронной базы данных MongoDB"""
    return sync_db


async def init_db():
    """Инициализация базы данных"""
    try:
        # Проверка соединения с MongoDB
        await motor_client.admin.command('ping')
        logger.info("MongoDB connection established")
        
        # Создание индексов для коллекции лекарств
        try:
            await async_db.medicines.create_index("name")
        except Exception:
            pass  # Индекс уже существует
        
        try:
            await async_db.medicines.create_index("manufacturer")
        except Exception:
            pass
        
        try:
            await async_db.medicines.create_index("active_substances")
        except Exception:
            pass
        
        # Составной индекс для быстрого поиска
        try:
            await async_db.medicines.create_index([("name", 1), ("manufacturer", 1)])
        except Exception:
            pass
        
        # Создание индексов для коллекции пользователей
        try:
            await async_db.users.create_index("email", unique=True)
        except Exception:
            pass
        
        try:
            await async_db.users.create_index("username", unique=True)
        except Exception:
            pass
        
        logger.info("Database indexes created")

        # 🚀 АВТОЗАПУСК СИНХРОНИЗАЦИИ ЦЕН ТЕПЕРЬ ТУТ (ВНУТРИ ИНИЦИАЛИЗАЦИИ БАЗЫ!)
        try:
            from app.services.medicine_service import MedicineService
            
            logger.info("Запуск автоматической проверки и синхронизации цен с реестром РК...")
            # Используем нашу асинхронную базу данных async_db
            medicine_service = MedicineService(async_db) 
            
            # Запускаем фоновую задачу, чтобы сервер не ждал её завершения при старте
            asyncio.create_task(medicine_service.sync_database_prices())
            
        except Exception as e:
            logger.error(f"⚠️ Не удалось запустить скрипт обновления цен: {e}")
        
    except Exception as e:
        logger.error(f"MongoDB connection failed: {e}")


def get_redis():
    """Получение Redis клиента (может быть None)"""
    return redis_client


def close_db():
    """Закрытие соединений"""
    motor_client.close()
    sync_client.close()
    if redis_client:
        redis_client.close()