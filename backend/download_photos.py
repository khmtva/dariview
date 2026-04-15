import os
import shutil
from bing_image_downloader import downloader
from pymongo import MongoClient

# 1. Настройки подключения
client = MongoClient("mongodb://localhost:27017/")
db = client["pharmacy_db"] # Замени на имя своей базы
collection = db["medicines"]

UPLOAD_DIR = "uploads"
TEMP_DIR = "temp_downloads"

# Создаем папки, если их нет
os.makedirs(UPLOAD_DIR, exist_ok=True)

def download_and_clean():
    # Получаем список всех лекарств из базы
    medicines = list(collection.find({}, {"name": 1}))
    
    for med in medicines:
        original_name = med['name']
        # Делаем имя файла безопасным (без пробелов)
        safe_name = "".join(filter(str.isalnum, original_name.lower()))
        
        # Если файл уже есть в папке, пропускаем (чтобы не качать лишний раз)
        if any(f.startswith(safe_name) for f in os.listdir(UPLOAD_DIR)):
            print(f"⏩ Фото для {original_name} уже существует.")
            continue

        query = f"{original_name} препарат упаковка белый фон -youtube -video"
        print(f"🔍 Ищу фото для: {original_name}...")

        try:
            # Качаем во временную папку
            downloader.download(
                query, 
                limit=1, 
                output_dir=TEMP_DIR, 
                adult_filter_off=True, 
                force_replace=False, 
                verbose=False
            )

            # Переносим файл и переименовываем его
            source_folder = os.path.join(TEMP_DIR, query)
            if os.path.exists(source_folder):
                files = os.listdir(source_folder)
                if files:
                    file_ext = os.path.splitext(files[0])[1] # Получаем .jpg или .png
                    new_file_name = f"{safe_name}{file_ext}"
                    
                    # Перемещаем из временной папки в основную
                    shutil.move(
                        os.path.join(source_folder, files[0]),
                        os.path.join(UPLOAD_DIR, new_file_name)
                    )
                    
                    # Обновляем путь в базе данных
                    collection.update_one(
                        {"_id": med["_id"]},
                        {"$set": {"image_url": f"/uploads/{new_file_name}"}}
                    )
                    print(f"✅ Успешно: {new_file_name}")

        except Exception as e:
            print(f"❌ Ошибка при загрузке {original_name}: {e}")

    # Удаляем временную папку после работы
    if os.path.exists(TEMP_DIR):
        shutil.rmtree(TEMP_DIR)
    print("\n🏁 Работа завершена!")

if __name__ == "__main__":
    download_and_clean()
