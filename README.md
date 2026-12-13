<img align="right" width="116" alt="Ocean Duo · 2–4" src="cover.png">

# Ocean Duo · Drink the Ocean

**[Скачать Ocean Duo 2.0 для Windows x64](https://github.com/Flipperside/OceanDuo/releases/download/v2.0.0/OceanDuo-2.0.zip)** · **[Download ZIP](https://github.com/Flipperside/OceanDuo/releases/download/v2.0.0/OceanDuo-2.0.zip)**

[Инструкция со скриншотами](#русский) · [English guide with screenshots](#english) · [Steam RU](https://steamcommunity.com/sharedfiles/filedetails/?id=3855736782) · [Steam EN](https://steamcommunity.com/sharedfiles/filedetails/?id=3855738870) · [Issues](https://github.com/Flipperside/OceanDuo/issues)

## Русский

Неофициальный кооператив на **2–4 игроков**. Кошелёк один, купленные улучшения сразу получают все. Мир сохраняется у хоста. **Версия экспериментальная.** В игре её пока не проверяли. Сделайте копию сохранений перед установкой.

### Как скачать и установить мод

1. **[Нажмите здесь, чтобы скачать OceanDuo-2.0.zip](https://github.com/Flipperside/OceanDuo/releases/download/v2.0.0/OceanDuo-2.0.zip)**. Если скачивание не началось, откройте [страницу релиза](https://github.com/Flipperside/OceanDuo/releases/tag/v2.0.0), прокрутите вниз, раскройте **Assets** и нажмите **OceanDuo-2.0.zip**. В архивах **Source code** и **Code → Download ZIP** лежат исходники без готового установщика.
2. Закройте игру. Нажмите **Ctrl + J** в браузере, у скачанного файла выберите **Показать в папке**. Откройте ZIP → **Извлечь все** → **Извлечь**.
3. Откройте **новую папку** и дважды нажмите **OceanDuo-Setup.exe**. Если расширения скрыты, ищите **OceanDuo-Setup** с типом «Приложение».
4. В установщике проверьте путь к игре и нажмите жёлтую кнопку **Установить / обновить**. Если папка не нашлась, в библиотеке Steam нажмите правой кнопкой на игру → **Управление → Просмотреть локальные файлы**. Через **Обзор** выберите в этой папке `DrinkTheOcean.exe`. Путь на снимке приведён для примера.

![Четыре шага от файла в Assets до жёлтой кнопки установки](docs/OceanDuo-RU.png)

### Как играть вместе

1. **Все игроки** устанавливают мод и запускают Drink the Ocean из Steam. Каждый гость должен быть в друзьях у хоста.
2. **Хост** нажимает **F8 → Друзья Steam**, выбирает друга и нажимает **+ Гость**. Повторите для остальных, максимум три гостя. Выберите слот → **Создать мир**. Дождитесь загрузки карты.
3. **Гости** нажимают **F8 → Друзья Steam**, выбирают хоста → **Подключиться**. Свой слот выбирать не нужно.

**В следующий раз** тот же хост добавляет друзей и выбирает прежний слот → **Продолжить мир**. Для выхода с сохранением используйте **F8 → Сохранить мир и выйти из игры**.

**Не подключается?** Хост должен быть другом каждого гостя в Steam. Сверьте версии игры и мода на всех ПК. [Подробнее о локальной сети, сохранениях и удалении](OceanDuo-2.0-RU.txt).

## English

Unofficial **2–4 player co-op** for Windows. Everyone shares one wallet and gets upgrades immediately. The host keeps the save. **Experimental and untested in-game.** Back up your saves first. The installer and co-op menu are in Russian.

### Download and install

1. **[Click here to download OceanDuo-2.0.zip](https://github.com/Flipperside/OceanDuo/releases/download/v2.0.0/OceanDuo-2.0.zip)**. If the download doesn't start, open the [release page](https://github.com/Flipperside/OceanDuo/releases/tag/v2.0.0), scroll down, expand **Assets** and choose **OceanDuo-2.0.zip**. The **Source code** archives and **Code → Download ZIP** don't include the installer.
2. Close the game. Press **Ctrl + J** in your browser, find the ZIP and click **Show in folder**. Open the ZIP → **Extract All** → **Extract**.
3. Open the **extracted folder** and double-click **OceanDuo-Setup.exe**. Windows may show **OceanDuo-Setup** with the file type **Application**.
4. Check the game folder, then click the yellow **Установить / обновить** (Install / Update) button. If the folder is missing, right-click the game in Steam → **Manage → Browse local files**. Use **Обзор** (Browse) in the installer to select `DrinkTheOcean.exe` in that folder. Your path may differ from the example.

![Four steps from GitHub Assets to the yellow Install button](docs/OceanDuo-EN.png)

### Play together

1. **Everyone** installs the mod and launches Drink the Ocean through Steam. Each guest must be friends with the host.
2. **Host** presses **F8 → Друзья Steam** (Steam friends), selects a friend and clicks **+ Гость** (Add guest). Repeat for up to three friends. Pick a slot → **Создать мир** (Create world). Wait for the map to load.
3. **Guests** press **F8 → Друзья Steam**, select the host → **Подключиться** (Join). Guests don't need a save slot.

**Save and resume** with **F8 → Сохранить мир и выйти из игры** (Save and quit). Next time, the same host adds the friends, picks the same slot and clicks **Продолжить мир** (Continue world).

**Can't connect?** Each player needs a Steam copy of the game. Add the host as a Steam friend and make sure everyone has matching game and mod versions.

<details>
<summary>Сохранения и обновления / Saves, updates and LAN</summary>

Мир сохраняется у хоста в `%APPDATA%\Godot\app_userdata\Drink the Ocean\OceanDuo\`. При переносе из 1.x попросите прежнего гостя подключиться первым, чтобы получить его прошлую позицию и заполненность живота. Удалите мод через тот же установщик. Сохранения останутся.

### Обновления игры

Мод проверяет доступные функции при каждом запуске. Учтены различия между 0.5.3, 0.5.4 и 0.5.5. Совместимые патчи не требуют переустановки. Все участники должны использовать одинаковые версии игры и мода. Если изменятся внутренние механики, может понадобиться новая сборка. Если проверка выявит несовместимость, нажмите F8, чтобы увидеть причину. Если игра не запускается, закройте её и нажмите **Удалить мод** в установщике.

The host's co-op saves are in the folder above. When upgrading from 1.x, let the original guest join first to inherit their old position and stomach contents. To remove the mod, close the game and click **Удалить мод** in the installer.

**LAN** — For a trusted LAN, select **Локальная сеть**. The host chooses their network IPv4 address, starts the world and copies the session code from F8. Guests paste the full code and connect. Keep it private. LAN traffic is authenticated but unencrypted. Do not expose the port to the public internet.

Everyone spends from the same wallet and shares upgrades, quests and ocean progress. Purchases and prestige require no host approval. Only play with people you trust. Movement and stomach contents are individual. Ambient events and effects may differ. The mod suppresses co-op achievement and leaderboard submissions. Solo and co-op save paths are separate.

</details>

<details>
<summary>Compatibility, source and bug reports</summary>

The loader checks game methods at startup and adapts to the shop and chest APIs found in 0.5.3–0.5.5. A compatible Steam patch can work without reinstalling. Changes to behavior or save formats may still break the mod. On a detected mismatch it skips the hooks and reports the reason via F8. To disable manually, rename only the `override.cfg` whose first line identifies Ocean Duo.

Build on Windows with .NET Framework 4.x by running `powershell -NoProfile -File .\build.ps1` from this repository. The build embeds the GDScript files, models and sounds in the installer. The included Python 3 scripts generate the bundled art using the standard library. The mod installs a separate folder and an autoload configuration. No game executable, original game scripts, game assets, saves or Steam credentials are distributed here.

When filing an issue, include the game version, mod version, connection method, host/guest role, number of players and steps to reproduce. Remove names, IDs, addresses, local paths and session codes first. This project is independent of the game's developers and Valve.

</details>