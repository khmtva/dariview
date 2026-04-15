from fastapi import APIRouter
# Здесь мы меняем импорт с medicines на medicines_fixed
from .endpoints import medicines_fixed as medicines, auth

api_router = APIRouter()

# Подключаем роутеры
api_router.include_router(auth.router, prefix="/auth", tags=["auth"])
# Теперь этот роутер будет брать функции из medicines_fixed.py
api_router.include_router(medicines.router, prefix="/medicines", tags=["medicines"])