# Регрессия iOS за 17 декабря 2026 года

Проверяемая версия c844729. База аудита 1186f95, начало повторной проверки 42017ee. [Матрица 29 пунктов](ios-audit-results.ru.md). Приёмка остаётся открытой.

## Найденные регрессии

| Область | Исправление | Подтверждение |
|---|---|---|
| Обращения | После ошибки поток мог завершиться навсегда. Добавлены явные состояния, повтор и восстановление подписки. | AuditSessionTests. На симуляторе проверить потерю сети при открытом экране и выход из аккаунта во время повтора. |
| Каталоги | При сбросе отменяется загрузка. Даже если источник проигнорировал отмену, ожидающий клиент не получит старое значение. | AuditRegressionTests проверяет поздний ответ, время жизни и освобождение загрузчика. |
| Модерация | Повтор фото и анализ отменяются при уходе. Смена данных сбрасывает анализ. Перед решением проверяются UID и статус. | Частичная проверка типов. Вручную задержать ответ, изменить текст, закрыть экран и сменить UID. Старый результат не должен появиться. |
| Остановки | Некорректные поля известных переводов блокируют перезапись остановок также при слиянии. | StopSourcesTests проверяет валидатор. Остался цикл записи через Firebase с повреждённым снимком. |

## Что удалось воспроизвести

- Xcode 27.3. Доступны 17 каталогов SwiftPM и локальные артефакты. XcodeGen и установка Pods без обновления репозитория прошли.
- Из 79 методов unit-тестов переносимы 77. Команды ниже прошли по 20 раз, всего 3 080 выполнений без ошибок. Язык передаётся через AppleLanguages. Проверка интерфейса и ресурсов приложения остаётся отдельной задачей.
- Swift разобран с флагом EMULATOR и без него. Для части экранов и моделей проверены типы с SDK симулятора и временными заменами зависимостей. Проверка линковки отсутствует.
- [Отчёт по трафику](ios-firebase-traffic-report.ru.md) содержит модель ответов и границы измерений.

```sh
python3 agents/ios-host-tests.py --language ru --repeat 20
python3 agents/ios-host-tests.py --language en --repeat 20
```

## Блокировки и порядок повторной проверки

1. Разрешение пакетов, Debug, Emulator, Release без подписи и test остановились с кодом 66 при открытии OurMemory.xcworkspace. XML ссылается на оба проекта. Для отдельного xcodeproj SwiftPM остановился на sandbox_apply Operation not permitted. CoreSimulatorService вернул Connection refused. Повторить команды ниже с доступным симулятором. В продукте Emulator проверить отсутствие GoogleService-Info.plist и рабочей схемы Google.
2. Запуск ios-emulator.py --sdk прерван при открытии локальных портов с EPERM. REST и пять SDK-тестов не выполнены. Нужен успешный прогон на demo-ourmemory с проверкой конфликтов редакторов, конкурирующих решений, прав избранного, запрета замены фото, алиаса и счётчика.
3. Пройти [ручной чек-лист](ios-tester-checklist.ru.md) на ru и en. При конфликте Google отмена должна сохранить гостевой UID и доступ к обращениям. При подтверждении перенос исключён.
4. В Instruments записать исходное состояние и два цикла по 20 карточек, 10 открытий карты, 20 переключений аудио и 10 отмен редактора. После каждого цикла проверить удерживаемые модели, наблюдатели, плееры, звук после ухода и временные файлы. Сохранить измерения и устранить воспроизводимый рост.
5. Приложить результаты XCTest, трассы без личных данных и обновить матрицу. Внешние проверки и публикация вынесены в [релизный план](ios-release-readiness-plan.ru.md).

```sh
set -e
xcodegen generate
COCOAPODS_DISABLE_STATS=true pod install --no-repo-update
xcrun simctl list devices available
export IOS_DESTINATION="platform=iOS Simulator,name=iPhone Duo"
xcodebuild -workspace OurMemory.xcworkspace -scheme OurMemory -resolvePackageDependencies
xcodebuild -workspace OurMemory.xcworkspace -scheme OurMemory -configuration Debug -destination 'generic/platform=iOS Simulator' build
xcodebuild -workspace OurMemory.xcworkspace -scheme OurMemoryEmulator -configuration Emulator -destination 'generic/platform=iOS Simulator' build
xcodebuild -workspace OurMemory.xcworkspace -scheme OurMemory -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
for lang in ru en; do
  xcodebuild -workspace OurMemory.xcworkspace -scheme OurMemory -destination "$IOS_DESTINATION" -testLanguage "$lang" test
done
python3 agents/ios-emulator.py --sdk
```
