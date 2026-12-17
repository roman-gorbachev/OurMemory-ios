# Регрессия iOS за 17 декабря 2026 года

Начало текущей проверки dec17c9. База аудита 1186f95, начало повторной проверки 42017ee. [Матрица 29 пунктов](ios-audit-results.ru.md). Приёмка остаётся открытой.

## Найденные регрессии

| Область | Исправление | Подтверждение |
|---|---|---|
| Обращения | После ошибки поток мог завершиться навсегда. Добавлены явные состояния, повтор и восстановление подписки. | AuditSessionTests. На симуляторе проверить потерю сети при открытом экране и выход из аккаунта во время повтора. |
| Каталоги | При сбросе отменяется загрузка. Даже если источник проигнорировал отмену, ожидающий клиент не получит старое значение. | AuditRegressionTests проверяет поздний ответ, время жизни и освобождение загрузчика. |
| Модерация | Повтор фото и анализ отменяются при уходе. Смена данных сбрасывает анализ. Перед решением проверяются UID и статус. | ModerationRepositoryImplTests с отложенным анализом, повтором фото и сменой модератора. Закрытие формы требует UI-проверки. |
| Остановки | Некорректные поля известных переводов блокируют перезапись остановок также при слиянии. | StopSourcesTests проверяет валидатор. SDK подтвердил сохранность исходного снимка и отказ при изменении остановки. |

## Новая проверка

Рабочая среда — Xcode 27.3 (27C47), iOS 27.3, iPhone 18 Pro, SwiftPM с 17 совпадающими ревизиями, Firebase iOS 12.19.2, XcodeGen 2.46.0, CocoaPods 1.16.2, Firebase CLI 15.32.0 и Java 25.0.4.1. Рабочие правила, данные, подпись и соседние репозитории не изменялись.

| Проверка | Результат |
|---|---|
| Исходная сборка | Три конфигурации не линковались. Оба бинарных файла YandexMapsMobile отсутствовали при совпадающем Podfile.lock. Восстановлены локально из 4.29.0-lite по контрольной сумме podspec. |
| Автономные тесты | 78 × 20 × 2 = 3 120 выполнений без ошибок для ru и en. |
| XCTest на iPhone 18 Pro | 82 из 82 на ru, 82 из 82 на en с повторным использованием той же сборки. Включены BiographyFormattingTests и ContentEditorRepositoryImplTests. |
| Медиа | Два цикла по 20 запусков локального mp3 с паузой и освобождением, слабая ссылка на плеер обнуляется. Проверены 20 удалений копий без потери оригинала. Системная диагностика предупредила о риске блокировки при синхронном вызове AVAudioSession на главном потоке. |
| Сессия | На подменённых зависимостях подтверждены отмена и подтверждение конфликта без импорта избранного, отказ выхода и повтор, две подписки обращений и ноль после выхода. |
| Модерация | На уровне ViewModel подтверждены отмена анализа при редактировании, повтор фото и запрет решения после смены UID. Внешняя модель не вызывалась. |
| REST | Успех на demo-ourmemory. [Ответы и методика](ios-firebase-traffic-report.ru.md). |

## Итог на 24fb87a

- Debug для симулятора и Release без подписи для устройства собраны повторно после изменения порядка подготовки Info.plist. В обеих конфигурациях схема совпала с REVERSED_CLIENT_ID. В собранном Emulator отсутствуют GoogleService-Info.plist, схема Google и ключ карты. Полные unit-прогоны предшествовали изменению порядка сборки plist и локального провайдера App Check.
- Из восьми SDK-тестов прошли семь. Двадцать раундов правок захоронения с двух клиентов сохранили точность и стороннее поле. Двадцать гонок модерации дали по одному решению и корректной квитанции. Проверены повреждённый перевод, смена владельца, чужое избранное, алиас, счётчик и отказ при обновлении метаданных.
- **Блокер I-06 и I-23.** В testSubmissionStorageIsCreateOnly два нарушения в одном тесте. Повторный putDataAsync принят, чтение администратором вернуло пять байтов вместо исходных четырёх. В firebase-tools 15.32.0 файл emulator/storage/files.js передаёт CREATE для загрузки даже при наличии storedMetadata. Для метаданных применяется UPDATE. Контракт оставлен строгим. Правила не менялись. Вывод о рабочем сервере из этого опыта делать нельзя.
- На --interactive проверены русский первый запуск и список синтетических ветеранов на ru в светлой теме, be, en и zh-Hans в тёмной. Для пропуска вступления использовался аргумент -intro_seen YES. Интерфейс Emulator показывает список маркеров и остановок без внешней карты.
- Leaks подключён к открытому каталогу на 8 секунд. Полные проходы карточек, карты, форм, ручная проверка звука и анализ удержаний не выполнены. Свободное место опускалось ниже 1 ГиБ, CoreSimulatorService прерывал соединение. После остановки стенда удалены только собственные промежуточные объекты сборок и подробные журналы команд. Кэши пользователя сохранены.
- Локальные материалы в исключённом из Git каталоге `build/audit/` включают `evidence.txt` с результатами, `launch.png`, `catalog.png`, `be.png`, `en.png`, `zh-Hans.png`, `Local.trace`, `network.txt` и `rss.txt`. Трассу не публиковать. Внешние проверки описаны в [условиях выпуска](ios-release-readiness-plan.ru.md).

## Воспроизведение

```sh
set -e
python3 agents/ios-host-tests.py --language ru --repeat 20
python3 agents/ios-host-tests.py --language en --repeat 20
xcodegen generate
COCOAPODS_DISABLE_STATS=true pod install --no-repo-update
xcrun simctl list devices available
export IOS_DESTINATION="platform=iOS Simulator,name=iPhone 18 Pro"
xcodebuild -workspace OurMemory.xcworkspace -scheme OurMemory -resolvePackageDependencies
xcodebuild -workspace OurMemory.xcworkspace -scheme OurMemory -configuration Debug -destination 'generic/platform=iOS Simulator' build
xcodebuild -workspace OurMemory.xcworkspace -scheme OurMemoryEmulator -configuration Emulator -destination 'generic/platform=iOS Simulator' build
xcodebuild -workspace OurMemory.xcworkspace -scheme OurMemory -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
for lang in ru en; do
  xcodebuild -workspace OurMemory.xcworkspace -scheme OurMemory -destination "$IOS_DESTINATION" -testLanguage "$lang" test
done
python3 agents/ios-emulator.py --sdk
```
