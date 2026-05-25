# -*- coding: utf-8 -*-
import asyncio
from motor.motor_asyncio import AsyncIOMotorClient
import re

async def check_price_matching():
    client = AsyncIOMotorClient("mongodb://localhost:27017")
    db = client.pharmacy_db
    
    # Get some medicines
    medicines = await db.medicines.find().limit(5).to_list(length=5)
    
    print("=== Checking price matching ===")
    for med in medicines:
        med_name = med.get('name', '')
        int_name = med.get('int_name', '')
        current_price = med.get('price', 0)
        
        print(f"\nMedicine: {med_name}")
        print(f"Int name: {int_name}")
        print(f"Current price: {current_price}")
        
        # Try to find in price_limits
        registry_item = await db.price_limits.find_one({
            "Торговое наименование": {"$regex": f"^{re.escape(med_name)}$", "$options": "i"}
        })
        
        if not registry_item and int_name:
            registry_item = await db.price_limits.find_one({
                "МНН": {"$regex": f"^{re.escape(int_name)}$", "$options": "i"}
            })
        
        if registry_item:
            print(f"✓ Found in price_limits!")
            print(f"  Manufacturer price: {registry_item.get('Предельная цена производителя')}")
            print(f"  Wholesale price: {registry_item.get('Предельная цена для оптовой реализации')}")
            print(f"  Retail price: {registry_item.get('Предельная цена для розничной реализации')}")
        else:
            print(f"✗ Not found in price_limits")
    
    # Also check how many medicines have matching price_limits
    total_meds = await db.medicines.count_documents({})
    print(f"\n=== Total medicines: {total_meds} ===")
    
    # Check a few more
    more_meds = await db.medicines.find().limit(10).to_list(length=10)
    matches = 0
    for med in more_meds:
        med_name = med.get('name', '')
        int_name = med.get('int_name', '')
        
        registry_item = await db.price_limits.find_one({
            "Торговое наименование": {"$regex": f"^{re.escape(med_name)}$", "$options": "i"}
        })
        
        if not registry_item and int_name:
            registry_item = await db.price_limits.find_one({
                "МНН": {"$regex": f"^{re.escape(int_name)}$", "$options": "i"}
            })
        
        if registry_item:
            matches += 1
    
    print(f"Matches in first 10 medicines: {matches}/10")
    
    client.close()

if __name__ == "__main__":
    asyncio.run(check_price_matching())
