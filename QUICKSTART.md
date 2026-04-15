# Быстрый старт

## Запуск Backend

1. Установите MongoDB (если еще не установлена)
2. Установите зависимости:
```bash
cd backend
python -m venv venv
venv\Scripts\activate  # Windows
pip install -r requirements.txt
```

3. Запустите сервер:
```bash
python main.py
```

Сервер запустится на `http://localhost:8008`

## Запуск Flutter приложения

1. Установите зависимости:
```bash
cd pharmacy_app
flutter pub get
```

2. **ВАЖНО**: Измените URL API в `lib/core/constants/app_constants.dart`:
   - Для эмулятора Android: `http://10.0.2.2:8008/api`
   - Для физического устройства: `http://YOUR_COMPUTER_IP:8008/api`
   - Для iOS симулятора: `http://localhost:8008/api`

3. Запустите приложение:
```bash
flutter run
```

## Тестирование

1. Откройте приложение
2. Нажмите на иконку камеры в AppBar для распознавания лекарства
3. Или используйте поиск для поиска лекарств
4. Нажмите на лекарство для просмотра детальной информации и аналогов

## Добавление тестовых данных

Вы можете добавить лекарства через:
- UI приложения (кнопка "+")
- API напрямую через `/docs` (Swagger UI)
- MongoDB напрямую

Пример через API:
```bash
curl -X POST "http://localhost:8008/api/v1/medicines" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Аспирин",
    "manufacturer": "Bayer",
    "price": 150.0,
    "active_substances": ["ацетилсалициловая кислота"],
    "stock": 10
  }'
```


