import requests
import os
from pymongo import MongoClient
from urllib.parse import quote
import time
import re
from PIL import Image, ImageDraw, ImageFont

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

def generate_placeholder_image(medicine_name, width=300, height=200):
    """Генерирует заглушку изображения локально"""
    # Создаем изображение с градиентным фоном
    img = Image.new('RGB', (width, height), color='#00897B')
    draw = ImageDraw.Draw(img)
    
    # Рисуем градиент
    for y in range(height):
        r = int(0 + (255 - 0) * y / height)
        g = int(137 + (255 - 137) * y / height)
        b = int(123 + (255 - 123) * y / height)
        draw.line([(0, y), (width, y)], fill=(r, g, b))
    
    # Добавляем текст
    try:
        # Пытаемся использовать системный шрифт
        font = ImageFont.truetype("arial.ttf", 20)
    except:
        # Если шрифт не найден, используем шрифт по умолчанию
        font = ImageFont.load_default()
    
    # Разбиваем текст на строки если он слишком длинный
    text = medicine_name
    if len(text) > 20:
        words = text.split()
        lines = []
        current_line = ""
        for word in words:
            if len(current_line) + len(word) + 1 <= 20:
                current_line += (" " if current_line else "") + word
            else:
                if current_line:
                    lines.append(current_line)
                current_line = word
        if current_line:
            lines.append(current_line)
    else:
        lines = [text]
    
    # Рисуем текст по центру
    y_offset = height // 2 - (len(lines) * 25) // 2
    for line in lines:
        bbox = draw.textbbox((0, 0), line, font=font)
        text_width = bbox[2] - bbox[0]
        x = (width - text_width) // 2
        draw.text((x, y_offset), line, fill='white', font=font)
        y_offset += 25
    
    return img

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
        
        # Генерируем изображение локально
        print(f"🎨 Генерирую изображение для: {medicine_name}")
        
        try:
            # Генерируем заглушку
            img = generate_placeholder_image(medicine_name)
            
            # Сохраняем файл
            img.save(filepath, 'JPEG')
            
            print(f"✅ Сохранено: {filename}")
            downloaded_count += 1
            
            # Небольшая задержка между генерациями
            time.sleep(0.1)
            
        except Exception as e:
            print(f"❌ Ошибка при генерации {medicine_name}: {e}")
    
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
