from fastapi import APIRouter, Depends, HTTPException, Body
from typing import List
from ....core.database import get_db

router = APIRouter()

# СЛОВАРЬ-ПЕРЕВОДЧИК
CATEGORY_MAP = {
    "fever": "Жар",
    "allergy": "Аллергия",
    "vitamins": "Витамины и БАДы",
    "stomach": "Пищеварение",
    "digestion": "Пищеварение",
    "flu": "Простуда",
    "general": "Общая", # Этот ключ теперь будет триггером для сложного поиска
    "heart": "Сердечно-сосудистые",
    "painkillers": "Обезболивающие и НПВС"
}

# Список категорий из базы, которые мы хотим видеть в "Общей"
# ВАЖНО: Проверь, чтобы эти слова совпадали с тем, что написано в MongoDB
GENERAL_COLLECTION = ["Ноотропы", "Антигистаминные", "Спазмолитики", "Антибиотики", "Противогрибковые"]

@router.get("/by-category/{cat_name}")
async def get_by_category(cat_name: str, db = Depends(get_db)):
    if cat_name == "general":
        query = {"category": {"$in": GENERAL_COLLECTION}}
    else:
        # Получаем русское название из мапы
        db_category = CATEGORY_MAP.get(cat_name, cat_name)
        
        # Поиск по регулярному выражению (регистронезависимый)
        query = {"category": {"$regex": db_category, "$options": "i"}}
    
    print(f"DEBUG: Запрос '{cat_name}' -> Ищем в БД: '{query}'")
    
    cursor = db.medicines.find(query).limit(50)
    results = await cursor.to_list(length=50)
    
    print(f"DEBUG: Найдено для '{cat_name}': {len(results)} шт.")
    return {"medicines": results}

@router.get("/popular")
async def get_popular(service: MedicineService = Depends(get_medicine_service)):
    medicines = await service.get_popular_medicines()
    return {"medicines": medicines}

@router.get("/{medicine_id}/analogs")
async def get_medicine_analogs(medicine_id: str, db = Depends(get_db)):
    target = await db.medicines.find_one({"id": medicine_id})
    if not target:
        return {"analogs": []}

    analog_ids = target.get("analogs", [])
    if analog_ids:
        cursor = db.medicines.find({"id": {"$in": analog_ids}})
        return {"analogs": await cursor.to_list(length=20)}

    substances = target.get("active_substances", [])
    if substances:
        cursor = db.medicines.find({
            "active_substances": {"$in": substances},
            "id": {"$ne": medicine_id}
        }).limit(10)
        return {"analogs": await cursor.to_list(length=10)}

    return {"analogs": []}

@router.get("/{medicine_id}")
async def get_medicine(medicine_id: str, db = Depends(get_db)):
    medicine = await db.medicines.find_one({"id": medicine_id})
    if not medicine:
        raise HTTPException(status_code=404, detail="Not found")
    return medicine