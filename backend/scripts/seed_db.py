import os
import random
import uuid
from pymongo import MongoClient
from datetime import datetime

# Настройки подключения
MONGO_URI = os.getenv("MONGO_URL", "mongodb://localhost:27017")
DB_NAME = "pharmacy_db"
COLLECTION_NAME = "medicines"

# КАТЕГОРИИ - ключи для MongoDB (как во Flutter)
CATEGORIES = {
    "flu": "Простуда и грипп",
    "pain": "Обезболивающие", 
    "heart": "Сердце",
    "vitamins": "Витамины",
    "stomach": "Желудок",
    "allergy": "Аллергия"
}

# 30+ реальных препаратов с правильными категориями-ключами
MEDICINES_DATA = [
    # === ПРОСТУДА И ГРИПП (flu) ===
    {
        "name": "Терафлю",
        "active_substance": "Парацетамол+Фенирамин+Аскорбиновая кислота",
        "category_key": "flu",
        "price": 850,
        "manufacturer": "Novartis",
        "dosage": "порошок 10 шт",
        "description": "Комбинированный препарат для лечения простуды и гриппа. Снижает температуру, облегчает дыхание."
    },
    {
        "name": "Колдрекс",
        "active_substance": "Парацетамол+Фенирамин",
        "category_key": "flu",
        "price": 720,
        "manufacturer": "GlaxoSmithKline",
        "dosage": "порошок 10 шт",
        "description": "Жаропонижающее средство от простуды и гриппа с витамином C."
    },
    {
        "name": "Фервекс",
        "active_substance": "Парацетамол+Аскорбиновая кислота",
        "category_key": "flu",
        "price": 650,
        "manufacturer": "Upsa",
        "dosage": "порошок 8 шт",
        "description": "Жаропонижающее средство для лечения простуды и гриппа."
    },
    {
        "name": "Арбидол",
        "active_substance": "Умифеновир",
        "category_key": "flu",
        "price": 1200,
        "manufacturer": "Отисифарм",
        "dosage": "100 мг, 20 капсул",
        "description": "Противовирусный иммуномодулирующий препарат для лечения и профилактики гриппа."
    },
    {
        "name": "Ринза",
        "active_substance": "Парацетамол+Фенирамин+Фенилэфрин",
        "category_key": "flu",
        "price": 590,
        "manufacturer": "Stada",
        "dosage": "таблетки 10 шт",
        "description": "Комбинированный препарат от симптомов простуды и гриппа."
    },
    {
        "name": "Стрепсилс",
        "active_substance": "Амилметакрезол+Дихлорбензиловый спирт",
        "category_key": "flu",
        "price": 480,
        "manufacturer": "Reckitt Benckiser",
        "dosage": "таблетки для рассасывания 24 шт",
        "description": "Антисептическое средство для горла при простуде."
    },

    # === ОБЕЗБОЛИВАЮЩИЕ (pain) ===
    {
        "name": "Нурофен",
        "active_substance": "Ибупрофен",
        "category_key": "pain",
        "price": 450,
        "manufacturer": "Reckitt Benckiser",
        "dosage": "200 мг, 12 таблеток",
        "description": "Нестероидный противовоспалительный препарат. Обезболивающее и жаропонижающее."
    },
    {
        "name": "Нурофен Форте",
        "active_substance": "Ибупрофен",
        "category_key": "pain",
        "price": 580,
        "manufacturer": "Reckitt Benckiser",
        "dosage": "400 мг, 12 таблеток",
        "description": "Усиленная формула ибупрофена при сильной боли."
    },
    {
        "name": "Панадол",
        "active_substance": "Парацетамол",
        "category_key": "pain",
        "price": 320,
        "manufacturer": "GlaxoSmithKline",
        "dosage": "500 мг, 12 таблеток",
        "description": "Анальгетик-антипиретик для лечения боли и лихорадки."
    },
    {
        "name": "Но-шпа",
        "active_substance": "Дротаверин",
        "category_key": "pain",
        "price": 380,
        "manufacturer": "Sanofi",
        "dosage": "40 мг, 24 таблетки",
        "description": "Спазмолитик для снятия спазмов гладких мышц."
    },
    {
        "name": "Анальгин",
        "active_substance": "Метамизол натрия",
        "category_key": "pain",
        "price": 180,
        "manufacturer": "Фармстандарт",
        "dosage": "500 мг, 20 таблеток",
        "description": "Анальгетик и спазмолитик для лечения боли различного происхождения."
    },
    {
        "name": "Спазмалгон",
        "active_substance": "Метамизол+Питофенон+Фенпивериний",
        "category_key": "pain",
        "price": 520,
        "manufacturer": "Balkanpharma",
        "dosage": "таблетки 20 шт",
        "description": "Комбинированный спазмолитик с обезболивающим действием."
    },
    {
        "name": "Кетанов",
        "active_substance": "Кеторолак",
        "category_key": "pain",
        "price": 490,
        "manufacturer": "Ranbaxy",
        "dosage": "10 мг, 20 таблеток",
        "description": "Сильное обезболивающее средство нестероидной группы."
    },

    # === СЕРДЦЕ (heart) ===
    {
        "name": "Кардиомагнил",
        "active_substance": "Ацетилсалициловая кислота+Магния гидроксид",
        "category_key": "heart",
        "price": 650,
        "manufacturer": "Takeda",
        "dosage": "75 мг, 30 таблеток",
        "description": "Антиагрегант для профилактики сердечно-сосудистых заболеваний."
    },
    {
        "name": "Конкор",
        "active_substance": "Бисопролол",
        "category_key": "heart",
        "price": 1100,
        "manufacturer": "Merck",
        "dosage": "5 мг, 30 таблеток",
        "description": "Бета-адреноблокатор для лечения артериальной гипертензии."
    },
    {
        "name": "Энап",
        "active_substance": "Эналаприл",
        "category_key": "heart",
        "price": 480,
        "manufacturer": "KRKA",
        "dosage": "5 мг, 20 таблеток",
        "description": "Ингибитор АПФ для лечения гипертонии."
    },
    {
        "name": "Норваск",
        "active_substance": "Амлодипин",
        "category_key": "heart",
        "price": 780,
        "manufacturer": "Pfizer",
        "dosage": "5 мг, 30 таблеток",
        "description": "Блокатор кальциевых каналов для снижения артериального давления."
    },
    {
        "name": "Аторис",
        "active_substance": "Аторвастатин",
        "category_key": "heart",
        "price": 1450,
        "manufacturer": "KRKA",
        "dosage": "20 мг, 30 таблеток",
        "description": "Гиполипидемический препарат группы статинов."
    },
    {
        "name": "Валз",
        "active_substance": "Валсартан",
        "category_key": "heart",
        "price": 1200,
        "manufacturer": "KRKA",
        "dosage": "80 мг, 28 таблеток",
        "description": "Антагонист рецепторов ангиотензина II для лечения гипертензии."
    },

    # === ВИТАМИНЫ (vitamins) ===
    {
        "name": "Витрум",
        "active_substance": "Мультивитамины+Минералы",
        "category_key": "vitamins",
        "price": 1800,
        "manufacturer": "Unipharm",
        "dosage": "таблетки 60 шт",
        "description": "Комплекс витаминов и минералов для поддержания здоровья."
    },
    {
        "name": "Компливит",
        "active_substance": "Мультивитамины",
        "category_key": "vitamins",
        "price": 890,
        "manufacturer": "Фармстандарт",
        "dosage": "таблетки 60 шт",
        "description": "Витаминно-минеральный комплекс для взрослых."
    },
    {
        "name": "Алфавит",
        "active_substance": "Мультивитамины",
        "category_key": "vitamins",
        "price": 2100,
        "manufacturer": "Внешторг Фарма",
        "dosage": "таблетки 120 шт",
        "description": "Комплекс витаминов с учетом совместимости."
    },
    {
        "name": "Дуовит",
        "active_substance": "Мультивитамины",
        "category_key": "vitamins",
        "price": 950,
        "manufacturer": "KRKA",
        "dosage": "таблетки 30 шт",
        "description": "Витаминно-минеральный комплекс для поддержания иммунитета."
    },
    {
        "name": "Центрум",
        "active_substance": "Мультивитамины+Минералы",
        "category_key": "vitamins",
        "price": 2200,
        "manufacturer": "Wyeth",
        "dosage": "таблетки 30 шт",
        "description": "Сбалансированный комплекс витаминов и минералов."
    },
    {
        "name": "Супрадин",
        "active_substance": "Мультивитамины+Q10",
        "category_key": "vitamins",
        "price": 1650,
        "manufacturer": "Bayer",
        "dosage": "таблетки 30 шт",
        "description": "Витаминный комплекс с коэнзимом Q10 для энергии."
    },

    # === ЖЕЛУДОК (stomach) ===
    {
        "name": "Омез",
        "active_substance": "Омепразол",
        "category_key": "stomach",
        "price": 420,
        "manufacturer": "Dr. Reddy's",
        "dosage": "20 мг, 14 капсул",
        "description": "Ингибитор протонного насоса для лечения гастрита и язвы."
    },
    {
        "name": "Мезим",
        "active_substance": "Панкреатин",
        "category_key": "stomach",
        "price": 320,
        "manufacturer": "Berlin-Chemie",
        "dosage": "10000 ЕД, 20 таблеток",
        "description": "Ферментный препарат для улучшения пищеварения."
    },
    {
        "name": "Креон",
        "active_substance": "Панкреатин",
        "category_key": "stomach",
        "price": 850,
        "manufacturer": "Abbott",
        "dosage": "25000 ЕД, 20 капсул",
        "description": "Микрокапсулы с ферментами поджелудочной железы."
    },
    {
        "name": "Гевискон",
        "active_substance": "Алгинат натрия+Гидрокарбонат натрия",
        "category_key": "stomach",
        "price": 680,
        "manufacturer": "Reckitt Benckiser",
        "dosage": "таблетки 16 шт",
        "description": "Антацидное средство при изжоге и гастроэзофагеальном рефлюксе."
    },
    {
        "name": "Мотилиум",
        "active_substance": "Домперидон",
        "category_key": "stomach",
        "price": 550,
        "manufacturer": "Janssen-Cilag",
        "dosage": "10 мг, 30 таблеток",
        "description": "Противорвотное средство, ускоряет пищеварение."
    },
    {
        "name": "Имодиум",
        "active_substance": "Лоперамид",
        "category_key": "stomach",
        "price": 380,
        "manufacturer": "Janssen-Cilag",
        "dosage": "2 мг, 6 капсул",
        "description": "Средство от диареи, замедляет перистальтику кишечника."
    },

    # === АЛЛЕРГИЯ (allergy) ===
    {
        "name": "Зиртек",
        "active_substance": "Цетиризин",
        "category_key": "allergy",
        "price": 520,
        "manufacturer": "UCB",
        "dosage": "10 мг, 20 таблеток",
        "description": "Антигистаминный препарат для лечения аллергии и крапивницы."
    },
    {
        "name": "Зодак",
        "active_substance": "Цетиризин",
        "category_key": "allergy",
        "price": 390,
        "manufacturer": "Zentiva",
        "dosage": "10 мг, 20 таблеток",
        "description": "Противоаллергическое средство второго поколения."
    },
    {
        "name": "Кларитин",
        "active_substance": "Лоратадин",
        "category_key": "allergy",
        "price": 580,
        "manufacturer": "Bayer",
        "dosage": "10 мг, 7 таблеток",
        "description": "Антигистаминный препарат для лечения аллергического ринита."
    },
    {
        "name": "Супрастин",
        "active_substance": "Хлоропирамин",
        "category_key": "allergy",
        "price": 450,
        "manufacturer": "EGIS",
        "dosage": "25 мг, 20 таблеток",
        "description": "Антигистаминный препарат первого поколения."
    },
    {
        "name": "Эриус",
        "active_substance": "Дезлоратадин",
        "category_key": "allergy",
        "price": 1200,
        "manufacturer": "MSD",
        "dosage": "5 мг, 7 таблеток",
        "description": "Современный антигистаминный препарат третьего поколения."
    },
    {
        "name": "Аллергодил",
        "active_substance": "Азеластин",
        "category_key": "allergy",
        "price": 890,
        "manufacturer": "Meda",
        "dosage": "спрей назальный 10 мл",
        "description": "Противоаллергический назальный спрей."
    },
]


def seed_db():
    print("⏳ Connecting to MongoDB...")
    client = MongoClient(MONGO_URI)
    db = client[DB_NAME]
    collection = db[COLLECTION_NAME]
    
    print(f"🗑️  Cleaning collection '{COLLECTION_NAME}' in '{DB_NAME}'...")
    collection.delete_many({})
    try:
        collection.drop_indexes()
        print("Dropped all indexes.")
    except Exception as e:
        print(f"Index drop warning: {e}")
    
    medicines = []
    print(f"⚙️  Generating {len(MEDICINES_DATA)} medicines...")
    
    for med_data in MEDICINES_DATA:
        med = {
            "_id": str(uuid.uuid4()),
            "id": str(uuid.uuid4()),
            "name": med_data["name"],
            "name_lower": med_data["name"].lower(),
            "manufacturer": med_data["manufacturer"],
            "active_substances": [med_data["active_substance"]],
            "description": med_data["description"],
            "price": med_data["price"],
            "category": med_data["category_key"],
            "category_name": CATEGORIES[med_data["category_key"]],
            "prescription_required": False,
            "dosage": med_data["dosage"],
            "contraindications": "Повышенная чувствительность к компонентам, беременность, период лактации.",
            "stock": random.choice([10, 50, 100, 25, 40, 60, 80]),
            "analogs": [],
            "image_url": None,
            "created_at": datetime.now(),
            "updated_at": datetime.now()
        }
        med["_id"] = med["id"]
        medicines.append(med)
    
    # Линковка аналогов
    for med in medicines:
        my_substance = med["active_substances"][0]
        analogs_ids = [m["id"] for m in medicines if m["active_substances"][0] == my_substance and m["id"] != med["id"]]
        if len(analogs_ids) > 5:
            analogs_ids = random.sample(analogs_ids, 5)
        med["analogs"] = analogs_ids
    
    print("💾 Saving to database...")
    if medicines:
        collection.insert_many(medicines)
        print(f"✅ Done! Added {len(medicines)} medicines.")
        
        for cat_key in CATEGORIES.keys():
            count = collection.count_documents({"category": cat_key})
            print(f"  📁 {cat_key}: {count} medicines")
        
        print("\n🔍 Creating indexes...")
        collection.create_index([("name", "text"), ("active_substances", "text"), ("description", "text")])
        collection.create_index("category")
        collection.create_index("active_substances")
        collection.create_index("manufacturer")
        print("✅ Indexes created.")
    else:
        print("⚠️ No medicines generated!")


if __name__ == "__main__":
    seed_db()


# ---------------------------------------------------------
# БАЗА ЗНАНИЙ (Расширенная)
# ---------------------------------------------------------

CATEGORIES = {
    "pain": "Обезболивающие и НПВС",
    "spasm": "Спазмолитики",
    "antibiotic": "Антибиотики",
    "allergy": "Антигистаминные",
    "stomach": "Желудочно-кишечные",
    "heart": "Сердечно-сосудистые",
    "cold": "Простуда и грипп",
    "vitamins": "Витамины и БАДы",
    "sedative": "Успокоительные",
    "nootropic": "Ноотропы",
    "antiviral": "Противовирусные",
    "antifungal": "Противогрибковые"
}

# Данные: Активное вещество -> {category, base_price, brands, description_template}
DATA_SOURCE = {
    # --- БОЛЕУТОЛЯЮЩИЕ ---
    "Ибупрофен": {
        "category": CATEGORIES["pain"],
        "base_price": 500,
        "brands": ["Нурофен", "Миг 400", "Ибуфен", "Адвил", "Фаспик", "Бруфен", "Ибупром", "Солизимб", "Долгит"],
        "desc": "Нестероидный противовоспалительный препарат (НПВП). Оказывает обезболивающее, жаропонижающее и противовоспалительное действие."
    },
    "Парацетамол": {
        "category": CATEGORIES["pain"],
        "base_price": 200,
        "brands": ["Панадол", "Эффералган", "Цефекон", "Тайленол", "Перфалган", "Колдрекс", "Фервекс", "Апап"],
        "desc": "Анальгетик-антипиретик. Обладает обезболивающим и жаропонижающим действием. Блокирует ЦОГ преимущественно в ЦНС."
    },
    "Ацетилсалициловая кислота": {
        "category": CATEGORIES["pain"],
        "base_price": 150,
        "brands": ["Аспирин", "Упсарин Упса", "Тромбо АСС", "Кардиомагнил", "Аспикор", "Ацекардол"],
        "desc": "НПВП, оказывает анальгезирующее, жаропонижающее, противовоспалительное и антиагрегантное действие."
    },
    "Нимесулид": {
        "category": CATEGORIES["pain"],
        "base_price": 800,
        "brands": ["Нимесил", "Найз", "Нимика", "Немулек", "Апонил", "Нимесулид-Тева", "Пролид"],
        "desc": "Селективный ингибитор ЦОГ-2. Оказывает выраженное противовоспалительное, обезболивающее и жаропонижающее действие."
    },
    "Диклофенак": {
        "category": CATEGORIES["pain"],
        "base_price": 400,
        "brands": ["Вольтарен", "Диклак", "Ортофен", "Диклоген", "Наклофен", "Дикловит", "Раптен"],
        "desc": "НПВП, производное фенилуксусной кислоты. Обладает выраженным противовоспалительным и болеутоляющим эффектом."
    },
    "Кеторолак": {
        "category": CATEGORIES["pain"],
        "base_price": 600,
        "brands": ["Кетанов", "Кеторол", "Кетокам", "Долак", "Акьюлар", "Кетофрил"],
        "desc": "НПВП с выраженным анальгезирующим эффектом, по силе сопоставимым с морфином, но не вызывающим зависимости."
    },
    "Метамизол натрия": {
        "category": CATEGORIES["pain"],
        "base_price": 250,
        "brands": ["Анальгин", "Баралгин М", "Спазмалгон", "Темпалгин", "Пенталгин"],
        "desc": "Производное пиразолона. Оказывает анальгезирующее, жаропонижающее и слабое противовоспалительное действие."
    },

    # --- СПАЗМОЛИТИКИ ---
    "Дротаверин": {
        "category": CATEGORIES["spasm"],
        "base_price": 450,
        "brands": ["Но-шпа", "Доверин", "Спазмол", "Нош-Бра", "Спазоверин", "Дротаверин-Эллипс"],
        "desc": "Миотропный спазмолитик. Понижает тонус гладких мышц внутренних органов, снижает их двигательную активность."
    },
    "Папаверин": {
        "category": CATEGORIES["spasm"],
        "base_price": 300,
        "brands": ["Папаверин буфус", "Папаверин-Виал", "Папазол"],
        "desc": "Спазмолитическое средство, оказывает гипотензивное действие. Снижает тонус и расслабляет гладкие мышцы."
    },

    # --- АНТИБИОТИКИ ---
    "Амоксициллин": {
        "category": CATEGORIES["antibiotic"],
        "base_price": 1200,
        "brands": ["Флемоксин Солютаб", "Амосин", "Экобол", "Оспамокс", "Амоксиклав", "Аугментин"],
        "desc": "Антибиотик группы полусинтетических пенициллинов широкого спектра действия.",
        "recipe": True
    },
    "Азитромицин": {
        "category": CATEGORIES["antibiotic"],
        "base_price": 1500,
        "brands": ["Сумамед", "Хемомицин", "Азитрус", "Зи-Фактор", "Сумазид", "Азитрал"],
        "desc": "Антибиотик группы макролидов - азалид. Обладает широким спектром антимикробного действия.",
        "recipe": True
    },
    "Ципрофлоксацин": {
        "category": CATEGORIES["antibiotic"],
        "base_price": 800,
        "brands": ["Ципролет", "Цифран", "Ципринол", "Басиджен", "Квинтор"],
        "desc": "Противомикробный препарат широкого спектра действия группы фторхинолонов.",
        "recipe": True
    },
    "Кларитромицин": {
        "category": CATEGORIES["antibiotic"],
        "base_price": 1800,
        "brands": ["Клацид", "Фромилид", "Клабакс", "Экозитрин"],
        "desc": "Полусинтетический антибиотик группы макролидов. Оказывает антибактериальное действие.",
        "recipe": True
    },

    # --- АЛЛЕРГИЯ ---
    "Лоратадин": {
        "category": CATEGORIES["allergy"],
        "base_price": 400,
        "brands": ["Кларитин", "Ломилан", "Кларготил", "Кларидол", "Лорагексал"],
        "desc": "Блокатор гистаминовых H1-рецепторов. Оказывает противоаллергическое, противозудное, антиэкссудативное действие."
    },
    "Цетиризин": {
        "category": CATEGORIES["allergy"],
        "base_price": 500,
        "brands": ["Зиртек", "Цетрин", "Зодак", "Парлазин", "Аллертек", "Летзен"],
        "desc": "Конкурентный антагонист гистамина, метаболит гидроксизина. Предупреждает развитие и облегчает течение аллергических реакций."
    },
    "Дезлоратадин": {
        "category": CATEGORIES["allergy"],
        "base_price": 1800,
        "brands": ["Эриус", "Дезал", "Блогир-3", "Лордестин", "Эзлор", "Элизей"],
        "desc": "Блокатор H1-гистаминовых рецепторов длительного действия. Является первичным активным метаболитом лоратадина."
    },
    "Хлоропирамин": {
        "category": CATEGORIES["allergy"],
        "base_price": 1200,
        "brands": ["Супрастин", "Хлоропирамин-Ферейн"],
        "desc": "Хлорированный аналог трипеленамина (пирибензамина) - классический антигистаминный препарат, принадлежащий к группе этилендиаминовых антигистаминных препаратов."
    },

    # --- ЖЕЛУДОК ---
    "Омепразол": {
        "category": CATEGORIES["stomach"],
        "base_price": 300,
        "brands": ["Омез", "Ультоп", "Лосек", "Гастрозол", "Омитокс", "Ортанол"],
        "desc": "Ингибитор протонного насоса, снижает кислотопродукцию - тормозит активность Н+/К+-АТФазы в париетальных клетках желудка."
    },
    "Панкреатин": {
        "category": CATEGORIES["stomach"],
        "base_price": 350,
        "brands": ["Мезим", "Креон", "Панзинорм", "Микразим", "Эрмиталь", "Пензитал", "Фестал"],
        "desc": "Ферментное средство. Содержит панкреатические ферменты - амилазу, липазу и протеазы, которые облегчают переваривание углеводов, жиров и белков."
    },
    "Лоперамид": {
        "category": CATEGORIES["stomach"],
        "base_price": 150,
        "brands": ["Имодиум", "Лопедиум", "Диара", "Веро-Лоперамид", "Стоперан"],
        "desc": "Симптоматическое противодиарейное средство. Уменьшает тонус и моторику гладкой мускулатуры кишечника."
    },
    "Домперидон": {
        "category": CATEGORIES["stomach"],
        "base_price": 500,
        "brands": ["Мотилиум", "Мотилак", "Пассажикс", "Домстал", "Мотониум"],
        "desc": "Противорвотное средство, центральный блокатор дофаминовых рецепторов."
    },

    # --- СЕРДЦЕ ---
    "Бисопролол": {
        "category": CATEGORIES["heart"],
        "base_price": 1100,
        "brands": ["Конкор", "Бидоп", "Кординю", "Нипертен", "Биол", "Бисогамма"],
        "desc": "Селективный бета1-адреноблокатор, без собственной симпатомиметической активности.",
        "recipe": True
    },
    "Эналаприл": {
        "category": CATEGORIES["heart"],
        "base_price": 250,
        "brands": ["Энап", "Рениприл", "Энам", "Берлиприл", "Эднит"],
        "desc": "Ингибитор АПФ. Антигипертензивный препарат, механизм его действия связан с угнетением активности АПФ.",
        "recipe": True
    },
    "Аторвастатин": {
        "category": CATEGORIES["heart"],
        "base_price": 1800,
        "brands": ["Липримар", "Аторис", "Торвакард", "Липтонорм", "Атомакс"],
        "desc": "Гиполипидемическое средство группы статинов. Селективный конкурентный ингибитор ГМГ-КоА-редуктазы.",
        "recipe": True
    },
    "Амлодипин": {
        "category": CATEGORIES["heart"],
        "base_price": 600,
        "brands": ["Норваск", "Амлотоп", "Кардилопин", "Тенокс", "Калчек"],
        "desc": "Блокатор медленных кальциевых каналов (антагонист ионов кальция), производит антиангинальный и гипотензивный эффект.",
        "recipe": True
    },

    # --- ПРОСТУДА ---
    "Ксилометазолин": {
        "category": CATEGORIES["cold"],
        "base_price": 400,
        "brands": ["Отривин", "Снуп", "Тизин", "Риностоп", "ДляНос", "Ксилен", "Ринонорм"],
        "desc": "Сосудосуживающее средство для местного применения в ЛОР-практике. Альфа-адреномиметик."
    },
    "Ацетилцистеин": {
        "category": CATEGORIES["cold"],
        "base_price": 650,
        "brands": ["АЦЦ", "Флуимуцил", "Викс Актив", "Эспа-Нац", "Аццетин"],
        "desc": "Муколитическое средство. Разжижает мокроту и облегчает ее выведение."
    },
    "Амброксол": {
        "category": CATEGORIES["cold"],
        "base_price": 300,
        "brands": ["Лазолван", "Амбробене", "Амброгексал", "Халиксол", "Флавамед"],
        "desc": "Муколитическое и отхаркивающее средство, стимулирует выработку сурфактанта."
    },
    "Ибупрофен+Парацетамол": {
        "category": CATEGORIES["cold"],
        "base_price": 900,
        "brands": ["Ибуклин", "Некст", "Брустан", "Нурофен Лонг"],
        "desc": "Комбинированный препарат, оказывает анальгезирующее, противовоспалительное и жаропонижающее действие."
    },

    # --- РАЗНОЕ ---
    "Метформин": {
        "category": CATEGORIES["vitamins"], # Временно сюда, хотя диабет
        "base_price": 500,
        "brands": ["Глюкофаж", "Сиофор", "Метфогамма", "Глиформин", "Форметин"],
        "desc": "Пероральное гипогликемическое средство из группы бигуанидов.",
        "recipe": True
    },
    "Флуконазол": {
        "category": CATEGORIES["antifungal"],
        "base_price": 200,
        "brands": ["Дифлюкан", "Микосист", "Флюкостат", "Дифлазон", "Микофлюкан"],
        "desc": "Противогрибковое средство, обладает высокоспецифичным действием, ингибируя активность ферментов грибов.",
        "recipe": True
    },
    "Ацикловир": {
        "category": CATEGORIES["antiviral"],
        "base_price": 250,
        "brands": ["Зовиракс", "Ацикловир-Акрихин", "Герперакс", "Ацигерпин"],
        "desc": "Противовирусный препарат, особенно эффективен в отношении вирусов простого герпеса.",
        "recipe": True
    },
    "Глицин": {
        "category": CATEGORIES["nootropic"],
        "base_price": 150,
        "brands": ["Глицин Био", "Глицин Форте", "Глицин-Канон"],
        "desc": "Метаболический препарат, нормализует процессы защитного торможения в ЦНС, уменьшает психоэмоциональное напряжение."
    },
     "Валсартан": {
        "category": CATEGORIES["heart"],
        "base_price": 1500,
        "brands": ["Валз", "Вальсакор", "Диован", "Нортиван"],
        "desc": "Антигипертензивное средство, антагонист рецепторов ангиотензина II.",
        "recipe": True
    },
    "Индапамид": {
        "category": CATEGORIES["heart"],
        "base_price": 600,
        "brands": ["Арифон", "Индап", "Ионик", "Равел СР"],
        "desc": "Диуретик и антигипертензивное средство, производное сульфонамида.",
        "recipe": True
    },
    "Силденафил": {
        "category": CATEGORIES["vitamins"], # Условно
        "base_price": 2500,
        "brands": ["Виагра", "Динамико", "Визарсин", "Максигра"],
        "desc": "Средство для лечения эректильной дисфункции, ингибитор ФДЭ-5.",
        "recipe": True
    },
    "Таурин": {
        "category": CATEGORIES["vitamins"],
        "base_price": 600,
        "brands": ["Тауфон", "Дибикор", "Кардиоактив Таурин"],
        "desc": "Метаболическое средство, стимулирует репарацию и регенерацию, нормализует функции клеточных мембран."
    },
    "Фенибут": {
        "category": CATEGORIES["nootropic"],
        "base_price": 1200,
        "brands": ["Ноофен", "Анвифен", "Фенибут-ЛекТ"],
        "desc": "Ноотропное средство, облегчает ГАМК-опосредованную передачу нервных импульсов в ЦНС.",
        "recipe": True
    }
}

DOSAGE_TYPES = ["таблетки", "капсулы", "сироп", "раствор", "мазь", "гель"]
DOSAGES = [
    "10 мг, 10 шт", "10 мг, 20 шт", "20 мг, 10 шт", 
    "50 мг, 30 шт", "100 мг, 20 шт", "400 мг, 10 шт", 
    "500 мг, 10 шт", "1000 мг, 60 шт", "Форте 10 шт"
]

MANUFACTURERS = ["Bayer", "Sanofi", "Teva", "Stada", "Pfizer", "KRKA", "Novartis", "Gedeon Richter", "Нижфарм", "Акрихин", "Фармстандарт"]

CONTRAINDICATIONS_TEMPLATE = "Повышенная чувствительность к компонентам препарата, детский возраст до 3 лет, беременность (во 2 и 3 триместрах), период лактации."

def create_medicine(name, active_substance, category, base_price, description, is_recipe, manufacturer=None, is_generic=False):
    is_syrup = "сироп" in name.lower() or "раствор" in name.lower()
    
    price = base_price
    if is_generic:
         price = base_price + random.randint(-50, 100)
    else:
        # Бренды дороже
        price = base_price * random.uniform(1.5, 3.5) + random.randint(0, 50)
    
    if is_syrup:
        price *= 1.2
        
    actual_manufacturer = manufacturer if manufacturer else "Generic Pharm"
    
    # Генерация случайной дозировки, если она не указана в имени
    dosage_str = ""
    for d in DOSAGES:
        if d in name:
            dosage_str = d
            break
    if not dosage_str:
        dosage_str = random.choice(DOSAGES)
        name = f"{name} {dosage_str}"

    return {
        "_id": str(uuid.uuid4()), # Генерируем ID здесь, чтобы управлять связями
        "id": str(uuid.uuid4()), # Дублируем для совместимости с моделью Pydantic, которая ждет 'id'
        "name": name,
        "name_lower": name.lower(), # Для поиска
        "manufacturer": actual_manufacturer,
        "active_substances": [active_substance],
        "description": description,
        "price": round(price),
        "category": category,
        "prescription_required": is_recipe,
        "dosage": dosage_str,
        "contraindications": CONTRAINDICATIONS_TEMPLATE,
        "stock": random.choice([0, 0, 10, 50, 100, 25, 4]), # Иногда нет в наличии
        "analogs": [], # Заполним позже
        "image_url": None, # Можно добавить заглушку
        "created_at": datetime.now(),
        "updated_at": datetime.now()
    }

def seed_db():
    print("⏳ Connecting to MongoDB...")
    client = MongoClient(MONGO_URI)
    db = client[DB_NAME]
    collection = db[COLLECTION_NAME]
    
    print(f"🗑️  Cleaning collection '{COLLECTION_NAME}' in '{DB_NAME}'...")
    collection.delete_many({})
    try:
        collection.drop_indexes()
        print("Dropped all indexes.")
    except Exception as e:
        print(f"Index drop warning: {e}")
    
    medicines = []
    
    print("⚙️  Generating medicines...")
    
    # ---------------------------------------------------------
    # ГАРАНТИРОВАННЫЕ ЛЕКАРСТВА (Точные совпадения для демо)
    # ---------------------------------------------------------
    guaranteed_medicines = [
        {
            "name": "Супрастин",
            "active_substance": "Хлоропирамин", 
            "category": CATEGORIES["allergy"],
            "description": "Антигистаминный препарат первого поколения. Применяется для лечения аллергии, крапивницы, зуда. Вызывает сонливость.",
            "price": 350,
            "manufacturer": "EGIS",
            "dosage": "25 мг, 20 таб",
            "image_url": "https://m.media-amazon.com/images/I/71u+MhE5QeL._AC_SL1500_.jpg", # Placeholder
            "analogs": ["Хлоропирамин-Ферейн"]
        },
        {
            "name": "Но-шпа",
            "active_substance": "Дротаверин",
            "category": CATEGORIES["spasm"],
            "description": "Оригинальный препарат дротаверина. Спазмолитик. Устраняет спазмы гладкой мускулатуры ЖКТ, желчевыводящих и мочевыводящих путей.",
            "price": 280,
            "manufacturer": "Sanofi",
            "dosage": "40 мг, 60 таб",
            "image_url": "https://example.com/nospa.jpg",
            "analogs": ["Дротаверин"]
        },
        {
            "name": "Нурофен",
            "active_substance": "Ибупрофен",
            "category": CATEGORIES["pain"],
            "description": "Обезболивающее, жаропонижающее и противовоспалительное средство. Содержит ибупрофен.",
            "price": 400,
            "manufacturer": "Reckitt Benckiser",
            "dosage": "200 мг, 12 таб",
            "image_url": "https://example.com/nurofen.jpg",
            "analogs": ["Ибупрофен", "Миг 400"]
        },
        {
            "name": "Парацетамол",
            "active_substance": "Парацетамол",
            "category": CATEGORIES["pain"],
            "description": "Анальгетик-антипиретик. Применяется при головной боли, зубной боли, лихорадке.",
            "price": 80,
            "manufacturer": "Фармстандарт",
            "dosage": "500 мг, 20 таб",
            "image_url": "https://example.com/paraceramol.jpg",
            "analogs": ["Панадол", "Эффералган"]
        }
    ]

    for item in guaranteed_medicines:
        med = {
            "_id": str(uuid.uuid4()),
            "id": str(uuid.uuid4()),
            "name": item["name"],
            "name_lower": item["name"].lower(),
            "manufacturer": item["manufacturer"],
            "active_substances": [item["active_substance"]],
            "description": item["description"],
            "price": item["price"],
            "category": item["category"],
            "prescription_required": False,
            "dosage": item["dosage"],
            "contraindications": CONTRAINDICATIONS_TEMPLATE,
            "stock": 100,
            "analogs": [], # Свяжем позже
            "image_url": item["image_url"],
            "created_at": datetime.now(),
            "updated_at": datetime.now()
        }
        # align ids
        med["_id"] = med["id"]
        medicines.append(med)


    for active_substance, info in DATA_SOURCE.items():
        category = info["category"]
        base_price = info["base_price"]
        desc = info.get("desc", "")
        # ... rest of the loop remains
        is_recipe = info.get("recipe", False)
        
        # 1. Генерируем Дженерик (несколько видов)
        for _ in range(random.randint(1, 3)):
            med = create_medicine(
                name=active_substance,
                active_substance=active_substance,
                category=category,
                base_price=base_price,
                description=f"Недорогой аналог. {desc}",
                is_recipe=is_recipe,
                is_generic=True,
                manufacturer=random.choice(["Фармстандарт", "Дальхимфарм", "Озон", "Биосинтез"])
            )
            # Приводим id и _id к одному
            med["_id"] = med["id"] 
            medicines.append(med)
            
        # 2. Генерируем Бренды
        for brand in info["brands"]:
            # Skip if brand is in guaranteed list to avoid duplicates with random data
            if any(g['name'] == brand for g in guaranteed_medicines):
                continue

            # Для каждого бренда 1-2 дозировки
            for _ in range(random.randint(1, 2)):
                med = create_medicine(
                    name=brand,
                    active_substance=active_substance,
                    category=category,
                    base_price=base_price,
                    description=f"{desc} Оригинальный препарат от надежного производителя.",
                    is_recipe=is_recipe,
                    manufacturer=random.choice(MANUFACTURERS)
                )
                med["_id"] = med["id"]
                medicines.append(med)

    print(f"📦 Generated {len(medicines)} medicines. Linking analogs...")

    
    # Линковка аналогов
    # Аналоги - это лекарства с тем же active_substance
    for med in medicines:
        my_substance = med["active_substances"][0]
        my_id = med["id"]
        
        # Ищем все с таким же активным веществом, исключая себя
        analogs_ids = [m["id"] for m in medicines if m["active_substances"][0] == my_substance and m["id"] != my_id]
        
        # Если аналогов слишком много, берем случайные 10
        if len(analogs_ids) > 10:
            analogs_ids = random.sample(analogs_ids, 10)
            
        med["analogs"] = analogs_ids

    print("💾 Saving to database...")
    if medicines:
        collection.insert_many(medicines)
        print("✅ Done!")
        
        print("🔍 Creating indexes...")
        collection.create_index([("name", "text"), ("active_substances", "text"), ("description", "text")])
        collection.create_index("active_substances")
        collection.create_index("manufacturer")
        print("✅ Indexes created.")
    else:
        print("⚠️ No medicines generated!")

if __name__ == "__main__":
    seed_db()