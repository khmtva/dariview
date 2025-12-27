from typing import List, Tuple, Optional
from datetime import datetime
import re
import uuid

from ..models.medicine import Medicine
from ..schemas.medicine import MedicineResponse


class MedicineService:
    """Сервис для работы с лекарствами"""
    
    def __init__(self, db):
        self.db = db
    
    async def get_popular_medicines(self) -> List[MedicineResponse]:
        """Получить список популярных лекарств"""
        # Получаем первые 20 лекарств отсортированных по названию
        cursor = self.db.medicines.find().sort("name", 1).limit(20)
        medicines = []
        
        async for doc in cursor:
            medicine = Medicine(**doc)
            medicines.append(MedicineResponse(**medicine.dict()))
        
        return medicines
    
    async def search_medicines(
        self, 
        query: str, 
        page: int = 1, 
        per_page: int = 20
    ) -> Tuple[List[MedicineResponse], int]:
        """Поиск лекарств по названию"""
        skip = (page - 1) * per_page
        
        # Создаем regex для нечувствительного к регистру поиска
        search_regex = {"$regex": re.escape(query), "$options": "i"}
        
        # Поиск по названию, описанию или производителю
        search_filter = {
            "$or": [
                {"name": search_regex},
                {"description": search_regex},
                {"manufacturer": search_regex}
            ]
        }
        
        # Получаем общее количество
        total = await self.db.medicines.count_documents(search_filter)
        
        # Получаем лекарства с пагинацией
        cursor = self.db.medicines.find(search_filter).skip(skip).limit(per_page)
        medicines = []
        
        async for doc in cursor:
            medicine = Medicine(**doc)
            medicines.append(MedicineResponse(**medicine.dict()))
        
        return medicines, total
    
    async def get_medicine_by_id(self, medicine_id: str) -> Optional[MedicineResponse]:
        """Получить лекарство по ID"""
        doc = await self.db.medicines.find_one({"id": medicine_id})
        
        if doc:
            medicine = Medicine(**doc)
            return MedicineResponse(**medicine.dict())
        return None
    
    async def get_medicine_analogs(self, medicine_id: str) -> List[MedicineResponse]:
        """Получить аналоги лекарства (интеллектуальный подбор)"""
        # Сначала получаем лекарство
        medicine_doc = await self.db.medicines.find_one({"id": medicine_id})
        
        if not medicine_doc:
            return []
        
        medicine = Medicine(**medicine_doc)
        analogs = []
        
        # 1. Получаем аналоги по явно указанным ID
        if medicine.analogs:
            cursor = self.db.medicines.find({"id": {"$in": medicine.analogs}})
            async for doc in cursor:
                analog_medicine = Medicine(**doc)
                analogs.append(MedicineResponse(**analog_medicine.dict()))
        
        # 2. Если аналогов мало или их нет, ищем по активным веществам
        if len(analogs) < 5 and medicine.active_substances:
            # Ищем лекарства с теми же активными веществами, но исключаем текущее
            active_substances_filter = {
                "active_substances": {"$in": medicine.active_substances},
                "id": {"$ne": medicine_id}  # Исключаем само лекарство
            }
            
            cursor = self.db.medicines.find(active_substances_filter).limit(10)
            found_ids = {a.id for a in analogs}  # ID уже найденных аналогов
            
            async for doc in cursor:
                analog_medicine = Medicine(**doc)
                # Добавляем только если еще не добавлено
                if analog_medicine.id not in found_ids:
                    analogs.append(MedicineResponse(**analog_medicine.dict()))
                    found_ids.add(analog_medicine.id)
        
        # 3. Если все еще мало результатов, ищем по первому активному веществу
        if len(analogs) < 3 and medicine.active_substances:
            first_substance = medicine.active_substances[0]
            substance_filter = {
                "active_substances": {"$regex": re.escape(first_substance), "$options": "i"},
                "id": {"$ne": medicine_id}
            }
            
            cursor = self.db.medicines.find(substance_filter).limit(5)
            found_ids = {a.id for a in analogs}
            
            async for doc in cursor:
                analog_medicine = Medicine(**doc)
                if analog_medicine.id not in found_ids:
                    analogs.append(MedicineResponse(**analog_medicine.dict()))
                    found_ids.add(analog_medicine.id)
        
        return analogs[:10]  # Ограничиваем максимум 10 аналогами
    
    async def get_medicines_by_manufacturer(
        self, 
        manufacturer: str,
        page: int = 1,
        per_page: int = 20
    ) -> Tuple[List[MedicineResponse], int]:
        """Получить лекарства по производителю"""
        skip = (page - 1) * per_page
        
        search_filter = {
            "manufacturer": {"$regex": re.escape(manufacturer), "$options": "i"}
        }
        
        total = await self.db.medicines.count_documents(search_filter)
        
        cursor = self.db.medicines.find(search_filter).skip(skip).limit(per_page)
        medicines = []
        
        async for doc in cursor:
            medicine = Medicine(**doc)
            medicines.append(MedicineResponse(**medicine.dict()))
        
        return medicines, total
    
    async def get_medicines_by_active_substance(
        self,
        active_substance: str,
        page: int = 1,
        per_page: int = 20
    ) -> Tuple[List[MedicineResponse], int]:
        """Получить лекарства по активному веществу"""
        skip = (page - 1) * per_page
        
        search_filter = {
            "active_substances": {"$regex": re.escape(active_substance), "$options": "i"}
        }
        
        total = await self.db.medicines.count_documents(search_filter)
        
        cursor = self.db.medicines.find(search_filter).skip(skip).limit(per_page)
        medicines = []
        
        async for doc in cursor:
            medicine = Medicine(**doc)
            medicines.append(MedicineResponse(**medicine.dict()))
        
        return medicines, total
    
    async def create_medicine(self, medicine_data: dict) -> MedicineResponse:
        """Создать новое лекарство"""
        # Генерируем ID, если он не был передан
        if "id" not in medicine_data or not medicine_data["id"]:
            medicine_data["id"] = str(uuid.uuid4())

        medicine = Medicine(**medicine_data)
        medicine.created_at = datetime.utcnow()
        
        await self.db.medicines.insert_one(medicine.dict())
        
        return MedicineResponse(**medicine.dict())
    
    async def update_medicine(
        self, 
        medicine_id: str, 
        medicine_data: dict
    ) -> Optional[MedicineResponse]:
        """Обновить информацию о лекарстве"""
        medicine_data["updated_at"] = datetime.utcnow()
        
        result = await self.db.medicines.update_one(
            {"id": medicine_id},
            {"$set": medicine_data}
        )
        
        if result.modified_count > 0:
            return await self.get_medicine_by_id(medicine_id)
        return None
    
    async def delete_medicine(self, medicine_id: str) -> bool:
        """Удалить лекарство"""
        result = await self.db.medicines.delete_one({"id": medicine_id})
        return result.deleted_count > 0
