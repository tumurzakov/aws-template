# Shared Code

Общий Python код, используемый во всех Lambda функциях.

## Структура

- `python/common/` - Общие утилиты (логирование, конфигурация, трейсинг)
- `python/aws/` - Обёртки для AWS сервисов (DynamoDB, S3, EventBridge, SNS, SQS)

## Использование

### Lambda Layer

Общий код может быть упакован в Lambda Layer для переиспользования:

```bash
cd shared/python
zip -r ../../layer.zip .
```

### Vendor в пакет

Альтернативно, код может быть скопирован в каждый Lambda пакет при сборке.

## Модули

### common/log.py

Структурированное логирование с correlation IDs.

### common/config.py

Чтение конфигурации из:
- Environment variables
- SSM Parameter Store
- Secrets Manager

### common/tracing.py

Утилиты для distributed tracing и correlation IDs.

### aws/dynamodb.py

Обёртка для DynamoDB операций с автоматической обработкой ошибок.

### aws/s3.py

Обёртка для S3 операций.

### aws/events.py

Обёртки для:
- EventBridge
- SNS
- SQS

