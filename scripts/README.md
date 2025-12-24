# Scripts

Вспомогательные скрипты для работы с проектом.

## init-project.sh

Скрипт для инициализации нового проекта из этого шаблона.

### Использование

```bash
./scripts/init-project.sh
```

Скрипт:
1. Запрашивает имя нового проекта
2. Валидирует формат имени (lowercase, alphanumeric, hyphens)
3. Заменяет все вхождения `aws-project` на новое имя проекта
4. Обновляет конфигурационные файлы (.tf, .tfvars, .md, .toml, .py, .json)
5. Показывает следующие шаги для завершения настройки

### Требования к имени проекта

- Только строчные буквы, цифры и дефисы
- Минимум 3 символа
- Примеры: `my-project`, `awesome-app`, `project-123`

### Что заменяется

Скрипт заменяет `aws-project` на новое имя в:
- Terraform файлах (.tf, .tfvars)
- Документации (.md)
- Python конфигурации (.toml)
- Python файлах (.py)
- JSON файлах (.json)

### Безопасность

Скрипт не изменяет:
- Файлы в `.git/`
- Terraform state файлы
- Terraform plan файлы
- Сам скрипт инициализации

### Пример

```bash
$ ./scripts/init-project.sh
╔════════════════════════════════════════╗
║  Project Initialization Script        ║
╚════════════════════════════════════════╝

Enter project name (lowercase, alphanumeric, hyphens only): my-awesome-project

This will replace all occurrences of 'aws-project' with 'my-awesome-project'
in the following file types: .tf, .tfvars, .md, .toml, .py, .json
Continue? (y/N): y

Initializing project: my-awesome-project

Found 15 files to update

✓ Replacement complete

╔════════════════════════════════════════╗
║  Project Initialized Successfully!   ║
╚════════════════════════════════════════╝

Next steps:
1. Review and update configuration files...
```

