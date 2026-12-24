# ДЗ 1. JFrog Artifactory

[Условия заданий 1-15](https://github.com/vladoky/artifactory-lab-students/tree/2d0aabcf80079340dd1a598292f8c48ec0d40d64)

## 01. Запуск стенда

В [docker-compose.yml](docker-compose.yml) оставил два сервиса, Artifactory OSS и PostgreSQL 16. Порты 8081 и 8082 были заняты. Для API выбрал 18081, для интерфейса 18082. Оба порта доступны только локально.

~~~bash
docker version
docker compose up -d
docker compose ps
~~~

[Вывод docker compose ps](results/01.txt)

## 02. Проверка готовности

~~~bash
curl -sS -w '\nHTTP %{http_code}\n' http://127.0.0.1:18082/router/api/v1/system/health
curl -sS -o /dev/null -w '%{http_code}\n' http://127.0.0.1:18082/ui/
~~~

Оба запроса вернули [HTTP 200](results/02.txt).

## 03. Вход в Artifactory

Сменил стандартный пароль admin и открыл главную страницу. Для curl сохранил данные входа в отдельном файле netrc за пределами проекта.

![Главная страница Artifactory](results/03.jpg)

## 04. Создание репозитория

В разделе Repositories выбрал локальный репозиторий типа Generic. Указал ключ `myapp-local`. В нём хранятся архивы tar.gz.

![Список репозиториев](results/04.jpg)

## 05. Список репозиториев через API

В [common.sh](common.sh) задал адрес API и функцию `auth`, которая вызывает curl с параметром `--netrc-file`. В [ответе сервера](results/05.json) проверил ключ, тип LOCAL и формат Generic.

~~~bash
source common.sh
auth -f "$api/api/repositories"
~~~

## 06. Сборка версии 1.0.0

~~~bash
mkdir -p myapp
echo "print('hello from myapp')" > myapp/main.py
echo '1.0.0' > myapp/VERSION
tar -czf myapp-1.0.0.tar.gz -C myapp .
tar -tzf myapp-1.0.0.tar.gz
~~~

В [списке файлов](results/06.txt) есть `./main.py` и `./VERSION`. Ключ `-C` позволил положить их прямо в корень архива.

## 07. Публикация

Скопировал архив в task07-upload и запустил [upload.sh](task07-upload/upload.sh). Параметр `-T` отправляет файл методом PUT. В [ответе](results/07.json) получил путь `myapp/1.0.0/myapp-1.0.0.tar.gz`, размер и контрольные суммы.

## 08. Карточка файла

Открыл архив в разделе Artifacts. Сверил SHA-256 с полем `checksums.sha256` из задания 7.

![Сведения об архиве 1.0.0](results/08.jpg)

## 09. Скачивание

В отдельном каталоге скачал архив с исходным именем. Проверил [размер и содержимое](results/09.txt).

~~~bash
auth -f -O "$api/$repo/1.0.0/myapp-1.0.0.tar.gz"
ls -la myapp-1.0.0.tar.gz
tar -tzf myapp-1.0.0.tar.gz
~~~

## 10. Проверка целостности

Выполнил `shasum -a 256 myapp-1.0.0.tar.gz` и запросил данные файла через `api/storage`. После добавления строки в локальную копию ожидал другую сумму. Затем повторно скачал архив и сравнил его с исходным командой `cmp`.

| Проверка | SHA-256 |
|---|---|
| Ответ API | `247f2330cf490680a488e3000c689b0627abc4c6972669575d32542404d6dbed` |
| Скачанный файл | `247f2330cf490680a488e3000c689b0627abc4c6972669575d32542404d6dbed` |
| После изменения | `445806757037c4a8bda76ffa8b34c3d93849687a9971bd3ba53043c103ae10fe` |
| Повторное скачивание | `247f2330cf490680a488e3000c689b0627abc4c6972669575d32542404d6dbed` |

[Вывод команд](results/10.txt). Сумма изменилась только у испорченной копии.

## 11. Версия 1.0.1

Обновил [main.py](task06-build-app/myapp/main.py) и [VERSION](task06-build-app/myapp/VERSION), собрал второй архив и [загрузил его](results/11.json) в каталог 1.0.1. У новой версии другая сумма SHA-256, `5c1ae7e9efcc97bb91fd5aab4259d9ac1db2548755de750b6c09320ab5200724`. Версия 1.0.0 осталась доступна.

![Обе версии в дереве Artifacts](results/11.jpg)

## 12. Сведения о файле и каталоге

~~~bash
auth -f "$api/api/storage/$repo/1.0.0/myapp-1.0.0.tar.gz"
auth -f "$api/api/storage/$repo/"
~~~

В [карточке файла](results/12-file.json) указаны размер 205 байт, пользователь admin и время загрузки `2026-12-24T00:11:09.926Z`. Поле `downloadUri` содержит адрес архива. В [ответе для каталога](results/12-folder.json) поле `children` содержит обе версии.

## 13. Получение SHA-256

~~~bash
auth -f "$api/api/storage/$repo/1.0.0/myapp-1.0.0.tar.gz" \
  | grep "sha256" | cut -d'"' -f4 | sort -u
~~~

В [info.sh](task13-pipe/info.sh) выбрал строки с sha256 и извлёк значение между кавычками. Команда `sort -u` убирает повторы. В [выводе](results/13.txt) осталась одна строка.

## 14. Загрузка с проверкой суммы

[Скрипт](task14-checksum/checked-upload.sh) передаёт SHA-256 в заголовке `X-Checksum-Sha256`. Для эксперимента использовал отдельную папку `1.0.1-checked`.

| Команда | Ответ |
|---|---|
| `bash checked-upload.sh` | [201, файл принят](results/14-good.txt) |
| `bash checked-upload.sh 0000` | [409, загрузка отклонена](results/14-bad.txt) |

После отказа ещё раз запросил [сумму на сервере](results/14-after.json). Она совпала с [локальной](results/14-sum.txt).

## 15. Поиск через AQL

Выполнил два запроса через [POST /api/search/aql](task15-aql/search.sh).

~~~
items.find({"repo":"myapp-local","name":{"$match":"myapp*"}})
items.find({"repo":"myapp-local","path":{"$match":"myapp/1.0.0*"}})
~~~

По имени нашёл [три архива](results/15-all.json), включая копию из задания 14. По пути получил [один файл](results/15-version.json) `myapp/1.0.0/myapp-1.0.0.tar.gz`.

## Повторный запуск

Для Docker Compose нужно задать `POSTGRES_PASSWORD` в локальном файле `.env`. После входа в интерфейс создать myapp-local и указать в `LAB_NETRC` абсолютный путь к файлу netrc с записью для 127.0.0.1. Команды собраны в [run.sh](run.sh). При повторном запуске файлы результатов перезаписываются.

~~~bash
docker compose up -d --wait
bash run.sh 01-02
# После создания репозитория
bash run.sh 05-07
bash run.sh 09-11
bash run.sh 12-15
~~~
