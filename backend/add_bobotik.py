from pymongo import MongoClient
import uuid
from datetime import datetime

client = MongoClient("mongodb://localhost:27017")
db = client.pharmacy_db

medicines = [
    {
        "id": str(uuid.uuid4()),
        "name": "Боботик",
        "manufacturer": "Polpharma",
        "description": "Препарат от колик и метеоризма у детей. Содержит симетикон.",
        "price": 850.0,
        "active_substances": ["Симетикон"],
        "dosage": "66,66 мг/мл, 30 мл",
        "prescription_required": False,
        "contraindications": "Непереносимость симетикона",
        "analogs": [],
        "stock": 50,
        "image_url": None,
        "image_fit": "contain",
        "age_groups": ["children"],
        "indications": ["метеоризм", "колики", "вздутие живота"],
        "pharmacological_group": "spasmolytics",
        "created_at": datetime.now(),
        "updated_at": datetime.now()
    },
    {
        "id": str(uuid.uuid4()),
        "name": "Эспумизан",
        "manufacturer": "Berlin-Chemie",
        "description": "Препарат от метеоризма на основе симетикона.",
        "price": 650.0,
        "active_substances": ["Симетикон"],
        "dosage": "40 мг, 50 капсул",
        "prescription_required": False,
        "contraindications": "Непереносимость симетикона",
        "analogs": [],
        "stock": 80,
        "image_url": None,
        "image_fit": "contain",
        "age_groups": ["children", "adults"],
        "indications": ["метеоризм", "вздутие живота", "диспепсия"],
        "pharmacological_group": "spasmolytics",
        "created_at": datetime.now(),
        "updated_at": datetime.now()
    },
    {
        "id": str(uuid.uuid4()),
        "name": "АЦЦ Лонг",
        "manufacturer": "Sandoz",
        "description": "Ацетилцистеин для лечения заболеваний дыхательных путей.",
        "price": 520.0,
        "active_substances": ["Ацетилцистеин"],
        "dosage": "600 мг, 10 таблеток",
        "prescription_required": False,
        "contraindications": "Язвенная болезнь, беременность",
        "analogs": [],
        "stock": 100,
        "image_url": None,
        "image_fit": "contain",
        "age_groups": ["adults"],
        "indications": ["бронхит", "трахеит", "кашель с мокротой"],
        "pharmacological_group": "expectorants",
        "created_at": datetime.now(),
        "updated_at": datetime.now()
    },
    {
        "id": str(uuid.uuid4()),
        "name": "Альтабор",
        "manufacturer": "НПО Петровакс",
        "description": "Аналог АЦЦ на основе ацетилцистеина.",
        "price": 580.0,
        "active_substances": ["Ацетилцистеин"],
        "dosage": "600 мг, 10 таблеток",
        "prescription_required": False,
        "contraindications": "Язвенная болезнь",
        "analogs": [],
        "stock": 60,
        "image_url": None,
        "image_fit": "contain",
        "age_groups": ["adults"],
        "indications": ["бронхит", "трахеит", "кашель с мокротой"],
        "pharmacological_group": "expectorants",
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

# Связываем аналоги (Боботик ↔ Эспумизан)
db.medicines.update_one({"id": ids[0]}, {"$set": {"analogs": [ids[1]]}})
db.medicines.update_one({"id": ids[1]}, {"$set": {"analogs": [ids[0]]}})
print("✅ Боботик и Эспумизан связаны как аналоги!")

# Связываем аналоги (АЦЦ Лонг ↔ Альтабор)
db.medicines.update_one({"id": ids[2]}, {"$set": {"analogs": [ids[3]]}})
db.medicines.update_one({"id": ids[3]}, {"$set": {"analogs": [ids[2]]}})
print("✅ АЦЦ Лонг и Альтабор связаны как аналоги!")

client.close()
print("\n🎉 Готово! Лекарства добавлены в базу.")
