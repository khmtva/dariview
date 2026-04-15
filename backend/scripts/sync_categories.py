from pymongo import MongoClient
import json

client = MongoClient('mongodb://localhost:27017/')
db = client.pharmacy_db

# Получаем все лекарства из MongoDB
medicines = list(db.medicines.find({}, {'_id': 0}))

# Создаем словарь name -> данные
medicine_map = {}
for med in medicines:
    name = med.get('name', '')
    if name:
        medicine_map[name] = {
            'id': med.get('id', ''),
            'name': name,
            'manufacturer': med.get('manufacturer', ''),
            'price': med.get('price', 0),
            'imageUrl': med.get('image_url') or f"https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?w=400",
            'description': med.get('description', f'Лекарственный препарат {name}'),
            'activeIngredient': ', '.join(med.get('active_substances', [])) if med.get('active_substances') else name,
            'analogs': med.get('analogs', []),
        }

# Категории с лекарствами по названиям
categories_data = {
    'cold': ['Ибупрофен', 'Парацетамол', 'Диклофенак'],
    'fever': ['Нимесулид', 'Кеторолак', 'Нурофен'],
    'heart': ['Аспирин', 'Конкор', 'Эналаприл'],
    'vitamins': ['Витамин C', 'Витамин D3', 'Магний B6'],
    'stomach': ['Омепразол', 'Маалокс', 'Гевискон'],
    'allergy': ['Лоратадин', 'Цетиризин', 'Зиртек'],
}

# Генерируем код для Dart
dart_code = []
dart_code.append("  Widget _buildCategoriesSection() {")
dart_code.append("    final categories = [")

for cat_id, med_names in categories_data.items():
    cat_info = {
        'cold': ('Простуда', 'Icons.sick_outlined', 'Color(0xFF4A90E2)'),
        'fever': ('Жар', 'Icons.local_fire_department_outlined', 'Color(0xFFE74C3C)'),
        'heart': ('Сердце', 'Icons.favorite_border', 'Color(0xFFFF6B6B)'),
        'vitamins': ('Витамины', 'Icons.wb_sunny_outlined', 'Color(0xFFF39C12)'),
        'stomach': ('Желудок', 'Icons.local_dining_outlined', 'Color(0xFF27AE60)'),
        'allergy': ('Аллергия', 'Icons.air_outlined', 'Color(0xFF9B59B6)'),
    }[cat_id]
    
    dart_code.append(f"      MedicineCategory(")
    dart_code.append(f"        id: '{cat_id}',")
    dart_code.append(f"        name: '{cat_info[0]}',")
    dart_code.append(f"        icon: {cat_info[1]},")
    dart_code.append(f"        color: const {cat_info[2]},")
    dart_code.append(f"        productCount: {len(med_names)},")
    dart_code.append(f"        medicines: [")
    
    for name in med_names:
        if name in medicine_map:
            med = medicine_map[name]
            dart_code.append(f"          {{")
            dart_code.append(f"            'id': '{med['id']}',")
            dart_code.append(f"            'name': '{med['name']}',")
            dart_code.append(f"            'imageUrl': '{med['imageUrl']}',")
            dart_code.append(f"            'description': '{med['description'].replace(chr(39), chr(92)+chr(39))}',")
            dart_code.append(f"            'activeIngredient': '{med['activeIngredient']}',")
            dart_code.append(f"            'manufacturer': '{med['manufacturer']}',")
            dart_code.append(f"            'price': {med['price']},")
            dart_code.append(f"            'analogs': {med['analogs']},")
            dart_code.append(f"          }},")
        else:
            print(f"⚠️  Не найдено: {name}")
    
    dart_code.append(f"        ],")
    dart_code.append(f"      ),")

dart_code.append("    ];")

# Сохраняем в файл
with open('categories_dart_code.txt', 'w', encoding='utf-8') as f:
    f.write('\n'.join(dart_code))

print('✅ Код для Dart сгенерирован!')
print(f'Найдено лекарств в MongoDB: {len(medicine_map)}')
for name in medicine_map:
    print(f"  - {name}: ID={medicine_map[name]['id'][:8]}...")

client.close()
