from fastapi import APIRouter, Depends, HTTPException, UploadFile, File, Query
from typing import List, Optional
import time
import os
import json

from ....core.database import get_db, get_redis
from ....core.config import settings
from ....schemas.medicine import (
    MedicineCreate,
    MedicineResponse,
    MedicineSearchResponse,
    MedicineRecognitionResponse,
    MedicineAnalogResponse
)
from ....services.medicine_service import MedicineService
from ....services.image_recognition_service import ImageRecognitionService

router = APIRouter()


@router.get("/popular", response_model=List[MedicineResponse])
async def get_popular_medicines(
    db = Depends(get_db),
):
    """Получить список популярных лекарств.

    Временно без Redis-кэша, чтобы избежать ошибок 500,
    если Redis не запущен.
    """
    try:
        service = MedicineService(db)
        medicines = await service.get_popular_medicines()
        return medicines
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/", response_model=MedicineResponse, status_code=201)
async def create_medicine(
    medicine: MedicineCreate,
    db = Depends(get_db),
):
    """Создать новое лекарство.

    Принимает JSON по схеме MedicineCreate и сохраняет в MongoDB.
    """
    try:
        service = MedicineService(db)
        result = await service.create_medicine(medicine.dict())
        return result
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.delete("/{medicine_id}", status_code=204)
async def delete_medicine(
    medicine_id: str,
    db = Depends(get_db),
):
    """Удалить лекарство по ID"""
    try:
      service = MedicineService(db)
      deleted = await service.delete_medicine(medicine_id)
      if not deleted:
          raise HTTPException(status_code=404, detail="Medicine not found")
      return
    except HTTPException:
      raise
    except Exception as e:
      raise HTTPException(status_code=500, detail=str(e))


@router.get("/search", response_model=MedicineSearchResponse)
async def search_medicines(
    q: str = Query(..., min_length=2),
    page: int = Query(1, ge=1),
    per_page: int = Query(20, ge=1, le=100),
    db = Depends(get_db)
):
    """Поиск лекарств по названию"""
    try:
        service = MedicineService(db)
        medicines, total = await service.search_medicines(q, page, per_page)
        
        return MedicineSearchResponse(
            medicines=medicines,
            total=total,
            page=page,
            per_page=per_page
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/recognize", response_model=MedicineRecognitionResponse)
async def recognize_medicine(
    image: UploadFile = File(...),
    db = Depends(get_db)
):
    """Распознать лекарство по изображению"""
    try:
        # Валидация файла
        if not image.filename:
            raise HTTPException(status_code=400, detail="No file provided")
        
        file_ext = os.path.splitext(image.filename)[1].lower()
        if file_ext not in settings.allowed_extensions:
            raise HTTPException(
                status_code=400, 
                detail=f"Unsupported file type. Allowed: {', '.join(settings.allowed_extensions)}"
            )
        
        if image.size > settings.max_file_size:
            raise HTTPException(
                status_code=400, 
                detail=f"File too large. Max size: {settings.max_file_size // (1024*1024)}MB"
            )
        
        # Распознавание
        start_time = time.time()
        recognition_service = ImageRecognitionService()
        medicine_service = MedicineService(db)
        
        # Сохранение временного файла
        temp_path = f"temp_{int(time.time())}_{image.filename}"
        with open(temp_path, "wb") as buffer:
            content = await image.read()
            buffer.write(content)
        
        try:
            # Распознавание изображения (передаем db для поиска)
            result = await recognition_service.recognize_medicine(temp_path, db=db)
            
            if not result or result['confidence'] < settings.confidence_threshold:
                raise HTTPException(
                    status_code=404, 
                    detail="Medicine not recognized or confidence too low"
                )
            
            # Получение полной информации о лекарстве
            medicine = await medicine_service.get_medicine_by_id(result['medicine_id'])
            if not medicine:
                raise HTTPException(status_code=404, detail="Medicine not found")
            
            processing_time = time.time() - start_time
            
            return MedicineRecognitionResponse(
                medicine=medicine,
                confidence=result['confidence'],
                processing_time=processing_time
            )
        finally:
            # Удаление временного файла
            if os.path.exists(temp_path):
                os.remove(temp_path)
                
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/{medicine_id}", response_model=MedicineResponse)
async def get_medicine(
    medicine_id: str,
    db = Depends(get_db),
    redis_client = Depends(get_redis)
):
    """Получить информацию о лекарстве по ID"""
    try:
        # Проверяем кэш (если Redis доступен)
        cache_key = f"medicine:{medicine_id}"
        if redis_client:
            cached_data = redis_client.get(cache_key)
            if cached_data:
                import json
                return MedicineResponse(**json.loads(cached_data))
        
        # Получаем из БД
        service = MedicineService(db)
        medicine = await service.get_medicine_by_id(medicine_id)
        
        if not medicine:
            raise HTTPException(status_code=404, detail="Medicine not found")
        
        # Сохраняем в кэш (если Redis доступен)
        if redis_client:
            redis_client.setex(
                cache_key,
                settings.redis_cache_ttl,
                medicine.json()
            )
        
        return medicine
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/{medicine_id}/analogs", response_model=MedicineAnalogResponse)
async def get_medicine_analogs(
    medicine_id: str,
    db = Depends(get_db),
    redis_client = Depends(get_redis)
):
    """Получить аналоги лекарства"""
    try:
        # Проверяем кэш (если Redis доступен)
        cache_key = f"analogs:{medicine_id}"
        if redis_client:
            cached_data = redis_client.get(cache_key)
            if cached_data:
                import json
                return MedicineAnalogResponse(**json.loads(cached_data))
        
        # Получаем из БД
        service = MedicineService(db)
        analogs = await service.get_medicine_analogs(medicine_id)
        
        result = MedicineAnalogResponse(
            medicine_id=medicine_id,
            analogs=analogs
        )
        
        # Сохраняем в кэш (если Redis доступен)
        if redis_client:
            redis_client.setex(
                cache_key,
                settings.redis_cache_ttl,
                result.json()
            )
        
        return result
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))
