"""
Скрипт для автоматического создания администратора
Использование: python create_admin.py
"""
import asyncio
import sys
from app.core.database import async_db, init_db
from app.services.auth_service import AuthService
from app.schemas.user import UserCreate
from app.models.user import UserRole


async def create_admin():
    """Создание администратора"""
    # Инициализация базы данных
    await init_db()
    
    # Данные администратора из конфигурации
    from app.core.config import settings
    import secrets
    admin_email = settings.admin_email
    admin_username = settings.admin_username
    admin_password = settings.admin_password
    if not admin_password:
        admin_password = secrets.token_urlsafe(16)
        print(f"[INFO] No ADMIN_PASSWORD set, generated random: {admin_password}")
    admin_full_name = settings.admin_full_name
    
    # Проверяем, существует ли уже админ
    existing_admin = await async_db.users.find_one({"email": admin_email})
    if existing_admin:
        print(f"[ERROR] Administrator with email {admin_email} already exists!")
        print(f"   Username: {existing_admin.get('username', 'N/A')}")
        print(f"   Role: {existing_admin.get('role', 'N/A')}")
        return False
    
    # Проверяем, существует ли пользователь с таким username
    existing_user = await async_db.users.find_one({"username": admin_username})
    if existing_user:
        print(f"[ERROR] User with username {admin_username} already exists!")
        print(f"   Email: {existing_user.get('email', 'N/A')}")
        return False
    
    try:
        # Создаем администратора
        service = AuthService(async_db)
        admin = await service.create_user(
            UserCreate(
                email=admin_email,
                username=admin_username,
                password=admin_password,
                full_name=admin_full_name,
            ),
            role=UserRole.ADMIN
        )
        
        print("[SUCCESS] Administrator created successfully!")
        print(f"   Email: {admin.email}")
        print(f"   Username: {admin.username}")
        print(f"   Password: {admin_password}")
        print(f"   Role: {admin.role}")
        print("\n[WARNING] IMPORTANT: Change password after first login!")
        return True
        
    except ValueError as e:
        print(f"[ERROR] {e}")
        return False
    except Exception as e:
        print(f"[ERROR] Unexpected error: {e}")
        return False


if __name__ == "__main__":
    print("=" * 50)
    print("Creating Administrator")
    print("=" * 50)
    
    try:
        result = asyncio.run(create_admin())
        sys.exit(0 if result else 1)
    except KeyboardInterrupt:
        print("\n[ERROR] Interrupted by user")
        sys.exit(1)
    except Exception as e:
        print(f"\n[ERROR] Critical error: {e}")
        sys.exit(1)

