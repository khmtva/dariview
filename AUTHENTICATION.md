# Система аутентификации и ролей

## Backend API

### Endpoints

#### Регистрация
```
POST /api/v1/auth/register
Body: {
  "email": "user@example.com",
  "username": "username",
  "password": "password123",
  "full_name": "Имя Фамилия" (опционально)
}
```

#### Вход
```
POST /api/v1/auth/login-json
Body: {
  "email": "user@example.com",
  "password": "password123"
}
Response: {
  "access_token": "jwt_token",
  "token_type": "bearer"
}
```

#### Получить информацию о текущем пользователе
```
GET /api/v1/auth/me
Headers: {
  "Authorization": "Bearer {token}"
}
```

#### Создать администратора (только для админов)
```
POST /api/v1/auth/create-admin
Headers: {
  "Authorization": "Bearer {admin_token}"
}
Body: {
  "email": "admin@example.com",
  "username": "admin",
  "password": "password123"
}
```

## Роли пользователей

### USER (Пользователь)
- Просмотр лекарств
- Поиск лекарств
- Распознавание лекарств
- Добавление в избранное
- Добавление в корзину
- Просмотр аналогов

### ADMIN (Администратор)
- Все права пользователя
- Добавление лекарств
- Удаление лекарств
- Управление базой данных
- Создание других администраторов
- Доступ к админ-панели

## Создание первого администратора

Для создания первого администратора можно использовать Python скрипт или напрямую через MongoDB:

```python
from app.services.auth_service import AuthService
from app.schemas.user import UserCreate
from app.models.user import UserRole
from app.core.database import async_db

async def create_first_admin():
    service = AuthService(async_db)
    admin = await service.create_user(
        UserCreate(
            email="admin@example.com",
            username="admin",
            password="admin123"
        ),
        role=UserRole.ADMIN
    )
    print(f"Admin created: {admin.email}")
```

Или через API после регистрации обычного пользователя, изменив роль в MongoDB:
```javascript
db.users.updateOne(
  { email: "user@example.com" },
  { $set: { role: "admin" } }
)
```

## Безопасность

- Пароли хешируются с помощью bcrypt
- JWT токены с истечением срока действия
- Проверка прав доступа на уровне API
- Защита от SQL-инъекций (MongoDB)
- Валидация входных данных через Pydantic


