from typing import List

from fastapi import APIRouter, Depends, Form, HTTPException
from fastapi.requests import Request
from fastapi.templating import Jinja2Templates
from fastapi.responses import RedirectResponse
from starlette import status

from ..core.database import get_db
from ..models.medicine import Medicine
from ..models.user import User
from ..api.v1.dependencies import get_current_admin_user


router = APIRouter()
templates = Jinja2Templates(directory="app/templates")


@router.get("/admin/", include_in_schema=False)
async def admin_index(request: Request, db=Depends(get_db), current_admin: User = Depends(get_current_admin_user)):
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
async def admin_add_form(request: Request, current_admin: User = Depends(get_current_admin_user)):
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
    active_substance: str = Form(""),
    is_recipe_needed: bool = Form(False),
    db=Depends(get_db),
    current_admin: User = Depends(get_current_admin_user),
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
async def admin_delete_medicine(medicine_id: str, db=Depends(get_db), current_admin: User = Depends(get_current_admin_user)):
    """Удаление лекарства из админ-панели."""
    await db.medicines.delete_one({"id": medicine_id})
    return RedirectResponse(url="/admin/", status_code=status.HTTP_303_SEE_OTHER)
