import asyncio
from motor.motor_asyncio import AsyncIOMotorClient
from app.core.config import settings

async def list_users():
    client = AsyncIOMotorClient(settings.mongodb_url)
    # Извлекаем имя базы данных из URL
    db_name = settings.mongodb_url.split('/')[-1]
    db = client[db_name]
    
    users = []
    async for user in db.users.find():
        users.append({
            'id': user.get('id'),
            'email': user.get('email'),
            'username': user.get('username'),
            'role': user.get('role'),
            'is_active': user.get('is_active'),
            'created_at': user.get('created_at')
        })
    
    print(f'Всего пользователей: {len(users)}')
    for user in users:
        print(f'  - {user["email"]} ({user["role"]})')
    
    client.close()

if __name__ == "__main__":
    asyncio.run(list_users())
