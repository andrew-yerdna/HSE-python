# Сквозной пайплайн Flask

Решение [лабораторной работы](https://github.com/vladoky/pipeline-lab-students) в репозитории HSE-python.
Единственный workflow находится в [корне проекта](../.github/workflows/ci.yml).
В корне также лежит [.trivyignore](../.trivyignore). В коммит нужны все три пути.
Локальный отчёт и вывод команд лежат в evidence. GitHub Actions запускается после публикации.

## Проверка локально

Команды для Bash из pipeline-lab. Нужны Docker с Compose v2, Python 3.12,
curl, openssl и JFrog CLI v2. Для Docker Desktop можно использовать WSL.

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r app/requirements-dev.txt
ruff check app
pytest -v
docker build --build-arg APP_VERSION=1.0.0 -t pipeline-lab:1.0.0 app
bash scripts/smoke.sh pipeline-lab:1.0.0 1.0.0
```

## Публикация и проверка Actions

1. Из корня HSE добавь в коммит .github/workflows/ci.yml, .trivyignore и pipeline-lab.
   После push в main дождись трёх зелёных заданий. Для сравнения времени docker повтори запуск через Re-run all jobs.
2. Во вкладке Actions выбери Pipeline lab, Run workflow и fail_health для проверки HTTP 500.
   Параметр подменяет обработчик только в проверочном контейнере. Повтори без флага.
3. Для занятия 2 используй последовательно v0.1.0, v1.0.0 и v1.0.1.
   Создавай следующий тег после проверки предыдущего. Перед v1.0.1 сделай отдельный коммит,
   например добавь поле release в ответ index и проверь его в тестах.
   В main публикуются latest и sha-хэш, на теге публикуются номер версии и sha-хэш.
   Тег latest не меняется при выпуске версии. Не переиспользуй выпущенные номера.

```bash
git tag v1.0.0
git push origin v1.0.0
```

## Настройка Artifactory

Из pipeline-lab запусти команды ниже. Первая создаст локальные ключи и пароль PostgreSQL.
Сохраняй их вместе с томами сервиса. Не добавляй их в Git.
Открой http://localhost:8082 после запуска, пройди мастер, задай новый пароль администратора.
В Administration, Repositories создай четыре Docker-репозитория. Два Local с именами docker-staging-local и docker-release-local, Remote docker-ghcr с URL https://ghcr.io и Virtual docker с включённым docker-ghcr. Скрипт repos.sh проверит наличие и тип каждого репозитория. Создание через API эта редакция JCR не поддерживает.
Base URL для Artifactory http://localhost:8081. Создай конфигурацию CLI lab на этом стенде.

```bash
bash scripts/start.sh
jf c add lab --url=http://localhost:8082
bash scripts/repos.sh
docker login localhost:8081
```

Для закрытого пакета в настройках docker-ghcr укажи andrew-yerdna и GitHub PAT с read:packages.
Проверь право чтения пакета. Токен не записывай в файлы проекта.
Перед продвижением проверь начальный деплой из кэша GHCR.

```bash
docker pull localhost:8081/docker/andrew-yerdna/pipeline-lab:0.1.0
docker run -d --name lab-initial -p 127.0.0.1:8080:8000 localhost:8081/docker/andrew-yerdna/pipeline-lab:0.1.0
bash scripts/verify.sh 8080 0.1.0
docker rm -f lab-initial
```

## Релиз и откат

Дождись успешного workflow для каждого тега перед соответствующим promote.
Имя владельца можно переопределить переменной OWNER. По умолчанию используется andrew-yerdna.

```bash
bash scripts/promote.sh 1.0.0
bash scripts/deploy.sh 1.0.0
# После публикации v1.0.1
bash scripts/promote.sh 1.0.1
bash scripts/deploy.sh 1.0.1
# Возврат без сборки
bash scripts/deploy.sh 1.0.0
docker compose -f docker-compose.deploy.yml ps
```

Для репетиции без GitHub можно собрать локальный образ с соответствующим APP_VERSION
и вызвать LOCAL_LAB=1 bash scripts/promote.sh 1.0.0. В этом режиме пропускается только загрузка из GHCR.

## Что добавить к отчёту после push

- Страница репозитория и успешные прогоны main и тега. Два времени docker, шаги кэша.
- Логи Trivy до исправления и после него. Для готовой версии есть локальное сравнение.
- GHCR с тегами, кэш docker-ghcr и ответ сервиса для 0.1.0.
- Отрицательная и успешная проверки smoke. Исправленный workflow без broken.yml.
- Продвижение опубликованной версии, compose ps и ответы до и после отката.

Для остановки приложения выполни docker compose -f docker-compose.deploy.yml down.
Для остановки JCR и PostgreSQL выполни docker compose down без удаления томов.

