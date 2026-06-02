import os
import re
import urllib.parse
from datetime import datetime
from typing import List, Tuple, Dict, Any, Optional
from loguru import logger

from ..schemas.medicine import MedicineResponse

def safe_float_price(val) -> float:
    """Глобальная функция защиты. Намертво убирает звёздочки, пробелы и текстовый мусор из цен реестра."""
    if val is None:
        return 0.0
    if isinstance(val, (int, float)):
        return float(val)
    
    # Переводим в строку, убираем пробелы и заменяем запятые на точки
    s_val = str(val).strip().replace(' ', '').replace(',', '.')
    
    # Если в строке звёздочка или нет ни одной цифры — возвращаем 0.0 вместо падения
    if '*' in s_val or not re.search(r'\d', s_val):
        return 0.0
        
    try:
        return float(s_val)
    except Exception:
        return 0.0


class MedicineService:
    def __init__(self, db):
        self.db = db
        self.base_url = "http://127.0.0.1:8008"

    def _normalize_doc(self, doc: Dict[str, Any]) -> Dict[str, Any]:
        """Заполняет пустые поля дефолтными значениями, чтобы Flutter не падал"""
        if not doc:
            return doc

        doc['id'] = str(doc.get('_id') or doc.get('id', ''))

        for field in ['price', 'rating']:
            doc[field] = safe_float_price(doc.get(field))
        
        for field in ['review_count', 'stock']:
            try:
                val = doc.get(field)
                doc[field] = int(val) if (val is not None and val != "") else 0
            except:
                doc[field] = 0

        for field in ['limit_manufacturer_price', 'limit_wholesale_price', 'limit_retail_price']:
            doc[field] = safe_float_price(doc.get(field))

        if doc.get('is_price_legal') is None:
            doc['is_price_legal'] = True

        string_fields = [
            'name', 'description', 'manufacturer', 'category', 
            'dosage', 'dosage_form', 'int_name', 'pharmacological_group', 
            'image_fit', 'contraindications'
        ]
        for field in string_fields:
            val = doc.get(field)
            doc[field] = str(val) if val is not None else ""

        list_fields = ['active_substances', 'indications', 'age_groups']
        for field in list_fields:
            val = doc.get(field)
            if val is None:
                doc[field] = []
            elif not isinstance(val, list):
                doc[field] = [str(val)]
            else:
                doc[field] = [str(i) for i in val]

        # Поиск картинки лекарства
        med_name = str(doc.get('name', 'default')).strip().lower()
        med_name_nospace = med_name.replace(' ', '').replace('-', '')
        first_word = med_name.split(' ')[0]
        
        current_dir = os.path.dirname(os.path.abspath(__file__))
        uploads_dir = os.path.normpath(os.path.join(current_dir, "..", "uploads"))
        
        found_file = None
        for name_to_check in [med_name, med_name_nospace, first_word]:
            for ext in ['.jpg', '.png', '.jpeg', '.webp']:
                if os.path.exists(os.path.join(uploads_dir, f"{name_to_check}{ext}")):
                    found_file = f"{name_to_check}{ext}"
                    break
            if found_file:
                break

        # Если точное совпадение не найдено, ищем файл начинающийся с first_word
        if not found_file:
            try:
                for f in os.listdir(uploads_dir):
                    f_lower = f.lower()
                    f_name = os.path.splitext(f_lower)[0]
                    if f_name.startswith(first_word) or first_word.startswith(f_name):
                        found_file = f
                        break
            except OSError:
                pass

        if found_file:
            doc['image_url'] = f"/uploads/{urllib.parse.quote(found_file)}"
        else:
            doc['image_url'] = "/uploads/default.png"

        return doc

    async def _apply_government_limits(self, doc: Dict[str, Any]) -> Dict[str, Any]:
        """Умное сопоставление лекарства «на лету» с ценами из price_limits"""
        if not doc:
            return doc
        
        try:
            # Проверяем, сохранены ли уже лимиты в документе
            max_retail = safe_float_price(doc.get('limit_retail_price', 0.0))
            
            if max_retail > 0.0:
                current_price = safe_float_price(doc.get('price', 0.0))
                if current_price > max_retail:
                    doc['price'] = max_retail
                    doc['is_price_legal'] = False
                return self._normalize_doc(doc)

            # Если лимитов в документе еще нет — ищем в коллекции price_limits
            registry_collection = self.db.price_limits 
            med_name = str(doc.get('name', '')).strip()
            int_name = str(doc.get('int_name', '')).strip()
            
            registry_item = None

            if int_name and int_name.lower() != "нет данных":
                registry_item = await registry_collection.find_one({
                    "МНН": {"$regex": f"^{re.escape(int_name)}$", "$options": "i"}
                })

            if not registry_item and med_name:
                first_word = re.findall(r'[a-zA-Zа-яА-Я0-9]+', med_name)
                if first_word:
                    search_term = first_word[0]
                    registry_item = await registry_collection.find_one({
                        "Торговое наименование": {"$regex": f".*{re.escape(search_term)}.*", "$options": "i"}
                    })

            if registry_item:
                doc['limit_manufacturer_price'] = safe_float_price(registry_item.get('Предельная цена производителя'))
                doc['limit_wholesale_price'] = safe_float_price(registry_item.get('Предельная цена для оптовой реализации'))
                doc['limit_retail_price'] = safe_float_price(registry_item.get('Предельная цена для розничной реализации'))
                
                current_price = safe_float_price(doc.get('price', 0.0))
                max_retail = doc['limit_retail_price']
                
                if max_retail > 0.0 and current_price > max_retail:
                    doc['price'] = max_retail
                    doc['is_price_legal'] = False
                else:
                    doc['is_price_legal'] = True
                    
        except Exception as e:
            logger.error(f"Ошибка проверки цен для {doc.get('name')}: {e}")
            
        return self._normalize_doc(doc)

    async def sync_database_prices(self) -> Dict[str, Any]:
        """Скрипт жесткой синхронизации: навсегда перезаписывает цены в MongoDB"""
        logger.info("🚀 Запуск полной синхронизации цен с реестром РК...")
        cursor = self.db.medicines.find({})
        updated_count = 0
        checked_count = 0

        async for doc in cursor:
            checked_count += 1
            med_id = doc.get('_id')
            med_name = str(doc.get('name', '')).strip()
            current_price = safe_float_price(doc.get('price', 0.0))
            int_name = str(doc.get('int_name', '')).strip()

            registry_item = None

            if int_name and int_name.lower() != "нет данных":
                registry_item = await self.db.price_limits.find_one({
                    "МНН": {"$regex": f"^{re.escape(int_name)}$", "$options": "i"}
                })

            if not registry_item and med_name:
                # 1. Сначала пытаемся найти идеальное совпадение по всему торговому наименованию
                registry_item = await self.db.price_limits.find_one({
                    "Торговое наименование": {"$regex": f"^{re.escape(med_name)}$", "$options": "i"}
                })
                
                # 2. Если не нашли, то берем первые два слова (например, "Фенибут-ЛекТ" вместо просто "Фенибут")
                if not registry_item:
                    words = re.findall(r'[a-zA-Zа-яА-Я0-9\-]+', med_name)
                    if len(words) >= 2:
                        search_term = f"{words[0]} {words[1]}"
                        registry_item = await self.db.price_limits.find_one({
                            "Торговое наименование": {"$regex": f".*{re.escape(search_term)}.*", "$options": "i"}
                        })
                    elif words:
                        # Совсем крайний случай - ищем по одному слову
                        registry_item = await self.db.price_limits.find_one({
                            "Торговое наименование": {"$regex": f".*{re.escape(words[0])}.*", "$options": "i"}
                        })

            if registry_item:
                try:
                    # Применяем глобальную безопасную функцию парсинга цен
                    max_retail = safe_float_price(registry_item.get('Предельная цена для розничной реализации'))
                    max_manufacturer = safe_float_price(registry_item.get('Предельная цена производителя'))
                    max_wholesale = safe_float_price(registry_item.get('Предельная цена для оптовой реализации'))
                    
                    # Если розничная цена из реестра пустая или некорректная (0.0 debido a *), пропускаем
                    if max_retail <= 0.0:
                        continue
                    
                    update_data = {
                        "limit_retail_price": max_retail,
                        "limit_manufacturer_price": max_manufacturer,
                        "limit_wholesale_price": max_wholesale,
                    }

                    if current_price > max_retail:
                        update_data["price"] = max_retail
                        update_data["is_price_legal"] = False
                        updated_count += 1
                        logger.info(f"✅ База обновлена: {med_name} -> снижено до {max_retail}₸")
                    else:
                        update_data["is_price_legal"] = True

                    await self.db.medicines.update_one({"_id": med_id}, {"$set": update_data})
                except Exception as ex:
                    logger.error(f"Не удалось обновить цену для {med_name}: {ex}")

        logger.info(f"🏁 Синхронизация завершена. Проверено: {checked_count}, Изменено цен в базе: {updated_count}")
        return {"status": "success", "checked": checked_count, "updated": updated_count}

    async def get_medicines_by_category(self, category: str, page: int = 1, per_page: int = 20):
        skip = (page - 1) * per_page
        CATEGORY_MAP = {
            "pain": "Обезболивающие и НПВС", "flu": "Простуда",
            "vitamins": "Витамины и БАДы", "allergy": "Аллергия",
            "stomach": "Пищеварение", "digestion": "Пищеварение", 
            "heart": "Сердечно-сосудистые", "fever": "Жар", 
            "temperature": "Температура", "general": "Общая"
        }
        
        db_cat = CATEGORY_MAP.get(category.lower(), category)
        query = {"category": db_cat}
        
        total = await self.db.medicines.count_documents(query)
        cursor = self.db.medicines.find(query).skip(skip).limit(per_page)
        
        items = []
        async for doc in cursor:
            norm = await self._apply_government_limits(doc)
            try:
                items.append(MedicineResponse.construct(**norm))
            except Exception as e:
                logger.error(f"Ошибка Pydantic: {e}")
        return items, total

    async def search_medicines_by_name(self, query_text: str, limit: int = 10) -> List[MedicineResponse]:
        try:
            if not query_text: return []
            search_regex = {"$regex": re.escape(query_text), "$options": "i"}
            query = {
                "$or": [
                    {"name": search_regex},
                    {"int_name": search_regex},
                    {"active_substances": {"$in": [re.compile(re.escape(query_text), re.I)]}}
                ]
            }
            cursor = self.db.medicines.find(query).limit(limit)
            results = []
            async for doc in cursor:
                norm = await self._apply_government_limits(doc)
                try:
                    results.append(MedicineResponse.construct(**norm))
                except: continue
            return results
        except Exception as e:
            logger.error(f"Ошибка поиска: {e}")
            return []

    async def find_analogs(self, medicine_id: str) -> List[Dict[str, Any]]:
        try:
            from bson import ObjectId
            s_id = ObjectId(medicine_id) if len(medicine_id) == 24 else medicine_id
            source = await self.db.medicines.find_one({"$or": [{"_id": s_id}, {"id": medicine_id}]})
            if not source: return []

            substances = source.get('active_substances', [])
            analogs = []

            if substances:
                regex_queries = [re.compile(f"^{re.escape(s)}$", re.I) for s in substances]
                query = {
                    "_id": {"$ne": source.get('_id')},
                    "active_substances": {"$in": regex_queries}
                }
                cursor = self.db.medicines.find(query).limit(5)
                async for doc in cursor:
                    norm = await self._apply_government_limits(doc)
                    analogs.append({
                        "medicine": MedicineResponse.construct(**norm),
                        "reason": "Полный аналог (тот же состав)",
                        "score": 0.95
                    })

            if not analogs:
                group = source.get('pharmacological_group')
                category = source.get('category')
                
                query = {
                    "_id": {"$ne": source.get('_id')},
                    "$or": [
                        {"pharmacological_group": group} if group else {},
                        {"category": category} if category else {}
                    ]
                }
                query = {k: v for k, v in query.items() if v != {}}
                
                cursor = self.db.medicines.find(query).limit(3)
                async for doc in cursor:
                    norm = await self._apply_government_limits(doc)
                    analogs.append({
                        "medicine": MedicineResponse.construct(**norm),
                        "reason": "Групповой аналог (при аллергии)",
                        "score": 0.75
                    })

            return analogs
        except Exception as e:
            logger.error(f"Ошибка аналогов: {e}")
            return []

    async def get_popular_medicines(self) -> List[MedicineResponse]:
        """Возвращает лекарства для блока выгодных предложений по смешанному критерию (цена + рейтинг + наличие)"""
        try:
            # Получаем все лекарства в наличии
            cursor = self.db.medicines.find({"stock": {"$gt": 0}})
            medicines_with_scores = []
            
            async for doc in cursor:
                norm = await self._apply_government_limits(doc)
                try:
                    price = safe_float_price(norm.get('price', 0))
                    rating = safe_float_price(norm.get('rating', 0))
                    stock = int(norm.get('stock', 0))
                    
                    # Смешанный критерий: высокий рейтинг + низкая цена + наличие
                    # Формула: (рейтинг * 0.5) + ((1000 / (цена + 1)) * 0.3) + (мин(сток, 10) / 10 * 0.2)
                    # Это дает преимущество лекарствам с высоким рейтингом, низкой ценой и хорошим остатком
                    price_score = 1000 / (price + 1) if price > 0 else 0
                    stock_score = min(stock, 10) / 10 if stock > 0 else 0
                    score = (rating * 0.5) + (price_score * 0.3) + (stock_score * 0.2)
                    
                    medicines_with_scores.append({
                        'medicine': norm,
                        'score': score
                    })
                except Exception as pydantic_err:
                    logger.error(f"Ошибка схемы в популярных для {doc.get('name')}: {pydantic_err}")
                    continue
            
            # Сортируем по score и берем топ-20
            medicines_with_scores.sort(key=lambda x: x['score'], reverse=True)
            top_medicines = medicines_with_scores[:20]
            
            return [MedicineResponse.construct(**item['medicine']) for item in top_medicines]
        except Exception as e:
            logger.error(f"Ошибка популярных лекарств: {e}")
            return []

    async def get_medicine_by_id(self, medicine_id: str):
        from bson import ObjectId
        query = {"$or": [{"id": medicine_id}]}
        if len(medicine_id) == 24:
            try: query["$or"].append({"_id": ObjectId(medicine_id)})
            except: pass
        doc = await self.db.medicines.find_one(query)
        return await self._apply_government_limits(doc) if doc else None