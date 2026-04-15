"""
MongoDB Migration Script for Category Slugs
Updates category field from Russian names to English keys
Adds category_name field for display names
"""

import asyncio
from motor.motor_asyncio import AsyncIOMotorClient
from datetime import datetime

# Category mapping: Russian -> English slug
CATEGORY_MAP = {
    'Обезболивающие и НПВС': 'general',
    'Обезболивающие': 'general',
    'НПВС': 'general',
    'Общая': 'general',
    'Сердечно-сосудистые': 'heart',
    'Сердце': 'heart',
    'Сердечные': 'heart',
    'Сердечно-сосудистая система': 'heart',
    'Простуда и грипп': 'flu',
    'Простуда': 'flu',
    'Грипп': 'flu',
    'Витамины и минералы': 'vitamins',
    'Витамины': 'vitamins',
    'Пищеварение': 'digestion',
    'Желудочно-кишечные': 'digestion',
    'Желудок': 'digestion',
    'ЖКТ': 'digestion',
    'Аллергия': 'allergy',
    'Антигистаминные': 'allergy',
    'Антибиотики': 'antibiotics',
    'Противомикробные': 'antibiotics',
    'Дерматология': 'skin',
    'Кожа': 'skin',
    'Диабет': 'diabetes',
    'Сахарный диабет': 'diabetes',
}

# Reverse mapping for display names
CATEGORY_DISPLAY_NAMES = {
    'general': 'Общая',
    'heart': 'Сердечно-сосудистые препараты',
    'flu': 'Простуда и грипп',
    'vitamins': 'Витамины и минералы',
    'digestion': 'Пищеварение',
    'allergy': 'Аллергия',
    'antibiotics': 'Антибиотики',
    'skin': 'Дерматология',
    'diabetes': 'Диабет',
}

async def migrate_categories():
    """Migrate categories from Russian to English slugs"""
    
    # Connect to MongoDB
    client = AsyncIOMotorClient('mongodb://localhost:27017')
    db = client.pharmacy_db
    
    print("Starting category migration...")
    
    # First, let's see what categories exist
    print("\nCurrent categories in database:")
    categories = await db.medicines.distinct('category')
    for cat in categories:
        print(f"  - '{cat}'")
    
    # Update each document
    updated_count = 0
    async for doc in db.medicines.find({}):
        old_category = doc.get('category', '')
        
        if old_category in CATEGORY_MAP:
            new_category = CATEGORY_MAP[old_category]
            display_name = CATEGORY_DISPLAY_NAMES.get(new_category, old_category)
            
            # Update document
            await db.medicines.update_one(
                {'_id': doc['_id']},
                {
                    '$set': {
                        'category': new_category,
                        'category_name': display_name,
                        'updated_at': datetime.utcnow()
                    }
                }
            )
            updated_count += 1
            print(f"Updated: '{old_category}' -> '{new_category}' (display: '{display_name}')")
        elif old_category in CATEGORY_DISPLAY_NAMES:
            # Already in English, just add display name
            display_name = CATEGORY_DISPLAY_NAMES.get(old_category, old_category)
            await db.medicines.update_one(
                {'_id': doc['_id']},
                {
                    '$set': {
                        'category_name': display_name,
                        'updated_at': datetime.utcnow()
                    }
                }
            )
            updated_count += 1
            print(f"Added display name for: '{old_category}' -> '{display_name}')")
    
    print(f"\nMigration complete! Updated {updated_count} documents.")
    
    # Show new categories
    print("\nCategories after migration:")
    categories = await db.medicines.distinct('category')
    for cat in categories:
        count = await db.medicines.count_documents({'category': cat})
        print(f"  - '{cat}': {count} medicines")
    
    client.close()

if __name__ == '__main__':
    asyncio.run(migrate_categories())
