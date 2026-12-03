МОБИЛЬНАЯ ВЕРСИЯ «ШАХТЫ КАПИБАР» — GODOT 4.7.2

ГОТОВАЯ МОБИЛЬНАЯ АДАПТАЦИЯ
• Альбомная ориентация (16:9).
• Сенсорное нажатие по блоку — выбрать и добывать.
• Перетаскивание одним пальцем по игровому полю — вращать камеру.
• Левая сенсорная панель: поднять/опустить разрез, повернуть камеру, приблизить/отдалить, добывать выбранную колонну.
• Нижние способности и правая прокручиваемая панель остаются в своих отдельных областях.
• Правая панель не перекрывает нижнюю полосу действий.
• Сохранение используется совместно с ПК-сборкой через обычный файл сохранения Godot user://.

ANDROID EXPORT PRESET
В export_presets.cfg добавлен профиль Android:
• Пакет: com.orangefooox.capybaramines
• Архитектура: arm64-v8a
• Ориентация: landscape
• Формат: APK (предустановленный Godot APK template, не Gradle)

ЧТО НУЖНО ДЛЯ СОЗДАНИЯ APK
На этом ПК пока нет установленного Android SDK. Экспорт проверен, и Godot сообщает:
• Java SDK path не задан.
• Android SDK platform-tools/adb отсутствует.
• Android SDK build-tools/apksigner отсутствует.

Необходимы:
1. OpenJDK 17 (Godot 4.7 рекомендует JDK 17).
2. Android SDK Platform-Tools.
3. Android SDK Build-Tools 35.0.1.
4. Android SDK Platform 35.
5. Android Command-line Tools (latest).

Рекомендуемые папки:
• JDK: C:\AndroidTools\jdk-17
• SDK: C:\AndroidTools\Sdk

После установки укажи в Godot Editor Settings:
• export/android/java_sdk_path = C:\AndroidTools\jdk-17
• export/android/android_sdk_path = C:\AndroidTools\Sdk

Затем выполни:
  godot.windows.opt.tools.64.exe --headless --path "ПУТЬ_К_ПРОЕКТУ" --export-debug "Android" "build\CapybaraMines.apk"

В проекте есть export_presets.cfg с Android-профилем.

ВАЖНО ПРО ИКОНКУ
В последнем сообщении не оказалось отдельного файла анимированной иконки. Стандартная иконка приложения Android статична; анимацию можно показывать внутри стартового меню. Когда будет предоставлен GIF/APNG или spritesheet, первый кадр можно использовать для launcher icon, а полную анимацию — внутри игры.

Проверка: Godot 4.7.2 импортировал проект и успешно запустил основную сцену в headless-режиме. ПК EXE экспортируется отдельно.
ОФИЦИАЛЬНЫЕ ЗАГРУЗКИ
• OpenJDK 17 x64 (Eclipse Temurin): https://adoptium.net/temurin/releases/?version=17&os=windows&arch=x64&package=jdk
• Android SDK Command-line Tools: https://developer.android.com/studio#command-line-tools-only
• В SDK Manager установи Platform-Tools, Build-Tools 35.0.1 и Platform 35.

После установки укажи пути в Godot Editor Settings (Editor → Editor Settings → Export → Android):
• Java SDK Path: C:\AndroidTools\jdk-17
• Android SDK Path: C:\AndroidTools\Sdk

Для сборки запускай Собрать_Android.ps1. Он проверит установку и создаст build\CapybaraMines.apk.
