from typing import List, Dict, Any

from fastapi import APIRouter, Depends, Form, HTTPException
from fastapi.requests import Request
from fastapi.templating import Jinja2Templates
from fastapi.responses import RedirectResponse, JSONResponse
from starlette import status
from loguru import logger

from ..core.database import get_db
from ..models.medicine import Medicine


router = APIRouter()
templates = Jinja2Templates(directory="app/templates")


@router.get("/admin/", include_in_schema=False)
async def admin_index(request: Request, db=Depends(get_db)):
    """Список всех лекарств в виде HTML-таблицы."""
    cursor = db.medicines.find().sort("name", 1)
    medicines: List[Medicine] = []
    async for doc in cursor:
        medicines.append(Medicine(**doc))

    return templates.TemplateResponse(
        "admin_list.html",
        {"request": request, "medicines": medicines},
    )


@router.get("/admin/add", include_in_schema=False)
async def admin_add_form(request: Request):
    """Форма добавления нового лекарства."""
    return templates.TemplateResponse(
        "admin_add.html",
        {"request": request},
    )


@router.post("/admin/add", include_in_schema=False)
async def admin_add_submit(
    request: Request,
    name: str = Form(...),
    description: str = Form(""),
    manufacturer: str = Form(...),
    price: float = Form(...),
    limit_retail_price: float = Form(0),
    active_substance: str = Form(""),
    is_recipe_needed: bool = Form(False),
    db=Depends(get_db),
):
    """Обработка формы добавления лекарства и сохранение в MongoDB."""
    if not name.strip():
        raise HTTPException(status_code=400, detail="Name is required")

    # Преобразуем в модель Medicine. Поле active_substances - список из одного вещества.
    medicine_data = {
        "name": name.strip(),
        "description": description.strip() or None,
        "manufacturer": manufacturer.strip(),
        "price": float(price),
        "limit_retail_price": float(limit_retail_price) if limit_retail_price > 0 else None,
        "image_url": None,
        "active_substances": [s.strip() for s in active_substance.split(",") if s.strip()],
        "prescription_required": bool(is_recipe_needed),
        "dosage": None,
        "contraindications": None,
        "stock": 0,
        "analogs": [],
    }

    medicine = Medicine(**{**medicine_data, "id": ""})
    # Используем dict без пустого id, база сгенерирует своё поле id
    data_to_insert = medicine.dict()
    if not data_to_insert.get("id"):
        data_to_insert.pop("id", None)

    await db.medicines.insert_one(data_to_insert)

    return RedirectResponse(url="/admin/", status_code=status.HTTP_303_SEE_OTHER)


@router.post("/admin/delete/{medicine_id}", include_in_schema=False)
async def admin_delete_medicine(medicine_id: str, db=Depends(get_db)):
    """Удаление лекарства из админ-панели."""
    await db.medicines.delete_one({"id": medicine_id})
    return RedirectResponse(url="/admin/", status_code=status.HTTP_303_SEE_OTHER)


@router.get("/admin/edit/{medicine_id}", include_in_schema=False)
async def admin_edit_form(medicine_id: str, request: Request, db=Depends(get_db)):
    """Форма редактирования лекарства."""
    medicine = await db.medicines.find_one({"id": medicine_id})
    if not medicine:
        raise HTTPException(status_code=404, detail="Medicine not found")
    return templates.TemplateResponse(
        "admin_edit.html",
        {"request": request, "medicine": medicine},
    )


@router.post("/admin/edit/{medicine_id}", include_in_schema=False)
async def admin_edit_submit(
    medicine_id: str,
    request: Request,
    name: str = Form(...),
    description: str = Form(""),
    manufacturer: str = Form(...),
    price: float = Form(...),
    active_substance: str = Form(""),
    is_recipe_needed: bool = Form(False),
    stock: int = Form(0),
    db=Depends(get_db),
):
    """Обработка формы редактирования лекарства."""
    if not name.strip():
        raise HTTPException(status_code=400, detail="Name is required")

    update_data = {
        "name": name.strip(),
        "description": description.strip() or None,
        "manufacturer": manufacturer.strip(),
        "price": float(price),
        "active_substances": [s.strip() for s in active_substance.split(",") if s.strip()],
        "prescription_required": bool(is_recipe_needed),
        "stock": int(stock),
    }

    await db.medicines.update_one({"id": medicine_id}, {"$set": update_data})
    return RedirectResponse(url="/admin/", status_code=status.HTTP_303_SEE_OTHER)


@router.get("/admin/stats", include_in_schema=False)
async def admin_stats(request: Request, db=Depends(get_db)):
    """Статистика и аналитика для админ-панели."""
    total_medicines = await db.medicines.count_documents({})
    total_stock = await db.medicines.aggregate([
        {"$group": {"_id": None, "total": {"$sum": "$stock"}}}
    ]).to_list(length=1)
    stock_count = total_stock[0]["total"] if total_stock else 0

    # Статистика по категориям
    category_stats = await db.medicines.aggregate([
        {"$group": {"_id": "$category", "count": {"$sum": 1}}},
        {"$sort": {"count": -1}}
    ]).to_list(length=20)

    # Топ-10 самых дорогих лекарств
    expensive_meds = await db.medicines.find().sort("price", -1).limit(10).to_list(length=10)

    # Топ-10 по рейтингу
    top_rated = await db.medicines.find().sort("rating", -1).limit(10).to_list(length=10)

    # Лекарства с низким остатком (< 10)
    low_stock = await db.medicines.find({"stock": {"$lt": 10}}).to_list(length=20)

    stats = {
        "total_medicines": total_medicines,
        "total_stock": stock_count,
        "category_stats": category_stats,
        "expensive_medicines": expensive_meds[:5],
        "top_rated": top_rated[:5],
        "low_stock_count": len(low_stock),
        "low_stock": low_stock[:10],
    }

    return templates.TemplateResponse(
        "admin_stats.html",
        {"request": request, "stats": stats},
    )


@router.get("/admin/api/stats")
async def admin_api_stats(db=Depends(get_db)) -> Dict[str, Any]:
    """API для получения статистики в JSON формате."""
    total_medicines = await db.medicines.count_documents({})
    total_stock = await db.medicines.aggregate([
        {"$group": {"_id": None, "total": {"$sum": "$stock"}}}
    ]).to_list(length=1)
    stock_count = total_stock[0]["total"] if total_stock else 0

    category_stats = await db.medicines.aggregate([
        {"$group": {"_id": "$category", "count": {"$sum": 1}}},
        {"$sort": {"count": -1}}
    ]).to_list(length=20)

    return {
        "total_medicines": total_medicines,
        "total_stock": stock_count,
        "category_stats": category_stats,
    }


@router.get("/admin/categories", include_in_schema=False)
async def admin_categories(request: Request, db=Depends(get_db)):
    """Управление категориями."""
    categories = await db.medicines.aggregate([
        {"$group": {"_id": "$category", "count": {"$sum": 1}}},
        {"$sort": {"_id": 1}}
    ]).to_list(length=50)

    return templates.TemplateResponse(
        "admin_categories.html",
        {"request": request, "categories": categories},
    )


@router.post("/admin/categories/update")
async def admin_update_category(
    old_name: str = Form(...),
    new_name: str = Form(...),
    db=Depends(get_db),
):
    """Обновление названия категории."""
    if not new_name.strip():
        raise HTTPException(status_code=400, detail="Category name is required")

    result = await db.medicines.update_many(
        {"category": old_name},
        {"$set": {"category": new_name.strip()}}
    )

    return JSONResponse({
        "success": True,
        "modified_count": result.modified_count
    })


@router.get("/admin/api/categories")
async def admin_api_categories(db=Depends(get_db)) -> List[Dict[str, Any]]:
    """API для получения категорий в JSON формате."""
    categories = await db.medicines.aggregate([
        {"$group": {"_id": "$category", "count": {"$sum": 1}}},
        {"$sort": {"_id": 1}}
    ]).to_list(length=50)

    return [{"name": cat["_id"], "count": cat["count"]} for cat in categories]
