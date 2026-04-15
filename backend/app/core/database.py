from motor.motor_asyncio import AsyncIOMotorClient
from pymongo import MongoClient
import redis
from typing import Optional
from loguru import logger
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
        # Убираем unique для name, так как могут быть лекарства с одинаковым названием
        # от разных производителей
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
