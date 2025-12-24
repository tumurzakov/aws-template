# Tools

Утилиты для сборки, деплоя и локальной разработки.

## package_lambda.py

Скрипт для упаковки Lambda функции в zip архив.

### Использование

```bash
python tools/package_lambda.py services/users/lambdas/create_user -o create_user.zip
```

### Функции

- Копирует исходный код Lambda функции
- Устанавливает зависимости из `requirements.txt`
- Создает zip архив для деплоя
- Исключает ненужные файлы (__pycache__, tests, .git и т.д.)

## prepare_lambdas.sh

Скрипт для подготовки всех Lambda функций перед упаковкой.

### Использование

Скрипт автоматически вызывается Terraform модулем `lambda_python` при создании Lambda функций.

Вручную можно запустить:
```bash
# С использованием Lambda Layers (рекомендуется)
USE_LAYERS=true bash tools/prepare_lambdas.sh

# Без использования Layers (копирует код в каждую Lambda)
USE_LAYERS=false bash tools/prepare_lambdas.sh
```

### Функции

- При `USE_LAYERS=true`: удаляет старые копии shared/domain кода (используются layers)
- При `USE_LAYERS=false`: копирует shared и domain код в каждую Lambda директорию
- Обрабатывает все Lambda функции во всех сервисах

## local/docker-compose.yml

Docker Compose конфигурация для локальной разработки.

### Сервисы

- **localstack**: Локальная эмуляция AWS сервисов
- **postgres**: PostgreSQL для локального тестирования (опционально)

### Использование

```bash
cd tools/local
docker-compose up -d
```

### Настройка AWS CLI для LocalStack

```bash
export AWS_ENDPOINT_URL=http://localhost:4566
export AWS_ACCESS_KEY_ID=test
export AWS_SECRET_ACCESS_KEY=test
export AWS_DEFAULT_REGION=us-east-1
```

