from fastapi import APIRouter, Depends, HTTPException, UploadFile, File, Query, Body, Request
import shutil
import uuid
import os
from typing import Any, List, Optional
import tempfile
import time
import json
import traceback
from loguru import logger
from duckduckgo_search import DDGS

from ....core.database import get_db, get_redis
from ....core.config import settings
from ....models.medicine import Medicine
from ....schemas.medicine import (
    MedicineCreate,
    MedicineUpdate,
    MedicineResponse,
    MedicineSearchResponse,
    MedicineRecognitionResponse,
    MedicineAnalogResponse
)
from ....services.medicine_service import MedicineService
from ....services.image_recognition_service import ImageRecognitionService
from ....services.ndda_integration_service import NDDAIntegrationService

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


@router.put("/{medicine_id}", response_model=MedicineResponse)
async def update_medicine(
    medicine_id: str,
    medicine_update: MedicineUpdate,
    db = Depends(get_db),
):
    """Обновить существующее лекарство"""
    try:
        service = MedicineService(db)
        updated = await service.update_medicine(medicine_id, medicine_update.dict(exclude_unset=True))
        if not updated:
            raise HTTPException(status_code=404, detail="Medicine not found")
        return updated
    except HTTPException:
        raise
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
    q: str = Query(None, min_length=2),
    active_substance: str = Query(None, min_length=2),
    page: int = Query(1, ge=1),
    per_page: int = Query(20, ge=1, le=100),
    use_ndda: bool = Query(True, description="Использовать NDDA для поиска"),
    db = Depends(get_db)
):
    """Поиск лекарств по названию или активному веществу"""
    try:
        ndda_service = NDDAIntegrationService(db)
        
        if active_substance:
            # Ищем по активному веществу
            all_results = await ndda_service.search_by_active_substance(active_substance, use_ndda=use_ndda)
        elif q:
            # Ищем по названию
            all_results = await ndda_service.search_medicines(q, use_ndda=use_ndda)
        else:
            all_results = []
        
        # Пагинация результатов
        start = (page - 1) * per_page
        end = start + per_page
        paginated_results = all_results[start:end]
        
        return MedicineSearchResponse(
            medicines=paginated_results,
            total=len(all_results),
            page=page,
            per_page=per_page
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/test")
async def test_endpoint():
    """Тестовый эндпоинт"""
    return {"message": "Test endpoint works", "status": "ok"}


@router.post("/recognize-base64")
async def recognize_medicine_base64(
    image_data: dict = Body(...),
    db = Depends(get_db)
):
    """Распознать лекарство по изображению (base64)"""
    try:
        import base64
        import tempfile
        import os
        import io
        from PIL import Image as PILImage
        
        # Получаем base64 данные
        base64_string = image_data.get("image", "")
        if not base64_string:
            raise HTTPException(status_code=400, detail="No image data provided")
        
        logger.info(f"Received base64 string length: {len(base64_string)}")
        
        # Декодируем base64
        try:
            # Убираем префикс data:image/jpeg;base64, или data:image/png;base64,
            if "base64," in base64_string:
                base64_string = base64_string.split("base64,")[1]
            
            image_bytes = base64.b64decode(base64_string)
            logger.info(f"Decoded image bytes length: {len(image_bytes)}")
        except Exception as e:
            logger.error(f"Base64 decode error: {e}")
            raise HTTPException(status_code=400, detail=f"Invalid base64 data: {str(e)}")
        
        # Проверяем, что это валидное изображение
        try:
            img = PILImage.open(io.BytesIO(image_bytes))
            img.verify()  # Проверяем целостность
            logger.info(f"Image format: {img.format}, size: {img.size if hasattr(img, 'size') else 'N/A'}")
        except Exception as e:
            logger.error(f"Invalid image data: {e}")
            raise HTTPException(status_code=400, detail=f"Invalid image format: {str(e)}")
        
        # Сохраняем во временный файл
        # Определяем расширение по формату
        ext = ".jpg"
        if img.format:
            ext = f".{img.format.lower()}"
        
        with tempfile.NamedTemporaryFile(delete=False, suffix=ext) as temp_file:
            temp_file.write(image_bytes)
            temp_path = temp_file.name
            logger.info(f"Saved temp file: {temp_path}")
        
        try:
            # Используем существующую логику распознавания
            start_time = time.time()
            recognition_service = ImageRecognitionService()
            medicine_service = MedicineService(db)
            
            # Получаем OCR текст
            logger.info("Starting OCR extraction...")
            ocr_text = await recognition_service.extract_text_from_image(temp_path, db=db)
            
            if not ocr_text:
                raise HTTPException(
                    status_code=404,
                    detail="Unable to extract text from image"
                )
            
            logger.info(f"OCR extracted text: {ocr_text[:100]}...")
            
            # Используем метод распознавания с fallback
            logger.info("Starting medicine recognition...")
            result = await medicine_service.recognize_and_search(ocr_text)
            
            if not result:
                raise HTTPException(
                    status_code=404,
                    detail="Medicine not found and no analogs available"
                )
            
            processing_time = time.time() - start_time
            logger.info(f"Recognition completed in {processing_time:.2f}s")
            
            return MedicineRecognitionResponse(
                medicine=result["medicine"],
                confidence=result["confidence"],
                processing_time=processing_time,
                is_analog_suggestion=result.get("is_analog_suggestion", False),
                analog_message=result.get("message")
            )
        finally:
            # Удаление временного файла
            if os.path.exists(temp_path):
                os.remove(temp_path)
                logger.info(f"Temporary file removed: {temp_path}")
                
    except HTTPException:
        raise
    except Exception as e:
        # Логируем полную ошибку
        error_msg = f"Unexpected error in recognition: {str(e)}"
        logger.error(error_msg)
        logger.error(f"Full traceback: {traceback.format_exc()}")
        
        # Возвращаем пользователю понятное сообщение
        raise HTTPException(
            status_code=500, 
            detail=f"Internal server error: {str(e)}"
        )


@router.post("/recognize", response_model=MedicineRecognitionResponse)
async def recognize_medicine(
    image: UploadFile = File(...),
    db = Depends(get_db)
):
    """Распознать лекарство по изображению"""
    import tempfile
    try:
        logger.info(f"Starting recognition for file: {image.filename}")
        
        # Валидация файла
        if not image.filename:
            raise HTTPException(status_code=400, detail="No file provided")
        
        file_ext = os.path.splitext(image.filename)[1].lower()
        if file_ext not in settings.allowed_extensions:
            raise HTTPException(
                status_code=400, 
                detail=f"Unsupported file type. Allowed: {', '.join(settings.allowed_extensions)}"
            )
        
        if image.size and image.size > settings.max_file_size:
            raise HTTPException(
                status_code=400, 
                detail=f"File too large. Max size: {settings.max_file_size // (1024*1024)}MB"
            )
        
        start_time = time.time()
        recognition_service = ImageRecognitionService()
        medicine_service = MedicineService(db)
        
        # ✅ ИСПРАВЛЕНИЕ: сохраняем файл в системную temp папку
        temp_dir = tempfile.gettempdir()
        temp_path = os.path.join(temp_dir, f"temp_{int(time.time())}_{image.filename}")
        logger.info(f"Saving temporary file: {temp_path}")
        
        try:
            with open(temp_path, "wb") as buffer:
                content = await image.read()
                buffer.write(content)
        except Exception as e:
            raise HTTPException(status_code=500, detail=f"Failed to save file: {str(e)}")
        
        try:
            # ✅ ИСПРАВЛЕНИЕ: извлекаем текст через OCR
            logger.info("Starting OCR extraction...")
            ocr_text = await recognition_service.extract_text_from_image(temp_path, db=db)
            
            if not ocr_text:
                raise HTTPException(
                    status_code=404,
                    detail="Unable to extract text from image. Make sure the packaging is clearly visible."
                )
            
            logger.info(f"OCR extracted text: {ocr_text[:100]}...")
            
            # ✅ ИСПРАВЛЕНИЕ: ищем лекарство в базе по OCR тексту
            result = await recognition_service.recognize_medicine(temp_path, db=db)
            
            if not result:
                raise HTTPException(
                    status_code=404,
                    detail=f"Medicine not recognized. OCR found: '{ocr_text[:50]}' but no match in database."
                )
            
            # Получаем полную информацию о лекарстве
            medicine = await medicine_service.get_medicine_by_id(result['medicine_id'])
            if not medicine:
                raise HTTPException(status_code=404, detail="Medicine not found in database")
            
            processing_time = time.time() - start_time
            logger.info(f"Recognition completed in {processing_time:.2f}s, found: {medicine.name}")
            
            return MedicineRecognitionResponse(
                medicine=medicine,
                confidence=result['confidence'],
                processing_time=processing_time
            )
            
        finally:
            # Удаление временного файла
            if os.path.exists(temp_path):
                os.remove(temp_path)
                logger.info(f"Temporary file removed: {temp_path}")
                
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Unexpected error in recognition: {str(e)}")
        logger.error(f"Full traceback: {traceback.format_exc()}")
        raise HTTPException(
            status_code=500, 
            detail=f"Internal server error: {str(e)}"
        )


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
    """Получить аналоги лекарства по действующему веществу и цене."""
    try:
        # Проверяем кэш (если Redis доступен)
        cache_key = f"analogs:{medicine_id}"
        if redis_client:
            cached_data = redis_client.get(cache_key)
            if cached_data:
                import json
                return MedicineAnalogResponse(**json.loads(cached_data))

        # Получаем аналоги из БД через умный подбор
        service = MedicineService(db)
        analogs = await service.find_analogs(medicine_id)

        result = MedicineAnalogResponse(
            medicine_id=medicine_id,
            analogs=analogs,
        )

        # Сохраняем в кэш (если Redis доступен)
        if redis_client:
            redis_client.setex(
                cache_key,
                settings.redis_cache_ttl,
                result.json(),
            )

        return result
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/upload")
async def upload_image(
    file: UploadFile = File(...),
    request: Request = None
):
    """
    Загрузка изображения лекарства
    """
    try:
        # Создаем директорию если нет
        os.makedirs("app/static/images", exist_ok=True)
        
        # Генерируем уникальное имя
        file_ext = os.path.splitext(file.filename)[1]
        if not file_ext:
            file_ext = ".jpg"
            
        filename = f"{uuid.uuid4()}{file_ext}"
        file_path = f"app/static/images/{filename}"
        
        # Сохраняем файл
        with open(file_path, "wb") as buffer:
            shutil.copyfileobj(file.file, buffer)
            
        # Формируем URL
        base_url = str(request.base_url) if request else "/"
        return {"url": f"{base_url}static/images/{filename}"}
        
    except Exception as e:
        logger.error(f"Error uploading file: {e}")
        raise HTTPException(status_code=500, detail=f"Failed to upload image: {str(e)}")


@router.post("/find-image")
async def find_medicine_image(
    query: dict = Body(...)
):
    """
    Поиск изображения лекарства в интернете
    """
    search_query = query.get("query")
    if not search_query:
        raise HTTPException(status_code=400, detail="Query is required")
        
    try:
        logger.info(f"Searching image for: {search_query}")
        with DDGS() as ddgs:
            # Ищем картинки, берем первую
            results = list(ddgs.images(
                keywords=search_query,
                region="ru-ru",
                safesearch="moderate",
                max_results=1
            ))
            
            if results and len(results) > 0:
                image_url = results[0].get("image")
                logger.info(f"Found image: {image_url}")
                return {"image_url": image_url}
            
        return {"image_url": None}
        
    except Exception as e:
        logger.error(f"Error searching image: {e}")
        return {"image_url": None}


@router.post("/sync-ndda")
async def sync_ndda_medicines(
    limit: int = Query(100, ge=1, le=1000, description="Количество лекарств для синхронизации"),
    db = Depends(get_db)
):
    """
    Синхронизация лекарств из реестра NDDA
    """
    try:
        ndda_service = NDDAIntegrationService(db)
        added_count = await ndda_service.sync_medicines_from_ndda(limit)
        
        return {
            "message": f"Синхронизация завершена",
            "added_count": added_count,
            "status": "success"
        }
    except Exception as e:
        logger.error(f"Error during NDDA sync: {e}")
        raise HTTPException(status_code=500, detail=f"Ошибка синхронизации: {str(e)}")


@router.get("/reference-data")
async def get_reference_data(
    db = Depends(get_db)
):
    """
    Получить справочные данные из NDDA (типы препаратов, формы дозировки и т.д.)
    """
    try:
        ndda_service = NDDAIntegrationService(db)
        reference_data = await ndda_service.get_reference_data()
        
        return {
            "reference_data": reference_data,
            "status": "success"
        }
    except Exception as e:
        logger.error(f"Error getting reference data: {e}")
        raise HTTPException(status_code=500, detail=f"Ошибка получения справочных данных: {str(e)}")


@router.get("/{medicine_id}")
async def get_medicine_by_id(
    medicine_id: str,
    db = Depends(get_db)
):
    """
    Получить лекарство по ID (локальному или NDDA)
    """
    try:
        ndda_service = NDDAIntegrationService(db)
        medicine = await ndda_service.get_medicine_by_id(medicine_id)
        
        if not medicine:
            raise HTTPException(status_code=404, detail="Лекарство не найдено")
            
        return medicine
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Error getting medicine {medicine_id}: {e}")
        raise HTTPException(status_code=500, detail=f"Ошибка получения лекарства: {str(e)}")
