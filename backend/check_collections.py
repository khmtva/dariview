# -*- coding: utf-8 -*-
import asyncio
from motor.motor_asyncio import AsyncIOMotorClient
from loguru import logger

async def check_collections():
    client = AsyncIOMotorClient("mongodb://localhost:27017")
    db = client.pharmacy_db
    
    # Check if price_limits collection exists
    collections = await db.list_collection_names()
    print("Available collections:", collections)
    
    if 'price_limits' in collections:
        print("\n=== price_limits collection exists ===")
        # Get one document to see the structure
        sample = await db.price_limits.find_one()
        if sample:
            print("Sample document fields:", list(sample.keys()))
            print("Sample document:", sample)
        else:
            print("price_limits collection is empty")
    else:
        print("\n=== price_limits collection does NOT exist ===")
    
    # Check categories in medicines collection
    print("\n=== Categories in medicines collection ===")
    categories = await db.medicines.distinct("category")
    print("Available categories:", categories)
    
    # Check specific categories
    print("\n=== Checking specific categories ===")
    stomach_count = await db.medicines.count_documents({"category": "Пищеварение"})
    vitamins_count = await db.medicines.count_documents({"category": "Витамины и БАДы"})
    print(f"Пищеварение: {stomach_count} medicines")
    print(f"Витамины и БАДы: {vitamins_count} medicines")
    
    # Check for similar category names
    print("\n=== Searching for similar category names ===")
    for cat in categories:
        if 'витамин' in cat.lower() or 'пищевар' in cat.lower():
            count = await db.medicines.count_documents({"category": cat})
            print(f"{cat}: {count} medicines")
    
    client.close()

if __name__ == "__main__":
    asyncio.run(check_collections())
