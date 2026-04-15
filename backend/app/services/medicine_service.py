import os
import re
import urllib.parse
from datetime import datetime
from typing import List, Tuple, Dict, Any, Optional
from loguru import logger

from ..models.medicine import Medicine
from ..schemas.medicine import MedicineResponse

class MedicineService:
    def __init__(self, db):
        self.db = db
        # Базовый URL твоего бэкенда
        self.base_url = "http://127.0.0.1:8008"

    def _normalize_doc(self, doc: Dict[str, Any]) -> Dict[str, Any]:
        """Превращает сырые данные из MongoDB в формат для Flutter"""
        if not doc:
            return doc

        # 1. Исправление ID
        doc['id'] = str(doc.get('_id') or doc.get('id', ''))

        # 2. Числа (Защита от ошибок типа во Flutter)
        try:
            doc['price'] = float(doc.get('price') or 0.0)
            doc['rating'] = float(doc.get('rating') or 0.0)
            doc['review_count'] = int(doc.get('review_count') or 0)
            doc['stock'] = int(doc.get('stock') or 0)
        except (ValueError, TypeError):
            doc['price'] = 0.0
            doc['rating'] = 0.0

        # 3. Строковые поля
        string_fields = [
            'name', 'description', 'manufacturer', 'category', 
            'dosage', 'dosage_form', 'int_name', 'image_fit', 
            'pharmacological_group', 'contraindications'
        ]
        for field in string_fields:
            val = doc.get(field)
            if isinstance(val, list):
                doc[field] = ", ".join([str(i) for i in val])
            else:
                doc[field] = str(val) if val is not None else ""

        # 4. Списки
        list_fields = ['active_substances', 'indications', 'age_groups', 'analogs']
        for field in list_fields:
            val = doc.get(field)
            if not isinstance(val, list):
                doc[field] = [str(val)] if val else []

        # 5. ЛОГИКА КАРТИНОК
        med_name_raw = str(doc.get('name', 'default')).strip()
        
        # Берем первое слово из названия (например, "Парацетамол" из "Парацетамол 500 мг")
        # Это поможет, если файл называется просто парацетамол.jpg
        first_word = med_name_raw.split(' ')[0].lower()
        full_name_lower = med_name_raw.lower()
        
        current_dir = os.path.dirname(os.path.abspath(__file__))
        uploads_dir = os.path.normpath(os.path.join(current_dir, "..", "uploads"))
        
        extensions = ['.jpg', '.png', '.jpeg', '.webp']
        found_file = None

        # Пробуем найти файл сначала по полному имени, потом по первому слову
        for name_to_check in [full_name_lower, first_word]:
            for ext in extensions:
                target_file = f"{name_to_check}{ext}"
                if os.path.exists(os.path.join(uploads_dir, target_file)):
                    found_file = target_file
                    break
            if found_file: break

        if found_file:
            encoded_name = urllib.parse.quote(found_file)
            doc['image_url'] = f"{self.base_url}/uploads/{encoded_name}"
            print(f"✅ Файл найден: {found_file}")
        else:
            # Вместо внешнего placeholder используем свой локальный файл
            doc['image_url'] = f"{self.base_url}/uploads/default.png"
            print(f"⚠️ Файл НЕ найден для: {med_name_raw}, установлена заглушка default.png")

        # 6. Даты
        for date_field in ['created_at', 'updated_at']:
            dt = doc.get(date_field)
            if isinstance(dt, datetime):
                doc[date_field] = dt.strftime('%Y-%m-%dT%H:%M:%SZ')
            else:
                doc[date_field] = str(dt or datetime.utcnow().isoformat()).split('.')[0]

        return doc

    async def get_popular_medicines(self) -> List[MedicineResponse]:
        try:
            cursor = self.db.medicines.find().limit(20)
            medicines = []
            async for doc in cursor:
                norm = self._normalize_doc(doc)
                try:
                    med = Medicine(**norm)
                    medicines.append(MedicineResponse(**med.dict()))
                except Exception as ve:
                    logger.error(f"Pydantic Error: {ve}")
            return medicines
        except Exception as e:
            logger.error(f"Service Error: {e}")
            return []

    async def get_medicines_by_category(self, category: str, page: int = 1, per_page: int = 20) -> Tuple[List[MedicineResponse], int]:
        skip = (page - 1) * per_page
        CATEGORY_MAP = {
            "pain": "Обезболивающие и НПВС",
            "painkillers": "Обезболивающие и НПВС",
            "fever": "Жар",
            "allergy": "Аллергия",
            "vitamins": "Витамины и БАДы",
            "digestion": "Пищеварение",
            "stomach": "Пищеварение",
            "flu": "Простуда",
            "heart": "Сердечно-сосудистые",
            "general": "Общая"
        }
        db_cat = CATEGORY_MAP.get(category.lower(), category)
        query = {"category": db_cat}
        total = await self.db.medicines.count_documents(query)
        cursor = self.db.medicines.find(query).skip(skip).limit(per_page)
        items = []
        async for doc in cursor:
            norm = self._normalize_doc(doc)
            try:
                items.append(MedicineResponse(**Medicine(**norm).dict()))
            except Exception as e:
                logger.error(f"Mapping Error: {e}")
        return items, total

    async def get_medicine_by_id(self, medicine_id: str) -> Optional[Dict[str, Any]]:
        """Получает одно лекарство по ID и нормализует его (для сканера и поиска)"""
        try:
            from bson import ObjectId
            # Ищем по _id (как строка или как ObjectId) или по полю id
            query = {"$or": [
                {"_id": medicine_id},
                {"id": medicine_id}
            ]}
            
            # Если ID похож на ObjectId, добавим его в поиск
            try:
                if len(medicine_id) == 24:
                    query["$or"].append({"_id": ObjectId(medicine_id)})
            except:
                pass

            doc = await self.db.medicines.find_one(query)
            
            if doc:
                # ОБЯЗАТЕЛЬНО прогоняем через твою нормализацию, чтобы была картинка!
                return self._normalize_doc(doc)
            
            logger.warning(f"Medicine with ID {medicine_id} not found")
            return None
        except Exception as e:
            logger.error(f"Error in get_medicine_by_id: {e}")
            return None


    async def search_medicines_by_name(self, query: str, limit: int = 10) -> List[MedicineResponse]:
        """Поиск лекарств по названию для роута /search-text"""
        try:
            # Ищем без учета регистра
            safe_query = re.escape(query)
            cursor = self.db.medicines.find(
                {"name": {"$regex": safe_query, "$options": "i"}}
            ).limit(limit)
            
            results = []
            async for doc in cursor:
                # Применяем нормализацию (для картинок и ID)
                norm = self._normalize_doc(doc)
                # Упаковываем в Pydantic модель
                med_obj = Medicine(**norm)
                results.append(MedicineResponse(**med_obj.dict()))
            
            return results
        except Exception as e:
            logger.error(f"Error in search_medicines_by_name: {e}")
            return []

    async def find_analogs(self, medicine_id: str) -> List[Dict[str, Any]]:
        """Поиск аналогов лекарства по активному веществу"""
        try:
            # Получаем исходное лекарство
            source = await self.get_medicine_by_id(medicine_id)
            if not source:
                logger.warning(f"Medicine {medicine_id} not found for analog search")
                return []
            
            # Получаем активные вещества исходного лекарства
            active_substances = source.get('active_substances', [])
            if not active_substances:
                logger.info(f"No active substances found for medicine {medicine_id}")
                return []
            
            # Ищем лекарства с такими же активными веществами
            analogs = []
            query = {
                "active_substances": {"$in": active_substances},
                "_id": {"$ne": medicine_id}  # Исключаем само лекарство
            }
            
            cursor = self.db.medicines.find(query).limit(10)
            async for doc in cursor:
                norm = self._normalize_doc(doc)
                try:
                    med_obj = Medicine(**norm)
                    analogs.append({
                        "medicine": MedicineResponse(**med_obj.dict()),
                        "score": 1.0,
                        "reason": "Тот же активный компонент"
                    })
                except Exception as e:
                    logger.error(f"Error creating analog response: {e}")
            
            return analogs
        except Exception as e:
            logger.error(f"Error in find_analogs: {e}")
            return []
