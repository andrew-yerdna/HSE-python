# ДЗ 2. JFrog Artifactory

[Задания pro01–pro10](https://github.com/vladoky/artifactory-lab-students/tree/2d0aabcf80079340dd1a598292f8c48ec0d40d64)

Для работы запустил [Artifactory OSS и PostgreSQL](docker-compose.yml) командой `docker compose up -d --wait`. API доступен на порту 19081, интерфейс на 19082. Поднял отдельный стенд, чтобы при очистке сохранить версии из первого задания.

Общие настройки и получение списка версий вынес в [common.sh](common.sh). Команды ниже выполнял из папки `artifactory-pro`. Для запуска нужны Bash, Python 3, curl и GNU coreutils. Пароль базы задаётся через `POSTGRES_PASSWORD` в локальном .env, пароль Artifactory через `ART_PASSWORD`.

## Pro01. Очистка версий

Создал Generic-репозиторий `myapp-local`. Для каждой сборки менял строку в main.py и номер в VERSION. Так подготовил [пять архивов](pro01-cleanup/build.txt).

~~~bash
for v in 1.0.{0..4}; do
    echo "$v" > pro02-publish/myapp/VERSION
    echo "print('hello from myapp v$v')" > pro02-publish/myapp/main.py
    bash pro02-publish/publish.sh "$v"
done
CLEANUP_PREFIX=1.0. bash pro01-cleanup/cleanup.sh
~~~

[cleanup.sh](pro01-cleanup/cleanup.sh) сортирует номера через `sort -V`. Из пяти версий нужно сохранить две, поэтому первые три удалил методом DELETE. Префикс ограничил тестовой серией 1.0. [Проверка через API](pro01-cleanup/result.txt) показала две папки, `1.0.3` и `1.0.4`.

## Pro02. Публикация

В [publish.sh](pro02-publish/publish.sh) проверил номер в VERSION, упаковал файлы и передал архив через `curl -T`. После загрузки скачал его и сравнил SHA-256.

~~~bash
bash pro02-publish/publish.sh 1.1.0
~~~

[Результат](pro02-publish/result.txt) с верным паролем был HTTP 201, суммы совпали. При подстановке неверного пароля получил HTTP 401 и код выхода 1.

## Pro03. Деплой последней версии

В [deploy.sh](pro03-deploy/deploy.sh) взял последнюю строку списка через `tail -n 1`. Перед распаковкой сверил SHA-256 с сервером. Из архива извлёк main.py и VERSION командой `tar -xzf`.

~~~bash
bash pro03-deploy/deploy.sh
# После обновления main.py и VERSION
bash pro02-publish/publish.sh 1.1.1
bash pro03-deploy/deploy.sh
~~~

[Первый запуск](pro03-deploy/result.txt) развернул 1.1.0. После публикации второй запуск сам выбрал 1.1.1.

## Pro04. Права developer

В правиле `myapp-dev` для `myapp-local` оставил Read и Deploy/Cache. [Проверил](pro04-permissions/test.sh) на файле `developer-test/test.txt`.

| Кто | Действие | HTTP |
|---|---|---|
| developer | Загрузка | 201 |
| developer | Удаление | 403 |
| admin | Очистка тестовой папки | 204 |

[Ответы сервера](pro04-permissions/result.txt). Для публикации новой версии CI хватает права загрузки. Если скрипт ошибётся в пути, запрет удаления и перезаписи сохранит предыдущий релиз для отката.

![Права developer](pro04-permissions/permission.jpg)

## Pro05. Хранение пароля

В [скрипте публикации](pro02-publish/publish.sh) добавил обязательную переменную.

~~~bash
PASSWORD="${ART_PASSWORD:?Задайте переменную ART_PASSWORD}"
~~~

Без неё скрипт завершился с кодом 1 до отправки файла. После экспорта переменной опубликовал 1.2.0. Второй способ проверил в отдельном домашнем каталоге с файлом .netrc.

~~~bash
chmod 600 ~/.netrc
curl -n -fsS http://127.0.0.1:19081/artifactory/api/repositories
~~~

[Вывод двух запусков и список репозиториев](pro05-secrets/result.txt). Для CI выбрал бы передачу пароля из GitHub Secrets в окружение шага публикации. Так не нужно сохранять файл с паролем на машине сборки.

## Pro06. Кэш Maven Central

Создал remote-репозиторий `maven-central` с адресом `https://repo1.maven.org/maven2/`. [Дважды скачал](pro06-remote/time.sh) junit-4.13.2.jar. Время получил через `curl -w '%{time_total}'`.

| Запрос | Время, с | Размер, байт | HTTP |
|---|---:|---:|---:|
| Первый | 4,459626 | 384581 | 200 |
| Повторный | 0,011249 | 384581 | 200 |

[Результаты замера](pro06-remote/result.txt). В local я загружал свои архивы. Remote при первом запросе получил JUnit из Maven Central и сохранил копию в `maven-central-cache`.

![JUnit в дереве кэша](pro06-remote/cache.jpg)

## Pro07. Виртуальный репозиторий

В `myapp-all` объединил два источника Maven, сначала `maven-local`, затем `maven-central`. Для своих tar.gz использовал Generic, поэтому эти репозитории в группу Maven не добавлял.

~~~bash
source common.sh
request -f -o /dev/null -w '%{http_code} %{size_download}\n' \
  "$ART_URL/myapp-all/junit/junit/4.13.2/junit-4.13.2.jar"
~~~

[Ответ](pro07-virtual/result.txt) HTTP 200, размер 384581 байт. При одинаковом пути в этой конфигурации первым проверяется локальный источник. Если сборка выберет одноимённый внешний пакет вместо внутреннего, в проект может попасть чужой код. Для внутренних пакетов стоит также исключить их пути из поиска во внешнем репозитории.

## Pro08. Перенос из dev в prod

В [promote.sh](pro08-promotion/promote.sh) загрузил архив версии 1.2.0 в `myapp-dev-local`. Скачал его как promo.tar.gz, сверил сумму и отправил этот же файл в `myapp-prod-local`.

~~~text
dev   d45b98ea9299ef228bfe5df5c67eb0ac14478062b3b3975bd24443fbbb7fe5d5
prod  d45b98ea9299ef228bfe5df5c67eb0ac14478062b3b3975bd24443fbbb7fe5d5
~~~

[Проверка SHA-256](pro08-promotion/result.txt). При пересборке могут измениться зависимости или даже время записи файлов в архив. Тогда в prod попадёт другая сборка, которую отдельно не проверяли.

## Pro09. Пайплайн

[Скрипт](pro09-pipeline/pipeline.sh) запускает публикацию, деплой и сравнение запрошенной версии с deploy/VERSION.

~~~bash
bash pro09-pipeline/pipeline.sh 1.3.0
bash pro09-pipeline/pipeline.sh 9.9.9
~~~

[Вывод обоих запусков](pro09-pipeline/result.txt). Первый завершился сообщением «В продуктиве версия 1.3.0». Во втором передал 9.9.9, оставив в VERSION номер 1.3.0. Скрипт остановился на публикации с кодом 1. Эта проверка нужна, иначе можно упаковать прежние исходники под новым номером.

## Pro10. GitHub Actions

[Файл publish.yml](../.github/workflows/publish.yml) запускается при push в main. Номер сборки берётся из GITHUB_RUN_NUMBER. Архив создаётся через `tar -czf`, загружается через `curl -T`. Успешный ответ сервера должен быть 201.

Общий стенд не указан. Проверил файл через actionlint и [выполнил команды workflow локально](pro10-ci/local.txt). Локальный Artifactory вернул HTTP 201. В GitHub без ART_URL, ART_USER и ART_PASSWORD выполняется сборка и проверка архива, отправка пропускается.

При запуске на ноутбуке можно случайно использовать файлы от прошлой сборки. GitHub Actions получает конкретный коммит в чистом окружении и сохраняет журнал шагов. Для повторяемости также важно фиксировать версии инструментов и зависимостей.
