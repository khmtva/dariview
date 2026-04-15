"""
Автоматическое создание администратора при старте приложения
"""
import asyncio
import secrets
from app.core.database import async_db
from app.core.config import settings
from app.services.auth_service import AuthService
from app.schemas.user import UserCreate
from app.models.user import UserRole


async def ensure_admin_exists():
    """Проверяет и создает администратора, если его нет"""
    admin_email = settings.admin_email
    admin_username = settings.admin_username
    admin_password = settings.admin_password
    admin_full_name = settings.admin_full_name

    if not admin_password:
        admin_password = secrets.token_urlsafe(16)
        password_was_generated = True
    else:
        password_was_generated = False
    
    # Проверяем, существует ли уже админ
    existing_admin = await async_db.users.find_one({"email": admin_email})
    if existing_admin:
        print(f"[INFO] Administrator already exists: {admin_email}")
        return
    
    # Проверяем, существует ли пользователь с таким username
    existing_user = await async_db.users.find_one({"username": admin_username})
    if existing_user:
        print(f"[INFO] User with username {admin_username} already exists")
        return
    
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
        
        print("=" * 50)
        print("[SUCCESS] Administrator automatically created!")
        print(f"   Email: {admin.email}")
        print(f"   Username: {admin.username}")
        if password_was_generated:
            print(f"   Generated password: {admin_password}")
            print("[WARNING] ADMIN_PASSWORD was not set. A random password was generated.")
            print("[WARNING] Set ADMIN_PASSWORD in your .env to use a fixed password.")
        print("[WARNING] IMPORTANT: Change password after first login!")
        print("=" * 50)
        
    except Exception as e:
        print(f"[WARNING] Failed to create administrator automatically: {e}")
        print("   Use create_admin.py script to create manually")

