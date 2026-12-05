# Как отправить проект на GitHub

Проект уже сохранён в локальный Git-репозиторий (ветка `main`, коммиты в истории).
Осталось создать пустой репозиторий на GitHub и выполнить `git push` со своего компьютера —
это делается под вашим аккаунтом и не требует передавать кому-либо пароли или токены.

## Шаг 1. Создайте репозиторий на GitHub

1. Откройте https://github.com/new (нужно быть залогиненным)
2. **Repository name:** `RadStudio12-CityAds-Android`
3. Выберите **Public** или **Private** — как удобно
4. **Не ставьте** галочки «Add a README», «Add .gitignore» и «Choose a license» —
   репозиторий должен быть полностью пустым, иначе `push` будет отклонён
5. Нажмите **Create repository**

## Шаг 2. Отправьте код (любой из способов)

### Способ А — скрипт (самый простой)

В папке проекта лежат готовые скрипты:

- Windows: `push-to-github.bat`
- macOS / Linux: `./push-to-github.sh`

Запустите скрипт, введите свой логин GitHub и имя репозитория
(по умолчанию `RadStudio12-CityAds-Android`). Скрипт сам добавит remote
и выполнит `git push -u origin main`. GitHub может открыть браузер
для подтверждения входа — это нормально.

### Способ Б — вручную командами

В папке проекта откройте терминал (Git Bash на Windows) и выполните:

```bash
git remote add origin https://github.com/ВАШ_ЛОГИН/RadStudio12-CityAds-Android.git
git branch -M main
git push -u origin main
```

Замените `ВАШ_ЛОГИН` на свой логин GitHub.

### Способ В — если у вас только bundle-файл

```bash
git clone RadStudio12_CityAds_Android.git.bundle RadStudio12_CityAds_Android
cd RadStudio12_CityAds_Android
git remote add origin https://github.com/ВАШ_ЛОГИН/RadStudio12-CityAds-Android.git
git push -u origin main
```

## Шаг 3. Проверка

Обновите страницу репозитория на GitHub — там должны появиться файлы:
`AdsApp.dpr`, `uMainForm.pas`, `uMockData.pas`, `uModels.pas`, `README.md`, `.gitignore`.

## Если Git не установлен на компьютере

- Windows / macOS / Linux: https://git-scm.com/downloads
- После установки используйте **Git Bash** (Windows) для команд выше.

## Дальнейшая работа

После первого push изменения отправляются так:

```bash
git add .
git commit -m "Описание изменений"
git push
```
