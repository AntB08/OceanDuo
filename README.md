# Ocean Duo

**Неофициальный кооператив для Drink the Ocean на 2–4 игроков.** Один игрок открывает мир, до трёх друзей подключаются через Steam или локальную сеть. Деньги и улучшения общие. У каждого своя позиция и свой запас воды в животе.

[Скачать Ocean Duo 2.0 для Windows x64](https://github.com/Flipperside/OceanDuo/releases/download/v2.0.0/OceanDuo-2.0.zip) · [Инструкция на русском](OceanDuo-2.0-RU.txt) · [English instructions](#english) · [Сообщить об ошибке](https://github.com/Flipperside/OceanDuo/issues)

> **Предварительная версия.** Игра не запускалась для проверки этой сборки. Сессия на четырёх ПК пока не проверена. Скопируйте папку кооперативных сохранений перед обновлением.

## Как играть

1. Установите одну версию игры в Steam на каждом ПК. Закройте игру, распакуйте архив релиза, запустите `OceanDuo-Setup.exe` и нажмите **Установить / обновить**. Мод ставится поверх версий 1.0–1.4.
2. Хост открывает **F8 → Друзья Steam**, выбирает друга и нажимает **+ Гость**. Повторите для всех гостей. Выберите слот и создайте или продолжите мир.
3. Когда хост загрузится, гости выбирают его в **F8 → Друзья Steam** и нажимают **Подключиться**. Список игроков виден по F8.

Любой игрок может купить улучшение из общего кошелька без подтверждения. Доход от помощников начисляется один раз. После трубочки мультивселенной и озера доступны ещё по три улучшения. Поддерживаются личные модели GLB. Визуальные эффекты, находки и кат-сцены могут отличаться у участников.

Мир сохраняется у хоста в `%APPDATA%\Godot\app_userdata\Drink the Ocean\OceanDuo\`. При переносе из 1.x попросите прежнего гостя подключиться первым, чтобы получить его прошлую позицию и заполненность живота. Удалите мод через тот же установщик. Сохранения останутся.

## Обновления игры

Мод проверяет доступные функции при каждом запуске. Учтены различия между 0.5.3, 0.5.4 и 0.5.5. Совместимые патчи не требуют переустановки. Все участники должны использовать одинаковые версии игры и мода. Если изменятся внутренние механики, может понадобиться новая сборка. Если проверка выявит несовместимость, нажмите F8, чтобы увидеть причину. Если игра не запускается, закройте её и нажмите **Удалить мод** в установщике.

## English

Ocean Duo is an unofficial, experimental co-op mod for **Drink the Ocean** on Windows x64. The installer and co-op menu are in Russian. This build has **not** been playtested, including four-player sessions. Each participant needs a Steam copy of the game and matching versions of the game and mod.

1. Back up the host's co-op folder listed above. Close the game on all PCs. Download the [release ZIP](https://github.com/Flipperside/OceanDuo/releases/download/v2.0.0/OceanDuo-2.0.zip), extract it and run the unsigned `OceanDuo-Setup.exe`. Select the game folder if needed and click **Установить / обновить** (Install / Update).
2. The host opens **F8 → Друзья Steam** (Steam friends), selects each friend and clicks **+ Гость** (Add guest), up to three. Pick a co-op slot and click **Создать мир** (Create) or **Продолжить мир** (Continue).
3. After the host loads in, each guest selects the host in the same menu and clicks **Подключиться** (Connect). The first guest to join a migrated 1.x save inherits the old guest's position and stomach contents.
4. For a trusted LAN, select **Локальная сеть**. The host chooses their network IPv4 address, starts the world and copies the session code from F8. Guests paste the full code and connect. Keep it private. LAN traffic is authenticated but unencrypted. Do not expose the port to the public internet.
5. The host saves via F8 and must stay connected. Other players can leave and rejoin. To uninstall, close the game and click **Удалить мод** (Remove mod) in the installer.

Everyone spends from the same wallet and shares upgrades, quests and ocean progress. Purchases and prestige require no host approval. Only play with people you trust. Movement and stomach contents are individual. Ambient events and effects may differ. The mod suppresses co-op achievement and leaderboard submissions. Solo and co-op save paths are separate.

### Compatibility and source

The loader checks game methods at startup and adapts to the shop and chest APIs found in 0.5.3–0.5.5. A compatible Steam patch can work without reinstalling. Changes to behavior or save formats may still break the mod. On a detected mismatch it skips the hooks and reports the reason via F8. To disable manually, rename only the `override.cfg` whose first line identifies Ocean Duo.

Build on Windows with .NET Framework 4.x by running `powershell -NoProfile -File .\build.ps1` from this repository. The build embeds the GDScript files, models and sounds in the installer. The included Python 3 scripts generate the bundled art using the standard library. The mod installs a separate folder and an autoload configuration. No game executable, original game scripts, game assets, saves or Steam credentials are distributed here.

When filing an issue, include the game version, mod version, connection method, host/guest role, number of players and steps to reproduce. Remove names, IDs, addresses, local paths and session codes first. This project is independent of the game's developers and Valve.
