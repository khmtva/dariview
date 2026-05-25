import requests
import os
from urllib.parse import quote
import time

# Список лекарств и URL изображений (используем placeholder изображения)
MEDICINE_IMAGES = {
    "омепразол": "https://via.placeholder.com/300x200/00897B/FFFFFF?text=Омепразол",
    "мезим": "https://via.placeholder.com/300x200/00897B/FFFFFF?text=Мезим", 
    "де-нол": "https://via.placeholder.com/300x200/00897B/FFFFFF?text=Де-Нол",
    "аллохол": "https://via.placeholder.com/300x200/00897B/FFFFFF?text=Аллохол",
    "линекс": "https://via.placeholder.com/300x200/00897B/FFFFFF?text=Линекс",
    "фосфалюгель": "https://via.placeholder.com/300x200/00897B/FFFFFF?text=Фосфалюгель",
    "но-шпа": "https://via.placeholder.com/300x200/00897B/FFFFFF?text=Но-шпа",
    "эссенциале": "https://via.placeholder.com/300x200/00897B/FFFFFF?text=Эссенциале",
    "дюспаталин": "https://via.placeholder.com/300x200/00897B/FFFFFF?text=Дюспаталин",
    "энтерол": "https://via.placeholder.com/300x200/00897B/FFFFFF?text=Энтерол"
}

def download_images():
    """Скачивание изображений лекарств"""
    
    # Создаем папку uploads если она не существует
    uploads_dir = r"C:\Users\User\OneDrive\Desktop\study\диплом\pharmacymobapp\backend\app\uploads"
    os.makedirs(uploads_dir, exist_ok=True)
    
    print(f"📁 Папка для изображений: {uploads_dir}")
    
    downloaded_count = 0
    
    for medicine_name, url in MEDICINE_IMAGES.items():
        try:
            # Формируем имя файла
            filename = f"{medicine_name.lower().replace(' ', '-')}.jpg"
            filepath = os.path.join(uploads_dir, filename)
            
            # Проверяем, существует ли файл
            if os.path.exists(filepath):
                print(f"⏭️  Файл уже существует: {filename}")
                continue
            
            print(f"⬇️  Скачиваю: {medicine_name} -> {filename}")
            
            # Скачиваем изображение
            response = requests.get(url, timeout=10)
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
    
    print(f"\n📊 Результат: скачано {downloaded_count}/{len(MEDICINE_IMAGES)} изображений")
    
    # Показываем список файлов в папке
    print("\n📋 Файлы в папке uploads:")
    for filename in sorted(os.listdir(uploads_dir)):
        if filename.endswith(('.jpg', '.jpeg', '.png')):
            filepath = os.path.join(uploads_dir, filename)
            size = os.path.getsize(filepath)
            print(f"  📄 {filename} ({size} bytes)")

if __name__ == "__main__":
    download_images()
