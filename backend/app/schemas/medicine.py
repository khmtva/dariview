from pydantic import BaseModel, Field
from typing import List, Optional
from datetime import datetime


class MedicineBase(BaseModel):
    """Базовая схема лекарства"""
    name: str = Field(..., min_length=1, max_length=255)
    description: Optional[str] = None
    manufacturer: str = Field(..., min_length=1, max_length=255)
    price: float = Field(..., ge=0)
    image_url: Optional[str] = None
    image_fit: str = "contain"
    active_substances: List[str] = []
    prescription_required: bool = False
    dosage: Optional[str] = None
    contraindications: Optional[str] = None
    stock: int = Field(0, ge=0)
    
    # Новые поля для интеллектуального поиска аналогов
    age_groups: List[str] = Field(default_factory=list, description="Возрастные группы (children, adults, elderly, all)")
    indications: List[str] = Field(default_factory=list, description="Показания к применению")
    pharmacological_group: Optional[str] = Field(None, description="Фармакологическая группа")
    category: Optional[str] = Field(None, description="Категория лекарства (flu, pain, heart, vitamins, stomach, allergy, fever)")

    limit_manufacturer_price: Optional[float] = Field(0.0, description="Предельная цена производителя")
    limit_wholesale_price: Optional[float] = Field(0.0, description="Предельная цена для оптовой реализации")
    limit_retail_price: Optional[float] = Field(0.0, description="Предельная цена для розничной реализации")
    is_price_legal: Optional[bool] = Field(True, description="Флаг: не превышает ли цена аптеки гослимит")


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
    image_fit: Optional[str] = None
    active_substances: Optional[List[str]] = None
    prescription_required: Optional[bool] = None
    dosage: Optional[str] = None
    contraindications: Optional[str] = None
    stock: Optional[int] = Field(None, ge=0)
    
    # Новые поля для интеллектуального поиска аналогов
    age_groups: Optional[List[str]] = None
    indications: Optional[List[str]] = None
    pharmacological_group: Optional[str] = None
    category: Optional[str] = None

    limit_manufacturer_price: Optional[float] = None
    limit_wholesale_price: Optional[float] = None
    limit_retail_price: Optional[float] = None
    is_price_legal: Optional[bool] = None


class MedicineResponse(MedicineBase):
    """Схема ответа с информацией о лекарстве"""
    id: str
    created_at: datetime
    updated_at: Optional[datetime] = None
    # Список ID аналогов, а не вложенные объекты
    analogs: List[str] = []
    
    class Config:
        from_attributes = True


class MedicineTextSearchRequest(BaseModel):
    """Схема запроса для текстового поиска лекарства"""
    query: str = Field(..., min_length=1, max_length=255)
    limit: Optional[int] = Field(10, ge=1, le=50)


class MedicineSearchResponse(BaseModel):
    """Схема ответа для поиска лекарств"""
    medicines: List[MedicineResponse]
    total: int
    query: str


class MedicineRecognitionRequest(BaseModel):
    """Схема запроса для распознавания лекарства"""
    pass  # Будет использоваться UploadFile


class MedicineRecognitionResponse(BaseModel):
    """Схема ответа для распознавания лекарства"""
    medicine: Optional[MedicineResponse] = None
    confidence: Optional[float] = Field(None, ge=0.0, le=1.0)
    processing_time: float  # в секундах
    recognized_text: Optional[str] = None
    candidates: Optional[List[MedicineResponse]] = None
    is_analog_suggestion: bool = False  # True если это предложение аналога
    analog_message: Optional[str] = None  # Сообщение о подборе аналогов


class MedicineAnalogResponse(BaseModel):
    """Схема ответа для аналогов лекарства"""
    medicine_id: str
    analogs: List[MedicineResponse]


class AnalogMatch(BaseModel):
    """Структурированный ответ для найденного аналога"""
    medicine: MedicineResponse
    source: str = Field(..., description="Источник: 'local' или 'ndda'")
    match_reason: str = Field(..., description="Пояснение, почему препарат считается аналогом")
    confidence_score: float = Field(..., ge=0.0, le=1.0, description="Оценка соответствия (0-1)")
    
    # Детали совпадения
    active_substance_match: bool = Field(default=False, description="Совпадение по действующему веществу")
    pharmacological_group_match: bool = Field(default=False, description="Совпадение по фармакологической группе")
    age_group_compatible: bool = Field(default=True, description="Совместимость по возрастным группам")
    indication_overlap: List[str] = Field(default_factory=list, description="Общие показания")


class MedicineAnalogDetailedResponse(BaseModel):
    """Расширенная схема ответа для аналогов с детальной информацией"""
    medicine_id: str
    source_medicine: Optional[MedicineResponse] = None
    analogs: List[AnalogMatch]
    total_found: int
    message: Optional[str] = None
