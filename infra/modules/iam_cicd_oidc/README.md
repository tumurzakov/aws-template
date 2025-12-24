# IAM CI/CD OIDC Module

Модуль для создания IAM роли для CI/CD через OIDC (OpenID Connect).

## Best Practices

✅ **Правильный подход для CI/CD**:
- OIDC провайдер для GitHub Actions / GitLab CI
- IAM роль, которую может принять CI/CD система
- Нет постоянных access keys в секретах

## Поддерживаемые провайдеры

- GitHub Actions
- GitLab CI
- Bitbucket Pipelines
- Другие OIDC-совместимые системы

## Использование

```hcl
module "github_actions_role" {
  source = "../../modules/iam_cicd_oidc"

  role_name = "github-actions-deploy"
  oidc_provider_url = "https://token.actions.githubusercontent.com"
  oidc_audience = "sts.amazonaws.com"
  
  github_repositories = [
    "owner/repo-name:*"  # All branches
    # или "owner/repo-name:ref:refs/heads/main" для конкретной ветки
  ]
}
```

## Free Tier

IAM и OIDC провайдеры бесплатны.

