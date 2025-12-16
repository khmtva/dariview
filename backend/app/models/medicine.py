from datetime import datetime
from typing import List, Optional
from pydantic import BaseModel, Field


class Medicine(BaseModel):
    """Модель лекарства для MongoDB"""
    id: str = Field(..., description="Уникальный идентификатор лекарства")
    name: str = Field(..., description="Название лекарства")
    description: Optional[str] = Field(None, description="Описание")
    manufacturer: str = Field(..., description="Производитель")
    price: float = Field(..., description="Цена")
    image_url: Optional[str] = Field(None, description="URL изображения")
    active_substances: List[str] = Field(default_factory=list, description="Активные вещества")
    prescription_required: bool = Field(default=False, description="Требуется ли рецепт")
    dosage: Optional[str] = Field(None, description="Дозировка")
    contraindications: Optional[str] = Field(None, description="Противопоказания")
    stock: int = Field(default=0, description="Количество в наличии")
    analogs: List[str] = Field(default_factory=list, description="ID аналогов")
    created_at: datetime = Field(default_factory=datetime.utcnow, description="Дата создания")
    updated_at: Optional[datetime] = Field(None, description="Дата обновления")
    
    class Config:
        json_encoders = {
            datetime: lambda v: v.isoformat()
        }
    
    def __repr__(self):
        return f"<Medicine(id='{self.id}', name='{self.name}', manufacturer='{self.manufacturer}')>"


class PopularMedicine(BaseModel):
    """Модель популярных лекарств (для кэширования)"""
    id: str = Field(..., description="Уникальный идентификатор")
    medicine_id: str = Field(..., description="ID лекарства")
    rank: int = Field(..., description="Ранг популярности")
    created_at: datetime = Field(default_factory=datetime.utcnow, description="Дата создания")
    
    def __repr__(self):
        return f"<PopularMedicine(medicine_id='{self.medicine_id}', rank={self.rank})>"
