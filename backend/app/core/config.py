from pydantic_settings import BaseSettings
from typing import Optional
import os
import secrets


class Settings(BaseSettings):
    """Конфигурация приложения"""
    
    # Настройки приложения
    app_name: str = "Pharmacy API"
    app_version: str = "1.0.0"
    debug: bool = False
    api_base_url: str = "http://localhost:8008/api/v1"
    
    # Настройки базы данных
    mongodb_url: str = "mongodb://localhost:27017/pharmacy_db"
    mongodb_test_url: str = "mongodb://localhost:27017/pharmacy_test_db"
    
    # Настройки Redis
    redis_url: str = "redis://localhost:6379/0"
    redis_cache_ttl: int = 3600  # 1 час
    
    # Настройки безопасности
    secret_key: str = ""
    algorithm: str = "HS256"
    access_token_expire_minutes: int = 30

    # Настройки администратора
    admin_email: str = "admin@pharmacy.com"
    admin_username: str = "admin"
    admin_password: str = ""
    admin_full_name: str = "Administrator"
    
    # Настройки файлов
    upload_dir: str = "uploads"
    max_file_size: int = 10 * 1024 * 1024  # 10MB
    allowed_extensions: list = [".jpg", ".jpeg", ".png"]
    
    # Настройки ML модели
    model_path: str = "models/medicine_classifier.h5"
    confidence_threshold: float = 0.7

    # Настройки распознавания
    recognition_search_mode: str = "strict"  # strict или extended
    recognition_search_strict_threshold: float = 0.85
    recognition_search_extended_threshold: float = 0.65
    recognition_search_candidate_limit: int = 5
    recognition_search_candidate_threshold: float = 0.45

    # Настройки логирования
    log_level: str = "INFO"
    log_file: str = "logs/app.log"
    
    class Config:
        env_file = ".env"
        case_sensitive = False


# Глобальный экземпляр настроек
settings = Settings()

# Generate a random secret key if none is configured (dev convenience).
# In production, SECRET_KEY MUST be set explicitly via env var or .env file.
if not settings.secret_key:
    settings.secret_key = secrets.token_urlsafe(32)
    import warnings
    warnings.warn(
        "SECRET_KEY is not set! A random key was generated for this session. "
        "JWTs will be invalidated on restart. Set SECRET_KEY in your .env file.",
        stacklevel=1,
    )
