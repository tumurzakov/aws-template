# Lambda Layers

## Проблема дублирования кода

Ранее `domain` и `shared` код копировался в каждую Lambda функцию, что приводило к:
- Дублированию кода в zip-архивах
- Увеличению размера пакетов
- Сложности обновления общего кода

## Решение: Lambda Layers

Используем Lambda Layers для общего кода:

1. **shared layer** - общий код для всех сервисов
2. **domain layer** - доменный код для конкретного сервиса

## Структура

```
services/users/
├── domain/           # Исходный код
│   ├── models.py
│   └── usecases.py
└── lambdas/
    ├── create_user/
    │   └── app.py   # Импортирует из layer
    └── sync_from_crm/
        └── app.py
```

## Импорты

В Lambda функциях используйте прямые импорты:

```python
# ✅ Правильно - код в layer
from shared.python.aws.dynamodb import DynamoDBClient
from domain.usecases import CreateUserUseCase

# ❌ Неправильно - относительные импорты
from ...domain.usecases import CreateUserUseCase
```

## Преимущества

- ✅ Нет дублирования кода
- ✅ Меньший размер zip-архивов
- ✅ Проще обновлять общий код
- ✅ Переиспользование между Lambda функциями

## Ограничения

- Lambda Layer имеет ограничение 250MB (unzipped)
- Максимум 5 layers на функцию
- Layer должен быть совместим с runtime

## Free Tier

Lambda Layers бесплатны (нет дополнительных расходов).

