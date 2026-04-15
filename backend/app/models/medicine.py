from datetime import datetime
from typing import List, Optional, Any
from pydantic import BaseModel, Field, validator
from bson import ObjectId


class Medicine(BaseModel):
    """Модель лекарства для MongoDB с автоматической очисткой данных"""
    id: Optional[str] = Field(default=None, description="Уникальный идентификатор лекарства")
    name: str = Field(default="Без названия", description="Название лекарства")
    description: str = Field(default="", description="Описание")
    manufacturer: str = Field(default="", description="Производитель")
    price: float = Field(default=0.0, description="Цена")
    image_url: str = Field(default="", description="URL изображения")
    image_fit: str = Field(default="contain", description="Тип отображения: contain или cover")
    active_substances: List[str] = Field(default_factory=list, description="Активные вещества")
    prescription_required: bool = Field(default=False, description="Требуется ли рецепт")
    dosage: str = Field(default="", description="Дозировка")
    contraindications: str = Field(default="", description="Противопоказания")
    stock: int = Field(default=0, description="Количество в наличии")
    analogs: List[str] = Field(default_factory=list, description="ID аналогов")
    ndda_id: str = Field(default="", description="ID из реестра NDDA")
    int_name: str = Field(default="", description="Международное непатентованное название")
    dosage_form: str = Field(default="", description="Лекарственная форма")
    
    age_groups: List[str] = Field(default_factory=list, description="Возрастные группы")
    indications: List[str] = Field(default_factory=list, description="Показания к применению")
    pharmacological_group: str = Field(default="", description="Фармакологическая группа")
    category: str = Field(default="", description="Категория лекарства")
    
    created_at: datetime = Field(default_factory=datetime.utcnow, description="Дата создания")
    updated_at: Optional[datetime] = Field(None, description="Дата обновления")

    # --- ВАЛИДАТОРЫ ДЛЯ ЗАЩИТЫ ОТ ERROR: Invalid response format ---

    @validator('id', pre=True, always=True)
    def validate_id(cls, v, values):
        """Гарантирует наличие строкового ID из _id или id"""
        if v:
            return str(v)
        # Если id пуст, пробуем вытащить из _id (специфика MongoDB)
        return str(values.get('_id')) if values.get('_id') else None

    @validator('price', pre=True, always=True)
    def validate_price(cls, v):
        """Превращает любые некорректные цены в float"""
        if v is None or v == "":
            return 0.0
        try:
            return float(v)
        except (ValueError, TypeError):
            return 0.0

    @validator('name', 'description', 'manufacturer', 'image_url', 'dosage', 
               'contraindications', 'ndda_id', 'int_name', 'dosage_form', 
               'pharmacological_group', 'category', pre=True, always=True)
    def validate_strings(cls, v):
        """Заменяет null (None) на пустую строку, чтобы Flutter не падал"""
        return v if v is not None else ""

    @validator('active_substances', 'analogs', 'age_groups', 'indications', pre=True, always=True)
    def validate_lists(cls, v):
        """Гарантирует, что списки всегда будут списками, а не null"""
        if isinstance(v, list):
            return v
        return []

    class Config:
        json_encoders = {
            datetime: lambda v: v.isoformat(),
            ObjectId: lambda v: str(v)
        }
        arbitrary_types_allowed = True
        # Позволяет Pydantic работать с полями, даже если они называются _id
        allow_population_by_field_name = True 

    def __repr__(self):
        return f"<Medicine(id='{self.id}', name='{self.name}')>"