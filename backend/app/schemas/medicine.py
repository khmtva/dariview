from pydantic import BaseModel, Field
from typing import List, Optional
from datetime import datetime


class MedicineBase(BaseModel):
    """Базовая схема лекарства"""
    name: str = Field(..., min_length=1, max_length=255)
    description: Optional[str] = None
    manufacturer: str = Field(..., min_length=1, max_length=255)
    price: float = Field(..., gt=0)
    image_url: Optional[str] = None
    active_substances: List[str] = []
    prescription_required: bool = False
    dosage: Optional[str] = None
    contraindications: Optional[str] = None
    stock: int = Field(0, ge=0)


class MedicineCreate(MedicineBase):
    """Схема для создания лекарства"""
    pass


class MedicineUpdate(BaseModel):
    """Схема для обновления лекарства"""
    name: Optional[str] = Field(None, min_length=1, max_length=255)
    description: Optional[str] = None
    manufacturer: Optional[str] = Field(None, min_length=1, max_length=255)
    price: Optional[float] = Field(None, gt=0)
    image_url: Optional[str] = None
    active_substances: Optional[List[str]] = None
    prescription_required: Optional[bool] = None
    dosage: Optional[str] = None
    contraindications: Optional[str] = None
    stock: Optional[int] = Field(None, ge=0)


class MedicineResponse(MedicineBase):
    """Схема ответа с информацией о лекарстве"""
    id: str
    created_at: datetime
    updated_at: Optional[datetime] = None
    # Список ID аналогов, а не вложенные объекты
    analogs: List[str] = []
    
    class Config:
        from_attributes = True


class MedicineSearchResponse(BaseModel):
    """Схема ответа для поиска лекарств"""
    medicines: List[MedicineResponse]
    total: int
    page: int
    per_page: int


class MedicineRecognitionRequest(BaseModel):
    """Схема запроса для распознавания лекарства"""
    pass  # Будет использоваться UploadFile


class MedicineRecognitionResponse(BaseModel):
    """Схема ответа для распознавания лекарства"""
    medicine: MedicineResponse
    confidence: float = Field(..., ge=0.0, le=1.0)
    processing_time: float  # в секундах


class MedicineAnalogResponse(BaseModel):
    """Схема ответа для аналогов лекарства"""
    medicine_id: str
    analogs: List[MedicineResponse]
