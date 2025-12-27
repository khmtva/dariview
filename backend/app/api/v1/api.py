from fastapi import APIRouter
from .endpoints import medicines, auth

api_router = APIRouter()

# Подключаем роутеры
api_router.include_router(auth.router, prefix="/auth", tags=["auth"])
api_router.include_router(medicines.router, prefix="/medicines", tags=["medicines"])
