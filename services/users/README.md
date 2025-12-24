# Users Service

Сервис управления пользователями.

## Структура

- `lambdas/` - Lambda функции сервиса
- `domain/` - Доменная логика и модели
- `infra/` - Terraform конфигурация для сервиса

## Lambda функции

### CRUD операции

#### create_user

Создает нового пользователя и публикует событие `user.created`.

**Триггеры:**
- API Gateway (POST /users)

**Зависимости:**
- DynamoDB (таблица users)
- EventBridge (bus для публикации событий)

#### get_user

Получает пользователя по ID.

**Триггеры:**
- API Gateway (GET /users/{user_id})

**Зависимости:**
- DynamoDB (таблица users)

#### update_user

Обновляет данные пользователя и публикует событие `user.updated`.

**Триггеры:**
- API Gateway (PUT /users/{user_id})

**Зависимости:**
- DynamoDB (таблица users)
- EventBridge (bus для публикации событий)

#### delete_user

Удаляет пользователя и публикует событие `user.deleted`.

**Триггеры:**
- API Gateway (DELETE /users/{user_id})

**Зависимости:**
- DynamoDB (таблица users)
- EventBridge (bus для публикации событий)

#### list_users

Список пользователей с пагинацией.

**Триггеры:**
- API Gateway (GET /users?limit=100)

**Зависимости:**
- DynamoDB (таблица users)

### Другие функции

#### sync_from_crm

Синхронизирует пользователей из внешнего CRM.

**Триггеры:**
- EventBridge rule (по расписанию)
- SQS queue (для обработки пакетов)

**Зависимости:**
- DynamoDB (таблица users)
- External CRM API

## API Endpoints

При настройке API Gateway:

- `POST /users` - создать пользователя
- `GET /users/{user_id}` - получить пользователя
- `PUT /users/{user_id}` - обновить пользователя
- `DELETE /users/{user_id}` - удалить пользователя
- `GET /users?limit=100` - список пользователей

