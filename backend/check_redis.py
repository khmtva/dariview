import redis
import json
from datetime import timedelta

def main():
    try:
        # Подключение к Redis (порт 6379 из config.py)
        r = redis.Redis(
            host='localhost',
            port=6379,
            db=0,
            decode_responses=True
        )
        
        # Проверка подключения
        r.ping()
        print("Redis подключен\n")
        
        # Получаем все ключи
        keys = r.keys("*")
        print(f"Всего ключей в кэше: {len(keys)}\n")
        
        if not keys:
            print("Кэш пуст")
            return
        
        # Группировка по типам
        medicine_keys = [k for k in keys if k.startswith("medicine:")]
        analog_keys = [k for k in keys if k.startswith("analogs:")]
        user_keys = [k for k in keys if k.startswith("user:")]
        other_keys = [k for k in keys if not any(k.startswith(p) for p in ["medicine:", "analogs:", "user:"])]
        
        print(f"📝 Medicine: {len(medicine_keys)}")
        print(f"🔍 Analogs: {len(analog_keys)}")
        print(f"👤 Users: {len(user_keys)}")
        print(f"📦 Other: {len(other_keys)}\n")
        
        # Детали первых 5 ключей
        print("=== Детали ключей (первые 5) ===")
        for key in keys[:5]:
            ttl = r.ttl(key)
            ttl_str = str(timedelta(seconds=ttl)) if ttl > 0 else "не истекает"
            
            value = r.get(key)
            print(f"\n🔑 {key}")
            print(f"   ⏱️  TTL: {ttl_str}")
            
            # Пробуем распарсить как JSON
            try:
                data = json.loads(value)
                preview = json.dumps(data, indent=2, ensure_ascii=False)
                if len(preview) > 200:
                    preview = preview[:200] + "..."
                print(f"   📄 {preview}")
            except:
                print(f"   📄 {value[:150]}..." if len(value) > 150 else f"   📄 {value}")
        
        print(f"\n Проверка завершена")
        
    except redis.ConnectionError:
        print("Ошибка: Не удалось подключиться к Redis")
        print("   Убедитесь, что Redis запущен (redis-server)")
    except Exception as e:
        print(f"Ошибка: {e}")

if __name__ == "__main__":
    main()
