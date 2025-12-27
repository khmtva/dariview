import os
import re
from typing import Dict, Optional
from PIL import Image

# Попытка импортировать pytesseract
try:
    import pytesseract
    
    # Настройка пути к tesseract (для Windows)
    # Для Linux/Mac обычно не требуется
    if os.name == 'nt':
        # Попытка найти tesseract в стандартных местах
        possible_paths = [
            r'C:\Program Files\Tesseract-OCR\tesseract.exe',
            r'C:\Program Files (x86)\Tesseract-OCR\tesseract.exe',
        ]
        for path in possible_paths:
            if os.path.exists(path):
                pytesseract.pytesseract.tesseract_cmd = path
                break
    TESSERACT_AVAILABLE = True
except ImportError:
    TESSERACT_AVAILABLE = False
    print("Warning: pytesseract not available. OCR functionality will be limited.")

from ..core.database import get_db
from ..models.medicine import Medicine


class ImageRecognitionService:
    """Сервис для распознавания лекарств по изображению"""
    
    def __init__(self):
        pass
    
    async def recognize_medicine(self, image_path: str, db=None) -> Optional[Dict]:
        """
        Распознает лекарство по изображению
        
        Использует OCR для извлечения текста с упаковки,
        затем ищет совпадения в базе данных по названию
        """
        try:
            # 1. Извлекаем текст с изображения с помощью OCR
            image = Image.open(image_path)
            
            if TESSERACT_AVAILABLE:
                try:
                    text = pytesseract.image_to_string(image, lang='rus+eng')
                except Exception as ocr_error:
                    print(f"OCR error: {ocr_error}")
                    # Fallback: используем базовый поиск по имени файла
                    text = os.path.basename(image_path)
            else:
                # Fallback: используем имя файла как подсказку
                text = os.path.basename(image_path)
            
            # Очищаем текст от лишних символов
            text = re.sub(r'\s+', ' ', text).strip()
            
            if not text or len(text) < 3:
                return None
            
            # 2. Ищем лекарство в базе данных по извлеченному тексту
            if db is None:
                from ..core.database import async_db
                db = async_db
            
            # Поиск по названию (используем первые слова из текста)
            words = text.split()[:5]  # Берем первые 5 слов
            search_queries = []
            
            # Добавляем варианты поиска
            for i in range(1, min(len(words) + 1, 4)):
                query = ' '.join(words[:i])
                if len(query) >= 3:
                    search_queries.append(query)
            
            # Ищем в базе данных
            best_match = None
            best_confidence = 0.0
            
            for query in search_queries:
                # Поиск по названию (регистронезависимый)
                regex_pattern = {"$regex": re.escape(query), "$options": "i"}
                cursor = db.medicines.find({"name": regex_pattern}).limit(5)
                
                async for doc in cursor:
                    medicine = Medicine(**doc)
                    # Вычисляем уверенность на основе совпадения
                    name_lower = medicine.name.lower()
                    query_lower = query.lower()
                    
                    if query_lower in name_lower:
                        # Чем больше совпадение, тем выше уверенность
                        confidence = len(query_lower) / len(name_lower)
                        if confidence > best_confidence:
                            best_confidence = confidence
                            best_match = medicine
            
            # Если нашли совпадение с достаточной уверенностью
            if best_match and best_confidence >= 0.5:
                return {
                    'medicine_id': best_match.id,
                    'medicine_name': best_match.name,
                    'confidence': min(best_confidence, 0.95)  # Ограничиваем максимум
                }
            
            # 3. Если не нашли, пробуем поиск по отдельным словам
            for word in words:
                if len(word) >= 4:  # Игнорируем короткие слова
                    regex_pattern = {"$regex": re.escape(word), "$options": "i"}
                    cursor = db.medicines.find({"name": regex_pattern}).limit(3)
                    
                    async for doc in cursor:
                        medicine = Medicine(**doc)
                        # Низкая уверенность для частичного совпадения
                        confidence = 0.6
                        if confidence > best_confidence:
                            best_confidence = confidence
                            best_match = medicine
                            break
            
            if best_match and best_confidence >= 0.5:
                return {
                    'medicine_id': best_match.id,
                    'medicine_name': best_match.name,
                    'confidence': best_confidence
                }
            
            return None
            
        except Exception as e:
            print(f"Error in image recognition: {e}")
            # Fallback: возвращаем None, чтобы API мог обработать ошибку
            return None