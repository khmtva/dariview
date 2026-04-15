from pymongo import MongoClient
import uuid
from datetime import datetime

client = MongoClient("mongodb://localhost:27017")
db = client.pharmacy_db

medicines = [
    {
        "id": str(uuid.uuid4()),
        "name": "Нафтизин",
        "manufacturer": "Санкт-Петербургская ФФ",
        "description": "Средство для лечения насморка. Сосудосуживающие капли на основе нафазолина.",
        "price": 350.0,
        "active_substances": ["Нафазолин"],
        "dosage": "0.1%, капли назальные, 10 мл",
        "prescription_required": False,
        "contraindications": "Атрофический ринит, беременность, дети до 2 лет",
        "analogs": [],
        "stock": 100,
        "image_url": "assets/images/naftizin.jpg",
        "image_fit": "contain",
        "age_groups": ["adults"],
        "indications": ["насморк", "ринит", "заложенность носа", "синусит"],
        "pharmacological_group": "cold_and_flu",
        "category": "Назальные средства",
        "created_at": datetime.now(),
        "updated_at": datetime.now()
    },
    {
        "id": str(uuid.uuid4()),
        "name": "Динаф",
        "manufacturer": "Медисорб",
        "description": "Комбинированный препарат от насморка. Сосудосуживающий + антигистаминный эффект.",
        "price": 580.0,
        "active_substances": ["Нафазолин", "Дифенгидрамин"],
        "dosage": "0.1%+0.2%, спрей назальный, 15 мл",
        "prescription_required": False,
        "contraindications": "Атрофический ринит, глаукома, дети до 6 лет",
        "analogs": [],
        "stock": 75,
        "image_url": "assets/images/dinaf.jpg",
        "image_fit": "contain",
        "age_groups": ["adults"],
        "indications": ["насморк", "аллергический ринит", "заложенность носа"],
        "pharmacological_group": "cold_and_flu",
        "category": "Назальные средства",
        "created_at": datetime.now(),
        "updated_at": datetime.now()
    }
]

ids = []
for med in medicines:
    # Проверяем, существует ли уже лекарство с таким названием
    existing = db.medicines.find_one({"name": med["name"]})
    if existing:
        print(f"⚠️  {med['name']} уже существует, пропускаем")
        ids.append(existing["id"])
    else:
        db.medicines.insert_one(med)
        ids.append(med["id"])
        print(f"✅ {med['name']} добавлен")
        print(f"   Действующее вещество: {', '.join(med['active_substances'])}")
        print(f"   Форма: {med['dosage']}")
        print(f"   Группа: {med['pharmacological_group']}")

# Связываем как аналоги (общее вещество Нафазолин)
db.medicines.update_one({"id": ids[0]}, {"$set": {"analogs": [ids[1]]}})
db.medicines.update_one({"id": ids[1]}, {"$set": {"analogs": [ids[0]]}})
print("\n✅ Нафтизин и Динаф связаны как аналоги (общий компонент: Нафазолин)!")

client.close()
print("\n🎉 Готово! Лекарства добавлены в базу.")
print("\n💡 Проверка аналогов:")
print("   - GET /api/v1/medicines/{id}/analogs")
print("   - Логика найдет совпадение по Нафазолину")
