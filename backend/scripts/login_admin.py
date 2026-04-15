import asyncio
from app.core.database import async_db
from app.core.security import create_access_token

async def login_admin():
    # Получаем админа
    admin = await async_db.users.find_one({'email': 'admin@pharmacy.com'})
    if admin:
        print(f'Admin found: {admin["email"]}')
        # Создаем JWT токен
        token = create_access_token(data={'sub': admin['email']})
        print(f'JWT Token: {token}')
        return token
    else:
        print('Admin not found')
        return None

if __name__ == "__main__":
    token = asyncio.run(login_admin())
    if token:
        print(f'\nUse this token for Authorization header:')
        print(f'Bearer {token}')
