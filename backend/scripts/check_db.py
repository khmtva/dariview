import asyncio
from motor.motor_asyncio import AsyncIOMotorClient

async def check():
    # Прямое подключение к твоей MongoDB
    client = AsyncIOMotorClient("mongodb://localhost:27017")
    db = client.pharmacy_db  # убедись, что имя базы совпадает
    
    # Пытаемся найти коллекцию с лекарствами
    # В FastAPI проектах она обычно называется 'medicines'
    collection = db.medicines
    
    count = await collection.count_documents({})
    print(f"\n[INFO] Найдено лекарств в базе: {count}")
    
    if count > 0:
        print("[INFO] Первые 5 названий:")
        cursor = collection.find({}).limit(5)
        async for med in cursor:
            print(f"  - {med.get('name')}")
    else:
        print("[WARNING] База пуста! Реестр не загружен.")
    
    client.close()

if __name__ == "__main__":
    asyncio.run(check())
