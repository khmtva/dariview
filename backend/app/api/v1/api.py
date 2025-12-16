from fastapi import APIRouter
from .endpoints import medicines

api_router = APIRouter()

# Подключаем роутеры
api_router.include_router(medicines.router, prefix="/medicines", tags=["medicines"])
