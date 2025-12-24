# Infrastructure

Terraform конфигурация для AWS инфраструктуры.

## Структура

- `modules/` - Переиспользуемые Terraform модули
- `envs/` - Конфигурации окружений (dev/stage/prod)

## Модули

### lambda_python

Создание Python Lambda функций с:
- IAM ролями и политиками
- Dead Letter Queue (SQS)
- CloudWatch log groups
- Alarms (errors, duration, throttles)
- Поддержкой EventBridge/SNS/SQS/API Gateway permissions

### dynamodb_table

Создание DynamoDB таблиц с поддержкой:
- PAY_PER_REQUEST или PROVISIONED billing mode
- Global Secondary Indexes
- Point-in-time recovery

### eventbridge_bus

Создание EventBridge bus для событий.

### sqs_queue

Создание SQS очередей с поддержкой:
- Dead Letter Queue
- Long polling
- Visibility timeout

## Окружения

### dev

Разработка и тестирование.

**Free Tier Resources:**
- DynamoDB (PAY_PER_REQUEST)
- EventBridge bus
- Lambda functions
- CloudWatch Logs

### stage/prod

Production окружения (требуют дополнительной настройки).

## Деплой

### Платформа (общие ресурсы)

```bash
cd infra/envs/dev
terraform init
terraform plan
terraform apply
```

### Сервис

```bash
cd services/users/infra
terraform init
terraform plan
terraform apply
```

## Remote State

Для команды рекомендуется использовать S3 backend для remote state:

```hcl
terraform {
  backend "s3" {
    bucket         = "your-terraform-state-bucket"
    key            = "dev/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "terraform-state-lock"
  }
}
```

См. `infra/envs/dev/backend.tf` для примера.

