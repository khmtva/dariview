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
from motor.motor_asyncio import AsyncIOMotorDatabase

from ....core.database import get_db, get_redis
from ....core.config import settings
from ....models.medicine import Medicine
from ....models.user import User
from ....api.v1.dependencies import get_current_user
from ....schemas.medicine import (
    MedicineCreate,
    MedicineUpdate,
    MedicineResponse,
    MedicineSearchResponse,
    MedicineTextSearchRequest,
    MedicineRecognitionResponse,
    MedicineAnalogResponse,
    MedicineAnalogDetailedResponse
)
from ....services.medicine_service import MedicineService
from ....services.image_recognition_service import ImageRecognitionService
from ....services.ndda_integration_service import NDDAIntegrationService

router = APIRouter()


# =============================================================================
# СТАТИЧЕСКИЕ МАРШРУТЫ (должны идти первыми)
# =============================================================================

@router.post("/recognize", response_model=MedicineRecognitionResponse)
async def recognize_medicine(
    image: UploadFile = File(...),
    db = Depends(get_db)
):
    """Распознать лекарство по изображению"""
    try:
        logger.info(f"Starting recognition for file: {image.filename}")
        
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
        
        temp_dir = tempfile.gettempdir()
        temp_path = os.path.join(temp_dir, f"temp_{int(time.time())}_{image.filename}")
        
        with open(temp_path, "wb") as buffer:
            content = await image.read()
            buffer.write(content)
        
        try:
            ocr_text = await recognition_service.extract_text_from_image(temp_path, db=db)
            
            if not ocr_text:
                raise HTTPException(
                    status_code=404,
                    detail="Unable to extract text from image"
                )
            
            result = await recognition_service.search_medicine_by_text(ocr_text, db=db)
            
            if not result:
                raise HTTPException(
                    status_code=404,
                    detail=f"Medicine not recognized. OCR found: '{ocr_text[:50]}' but no match"
                )
            
            medicine = await medicine_service.get_medicine_by_id(result['medicine_id'])
            if not medicine:
                raise HTTPException(status_code=404, detail="Medicine not found")
            
            return MedicineRecognitionResponse(
                medicine=medicine,
                confidence=result['confidence'],
                processing_time=time.time() - start_time
            )
        finally:
            if os.path.exists(temp_path):
                os.remove(temp_path)
                
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Recognition error: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Internal error: {str(e)}")


@router.options("/recognize-base64")
async def recognize_medicine_base64_options():
    """Обработка CORS preflight запроса"""
    from fastapi.responses import Response
    return Response(
        status_code=200,
        headers={
            "Access-Control-Allow-Origin": "*",
            "Access-Control-Allow-Methods": "POST, OPTIONS",
            "Access-Control-Allow-Headers": "Content-Type, Authorization",
        }
    )

@router.post("/recognize-base64")
async def recognize_medicine_base64(
    image_data: dict = Body(...),
    db = Depends(get_db)
):
    """Распознать лекарство по изображению (base64)"""
    try:
        import base64
        import io
        from PIL import Image as PILImage
        
        base64_string = image_data.get("image", "")
        if not base64_string:
            raise HTTPException(status_code=400, detail="No image data provided")
        
        if ";base64," in base64_string:
            base64_string = base64_string.split(";base64,")[1]
        elif "base64," in base64_string:
            base64_string = base64_string.split("base64,")[1]
        
        base64_string = base64_string.strip().replace("\n", "").replace("\r", "")
        
        try:
            image_bytes = base64.b64decode(base64_string)
        except Exception as decode_error:
            logger.error(f"Base64 decode error: {decode_error}")
            raise HTTPException(status_code=400, detail=f"Invalid base64 data: {decode_error}")
        
        if len(image_bytes) > settings.max_file_size:
            raise HTTPException(
                status_code=400, 
                detail=f"File too large. Max size: {settings.max_file_size // (1024*1024)}MB"
            )
        
        try:
            img = PILImage.open(io.BytesIO(image_bytes))
            img.verify()
            img_format = img.format
        except Exception as img_error:
            logger.error(f"Invalid image format: {img_error}")
            raise HTTPException(status_code=400, detail=f"Invalid image format: {img_error}")
        
        ext = f".{img_format.lower()}" if img_format else ".jpg"
        
        with tempfile.NamedTemporaryFile(delete=False, suffix=ext) as temp_file:
            temp_file.write(image_bytes)
            temp_path = temp_file.name
        
        try:
            recognition_service = ImageRecognitionService()
            medicine_service = MedicineService(db)
            
            logger.info(f"Starting OCR on temp file: {temp_path}")
            ocr_text = await recognition_service.extract_text_from_image(temp_path, db=db)
            
            if not ocr_text:
                raise HTTPException(status_code=404, detail="Unable to extract text from image")
            
            result = await recognition_service.search_medicine_by_text(ocr_text, db=db)

            if not result or not result.get('best_match'):
                raise HTTPException(status_code=404, detail="Medicine not found for the recognized text")

            best_match = result['best_match']
            medicine = await medicine_service.get_medicine_by_id(best_match['id'])
            if not medicine:
                raise HTTPException(status_code=404, detail="Medicine not found in database")

            return MedicineRecognitionResponse(
                medicine=medicine,
                confidence=result['confidence'],
                processing_time=0,
                is_analog_suggestion=result.get("is_analog_suggestion", False),
                analog_message=result.get("message")
            )
        finally:
            if os.path.exists(temp_path):
                os.remove(temp_path)
                
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Base64 recognition error: {str(e)}")
        logger.error(f"Traceback: {traceback.format_exc()}")
        raise HTTPException(status_code=500, detail=f"Internal error: {str(e)}")


@router.get("/popular")
async def get_popular_medicines(db = Depends(get_db)):
    """Получить список популярных лекарств"""
    try:
        service = MedicineService(db)
        medicines = await service.get_popular_medicines()
        return {"medicines": medicines}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/", response_model=MedicineResponse, status_code=201)
async def create_medicine(medicine: MedicineCreate, db = Depends(get_db)):
    """Создать новое лекарство"""
    try:
        service = MedicineService(db)
        return await service.create_medicine(medicine.dict())
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/by-category/{category}", response_model=MedicineSearchResponse)
async def get_medicines_by_category_endpoint(
    category: str,
    page: int = Query(1, ge=1),
    per_page: int = Query(20, ge=1, le=100),
    db = Depends(get_db)
):
    """Получить лекарства по категории"""
    try:
        medicine_service = MedicineService(db)
        medicines, total = await medicine_service.get_medicines_by_category(
            category, page=page, per_page=per_page
        )
        return MedicineSearchResponse(
            medicines=medicines,
            total=total,
            page=page,
            per_page=per_page,
            query=category
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/search", response_model=MedicineSearchResponse)
async def search_medicines(
    q: str = Query(None, min_length=2),
    active_substance: str = Query(None, min_length=2),
    page: int = Query(1, ge=1),
    per_page: int = Query(20, ge=1, le=100),
    use_ndda: bool = Query(False, description="Использовать внешний реестр"),
    db = Depends(get_db)
):
    """Поиск лекарств"""
    try:
        medicine_service = MedicineService(db)
        
        if active_substance:
            medicines = await medicine_service.get_medicines_by_active_substance(
                active_substance, page=page, per_page=per_page
            )
            return MedicineSearchResponse(
                medicines=medicines[0] if medicines else [],
                total=medicines[1] if medicines else 0,
                page=page,
                per_page=per_page,
                query=active_substance
            )
        elif q:
            medicines = await medicine_service.search_medicines_by_name(q, limit=per_page)
            return MedicineSearchResponse(
                medicines=medicines,
                total=len(medicines),
                page=page,
                per_page=per_page,
                query=q
            )
        else:
            return MedicineSearchResponse(medicines=[], total=0, page=page, per_page=per_page, query="")
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/search-text", response_model=MedicineSearchResponse)
async def search_medicine_by_text(
    request: MedicineTextSearchRequest,
    db = Depends(get_db),
):
    try:
        medicine_service = MedicineService(db)
        results = await medicine_service.search_medicines_by_name(request.query, limit=10)
        return MedicineSearchResponse(medicines=results, total=len(results), query=request.query)
    except Exception as e:
        logger.error(f"Search error: {e}")
        raise HTTPException(status_code=500, detail=f"Internal error: {str(e)}")


@router.post("/find-image")
async def find_medicine_image(query: dict = Body(...)):
    """Поиск изображения в интернете"""
    search_query = query.get("query")
    if not search_query:
        raise HTTPException(status_code=400, detail="Query required")
    try:
        with DDGS() as ddgs:
            results = list(ddgs.images(keywords=search_query, region="ru-ru", safesearch="moderate", max_results=1))
            if results:
                return {"image_url": results[0].get("image")}
        return {"image_url": None}
    except Exception:
        return {"image_url": None}


# =============================================================================
# АНАЛОГИ И КЭШИРОВАНИЕ (Исправленные методы)
# =============================================================================

@router.post("/find-analogs", response_model=MedicineAnalogResponse)
async def find_medicine_analogs_post(
    request: dict = Body(...),
    db = Depends(get_db),
    redis_client = Depends(get_redis)
):
    try:
        medicine_id = request.get("medicine_id")
        if not medicine_id:
            raise HTTPException(status_code=400, detail="medicine_id is required")
        
        cache_key = f"analogs:{medicine_id}"
        if redis_client:
            cached = redis_client.get(cache_key)
            if cached:
                return MedicineAnalogResponse(**json.loads(cached))
        
        service = MedicineService(db)
        analog_matches = await service.find_analogs(medicine_id)
        # analog_matches может быть списком словарей или объектов AnalogMatch
        if analog_matches and isinstance(analog_matches[0], dict):
            analogs = [match.get('medicine', match) for match in analog_matches]
        else:
            analogs = [match.medicine for match in analog_matches]
        result = MedicineAnalogResponse(medicine_id=medicine_id, analogs=analogs)
        
        if redis_client:
            redis_client.setex(cache_key, settings.redis_cache_ttl, json.dumps(result.dict(), default=str))
        
        return result
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/find-analogs-detailed", response_model=MedicineAnalogDetailedResponse)
async def find_medicine_analogs_detailed_post(
    request: dict = Body(...),
    db = Depends(get_db),
    redis_client = Depends(get_redis)
):
    try:
        medicine_id = request.get("medicine_id")
        if not medicine_id:
            raise HTTPException(status_code=400, detail="medicine_id is required")
        
        cache_key = f"analogs:detailed:{medicine_id}"
        if redis_client:
            cached = redis_client.get(cache_key)
            if cached:
                return MedicineAnalogDetailedResponse(**json.loads(cached))
        
        service = MedicineService(db)
        analog_matches = await service.find_analogs(medicine_id)
        source_medicine = await service.get_medicine_by_id(medicine_id)
        
        result = MedicineAnalogDetailedResponse(
            medicine_id=medicine_id,
            source_medicine=source_medicine,
            analogs=analog_matches,
            total_found=len(analog_matches),
            message=f"Найдено {len(analog_matches)} аналогов" if analog_matches else "Аналоги не найдены"
        )
        
        if redis_client:
            redis_client.setex(cache_key, settings.redis_cache_ttl, json.dumps(result.dict(), default=str))
        
        return result
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/{medicine_id}/analogs", response_model=MedicineAnalogResponse)
async def get_medicine_analogs(
    medicine_id: str,
    db = Depends(get_db),
    redis_client = Depends(get_redis)
):
    cache_key = f"analogs:{medicine_id}"
    if redis_client:
        cached = redis_client.get(cache_key)
        if cached:
            return MedicineAnalogResponse(**json.loads(cached))
            
    try:
        service = MedicineService(db)
        analog_matches = await service.find_analogs(medicine_id)
        # analog_matches может быть списком словарей или объектов AnalogMatch
        if analog_matches and isinstance(analog_matches[0], dict):
            analogs = [match.get('medicine', match) for match in analog_matches]
        else:
            analogs = [match.medicine for match in analog_matches]
        result = MedicineAnalogResponse(medicine_id=medicine_id, analogs=analogs)
        
        if redis_client:
            redis_client.setex(cache_key, settings.redis_cache_ttl, json.dumps(result.dict(), default=str))
        
        return result
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/{medicine_id}/analogs/detailed", response_model=MedicineAnalogDetailedResponse)
async def get_medicine_analogs_detailed(
    medicine_id: str,
    db = Depends(get_db),
    redis_client = Depends(get_redis)
):
    try:
        cache_key = f"analogs:detailed:{medicine_id}"
        if redis_client:
            cached = redis_client.get(cache_key)
            if cached:
                return MedicineAnalogDetailedResponse(**json.loads(cached))
        
        service = MedicineService(db)
        analog_matches = await service.find_analogs(medicine_id)
        source_medicine = await service.get_medicine_by_id(medicine_id)
        
        result = MedicineAnalogDetailedResponse(
            medicine_id=medicine_id,
            source_medicine=source_medicine,
            analogs=analog_matches,
            total_found=len(analog_matches),
            message=f"Найдено {len(analog_matches)} аналогов" if analog_matches else "Аналоги не найдены"
        )
        
        if redis_client:
            redis_client.setex(cache_key, settings.redis_cache_ttl, json.dumps(result.dict(), default=str))
        
        return result
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


# =============================================================================
# ДИНАМИЧЕСКИЕ МАРШРУТЫ (должны идти последними)
# =============================================================================

@router.get("/{medicine_id}", response_model=MedicineResponse)
async def get_medicine(
    medicine_id: str,
    db = Depends(get_db),
    redis_client = Depends(get_redis)
):
    cache_key = f"medicine:{medicine_id}"
    if redis_client:
        cached = redis_client.get(cache_key)
        if cached:
            return MedicineResponse(**json.loads(cached))

    try:
        service = MedicineService(db)
        medicine = await service.get_medicine_by_id(medicine_id)
        
        if not medicine:
            raise HTTPException(status_code=404, detail="Medicine not found")
        
        if redis_client:
            redis_client.setex(cache_key, settings.redis_cache_ttl, json.dumps(medicine, default=str))
        
        return medicine
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Ошибка GET medicine: {traceback.format_exc()}")
        raise HTTPException(status_code=500, detail=str(e))


@router.put("/{medicine_id}", response_model=MedicineResponse)
async def update_medicine(
    medicine_id: str,
    medicine_update: MedicineUpdate,
    db = Depends(get_db),
):
    try:
        service = MedicineService(db)
        updated = await service.update_medicine(medicine_id, medicine_update.dict(exclude_unset=True))
        if not updated:
            raise HTTPException(status_code=404, detail="Medicine not found")
        return updated
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.delete("/{medicine_id}", status_code=204)
async def delete_medicine(medicine_id: str, db = Depends(get_db)):
    try:
        service = MedicineService(db)
        deleted = await service.delete_medicine(medicine_id)
        if not deleted:
            raise HTTPException(status_code=404, detail="Medicine not found")
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))