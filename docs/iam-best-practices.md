# IAM Best Practices

## Антипаттерн: IAM пользователи с постоянными ключами

❌ **НЕ используйте** IAM пользователей с постоянными access keys для:
- CI/CD пайплайнов
- Локальной разработки
- Автоматизированных скриптов

**Проблемы:**
- Ключи могут быть скомпрометированы
- Сложно ротировать ключи
- Нет аудита и контроля доступа
- Ключи могут быть закоммичены в репозиторий

## Правильный подход

### 1. IAM роли для разработчиков

Используйте IAM роли, которые разработчики могут принять (assume role):

```bash
# Получить временные credentials
aws sts assume-role \
  --role-arn arn:aws:iam::ACCOUNT_ID:role/aws-project-developer-dev \
  --role-session-name my-session \
  --region eu-central-1

# Использовать в текущей сессии
export AWS_ACCESS_KEY_ID=<temporary-access-key>
export AWS_SECRET_ACCESS_KEY=<temporary-secret-key>
export AWS_SESSION_TOKEN=<session-token>
```

Или используйте AWS SSO для централизованного управления доступом.

### 2. OIDC для CI/CD

Используйте OIDC провайдер для GitHub Actions / GitLab CI:

**GitHub Actions:**
```yaml
name: Deploy
on:
  push:
    branches: [main]

permissions:
  id-token: write
  contents: read

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Configure AWS credentials
        uses: aws-actions/configure-aws-credentials@v2
        with:
          role-to-assume: arn:aws:iam::ACCOUNT_ID:role/github-actions-deploy
          aws-region: eu-central-1
      
      - name: Deploy
        run: terraform apply
```

**GitLab CI:**
```yaml
deploy:
  id_tokens:
    AWS_CI_ROLE:
      aud: https://gitlab.com
  script:
    - |
      aws configure set web_identity_token_file $CI_JOB_JWT_FILE
      aws configure set role_arn $AWS_CI_ROLE_ARN
      terraform apply
```

### 3. IAM роли для сервисов

Все сервисы (Lambda, EC2 и т.д.) должны использовать IAM роли, а не access keys:

```hcl
# ✅ Правильно - Lambda использует роль
resource "aws_lambda_function" "example" {
  role = aws_iam_role.lambda.arn
  # ...
}

# ❌ Неправильно - Lambda с access keys в env
resource "aws_lambda_function" "example" {
  environment {
    variables = {
      AWS_ACCESS_KEY_ID = "..."  # НЕ ДЕЛАЙТЕ ТАК!
    }
  }
}
```

## Структура IAM в проекте

### Модули

1. **iam_developer_access** - Роли для разработчиков
   - Минимальные права для работы с проектом
   - Assume role через AWS SSO или напрямую
   - Ограничение по регионам

2. **iam_cicd_oidc** - Роли для CI/CD
   - OIDC провайдер для GitHub/GitLab
   - Полные права для деплоя
   - Ограничение по репозиториям/веткам

3. **lambda_python** (уже есть) - Роли для Lambda
   - Минимальные права для работы Lambda
   - Принцип least privilege

## Использование

### Для разработчиков

1. Получите роль ARN из outputs:
```bash
cd infra/envs/dev
terraform output developer_role_arn
```

2. Примите роль:
```bash
aws sts assume-role \
  --role-arn $(terraform output -raw developer_role_arn) \
  --role-session-name $(whoami)-$(date +%s)
```

3. Настройте AWS CLI для использования роли:
```bash
aws configure set role_arn <ROLE_ARN>
aws configure set source_profile default
```

### Для CI/CD

1. Создайте OIDC провайдер и роль:
```hcl
module "github_actions_cicd" {
  source = "../../modules/iam_cicd_oidc"
  
  role_name = "github-actions-deploy"
  github_repositories = ["your-org/your-repo:*"]
}
```

2. Используйте в GitHub Actions (см. пример выше)

## Безопасность

- ✅ Используйте MFA для assume role (опционально, в модуле закомментировано)
- ✅ Ограничивайте доступ по регионам
- ✅ Используйте принцип least privilege
- ✅ Регулярно ротируйте credentials (для ролей это не нужно - они временные)
- ✅ Включайте CloudTrail для аудита

## Free Tier

IAM, роли, политики и OIDC провайдеры **бесплатны**.

