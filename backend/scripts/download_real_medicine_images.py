import requests
import os
from pymongo import MongoClient
from urllib.parse import quote
import time
import re

# Подключение к MongoDB
MONGO_URI = "mongodb://localhost:27017"
DB_NAME = "pharmacy_db"
COLLECTION_NAME = "medicines"

def get_medicines_from_db():
    """Получает список лекарств из базы данных"""
    try:
        client = MongoClient(MONGO_URI)
        db = client[DB_NAME]
        collection = db[COLLECTION_NAME]
        
        medicines = list(collection.find({}, {"name": 1, "activeIngredient": 1, "manufacturer": 1}))
        print(f"📊 Найдено {len(medicines)} лекарств в базе данных")
        return medicines
    except Exception as e:
        print(f"❌ Ошибка подключения к базе данных: {e}")
        return []

def search_medicine_image(medicine_name, active_ingredient=None, manufacturer=None):
    """Ищет изображение лекарства через Unsplash API"""
    # API ключ Unsplash (бесплатный)
    # Для реального использования нужно зарегистрироваться на unsplash.com
    UNSPLASH_ACCESS_KEY = "YOUR_UNSPLASH_ACCESS_KEY"
    
    if UNSPLASH_ACCESS_KEY == "YOUR_UNSPLASH_ACCESS_KEY":
        # Если нет API ключа, используем placeholder
        return f"https://via.placeholder.com/300x200/00897B/FFFFFF?text={quote(medicine_name)}"
    
    # Формируем поисковый запрос
    search_query = medicine_name
    if active_ingredient:
        search_query += f" {active_ingredient}"
    if manufacturer:
        search_query += f" {manufacturer}"
    
    try:
        url = f"https://api.unsplash.com/search/photos"
        params = {
            "query": search_query,
            "per_page": 1,
            "orientation": "landscape"
        }
        headers = {
            "Authorization": f"Client-ID {UNSPLASH_ACCESS_KEY}"
        }
        
        response = requests.get(url, params=params, headers=headers, timeout=10)
        response.raise_for_status()
        
        data = response.json()
        if data["results"] and len(data["results"]) > 0:
            return data["results"][0]["urls"]["regular"]
    except Exception as e:
        print(f"⚠️  Ошибка поиска изображения для {medicine_name}: {e}")
    
    # Fallback на placeholder
    return f"https://via.placeholder.com/300x200/00897B/FFFFFF?text={quote(medicine_name)}"

def download_real_images():
    """Скачивает реальные изображения лекарств из базы данных"""
    
    # Создаем папку uploads если она не существует
    uploads_dir = r"C:\Users\User\OneDrive\Desktop\study\диплом\pharmacymobapp\backend\app\uploads"
    os.makedirs(uploads_dir, exist_ok=True)
    
    print(f"📁 Папка для изображений: {uploads_dir}")
    
    # Получаем лекарства из базы данных
    medicines = get_medicines_from_db()
    
    if not medicines:
        print("❌ Не удалось получить лекарства из базы данных")
        return
    
    downloaded_count = 0
    skipped_count = 0
    
    for medicine in medicines:
        medicine_name = medicine.get("name", "")
        active_ingredient = medicine.get("activeIngredient", "")
        manufacturer = medicine.get("manufacturer", "")
        
        if not medicine_name:
            continue
        
        # Формируем имя файла (очищаем от спецсимволов)
        filename = re.sub(r'[^\w\-_\. ]', '_', medicine_name.lower())
        filename = filename.replace(' ', '-')
        filename = f"{filename}.jpg"
        filepath = os.path.join(uploads_dir, filename)
        
        # Проверяем, существует ли файл
        if os.path.exists(filepath):
            print(f"⏭️  Файл уже существует: {filename}")
            skipped_count += 1
            continue
        
        # Ищем изображение
        print(f"🔍 Ищу изображение для: {medicine_name}")
        image_url = search_medicine_image(medicine_name, active_ingredient, manufacturer)
        
        try:
            print(f"⬇️  Скачиваю: {medicine_name} -> {filename}")
            
            # Скачиваем изображение
            response = requests.get(image_url, timeout=10)
            response.raise_for_status()
            
            # Сохраняем файл
            with open(filepath, 'wb') as f:
                f.write(response.content)
            
            print(f"✅ Сохранено: {filename}")
            downloaded_count += 1
            
            # Небольшая задержка между запросами
            time.sleep(0.5)
            
        except requests.RequestException as e:
            print(f"❌ Ошибка при скачивании {medicine_name}: {e}")
        except Exception as e:
            print(f"❌ Неизвестная ошибка для {medicine_name}: {e}")
    
    print(f"\n📊 Результат: скачано {downloaded_count}, пропущено {skipped_count}, всего {len(medicines)}")
    
    # Показываем список файлов в папке
    print("\n📋 Файлы в папке uploads:")
    for filename in sorted(os.listdir(uploads_dir)):
        if filename.endswith(('.jpg', '.jpeg', '.png')):
            filepath = os.path.join(uploads_dir, filename)
            size = os.path.getsize(filepath)
            print(f"  📄 {filename} ({size} bytes)")

if __name__ == "__main__":
    download_real_images()
