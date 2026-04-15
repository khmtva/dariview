"""
Интеграционный сервис для работы с NDDA API (register.ndda.kz).
"""

import asyncio
import logging
import re
from typing import List, Optional, Dict, Any
from datetime import datetime
import aiohttp

from motor.motor_asyncio import AsyncIOMotorDatabase
from bson import ObjectId

from ..core.config import settings
from ..models.medicine import Medicine

logger = logging.getLogger(__name__)


class NDDAIntegrationService:
    """Сервис для интеграции данных с Реестром лекарственных средств РК (NDDA)."""

    BASE_URL = "https://services.vesti.kz/api/v1/registry/medicine_registry/"

    def __init__(self, db: AsyncIOMotorDatabase):
        self.db = db
        self.medicines_collection = db.medicines

    async def _make_api_request(self, endpoint: str, params: Dict[str, Any] = None) -> Dict:
        """Выполнить запрос к NDDA API."""
        url = f"{self.BASE_URL}{endpoint}"
        try:
            async with aiohttp.ClientSession() as session:
                async with session.get(url, params=params, timeout=30) as response:
                    if response.status == 200:
                        return await response.json()
                    else:
                        logger.error(f"NDDA API error: {response.status}")
                        return {}
        except Exception as e:
            logger.error(f"Error calling NDDA API: {e}")
            return {}

    async def search_medicines(self, query: str, use_ndda: bool = True) -> List[dict]:
        """
        Поиск лекарств в локальной базе и NDDA.
        
        Args:
            query: Поисковый запрос
            use_ndda: Использовать ли NDDA для поиска
            
        Returns:
            Список найденных лекарств
        """
        results = []
        
        # Логируем поисковый запрос
        logger.info(f"Searching medicines with query: '{query}'")
        
        # Сначала ищем в локальной базе
        try:
            safe_query = re.escape(query)
            local_results = await self.medicines_collection.find({
                "$or": [
                    {"name": {"$regex": safe_query, "$options": "i"}},
                    {"manufacturer": {"$regex": safe_query, "$options": "i"}},
                    {"active_substances": {"$regex": safe_query, "$options": "i"}}
                ]
            }).to_list(length=50)
            
            logger.info(f"Found {len(local_results)} local results")
            results.extend([self._convert_mongo_to_dict(med) for med in local_results])
            
        except Exception as e:
            logger.error(f"Error searching local database: {e}")

        # Если не найдено локально или use_ndda=True, ищем в NDDA
        if use_ndda or len(results) == 0:
            try:
                ndda_results = await self._search_ndda_api(query)
                
                for ndda_med in ndda_results:
                    # Проверяем, нет ли уже такого лекарства в локальной базе
                    existing = await self.medicines_collection.find_one({
                        "ndda_id": str(ndda_med.get("id", ""))
                    })
                    
                    if not existing:
                        # Добавляем результат из NDDA с пометкой
                        ndda_dict = self._convert_ndda_to_dict(ndda_med)
                        ndda_dict["source"] = "ndda"
                        results.append(ndda_dict)
                        
            except Exception as e:
                logger.error(f"Error searching NDDA API: {e}")

        return results

    async def _search_ndda_api(self, query: str) -> List[Dict]:
        """Поиск в NDDA API."""
        params = {
            "search": query,
            "page": 1,
            "page_size": 50
        }
        data = await self._make_api_request("medicines/", params)
        return data.get("results", []) or data.get("data", []) or []

    async def search_by_active_substance(self, active_substance: str, use_ndda: bool = True) -> List[dict]:
        """
        Поиск лекарств по активному веществу.
        
        Args:
            active_substance: Активное вещество для поиска
            use_ndda: Использовать ли NDDA для поиска
            
        Returns:
            Список найденных лекарств с таким активным веществом
        """
        results = []
        
        # Логируем поисковый запрос
        logger.info(f"Searching medicines by active substance: '{active_substance}'")
        
        # Сначала ищем в локальной базе
        try:
            safe_substance = re.escape(active_substance)
            local_results = await self.medicines_collection.find({
                "active_substances": {"$regex": safe_substance, "$options": "i"}
            }).to_list(length=100)
            
            logger.info(f"Found {len(local_results)} local results by active substance")
            results.extend([self._convert_mongo_to_dict(med) for med in local_results])
            
        except Exception as e:
            logger.error(f"Error searching local database by active substance: {e}")

        # Если не найдено локально, ищем через NDDA API по активному веществу
        if use_ndda:
            try:
                # Поиск в NDDA по активному веществу (MNN)
                params = {
                    "inn": active_substance,
                    "page": 1,
                    "page_size": 50
                }
                ndda_results = await self._make_api_request("medicines/", params)
                
                for ndda_med in ndda_results.get("results", []) or ndda_results.get("data", []):
                    # Проверяем, есть ли активное вещество в результате
                    ndda_inn = ndda_med.get("inn", "").lower() or ndda_med.get("int_name", "").lower()
                    if active_substance.lower() in ndda_inn:
                        # Проверяем, нет ли уже такого лекарства в локальной базе
                        existing = await self.medicines_collection.find_one({
                            "ndda_id": str(ndda_med.get("id", ""))
                        })
                        
                        if not existing:
                            # Добавляем результат с пометкой
                            ndda_dict = self._convert_ndda_to_dict(ndda_med)
                            ndda_dict["source"] = "ndda"
                            results.append(ndda_dict)
                        
            except Exception as e:
                logger.error(f"Error searching NDDA API by active substance: {e}")

        return results

    async def get_medicine_by_id(self, medicine_id: str) -> Optional[dict]:
        """Получить лекарство по ID (локальному или NDDA API)."""
        try:
            # Сначала ищем в локальной базе
            medicine = await self.medicines_collection.find_one({
                "$or": [
                    {"_id": ObjectId(medicine_id) if ObjectId.is_valid(medicine_id) else None},
                    {"ndda_id": medicine_id}
                ]
            })
            
            if medicine:
                return self._convert_mongo_to_dict(medicine)
            
            # Если не нашли локально, ищем через NDDA API
            ndda_result = await self._make_api_request(f"medicines/{medicine_id}/")
            
            if ndda_result:
                return self._convert_ndda_to_dict(ndda_result)
                
        except Exception as e:
            logger.error(f"Error getting medicine by ID {medicine_id}: {e}")
            
        return None

    async def get_reference_data(self) -> dict:
        """Получить справочные данные из госреестра Казахстана."""
        try:
            # Заглушка - в реальном API могут быть другие эндпоинты для справочников
            return {
                "drug_types": [],
                "dosage_forms": [],
                "measures": [],
                "int_names": []
            }
            
        except Exception as e:
            logger.error(f"Error getting reference data: {e}")
            return {}

    def _convert_registry_to_medicine(self, registry_med: dict) -> Medicine:
        """Конвертировать данные госреестра Казахстана в модель Medicine."""
        return Medicine(
            id=str(uuid.uuid4()),  # Генерируем новый UUID
            name=registry_med.get("trade_name") or registry_med.get("name", ""),
            description=None,
            manufacturer=registry_med.get("manufacturer") or registry_med.get("producer", ""),
            price=0.0,  # В реестре нет цен
            registry_id=str(registry_med.get("registration_number", "")) or str(registry_med.get("id", "")),
            active_substances=[registry_med.get("inn")] if registry_med.get("inn") else [],
            dosage=registry_med.get("form") or registry_med.get("dosage_form", ""),
            prescription_required=False,  # Неизвестно из реестра
            stock=0  # По умолчанию нет в наличии
        )

    def _convert_registry_to_dict(self, registry_med: dict) -> dict:
        """Конвертировать данные госреестра в словарь."""
        return {
            "id": str(registry_med.get("id", "")),
            "name": registry_med.get("trade_name") or registry_med.get("name", ""),
            "inn": registry_med.get("inn") or registry_med.get("active_substance", ""),
            "manufacturer": registry_med.get("manufacturer") or registry_med.get("producer", ""),
            "form": registry_med.get("form") or registry_med.get("dosage_form", ""),
            "registration_number": registry_med.get("registration_number", ""),
            "valid_until": registry_med.get("valid_until", ""),
            "country": registry_med.get("country", "Казахстан"),
            "registry_id": str(registry_med.get("registration_number", "")) or str(registry_med.get("id", ""))
        }

    def _convert_ndda_to_medicine(self, ndda_med: dict) -> Medicine:
        """Конвертировать данные NDDA в модель Medicine (устаревший метод)."""
        return Medicine(
            id=str(ndda_med.get("id", "")),
            name=ndda_med.get("name", ""),
            description=ndda_med.get("description"),
            manufacturer=ndda_med.get("manufacturer", ""),
            price=0.0,
            ndda_id=str(ndda_med.get("id", "")),
            active_substances=[ndda_med.get("int_name", "")] if ndda_med.get("int_name") else [],
            dosage=ndda_med.get("dosage_form", ""),
            prescription_required=ndda_med.get("prescription_required", False),
            stock=0
        )

    def _convert_ndda_to_dict(self, ndda_med: dict) -> dict:
        """Конвертировать данные NDDA в словарь (устаревший метод)."""
        return {
            "id": str(ndda_med.get("id", "")),
            "name": ndda_med.get("name", ""),
            "description": ndda_med.get("description"),
            "manufacturer": ndda_med.get("manufacturer", ""),
            "int_name": ndda_med.get("int_name", ""),
            "dosage_form": ndda_med.get("dosage_form", ""),
            "prescription_required": ndda_med.get("prescription_required", False),
            "ndda_id": str(ndda_med.get("id", ""))
        }

    def _convert_mongo_to_dict(self, mongo_doc: dict) -> dict:
        """Конвертировать документ MongoDB в словарь."""
        if "_id" in mongo_doc:
            mongo_doc["id"] = str(mongo_doc["_id"])
            del mongo_doc["_id"]
        
        # Конвертируем datetime в строку
        for key, value in mongo_doc.items():
            if isinstance(value, datetime):
                mongo_doc[key] = value.isoformat()
                
        return mongo_doc
