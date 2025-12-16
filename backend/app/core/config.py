from pydantic_settings import BaseSettings
from typing import Optional
import os


class Settings(BaseSettings):
    """Конфигурация приложения"""
    
    # Настройки приложения
    app_name: str = "Pharmacy API"
    app_version: str = "1.0.0"
    debug: bool = False
    
    # Настройки базы данных
    mongodb_url: str = "mongodb://localhost:27017/pharmacy_db"
    mongodb_test_url: str = "mongodb://localhost:27017/pharmacy_test_db"
    
    # Настройки Redis
    redis_url: str = "redis://localhost:6379/0"
    redis_cache_ttl: int = 3600  # 1 час
    
    # Настройки безопасности
    secret_key: str = "your-secret-key-change-in-production"
    algorithm: str = "HS256"
    access_token_expire_minutes: int = 30
    
    # Настройки файлов
    upload_dir: str = "uploads"
    max_file_size: int = 10 * 1024 * 1024  # 10MB
    allowed_extensions: list = [".jpg", ".jpeg", ".png"]
    
    # Настройки ML модели
    model_path: str = "models/medicine_classifier.h5"
    confidence_threshold: float = 0.7
    
    # Настройки логирования
    log_level: str = "INFO"
    log_file: str = "logs/app.log"
    
    class Config:
        env_file = ".env"
        case_sensitive = False


# Глобальный экземпляр настроек
settings = Settings()
