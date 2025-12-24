# Architecture

## Overview

Моно-репо для AWS serverless приложения на Python с Terraform для инфраструктуры.

## Структура проекта

```
aws-project/
├── contracts/          # Схемы событий и контрактов
├── shared/             # Общий Python код (Lambda Layer)
├── services/           # Доменные сервисы
│   ├── users/         # Сервис пользователей
│   └── billing/        # Сервис биллинга
├── infra/              # Terraform инфраструктура
│   ├── modules/        # Переиспользуемые модули
│   └── envs/           # Окружения (dev/stage/prod)
├── tools/              # Утилиты для сборки и деплоя
└── docs/               # Документация
```

## Принципы

1. **EventBridge-first**: Межсервисное взаимодействие через события
2. **Domain-driven**: Структура по доменам, а не по технологиям
3. **IaC**: Вся инфраструктура в Terraform
4. **Free-tier first**: Использование бесплатных сервисов AWS

## Компоненты

### Contracts

JSON схемы событий для валидации и документации. Версионирование по паттерну: `domain.entity.action.v1`

### Shared

Общий Python код, упакованный в Lambda Layer:
- `common/`: Логирование, конфигурация, трейсинг
- `aws/`: Обёртки для AWS сервисов

### Services

Каждый сервис содержит:
- `lambdas/`: Lambda функции
- `domain/`: Доменные модели и use cases
- `infra/`: Terraform конфигурация сервиса

### Infrastructure

- `modules/`: Переиспользуемые Terraform модули
- `envs/`: Окружения с общей платформой (VPC, базы, bus)

## Free Tier Eligibility

### Бесплатные сервисы

- **Lambda**: 1M запросов/месяц, 400,000 GB-секунд
- **DynamoDB**: 25 GB storage, 25 read/write units
- **EventBridge**: 1M кастомных событий/месяц
- **SQS**: 1M запросов/месяц
- **SNS**: 1M публикаций/месяц
- **CloudWatch Logs**: 5 GB storage
- **API Gateway**: 1M запросов/месяц

### Платные сервисы (требуют одобрения)

- **RDS**: Платный (только free tier первые 12 месяцев)
- **ElastiCache**: Платный
- **NAT Gateway**: ~$32/месяц
- **VPC Endpoints**: ~$7/месяц за endpoint

## Cost Safety Checklist

- [ ] Настроены AWS Budgets для мониторинга
- [ ] CloudWatch Alarms для неожиданных расходов
- [ ] Автоматическое удаление ресурсов при неиспользовании
- [ ] Использование только free-tier сервисов
- [ ] Регулярный review ресурсов

