# API Authorization

API Gateway использует Lambda Authorizer для проверки API ключей.

## Настройка API ключей

API ключи хранятся в AWS Systems Manager Parameter Store. Путь к параметру зависит от `project_name` из `terraform.tfvars`:

**Важно:** SSM резервирует префиксы, начинающиеся с `/aws-*`, поэтому используется формат `/app/{project_name}/`.

```bash
# Замените {project_name} на значение из terraform.tfvars (по умолчанию "aws-project")
# Установить API ключи (через запятую или JSON массив)
aws ssm put-parameter \
  --name "/app/{project_name}/api/keys" \
  --value "test-api-key-12345,dev-api-key-67890" \
  --type "SecureString" \
  --region eu-central-1 \
  --overwrite

# Пример для project_name = "aws-project":
aws ssm put-parameter \
  --name "/app/aws-project/api/keys" \
  --value "test-api-key-12345,dev-api-key-67890" \
  --type "SecureString" \
  --region eu-central-1 \
  --overwrite
```

Или через JSON массив:
```bash
aws ssm put-parameter \
  --name "/app/{project_name}/api/keys" \
  --value '["key1", "key2", "key3"]' \
  --type "SecureString" \
  --region eu-central-1 \
  --overwrite
```

## Использование API

**Важно:** Замените `{project_name}` на значение из `terraform.tfvars` (по умолчанию `aws-project`).

Все запросы к API должны включать заголовок `Authorization` с API ключом:

```bash
# С заголовком Authorization
curl -X GET "https://YOUR_API_URL/{project_name}/users" \
  -H "Authorization: test-api-key-12345"

# Или с префиксом Bearer
curl -X GET "https://YOUR_API_URL/{project_name}/users" \
  -H "Authorization: Bearer test-api-key-12345"
```

## Примеры

### Создание пользователя
```bash
curl -X POST "https://YOUR_API_URL/{project_name}/users" \
  -H "Authorization: test-api-key-12345" \
  -H "Content-Type: application/json" \
  -d '{"email": "user@example.com", "name": "User Name"}'
```

### Получение пользователя
```bash
curl -X GET "https://YOUR_API_URL/{project_name}/users/{user_id}" \
  -H "Authorization: test-api-key-12345"
```

### Обновление пользователя
```bash
curl -X PUT "https://YOUR_API_URL/{project_name}/users/{user_id}" \
  -H "Authorization: test-api-key-12345" \
  -H "Content-Type: application/json" \
  -d '{"name": "New Name"}'
```

### Удаление пользователя
```bash
curl -X DELETE "https://YOUR_API_URL/{project_name}/users/{user_id}" \
  -H "Authorization: test-api-key-12345"
```

## Ошибки авторизации

Если API ключ отсутствует или неверен, API Gateway вернет:
- **401 Unauthorized** - если заголовок Authorization отсутствует
- **403 Forbidden** - если API ключ неверен

## Безопасность

- API ключи хранятся в SSM Parameter Store как SecureString (зашифрованы)
- Authorizer Lambda имеет доступ только к `/app/{project_name}/api/*` параметрам
- Каждое приложение изолировано через свой `project_name` в SSM путях
- SSM резервирует префиксы `/aws-*`, поэтому используется `/app/{project_name}/`
- Для production рекомендуется использовать AWS Secrets Manager или JWT токены

## Free Tier

- Lambda Authorizer: входит в Lambda free tier (1M запросов/месяц)
- SSM Parameter Store: 10,000 стандартных параметров бесплатно
- API Gateway: авторизация не влияет на free tier (1M запросов/месяц)

