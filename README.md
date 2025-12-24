# AWS Serverless Monorepo Template

Моно-репо для AWS serverless приложения на Python с Terraform для инфраструктуры.

> **📦 Template Repository**: Этот репозиторий можно использовать как шаблон для создания новых AWS serverless проектов. Используйте скрипт `./scripts/init-project.sh` для быстрой инициализации нового проекта.

## 🚀 Creating a New Project from This Template

This repository can be used as a template to create new AWS serverless projects.

### Quick Start

1. **Clone this repository:**
   ```bash
   git clone <repository-url> my-new-project
   cd my-new-project
   ```

2. **Run the initialization script:**
   ```bash
   ./scripts/init-project.sh
   ```
   
   The script will:
   - Prompt you for a new project name
   - Replace all occurrences of `aws-project` with your project name
   - Update configuration files automatically

3. **Follow the next steps shown by the script:**
   - Review and update `infra/envs/dev/terraform.tfvars`
   - Initialize Terraform
   - Create SSM parameters for API keys

### Manual Initialization

If you prefer to do it manually:

1. Replace `aws-project` with your project name in:
   - `infra/envs/dev/terraform.tfvars` - set `project_name = "your-project-name"`
   - `infra/envs/dev/variables.tf` - update default value
   - `pyproject.toml` - update project name
   - All documentation files (README.md, docs/*.md)

2. Update AWS region in `infra/envs/dev/terraform.tfvars` if needed

3. Initialize Terraform:
   ```bash
   cd infra/envs/dev
   terraform init
   terraform plan
   ```

### Project Name Requirements

- Lowercase alphanumeric characters and hyphens only
- Minimum 3 characters
- Examples: `my-project`, `awesome-app`, `project-123`

---

## 📋 Project Overview

## Структура проекта

```
aws-project/
├── README.md
├── pyproject.toml              # Общие инструменты: ruff/mypy/pytest конфиг
├── .github/workflows/          # CI/CD пайплайны
│
├── contracts/                  # Схемы событий/контрактов
│   ├── events/
│   │   ├── user.created.v1.json
│   │   ├── user.updated.v1.json
│   │   ├── user.deleted.v1.json
│   │   └── billing.invoice_issued.v1.json
│   └── openapi/
│
├── shared/                     # Общий Python код (вендорится в лямбды или слоем)
│   └── python/
│       ├── common/
│       │   ├── log.py
│       │   ├── config.py       # Чтение env/ssm/секретов
│       │   └── tracing.py
│       └── aws/
│           ├── dynamodb.py
│           ├── s3.py
│           └── events.py       # Обёртки для EventBridge/SNS/SQS
│
├── services/                    # Доменные "сервисы" (каждый со своими лямбдами)
│   ├── users/
│   │   ├── README.md
│   │   ├── lambdas/
│   │   │   ├── create_user/
│   │   │   ├── get_user/
│   │   │   ├── update_user/
│   │   │   ├── delete_user/
│   │   │   ├── list_users/
│   │   │   ├── sync_from_crm/
│   │   │   └── authorizer/     # Lambda authorizer для API Gateway
│   │   ├── domain/
│   │   │   ├── models.py
│   │   │   └── usecases.py
│   │   └── infra/              # *только* привязки сервиса к инфраструктуре
│   │       ├── main.tf         # Вызывает общие модули
│   │       ├── variables.tf
│   │       └── outputs.tf
│   └── billing/
│       ├── lambdas/...
│       └── infra/...
│
├── infra/                       # Корневая инфраструктура (аккаунт/регион/окружение)
│   ├── modules/                 # Переиспользуемые блоки
│   │   ├── lambda_python/      # zip packaging, role/policy, env, alarms
│   │   ├── lambda_layer/       # Lambda layers для shared/domain кода
│   │   ├── dynamodb_table/
│   │   ├── eventbridge_bus/
│   │   ├── sqs_queue/
│   │   ├── s3_bucket/
│   │   ├── iam_developer_access/  # IAM роли для разработчиков
│   │   ├── iam_cicd_oidc/        # IAM роли для CI/CD (OIDC)
│   │   └── observability/       # logs, metrics, alarms, dashboards
│   └── envs/
│       ├── dev/
│       │   ├── backend.tf      # remote state (S3+DDB lock)
│       │   ├── main.tf         # "composition root": VPC, базы, bus, etc
│       │   ├── variables.tf
│       │   └── terraform.tfvars
│       ├── stage/
│       └── prod/
│
├── tools/
│   ├── package_lambda.py       # Сборка zip/слоя (если не через terraform external)
│   ├── prepare_lambdas.sh      # Подготовка всех Lambda функций (используется Terraform)
│   └── local/
│       └── docker-compose.yml  # localstack/pytest env (опционально)
│
└── docs/
    ├── architecture.md
    ├── iam-best-practices.md   # IAM best practices
    ├── lambda-layers.md        # Lambda layers документация
    ├── api-authorization.md    # API авторизация
    └── runbooks/
```

## Принципы архитектуры

1. **EventBridge-first**: Межсервисное взаимодействие через события
2. **Domain-driven**: Структура по доменам (users, billing), а не по технологиям
3. **IaC**: Вся инфраструктура в Terraform
4. **Free-tier first**: Использование бесплатных сервисов AWS
5. **IAM Best Practices**: Роли вместо пользователей, OIDC для CI/CD
6. **Lambda Layers**: Переиспользование кода через layers (shared и domain)

## Создаваемые AWS ресурсы

### Platform Level (infra/envs/dev)

#### EventBridge
- **EventBridge Custom Bus**: `aws-project-platform-bus`
  - Используется для межсервисного взаимодействия через события
  - Free tier: 1M кастомных событий/месяц

#### DynamoDB
- **DynamoDB Table**: `aws-project-users-dev`
  - Primary key: `user_id` (String)
  - GSI: `email-index` (hash key: `email`)
  - Billing mode: `PAY_PER_REQUEST` (on-demand)
  - Free tier: 25 GB storage, 25 read/write units

#### S3
- **S3 Bucket**: `aws-project-lambda-code-dev`
  - Хранение Lambda deployment packages
  - Lifecycle rule: удаление старых версий через 30 дней
  - Free tier: 5 GB storage, 20,000 GET requests, 2,000 PUT requests

#### IAM
- **IAM Role**: `aws-project-developer-dev`
  - Роль для разработчиков (assume role)
  - Политики для работы с Lambda, DynamoDB, EventBridge, S3, CloudWatch
- **IAM Role**: `aws-project-github-actions-dev` (опционально)
  - Роль для CI/CD через GitHub Actions (OIDC)
  - Создается через модуль `iam_cicd_oidc`

### Users Service (services/users/infra)

#### Lambda Layers
- **Lambda Layer**: `shared-dev`
  - Содержит общий код из `shared/python/`
  - Используется всеми Lambda функциями
- **Lambda Layer**: `users-domain-dev`
  - Содержит доменный код из `services/users/domain/`
  - Используется Lambda функциями users сервиса

#### Lambda Functions
- **Lambda Function**: `users-create-user-dev`
  - Создание нового пользователя
  - Интеграция с DynamoDB и EventBridge
  - DLQ: `users-create-user-dev-dlq`
  
- **Lambda Function**: `users-get-user-dev`
  - Получение пользователя по ID
  - Интеграция с DynamoDB
  
- **Lambda Function**: `users-update-user-dev`
  - Обновление пользователя
  - Интеграция с DynamoDB и EventBridge
  - DLQ: `users-update-user-dev-dlq`
  
- **Lambda Function**: `users-delete-user-dev`
  - Удаление пользователя
  - Интеграция с DynamoDB и EventBridge
  - DLQ: `users-delete-user-dev-dlq`
  
- **Lambda Function**: `users-list-users-dev`
  - Список всех пользователей
  - Интеграция с DynamoDB (scan)
  - DLQ: `users-list-users-dev-dlq`
  
- **Lambda Function**: `users-sync-from-crm-dev`
  - Синхронизация пользователей из внешней CRM системы
  - Запускается по расписанию через EventBridge
  - Интеграция с DynamoDB, EventBridge, SSM Parameter Store
  - DLQ: `users-sync-from-crm-dev-dlq`
  
- **Lambda Function**: `users-api-authorizer-dev`
  - Lambda Authorizer для API Gateway
  - Проверка API ключей из SSM Parameter Store
  - Интеграция с SSM Parameter Store

#### API Gateway
- **HTTP API**: `users-api-dev`
  - Endpoint: `https://<api-id>.execute-api.<region>.amazonaws.com`
  - CORS настроен для всех origins
  - Stage: `$default` (auto-deploy)
  
- **API Gateway Authorizer**: `lambda-authorizer`
  - Тип: REQUEST
  - Payload format: 2.0
  - Enable simple responses: true
  - Identity source: `$request.header.Authorization`
  
- **API Gateway Routes**:
  - `POST /{project_name}/users` - создание пользователя
  - `GET /{project_name}/users` - список пользователей
  - `GET /{project_name}/users/{user_id}` - получение пользователя
  - `PUT /{project_name}/users/{user_id}` - обновление пользователя
  - `DELETE /{project_name}/users/{user_id}` - удаление пользователя
  - Все routes защищены Lambda Authorizer
  - Пример: для `project_name = "aws-project"` путь будет `/aws-project/users`
  
- **API Gateway Integrations**:
  - 5 интеграций для Lambda функций (AWS_PROXY)
  - Payload format version: 2.0
  
- **API Gateway Stage**: `$default`
  - Auto-deploy: true
  - Access logs в CloudWatch

#### EventBridge
- **EventBridge Rule**: `users-sync-schedule-dev`
  - Расписание: каждый час (cron: `0 * * * ? *`)
  - Target: `users-sync-from-crm-dev` Lambda
  - Event bus: `aws-project-platform-bus`

#### SQS
- **Dead Letter Queues** (для каждой Lambda функции):
  - `users-create-user-dev-dlq`
  - `users-get-user-dev-dlq`
  - `users-update-user-dev-dlq`
  - `users-delete-user-dev-dlq`
  - `users-list-users-dev-dlq`
  - `users-sync-from-crm-dev-dlq`
  - Free tier: 1M запросов/месяц

#### CloudWatch
- **Log Groups** (для каждой Lambda функции):
  - `/aws/lambda/users-create-user-dev`
  - `/aws/lambda/users-get-user-dev`
  - `/aws/lambda/users-update-user-dev`
  - `/aws/lambda/users-delete-user-dev`
  - `/aws/lambda/users-list-users-dev`
  - `/aws/lambda/users-sync-from-crm-dev`
  - `/aws/lambda/users-api-authorizer-dev`
  - Retention: 7 дней
  - Free tier: 5 GB storage
  
- **Log Group для API Gateway**:
  - `/aws/apigateway/users-api-dev`
  - Retention: 7 дней

- **CloudWatch Alarms** (для каждой Lambda функции):
  - Errors alarm (threshold: > 0)
  - Throttles alarm (threshold: > 0)
  - Duration alarm (threshold: > 80% of timeout)

#### IAM
- **IAM Roles** (для каждой Lambda функции):
  - `users-create-user-dev-role`
  - `users-get-user-dev-role`
  - `users-update-user-dev-role`
  - `users-delete-user-dev-role`
  - `users-list-users-dev-role`
  - `users-sync-from-crm-dev-role`
  - `users-api-authorizer-dev-role`
  
- **IAM Policies** (для каждой Lambda функции):
  - CloudWatch Logs (создание логов)
  - DynamoDB (для функций, работающих с БД)
  - EventBridge (для функций, публикующих события)
  - S3 (для чтения кода из S3)
  - SSM Parameter Store (для authorizer и sync_from_crm)
  - SQS (для отправки в DLQ)
  - API Gateway (для authorizer)

- **Lambda Permissions**:
  - Разрешения для API Gateway вызывать Lambda функции
  - Разрешения для EventBridge вызывать Lambda функции

#### Systems Manager (SSM)
- **SSM Parameters**:
  - `/app/{project_name}/api/keys` - API ключи для авторизации
    - Тип: SecureString (зашифрован)
    - Содержит список разрешенных API ключей (через запятую или JSON массив)
    - Используется Lambda Authorizer для проверки авторизации
  - `/app/{project_name}/crm/api_url` - URL внешнего CRM API (опционально)
  - `project_name` берется из `terraform.tfvars` (по умолчанию `aws-project`)
  - Примечание: SSM резервирует префиксы `/aws-*`, поэтому используется `/app/{project_name}/`
  - Free tier: 10,000 стандартных параметров

## IAM Best Practices

⚠️ **Антипаттерн**: Использование IAM пользователей с постоянными access keys.

✅ **Правильный подход**:
- IAM роли для разработчиков (assume role)
- OIDC провайдер для CI/CD (GitHub Actions, GitLab CI)
- IAM роли для сервисов (Lambda, EC2)

См. [IAM Best Practices](docs/iam-best-practices.md) для подробностей.

## Быстрый старт

### Предварительные требования

- Python 3.11+
- Poetry
- Terraform >= 1.0
- AWS CLI настроен (или используйте IAM роль)

### Установка зависимостей

```bash
poetry install
```

### Использование IAM роли для разработки

Вместо постоянных access keys используйте IAM роль:

```bash
# Получить ARN роли
cd infra/envs/dev
terraform output developer_role_arn

# Принять роль
aws sts assume-role \
  --role-arn <ROLE_ARN> \
  --role-session-name $(whoami)-dev
```

### Локальная разработка

Запуск LocalStack для локального тестирования:

```bash
cd tools/local
docker-compose up -d
```

### Деплой инфраструктуры

1. **Деплой платформы** (создает общие ресурсы):

```bash
cd infra/envs/dev
terraform init
terraform plan
terraform apply
```

Создает:
- EventBridge bus
- DynamoDB таблицу
- S3 bucket для Lambda кода
- IAM роли для разработчиков

2. **Настройка API ключей** (для авторизации):

```bash
# Замените {project_name} на значение из terraform.tfvars (по умолчанию "aws-project")
aws ssm put-parameter \
  --name "/app/{project_name}/api/keys" \
  --value "your-api-key-1,your-api-key-2" \
  --type "SecureString" \
  --region eu-central-1 \
  --overwrite

# Пример для project_name = "aws-project":
aws ssm put-parameter \
  --name "/app/aws-project/api/keys" \
  --value "your-api-key-1,your-api-key-2" \
  --type "SecureString" \
  --region eu-central-1 \
  --overwrite
```

3. **Деплой сервиса** (создает Lambda функции и API Gateway):

```bash
cd services/users/infra
terraform init
terraform plan
terraform apply
```

### Использование API

После деплоя получите URL API Gateway:

```bash
cd services/users/infra
API_URL=$(terraform output -raw api_gateway_url)
API_KEY="your-api-key-1"

# Список пользователей
curl -X GET "$API_URL/{project_name}/users" \
  -H "Authorization: $API_KEY"

# Создание пользователя
curl -X POST "$API_URL/{project_name}/users" \
  -H "Authorization: $API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"email": "user@example.com", "name": "User Name"}'

# Получение пользователя
curl -X GET "$API_URL/{project_name}/users/{user_id}" \
  -H "Authorization: $API_KEY"

# Обновление пользователя
curl -X PUT "$API_URL/{project_name}/users/{user_id}" \
  -H "Authorization: $API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"name": "New Name"}'

# Удаление пользователя
curl -X DELETE "$API_URL/{project_name}/users/{user_id}" \
  -H "Authorization: $API_KEY"
```

## Free Tier и стоимость

### Бесплатные сервисы (в рамках free tier)

- **Lambda**: 1M запросов/месяц, 400,000 GB-секунд
- **DynamoDB**: 25 GB storage, 25 read/write units (PAY_PER_REQUEST)
- **EventBridge**: 1M кастомных событий/месяц
- **SQS**: 1M запросов/месяц
- **CloudWatch Logs**: 5 GB storage
- **API Gateway HTTP API**: 1M запросов/месяц
- **S3**: 5 GB storage, 20,000 GET requests, 2,000 PUT requests
- **SSM Parameter Store**: 10,000 стандартных параметров
- **IAM**: Бесплатно (роли, политики, OIDC провайдеры)

### Платные сервисы (требуют явного одобрения)

⚠️ **Избегайте использования без одобрения:**

- **RDS/Aurora**: Платный (только free tier первые 12 месяцев)
- **ElastiCache**: Платный
- **NAT Gateway**: ~$32/месяц + data transfer
- **VPC Endpoints**: ~$7/месяц за endpoint + data transfer
- **Load Balancers**: Платные
- **Elastic IP**: Платные (если не привязаны к запущенным инстансам)

### Cost Safety Checklist

- [ ] Настроены AWS Budgets для мониторинга расходов
- [ ] CloudWatch Alarms для неожиданных расходов
- [ ] Автоматическое удаление ресурсов при неиспользовании
- [ ] Использование только free-tier сервисов
- [ ] Регулярный review ресурсов через AWS Console

## Управление зависимостями

Проект использует [Poetry](https://python-poetry.org/) для управления зависимостями Python.

### Установка Poetry

```bash
curl -sSL https://install.python-poetry.org | python3 -
```

### Добавление зависимостей

```bash
poetry add package-name
```

Для зависимостей разработки:

```bash
poetry add --group dev package-name
```

### Экспорт для Lambda

Для создания `requirements.txt` для Lambda функций:

```bash
poetry export -f requirements.txt --output requirements.txt --without-hashes
```

## Разработка

### Структура сервиса

Каждый сервис содержит:

- `lambdas/` - Lambda функции с собственными `requirements.txt`
- `domain/` - Доменные модели и use cases
- `infra/` - Terraform конфигурация для сервиса

### Добавление новой Lambda функции

1. Создать директорию в `services/<service>/lambdas/<function_name>/`
2. Добавить `app.py` с handler функцией
3. Добавить `requirements.txt` с зависимостями
4. Добавить модуль Lambda в `services/<service>/infra/main.tf`

### Добавление нового сервиса

1. Создать директорию `services/<service_name>/`
2. Добавить структуру: `lambdas/`, `domain/`, `infra/`
3. Создать Terraform конфигурацию в `infra/`
4. Добавить README.md с описанием сервиса

## CI/CD

GitHub Actions workflow настроен для:

- Линтинг Python кода (ruff)
- Проверка типов (mypy)
- Валидация Terraform конфигурации
- Деплой через OIDC (опционально, требует настройки)

См. `.github/workflows/ci.yml`

Для настройки OIDC деплоя:
1. Создайте OIDC провайдер и роль через модуль `iam_cicd_oidc`
2. Добавьте `AWS_ROLE_ARN` в GitHub Secrets
3. Раскомментируйте deploy job в workflow

## Документация

- [Архитектура](docs/architecture.md)
- [IAM Best Practices](docs/iam-best-practices.md)
- [Lambda Layers](docs/lambda-layers.md)
- [API Authorization](docs/api-authorization.md)
- [Contracts](contracts/README.md)
- [Users Service](services/users/README.md)

## Troubleshooting

### Lambda функции зависают при создании

Используется S3 для хранения Lambda кода вместо прямого upload. Убедитесь, что:
- S3 bucket создан в platform infrastructure
- Lambda функции имеют права на чтение из S3
- S3 bucket доступен в том же регионе

### API Gateway возвращает Internal Server Error

1. Проверьте логи Lambda функции в CloudWatch
2. Убедитесь, что Lambda функция имеет все необходимые IAM права
3. Проверьте формат ответа Lambda (должен быть JSON с `statusCode`, `headers`, `body`)

### Авторизация не работает

1. Проверьте, что SSM parameter `/app/{project_name}/api/keys` создан (где `project_name` из `terraform.tfvars`)
2. Убедитесь, что Lambda Authorizer имеет права на чтение SSM
3. Проверьте формат API ключа в заголовке `Authorization`
4. Убедитесь, что переменная окружения `PROJECT_NAME` установлена в Lambda функции
5. Примечание: SSM резервирует префиксы `/aws-*`, поэтому используется `/app/{project_name}/`

### Lambda не может найти модуль `shared`

Убедитесь, что:
- Lambda Layer `shared-dev` создан и подключен к Lambda функции
- Структура layer правильная: `python/shared/python/...`
- Lambda функция обновлена после изменения layer

## Лицензия

MIT
