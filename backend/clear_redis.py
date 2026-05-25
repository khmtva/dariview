import redis

r=redis.Redis(host='localhost', port=6379, db=0)
try:
    r.flushall()
    print("Redis кэш успешно очищен")
except Exception as e:
    print(f"Ошибка очистки Redis кэша: {e}")