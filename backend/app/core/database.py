from motor.motor_asyncio import AsyncIOMotorClient
from pymongo import MongoClient
import redis
from .config import settings

# MongoDB соединения
motor_client = AsyncIOMotorClient(settings.mongodb_url)
sync_client = MongoClient(settings.mongodb_url)

# Базы данных
async_db = motor_client.pharmacy_db
sync_db = sync_client.pharmacy_db

# Redis соединение
redis_client = redis.from_url(settings.redis_url, decode_responses=True)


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
        print("MongoDB connection established")
        
        # Создание индексов для коллекции лекарств
        await async_db.medicines.create_index("name", unique=True)
        await async_db.medicines.create_index("manufacturer")
        await async_db.medicines.create_index("active_substances")
        
        print("Database indexes created")
        
    except Exception as e:
        print(f"MongoDB connection failed: {e}")


def get_redis():
    """Получение Redis клиента"""
    return redis_client


def close_db():
    """Закрытие соединений"""
    motor_client.close()
    sync_client.close()
    redis_client.close()
