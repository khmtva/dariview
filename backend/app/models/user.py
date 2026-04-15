from datetime import datetime
from typing import Optional
from enum import Enum
from pydantic import BaseModel, Field, EmailStr


class UserRole(str, Enum):
    """Роли пользователей"""
    USER = "user"
    ADMIN = "admin"


class User(BaseModel):
    """Модель пользователя для MongoDB"""
    id: str = Field(..., description="Уникальный идентификатор пользователя")
    email: EmailStr = Field(..., description="Email пользователя")
    username: str = Field(..., min_length=3, max_length=50, description="Имя пользователя")
    hashed_password: str = Field(..., description="Хешированный пароль")
    role: UserRole = Field(default=UserRole.USER, description="Роль пользователя")
    full_name: Optional[str] = Field(None, description="Полное имя")
    is_active: bool = Field(default=True, description="Активен ли пользователь")
    created_at: datetime = Field(default_factory=datetime.utcnow, description="Дата создания")
    updated_at: Optional[datetime] = Field(None, description="Дата обновления")
    
    class Config:
        json_encoders = {
            datetime: lambda v: v.isoformat()
        }
    
    def __repr__(self):
        return f"<User(id='{self.id}', email='{self.email}', role='{self.role}')>"


