import os
import re
import traceback
from typing import Dict, Optional, List, Tuple
from loguru import logger

# Проверка зависимостей
try:
    from PIL import Image, ImageEnhance, ImageFilter
    PIL_AVAILABLE = True
    logger.info("PIL/Pillow imported successfully")
except ImportError as e:
    PIL_AVAILABLE = False
    logger.error(f"PIL/Pillow not available: {e}")

# Проверка OpenCV
try:
    import cv2
    import numpy as np
    CV2_AVAILABLE = True
    logger.info("OpenCV imported successfully")
except ImportError as e:
    CV2_AVAILABLE = False
    logger.error(f"OpenCV not available: {e}")

# Проверка EasyOCR
try:
    import easyocr
    EASYOCR_AVAILABLE = True
    # Инициализация EasyOCR reader (ленивая загрузка при первом использовании)
    _easyocr_reader = None
    logger.info("EasyOCR imported successfully")
except ImportError as e:
    EASYOCR_AVAILABLE = False
    _easyocr_reader = None
    logger.warning(f"EasyOCR not available: {e}")

# Попытка импортировать pytesseract
try:
    import pytesseract
    
    # Настройка пути к tesseract (для Windows)
    if os.name == 'nt':
        tesseract_path = r'C:\Program Files\Tesseract-OCR\tesseract.exe'
        if os.path.exists(tesseract_path):
            pytesseract.pytesseract.tesseract_cmd = tesseract_path
            TESSERACT_AVAILABLE = True
            logger.info("Tesseract OCR initialized successfully")
        else:
            TESSERACT_AVAILABLE = False
            logger.warning(f"Tesseract not found at {tesseract_path}")
    else:
        TESSERACT_AVAILABLE = True
except ImportError as e:
    TESSERACT_AVAILABLE = False
    logger.warning(f"pytesseract not available: {e}")

# Проверка rapidfuzz
try:
    from rapidfuzz import process, fuzz
    RAPIDFUZZ_AVAILABLE = True
    logger.info("rapidfuzz imported successfully")
except ImportError as e:
    RAPIDFUZZ_AVAILABLE = False
    logger.error(f"rapidfuzz not available: {e}")

# Проверка thefuzz
try:
    from thefuzz import process as fuzz_process, fuzz as fuzz_fuzz
    THEFUZZ_AVAILABLE = True
    logger.info("thefuzz imported successfully")
except ImportError as e:
    THEFUZZ_AVAILABLE = False
    logger.warning(f"thefuzz not available: {e}")

from ..core.config import settings
from ..core.database import get_db
from ..models.medicine import Medicine


def get_easyocr_reader():
    """Ленивая инициализация EasyOCR reader"""
    global _easyocr_reader
    if _easyocr_reader is None and EASYOCR_AVAILABLE:
        logger.info("Initializing EasyOCR reader (first time, may take a moment)...")
        _easyocr_reader = easyocr.Reader(['ru', 'en'], gpu=False, verbose=False)
        logger.info("EasyOCR reader initialized")
    return _easyocr_reader


class ImageRecognitionService:
    """Сервис для распознавания лекарств по изображению с улучшенным OCR"""
    
    def __init__(self):
        self.last_ocr_text = ""
    
    def _preprocess_image_for_ocr(self, image_path: str) -> Tuple[Image.Image, Optional[any]]:
        """
        Улучшенная предобработка изображения для OCR
        Возвращает PIL Image и numpy array (для OpenCV)
        """
        # Открываем изображение
        with Image.open(image_path) as img:
            pil_image = img.copy()
        
        # Конвертируем в RGB если нужно
        if pil_image.mode != 'RGB':
            pil_image = pil_image.convert('RGB')
        
        # Масштабируем если изображение слишком маленькое
        min_dimension = min(pil_image.size)
        if min_dimension < 1000:
            scale_factor = 1000 / min_dimension
            new_size = (int(pil_image.width * scale_factor), int(pil_image.height * scale_factor))
            pil_image = pil_image.resize(new_size, Image.Resampling.LANCZOS)
            logger.info(f"Image scaled up to {new_size}")
        
        cv_image = None
        if CV2_AVAILABLE:
            # Конвертируем в numpy array для OpenCV
            cv_image = np.array(pil_image)
            cv_image = cv2.cvtColor(cv_image, cv2.COLOR_RGB2BGR)
            
            # Конвертируем в grayscale
            gray = cv2.cvtColor(cv_image, cv2.COLOR_BGR2GRAY)
            
            # Применяем CLAHE для улучшения контраста
            clahe = cv2.createCLAHE(clipLimit=2.0, tileGridSize=(8, 8))
            enhanced = clahe.apply(gray)
            
            # Адаптивная бинаризация (Otsu)
            _, binary = cv2.threshold(enhanced, 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)
            
            # Морфологические операции для очистки
            kernel = np.ones((1, 1), np.uint8)
            binary = cv2.morphologyEx(binary, cv2.MORPH_CLOSE, kernel)
            
            # Конвертируем обратно в PIL
            pil_image = Image.fromarray(binary)
            cv_image = binary
        else:
            # Fallback на PIL обработку
            pil_image = pil_image.convert('L')
            enhancer = ImageEnhance.Contrast(pil_image)
            pil_image = enhancer.enhance(1.5)
            pil_image = pil_image.filter(ImageFilter.MedianFilter(size=3))
        
        return pil_image, cv_image
    
    def _extract_with_easyocr(self, image_path: str) -> List[str]:
        """Извлечение текста с помощью EasyOCR"""
        if not EASYOCR_AVAILABLE:
            return []
        
        try:
            reader = get_easyocr_reader()
            if reader is None:
                return []
            
            # EasyOCR работает напрямую с путём к файлу
            results = reader.readtext(image_path, detail=1, paragraph=False)
            
            # Фильтруем по уверенности и собираем текст
            texts = []
            for (bbox, text, confidence) in results:
                if confidence > 0.3 and len(text.strip()) >= 2:
                    texts.append(text.strip())
                    logger.debug(f"EasyOCR: '{text}' (confidence: {confidence:.2f})")
            
            logger.info(f"EasyOCR extracted {len(texts)} text segments")
            return texts
            
        except Exception as e:
            logger.error(f"EasyOCR error: {e}")
            return []
    
    def _extract_with_tesseract(self, pil_image: Image.Image, psm_modes: List[int] = None) -> List[str]:
        """Извлечение текста с помощью Tesseract с несколькими режимами PSM"""
        if not TESSERACT_AVAILABLE:
            return []
        
        if psm_modes is None:
            psm_modes = [3, 6, 11]  # auto, single block, sparse text
        
        all_texts = []
        
        for psm in psm_modes:
            try:
                config = f'--psm {psm} --oem 3 -c tessedit_char_whitelist=0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZАБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯабвгдеёжзийклмнопрстуфхцчшщъыьэюя.,- '
                
                # Сначала пробуем русский язык
                try:
                    text_rus = pytesseract.image_to_string(pil_image, lang='rus', config=config)
                    if text_rus and len(text_rus.strip()) >= 3:
                        lines = [line.strip() for line in text_rus.split('\n') if line.strip()]
                        all_texts.extend(lines)
                        logger.debug(f"Tesseract PSM {psm} (rus): found {len(lines)} lines")
                        logger.debug(f"Text sample: {text_rus[:100]}")
                except Exception as e:
                    logger.debug(f"Russian Tesseract PSM {psm} failed: {e}")
                
                # Если русский не дал результатов, пробуем английский
                try:
                    text_eng = pytesseract.image_to_string(pil_image, lang='eng', config=config)
                    if text_eng and len(text_eng.strip()) >= 3:
                        lines = [line.strip() for line in text_eng.split('\n') if line.strip()]
                        all_texts.extend(lines)
                        logger.debug(f"Tesseract PSM {psm} (eng): found {len(lines)} lines")
                except Exception as e:
                    logger.debug(f"English Tesseract PSM {psm} failed: {e}")
                    
            except Exception as e:
                logger.warning(f"Tesseract PSM {psm} failed: {e}")
        
        # Убираем дубликаты, сохраняя порядок
        seen = set()
        unique_texts = []
        for text in all_texts:
            text_lower = text.lower()
            if text_lower not in seen:
                seen.add(text_lower)
                unique_texts.append(text)
        
        logger.info(f"Tesseract extracted {len(unique_texts)} unique text segments")
        return unique_texts
    
    def _merge_ocr_results(self, easyocr_texts: List[str], tesseract_texts: List[str]) -> str:
        """Объединяет результаты EasyOCR и Tesseract"""
        all_texts = []
        seen_lower = set()
        
        # Сначала добавляем результаты EasyOCR (обычно более точные)
        for text in easyocr_texts:
            text_clean = text.strip()
            if text_clean and text_clean.lower() not in seen_lower:
                all_texts.append(text_clean)
                seen_lower.add(text_clean.lower())
        
        # Затем добавляем уникальные результаты Tesseract
        for text in tesseract_texts:
            text_clean = text.strip()
            if text_clean and text_clean.lower() not in seen_lower:
                # Проверяем, что это не дубликат или подстрока существующего
                is_duplicate = False
                for existing in all_texts:
                    if text_clean.lower() in existing.lower() or existing.lower() in text_clean.lower():
                        is_duplicate = True
                        break
                if not is_duplicate:
                    all_texts.append(text_clean)
                    seen_lower.add(text_clean.lower())
        
        return ' '.join(all_texts)
    
    async def extract_text_from_image(self, image_path: str, db=None) -> Optional[str]:
        """
        Извлекает текст с изображения (упрощенная версия для демонстрации)
        """
        try:
            # Проверка зависимостей
            if not PIL_AVAILABLE:
                raise Exception("PIL/Pillow not installed. Run: pip install Pillow")
            
            # Проверка существования файла
            if not os.path.exists(image_path):
                raise Exception(f"Image file not found: {image_path}")
            
            logger.info(f"Starting OCR on image: {image_path}")
            logger.info("=== OCR EXTRACTION START ===")
            
            # Простое извлечение текста для демонстрации
            # В реальном приложении здесь должен быть EasyOCR или Tesseract
            try:
                # Пробуем EasyOCR
                easyocr_texts = self._extract_with_easyocr(image_path)
                combined_text = ' '.join(easyocr_texts) if easyocr_texts else ''
                
                # Если EasyOCR ничего не дал — пробуем Tesseract
                if not combined_text and TESSERACT_AVAILABLE:
                    logger.info("EasyOCR returned nothing, trying Tesseract...")
                    pil_image, _ = self._preprocess_image_for_ocr(image_path)
                    tesseract_texts = self._extract_with_tesseract(pil_image)
                    combined_text = ' '.join(tesseract_texts)
                    logger.info(f"Tesseract result: {combined_text[:100]}")
                    
            except Exception as e:
                logger.error(f"OCR error: {e}")
                combined_text = ''
            
            # Очищаем текст
            combined_text = re.sub(r'\s+', ' ', combined_text).strip()
            
            if combined_text:
                logger.info(f"OCR extracted text: {combined_text[:150]}...")
                logger.info(f"=== OCR EXTRACTION SUCCESS ===")
            else:
                logger.warning("OCR extracted no text from image")
                logger.info(f"=== OCR EXTRACTION FAILED ===")
            
            return combined_text if combined_text else None
            
        except Exception as e:
            logger.error(f"Error in extract_text_from_image: {str(e)}")
            logger.error(f"Traceback: {traceback.format_exc()}")
            raise
    
    async def search_medicine_by_text(self, text: str, db=None, mode: Optional[str] = None) -> Optional[Dict]:
        """
        Ищет лекарство по уже извлеченному тексту с использованием fuzzy matching.
        Возвращает словарь с распознанным текстом, основным совпадением и кандидатами.
        """
        logger.info(f"=== MEDICINE SEARCH START ===")
        logger.info(f"Search text: {text[:100]}...")

        try:
            if not text or len(text.strip()) < 3:
                logger.warning("Text too short for search")
                return None

            self.last_ocr_text = text
            mode = mode or settings.recognition_search_mode
            strict_threshold = settings.recognition_search_strict_threshold
            extended_threshold = settings.recognition_search_extended_threshold
            candidate_limit = settings.recognition_search_candidate_limit
            candidate_threshold = settings.recognition_search_candidate_threshold * 100

            clean_text = re.sub(r'[^a-zA-Zа-яА-Я0-9\s]', ' ', text).strip().lower()
            clean_text = re.sub(r'\s+', ' ', clean_text)
            logger.info(f"Cleaned text: {clean_text[:100]}...")

            if db is None:
                from ..core.database import async_db
                db = async_db

            medicines_cursor = db.medicines.find({}, {'name': 1, 'tags': 1, 'description': 1, 'manufacturer': 1, 'active_substances': 1, '_id': 1})
            medicines_list = []
            async for doc in medicines_cursor:
                if '_id' in doc and not doc.get('id'):
                    doc['id'] = str(doc['_id'])
                medicines_list.append(doc)

            if not medicines_list:
                logger.warning("No medicines found in database")
                return None

            medicine_names = [doc.get('name', '') for doc in medicines_list]
            candidates = []
            best_match = None
            best_score = 0.0

            if THEFUZZ_AVAILABLE:
                matches = fuzz_process.extract(clean_text, medicine_names, scorer=fuzz_fuzz.partial_ratio, limit=candidate_limit)
            elif RAPIDFUZZ_AVAILABLE:
                matches = process.extract(clean_text, medicine_names, scorer=fuzz.partial_ratio, limit=candidate_limit)
            else:
                matches = []

            if matches:
                for match in matches:
                    if len(match) < 3:
                        continue
                    matched_name, score, index = match[0], match[1], match[2]
                    if score < candidate_threshold:
                        continue

                    doc = medicines_list[index]
                    candidate = {
                        'id': doc['id'],
                        'name': doc.get('name', ''),
                        'score': score / 100.0,
                        'doc': doc
                    }
                    candidates.append(candidate)
                    if score / 100.0 > best_score:
                        best_score = score / 100.0
                        best_match = candidate

            # 2. Если нет достаточных совпадений по именам, попробуем поиск по тегам и активным веществам
            if not candidates or best_score < extended_threshold:
                for doc in medicines_list:
                    tags = doc.get('tags', []) or []
                    substances = doc.get('active_substances', []) or []
                    target_text = ' '.join([doc.get('name', ''), ' '.join(tags), ' '.join(substances)]).lower()
                    if not target_text:
                        continue

                    if THEFUZZ_AVAILABLE:
                        score = fuzz_fuzz.partial_ratio(clean_text, target_text)
                    elif RAPIDFUZZ_AVAILABLE:
                        score = fuzz.partial_ratio(clean_text, target_text)
                    else:
                        score = 0

                    if score >= candidate_threshold:
                        if not any(c['id'] == str(doc['_id']) for c in candidates):
                            candidate = {
                                'id': str(doc['_id']),
                                'name': doc.get('name', ''),
                                'score': score / 100.0,
                                'doc': doc
                            }
                            candidates.append(candidate)
                        if score / 100.0 > best_score:
                            best_score = score / 100.0
                            best_match = {
                                'id': str(doc['_id']),
                                'name': doc.get('name', ''),
                                'score': score / 100.0,
                                'doc': doc
                            }

            # Сортируем кандидатов по убыванию уверенности
            candidates.sort(key=lambda c: c['score'], reverse=True)
            candidates = candidates[:candidate_limit]

            if best_match:
                logger.info(f"Best match: {best_match['name']} (score: {best_match['score']:.2f})")
            logger.info(f"Found {len(candidates)} candidate(s)")

            return {
                'recognized_text': text,
                'best_match': best_match,
                'confidence': best_match['score'] if best_match else 0.0,
                'candidates': candidates,
                'search_mode': mode,
                'strict_threshold': strict_threshold,
                'extended_threshold': extended_threshold,
            }

        except Exception as e:
            logger.error(f"Error in medicine search: {e}")
            logger.error(f"Traceback: {traceback.format_exc()}")
            return None
    
    async def recognize_medicine(self, image_path: str, db=None) -> Optional[Dict]:
        """
        Распознает лекарство по изображению
        
        Использует гибридный OCR для извлечения текста с упаковки,
        затем ищет совпадения в базе данных по названию
        """
        logger.info(f"=== MEDICINE RECOGNITION START ===")
        logger.info(f"Image path: {image_path}")
        
        try:
            # 1. Извлекаем текст с изображения
            logger.info("Step 1: Extracting text from image...")
            text = await self.extract_text_from_image(image_path, db)
            logger.info(f"Step 1 result: {text}")
            
            if not text or len(text) < 3:
                logger.warning("No usable text extracted from image")
                return None
            
            # Сохраняем OCR текст для возможного использования в умном поиске
            self.last_ocr_text = text
            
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
            
            logger.info(f"OCR text: {text[:100]}...")
            logger.info(f"Search queries: {search_queries}")
            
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
                logger.info(f"Found medicine: {best_match.name} with confidence: {best_confidence:.2f}")
                return {
                    'medicine_id': best_match.id,
                    'medicine_name': best_match.name,
                    'confidence': min(best_confidence, 0.95)  # Ограничиваем максимум
                }
            
            logger.info(f"No medicine found with sufficient confidence. Best match: {best_match.name if best_match else 'None'} (confidence: {best_confidence:.2f})")
            return None
            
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
            logger.error(f"Error in image recognition: {e}")
            return None