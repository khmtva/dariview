# -*- coding: utf-8 -*-
import asyncio
from motor.motor_asyncio import AsyncIOMotorClient

async def check_price_limits_names():
    client = AsyncIOMotorClient("mongodb://localhost:27017")
    db = client.pharmacy_db
    
    # Get sample from price_limits
    price_limits_samples = await db.price_limits.find().limit(10).to_list(length=10)
    
    print("=== Sample names in price_limits collection ===")
    for item in price_limits_samples:
        name = item.get('Торговое наименование', 'N/A')
        inn = item.get('МНН', 'N/A')
        print(f"Name: {name}")
        print(f"INN: {inn}")
        print()
    
    # Get sample from medicines
    medicines_samples = await db.medicines.find().limit(10).to_list(length=10)
    
    print("=== Sample names in medicines collection ===")
    for med in medicines_samples:
        name = med.get('name', 'N/A')
        inn = med.get('int_name', 'N/A')
        print(f"Name: {name}")
        print(f"INN: {inn}")
        print()
    
    client.close()

if __name__ == "__main__":
    asyncio.run(check_price_limits_names())
