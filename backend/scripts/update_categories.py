import asyncio
import sys
from pathlib import Path

# Добавляем путь к backend (родительская папка scripts)
backend_dir = Path(__file__).parent.parent
sys.path.insert(0, str(backend_dir))

from motor.motor_asyncio import AsyncIOMotorClient
from app.core.config import settings

# СЛОВАРЬ СООТВЕТСТВИЯ (Технический ключ -> То, что ищет бэкенд)
CATEGORY_MAP = {
    "painkillers": "Обезболивающие и НПВС",
    "fever": "Жар",
    "flu": "Простуда",
    "digestion": "Пищеварение",
    "heart": "Сердечно-сосудистые",
    "allergy": "Аллергия",
    "general": "Общие препараты",
    "vitamins": "Витамины"
}

# Маппинг категорий на ключевые слова для поиска
CATEGORY_KEYWORDS = {
    "painkillers": [
        "обезболивающее", "анальгетик", "боль", "головная боль", "зубная боль",
        "мигрень", "спазм", "кетонов", "анальгин", "баралгин", "цитрамон",
        "пенталгин", "нпвс", "противовоспалительное", "нурофен", "ибупрофен",
        "найз", "кетонал", "дексалгин", "адвил", "диклофенак", "вольтарен", 
        "диклак", "ортофен", "наклофен", "кеторолак", "кетанов", "кеторол", 
        "долак", "дротаверин", "но-шпа", "спазмалгон", "диклоген", "дикловит",
        "раптен", "кетокам", "акьюлар", "кетофрил", "папаверин", "папазол"
    ],
    "flu": [
        "грипп", "насморк", "кашель", "орви", "орз", "терафлю", "колдрекс", 
        "анвимакс", "звездочка", "ксилометазолин", "отривин", "снуп", "тизин", 
        "риностоп", "ацц", "амброксол", "лазолван", "амбробене", "флуимуцил",
        "длянос", "ксилен", "ринонорм", "ацетилцистеин", "викс", "халиксол", "флавамед"
    ],
    "general": [
        "общая", "антибиотики", "антисептики", "бинты", "пластырь", "амоксициллин", 
        "флемоксин", "азитромицин", "сумамед", "ципрофлоксацин", "ципролет", 
        "кларитромицин", "флуконазол", "дифлюкан", "ацикловир", "зовиракс",
        "метформин", "сиофор", "глицин", "амосин", "экобол", "оспамокс", "амоксиклав",
        "аугментин", "хемомицин", "азитрус", "сумазид", "цифран", "ципринол", "клацид",
        "фромилид", "глюкофаж", "дифлазон", "герперакс", "ацигерпин", "силденафил", 
        "виагра", "динамико", "фенибут", "анвифен", "таурин", "тауфон"
    ],
    "heart": [
        "сердце", "кардио", "гипертония", "давление", "артериальное",
        "корвалол", "валидол", "каптоприл", "эналаприл", "конкор", 
        "бисопролол", "энап", "аторвастатин", "липримар", "амлодипин", 
        "норваск", "валсартан", "вальсакор", "индапамид", "бидоп", "кординю",
        "нипертен", "биол", "рениприл", "энам", "берлиприл", "аторис", "амлотоп",
        "валз", "диован", "арифон", "индап"
    ],
    "digestion": [
        "пищеварение", "желудок", "кишечник", "изжога", "гастрит",
        "маалокс", "алмагель", "омез", "но-шпа", "мотилиум", "панкреатин", 
        "омепразол", "ультоп", "лосек", "креон", "мезим", "фестал", "лоперамид",
        "гастрозол", "омитокс", "ортанол", "панзинорм", "микразим", "эрмиталь",
        "пензитал", "домперидон", "мотилак", "пассажикс", "домстал"
    ],
    "allergy": [
        "аллергия", "антигистамин", "супрастин", "кларитин", "цетрин",
        "аллергодил", "фенистил", "лоратадин", "цетиризин", "зиртек", "зодак", 
        "эриус", "ломилан", "кларготил", "кларидол", "лорагексал", "парлазин", "аллертек"
    ],
    "fever": [
        "жар", "температура", "лихорадка", "жаропонижающее", "эффералган", 
        "парацетамол", "панадол", "цефекон", "аспирин", "ацетилсалициловая", "нимесил",
        "метамизол", "ибуклин", "некст", "брустан"
    ],
    "vitamins": [
        "витамин", "мультивитамин", "компливит", "витрум", "алфавит", "аевит"
    ]
}


def determine_category(medicine: dict) -> str:
    """Определяет технический ключ категории."""
    name = medicine.get("name", "").lower()
    description = medicine.get("description", "").lower()
    indications = medicine.get("indications", [])
    indications_text = " ".join(indications).lower() if indications else ""
    pharm_group = medicine.get("pharmacological_group", "").lower()
    
    search_text = f"{name} {description} {indications_text} {pharm_group}"
    
    category_scores = {}
    for category, keywords in CATEGORY_KEYWORDS.items():
        score = 0
        for keyword in keywords:
            if keyword in search_text:
                score += 1
        if score > 0:
            category_scores[category] = score
    
    if category_scores:
        return max(category_scores, key=category_scores.get)
    return None


async def update_medicine_categories():
    """Обновляет поле category для всех лекарств в базе."""
    client = AsyncIOMotorClient(settings.mongodb_url)
    db = client["pharmacy_db"]
    
    print(f"Подключение к базе: pharmacy_db")
    
    updated_count = 0
    skipped_count = 0
    
    async for medicine in db.medicines.find({}):
        # Определяем технический ключ (например, 'painkillers')
        category_key = determine_category(medicine)
        
        if category_key:
            # Превращаем его в русское название (например, 'Обезболивающие и НПВС')
            rus_category = CATEGORY_MAP.get(category_key, category_key)
            
            # Обновляем документ в базе
            await db.medicines.update_one(
                {"_id": medicine.get("_id")},
                {"$set": {"category": rus_category}}
            )
            print(f"✓ {medicine.get('name', 'Unknown')} → {rus_category}")
            updated_count += 1
        else:
            print(f"✗ {medicine.get('name', 'Unknown')} — категория не определена")
            skipped_count += 1
    
    print(f"\n{'='*50}")
    print(f"Обновлено: {updated_count}")
    print(f"Пропущено: {skipped_count}")
    print(f"{'='*50}")
    
    client.close()


if __name__ == "__main__":
    print("Обновление категорий лекарств в MongoDB...")
    print("=" * 50)
    asyncio.run(update_medicine_categories())