from pymongo import MongoClient

client = MongoClient("mongodb://localhost:27017")
db = client.pharmacy_db

# Проверяем наличие Динафа
dinaf = db.medicines.find_one({"name": "Динаф"})
naftizin = db.medicines.find_one({"name": "Нафтизин"})

print("=== Проверка наличия в базе ===")
if dinaf:
    print(f"✅ Динаф найден: ID={dinaf.get('id', 'N/A')}")
    print(f"   Активные вещества: {dinaf.get('active_substances', 'N/A')}")
    print(f"   Аналоги: {dinaf.get('analogs', 'N/A')}")
else:
    print("❌ Динаф НЕ найден в базе!")

if naftizin:
    print(f"\n✅ Нафтизин найден: ID={naftizin.get('id', 'N/A')}")
    print(f"   Активные вещества: {naftizin.get('active_substances', 'N/A')}")
    print(f"   Аналоги: {naftizin.get('analogs', 'N/A')}")
else:
    print("\n❌ Нафтизин НЕ найден в базе!")

# Проверим поиск по строке "динаф"
print("\n=== Поиск по 'динаф' (regex) ===")
cursor = db.medicines.find({"name": {"$regex": "динаф", "$options": "i"}})
found = list(cursor)
print(f"Найдено документов: {len(found)}")
for doc in found:
    print(f"  - {doc.get('name')} (активные: {doc.get('active_substances')})")

# Проверим поиск по строке "дезлоратадин"
print("\n=== Поиск по 'дезлоратадин' (regex) ===")
cursor = db.medicines.find({"name": {"$regex": "дезлоратадин", "$options": "i"}})
found = list(cursor)
print(f"Найдено документов: {len(found)}")
for doc in found:
    print(f"  - {doc.get('name')}")

client.close()
print("\n=== Рекомендации ===")
print("Если Динаф не найден - запустите: python add_naftizin.py")
print("Если Динаф найден, но возвращается Дезлоратадин - проблема в логике нечеткого поиска")
