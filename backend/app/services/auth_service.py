from typing import Optional
from datetime import datetime
import uuid
from ..models.user import User, UserRole
from ..schemas.user import UserCreate, UserResponse
from ..core.security import verify_password, get_password_hash, create_access_token
from ..core.database import get_db


class AuthService:
    """Сервис для аутентификации и управления пользователями"""
    
    def __init__(self, db):
        self.db = db
    
    async def create_user(self, user_data: UserCreate, role: UserRole = UserRole.USER) -> UserResponse:
        """Создание нового пользователя"""
        # Проверка существования пользователя
        existing_user = await self.db.users.find_one({"email": user_data.email})
        if existing_user:
            raise ValueError("User with this email already exists")
        
        existing_username = await self.db.users.find_one({"username": user_data.username})
        if existing_username:
            raise ValueError("User with this username already exists")
        
        # Создание пользователя
        user_id = str(uuid.uuid4())
        hashed_password = get_password_hash(user_data.password)
        
        user = User(
            id=user_id,
            email=user_data.email,
            username=user_data.username,
            hashed_password=hashed_password,
            role=role,
            full_name=user_data.full_name,
            created_at=datetime.utcnow(),
        )
        
        await self.db.users.insert_one(user.dict())
        
        return UserResponse(**user.dict())
    
    async def authenticate_user(self, email: str, password: str) -> Optional[User]:
        """Аутентификация пользователя"""
        user_doc = await self.db.users.find_one({"email": email})
        
        if not user_doc:
            return None
        
        user = User(**user_doc)
        
        if not verify_password(password, user.hashed_password):
            return None
        
        if not user.is_active:
            return None
        
        return user
    
    async def get_user_by_id(self, user_id: str) -> Optional[UserResponse]:
        """Получить пользователя по ID"""
        user_doc = await self.db.users.find_one({"id": user_id})
        
        if not user_doc:
            return None
        
        user = User(**user_doc)
        return UserResponse(**user.dict())
    
    async def get_user_by_email(self, email: str) -> Optional[UserResponse]:
        """Получить пользователя по email"""
        user_doc = await self.db.users.find_one({"email": email})
        
        if not user_doc:
            return None
        
        user = User(**user_doc)
        return UserResponse(**user.dict())
    
    def create_token_for_user(self, user: User) -> str:
        """Создать токен для пользователя"""
        token_data = {
            "sub": user.id,
            "email": user.email,
            "role": user.role.value,
        }
        return create_access_token(data=token_data)
    
    async def reset_password(self, email: str, new_password: str) -> bool:
        """Сброс пароля пользователя"""
        hashed_password = get_password_hash(new_password)
        
        result = await self.db.users.update_one(
            {"email": email},
            {"$set": {"hashed_password": hashed_password, "updated_at": datetime.utcnow()}}
        )
        
        return result.modified_count > 0


