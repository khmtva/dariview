#!/usr/bin/env python3
"""
Скрипт для автоматического заполнения аналогов у всех лекарств в MongoDB.
Аналоги определяются по совпадению active_substances (МНН).
"""

from pymongo import MongoClient
from datetime import datetime

print("=" * 60)
print("ОБНОВЛЕНИЕ АНАЛОГОВ ДЛЯ ВСЕХ ЛЕКАРСТВ")
print("=" * 60)

# Подключение к MongoDB
client = MongoClient('mongodb://localhost:27017/')
db = client.pharmacy_db

# Получаем все лекарства
all_medicines = list(db.medicines.find({}))
total = len(all_medicines)

print(f"\nВсего лекарств в базе: {total}")

# Создаем индекс для быстрого поиска по active_substances
print("\nСоздание индекса...")
db.medicines.create_index("active_substances")

# Счетчики
updated_count = 0
skipped_count = 0
error_count = 0

print("\nОбработка лекарств...")

for med in all_medicines:
    try:
        med_id = med.get('id') or str(med.get('_id'))
        med_name = med.get('name', 'Unknown')
        
        # Получаем активные вещества текущего лекарства
        active_substances = med.get('active_substances', [])
        
        if not active_substances:
            print(f"  ⚠️  {med_name}: нет активных веществ, пропускаем")
            skipped_count += 1
            continue
        
        # Ищем лекарства с такими же активными веществами (но исключая текущее)
        analog_candidates = db.medicines.find({
            'id': {'$ne': med_id},  # Не текущее лекарство
            'active_substances': {'$in': active_substances}  # Есть общие активные вещества
        }, {'id': 1, 'name': 1, 'price': 1})
        
        # Формируем список аналогов (ID + доп. информация)
        analogs = []
        for analog in analog_candidates:
            analogs.append({
                'id': analog.get('id'),
                'name': analog.get('name'),
                'price': analog.get('price', 0)
            })
        
        # Сортируем по цене (дешевые первые)
        analogs.sort(key=lambda x: x.get('price', 0))
        
        # Ограничиваем до 5 аналогов
        top_analogs = analogs[:5]
        analog_ids = [a['id'] for a in top_analogs]
        
        # Обновляем документ
        db.medicines.update_one(
            {'_id': med['_id']},
            {
                '$set': {
                    'analogs': analog_ids,
                    'updated_at': datetime.utcnow()
                }
            }
        )
        
        analog_names = [a['name'] for a in top_analogs]
        print(f"  ✅ {med_name}: найдено {len(analog_ids)} аналогов - {analog_names}")
        updated_count += 1
        
    except Exception as e:
        print(f"  ❌ Ошибка при обработке {med.get('name', 'Unknown')}: {e}")
        error_count += 1

print("\n" + "=" * 60)
print("РЕЗУЛЬТАТ:")
print(f"  Обновлено: {updated_count}")
print(f"  Пропущено (нет МНН): {skipped_count}")
print(f"  Ошибок: {error_count}")
print("=" * 60)

# Проверка - показываем примеры
print("\nПримеры обновленных лекарств:")
for doc in db.medicines.find({'analogs.0': {'$exists': True}}).limit(5):
    analogs_info = list(db.medicines.find(
        {'id': {'$in': doc.get('analogs', [])[:3]}},
        {'name': 1}
    ))
    analog_names = [a['name'] for a in analogs_info]
    print(f"  • {doc['name']} → аналоги: {analog_names}")

client.close()
print("\n✅ Готово! База обновлена.")
