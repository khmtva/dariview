#!/usr/bin/env python3
"""
Скрипт для первоначальной синхронизации данных из NDDA
"""

import asyncio
import sys
import os
from pathlib import Path

# Добавляем корень проекта в путь
sys.path.append(str(Path(__file__).parent))

from app.core.database import get_db
from app.services.ndda_integration_service import NDDAIntegrationService
from loguru import logger


async def main():
    """Главная функция синхронизации"""
    logger.info("Starting NDDA synchronization...")
    
    try:
        # Получаем подключение к базе данных
        db = await get_db()
        
        # Создаем сервис интеграции
        ndda_service = NDDAIntegrationService(db)
        
        # Синхронизируем лекарства
        logger.info("Syncing medicines from NDDA...")
        added_count = await ndda_service.sync_medicines_from_ndda(limit=500)
        
        logger.info(f"Sync completed. Added {added_count} medicines")
        
        # Получаем справочные данные
        logger.info("Getting reference data...")
        reference_data = await ndda_service.get_reference_data()
        
        logger.info(f"Reference data retrieved:")
        logger.info(f"- Drug types: {len(reference_data.get('drug_types', []))}")
        logger.info(f"- Dosage forms: {len(reference_data.get('dosage_forms', []))}")
        logger.info(f"- Measures: {len(reference_data.get('measures', []))}")
        logger.info(f"- International names: {len(reference_data.get('int_names', []))}")
        
        logger.info("NDDA synchronization completed successfully!")
        
    except Exception as e:
        logger.error(f"Error during synchronization: {e}")
        sys.exit(1)


if __name__ == "__main__":
    asyncio.run(main())
