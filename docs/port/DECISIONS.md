# Журнал решений

Формат: `Qn — PENDING/DECIDED — кто — суть — последствия`. Подробности вариантов — `UPDATE_PLAN.md`, раздел 5.

## Вопросы

- **Q1** — DECIDED — человек — Стратегия: перенос upstream на niri (ветка `niri-v2` от `upstream/main`), доработки форка — опционально в S10. — Схема работ S0–S11.
- **Q2** — DECIDED — человек (2026-10-17) — (a) отказаться: виджет спецворкспейсов скрыт, `supports.specialWorkspaces: false`. Исходно: Спецворкспейсы (U25): отказаться / эмулировать именованными воркспейсами. Рекомендация плана: отказаться (`supports.specialWorkspaces: false`). — Блокирует S6b (U25).
- **Q3** — DECIDED — человек (2026-10-16) — Вариант (a): эвристика. Окно считается фуллскринным, если `layout.window_size` совпадает (±1px) с логическим размером выхода его воркспейса; выход «в фуллскрине», если такое окно на его **активном** воркспейсе. Windowed fullscreen не детектируется. — `NiriIpc.fullscreenOutputs`, `hasFullscreen(output)`, `isWindowFullscreen(id)`, сигнал `fullscreenChanged`; в S4 → `Compositor.hasFullscreen(output)`, `supports.fullscreenFlag: true` (по эвристике). UNVERIFIED: допуск ±1px при дробном масштабе.
- **Q4** — PENDING — Совместимость `shell.json` со старым форком: миграция при загрузке / скрипт (bash/Go) / начать с чистого. — Актуально для S10/S8.
- **Q5** — DECIDED — человек (2026-10-17) — (a) игнорировать `perMonitor`: бар всегда показывает воркспейсы своего выхода. Исходно: `bar.workspaces.perMonitor = false` на niri: показывать воркспейсы всех выходов / игнорировать опцию. — Блокирует S6b.
- **Q6** — PENDING — Мониторинг: C++-сервисы upstream (U11) или `sysmonitor` форка (F12). Рекомендация: upstream. — Актуально только для S10.
- **Q7** — DECIDED — человек (2026-10-17) — Вариант «заменить»: `ignoredTags` → правила (regex) по `app_id`/`title`. Исходная формулировка: `ignoredTags`: убрать / заменить на regex по `app_id`/`title`. — Блокирует часть S6b.
- **Q8** — PENDING — Какое событие приходит при переключении раскладки (`KeyboardLayoutSwitched`?). Решается по фикстуре `kb-switch`. По src 26.4.0 событие `KeyboardLayoutSwitched{idx}` есть; осталось подтвердить фикстурой, что niri шлёт именно его. — S3c, S6c.
- **Q9** — PENDING — Живое превью окна (`ScreencopyView` по toplevel) на niri: превью / только иконка и заголовок. — Определяет `supports.toplevelCapture`, U26, U49.
- **Q10** — DECIDED — человек (2026-10-17) — (b): шелл сам запускает `gpu-screen-recorder` через `assets/record.sh`, выход и fps — из niri (`Compositor.outputRefresh`). Исходно: Запись экрана (U45): `caelestia` CLI / прямой `gpu-screen-recorder` / не переносить. Зависит от аудита CLI. — S7 (U45). VERIFIED (caelestia-cli из flake.lock, `subcommands/record.py:74`): `caelestia record` при старте вызывает `hypr.message("monitors")` (сокет Hyprland) — на niri запуск записи упадёт; стоп/пауза работают через `pidof`/сигналы. Рекомендация: (b) шелл сам запускает `gpu-screen-recorder -w <выход>` / `-w region`.
- **Q11** — PENDING — `quicktoggles` (F05) vs `utilities/cards/Toggles` (U46). — Только S10.
- **Q12** — PENDING — Настройки: Nexus (upstream) или Control Center форка (F04). Рекомендация: Nexus. — Только S10.
- **Q13** — PENDING — `windowinfo` (U49) и `NiriThing` (F03): объединить / оставить оба. — U49 в S7 (базовая часть не блокируется).
- **Q14** — PENDING — `modules/keybinds` (F15): удалить / восстановить. — Только S10.
- **Q15** — DECIDED — человек (2026-10-17) — (a) да: GameMode пишет генерируемый include-файл в `~/.config/niri/`. Исходно: GameMode (U47): допустимо ли писать файлы в `~/.config/niri/` (генерируемый include). Рекомендация: да. — Блокирует U47.
- **Q16** — DECIDED — человек (2026-10-17) — Вариант (a): оставить `close-window`. Исходная формулировка: Кнопка «Kill» в windowinfo (U49): в niri нет принудительного kill (`niri msg action --help`). Варианты: (a) `close-window` — вежливое закрытие (сейчас так, не блокирует); (b) `kill -9 <pid>` из шелла. Рекомендация: (a), подпись кнопки не менять.
- **Q17** — PENDING — Размытие под панелями шелла на niri. Правило layer-rule на весь слой `caelestia-drawers` непригодно (xray закрывает окна, см. «ОПРОВЕРГНУТО» ниже). Варианты: (a) без blur (сейчас так); (b) layer-rule с `xray false` (экспериментально в niri 26.04, пропадает при анимациях, дорого — но всё равно размывает весь экран, а не только панели → по сути непригодно); (c) фигурный blur через `ext-background-effect` из шелла (нужна поддержка в quickshell, отдельная задача S10). Рекомендация: (a) сейчас, (c) позже. Не блокирует.
- **Q18** — PENDING — Погода (upstream `services/Weather.qml`, порт не трогал): при ошибке запроса к open-meteo (2026-10-17 13:15 — `503 Service Unavailable`) повтора нет, следующий запрос только через час (Timer 3600000) → в dashboard «--». С той же машины через минуты API отвечает 200. Варианты: (a) оставить как upstream; (b) NIRI-PORT-правка: onError + повтор через 5 мин (дифф к upstream); (c) завести issue/PR в upstream. Рекомендация: (c), локально (a). Не блокирует.
- **Q-NIX1** — DECIDED — человек (2026-10-17) — (c) оба режима через опцию модуля (managed — симлинк, seed — копия, если файла нет). Исходно: HM: `shell.json` через `xdg.configFile` (read-only симлинк) ломает сохранение из UI. Варианты: (a) как есть; (b) seed — активационный скрипт копирует JSON, только если файла нет; (c) оба через опцию. — Блокирует S8 (hm-module).
- **Q-NIX2** — DECIDED — человек (2026-10-17) — конфиг niri пишется руками и подключается из системного flake (`hmArgs.niriConfig = ./hosts/kurva-lenovo/config/niri.kdl`); HM-модуль генерирует `~/.config/niri/caelestia.kdl`, пользователь добавляет `include "caelestia.kdl"` (VERIFIED: `include` есть в niri 26.04, `niri validate`). Исходно: Генерировать ли из HM-модуля KDL-сниппет биндов для `include` в конфиг niri, и как пользователь собирает конфиг niri. — Блокирует часть S8.

## Факты о niri

Источник «src 26.4.0» — `niri-ipc/src/lib.rs` из `nixpkgs#niri.src` (flake nixpkgs, niri 26.4.0); проверено чтением исходников, не запуском. Версию niri в живой сессии пользователя нужно сверить по фикстурам (`version.json`).

- VERIFIED(src 26.4.0) — у `Window` **нет** признака фуллскрина. Поля: `id, title?, app_id?, pid?, workspace_id?, is_focused, is_floating, is_urgent, layout, focus_timestamp?`. Есть только действия `FullscreenWindow` и `ToggleWindowedFullscreen`. → Q3: только эвристика (например, `layout.window_size` ≈ логический размер выхода) или отказ. Фикстура `fullscreen` нужна, чтобы проверить эвристику.
- VERIFIED(src 26.4.0) — `WindowLayout`: `pos_in_scrolling_layout?: (col, tile)` (1-based), `tile_size`, `window_size`, `tile_pos_in_workspace_view?`, `window_offset_in_tile`. Поле `tile_pos_in_workspace_view` есть.
- VERIFIED(src 26.4.0) — события: `WorkspacesChanged, WorkspaceUrgencyChanged, WorkspaceActivated{id,focused}, WorkspaceActiveWindowChanged{workspace_id,active_window_id?}, WindowsChanged, WindowOpenedOrChanged, WindowClosed, WindowFocusChanged{id?}, WindowFocusTimestampChanged, WindowUrgencyChanged, WindowLayoutsChanged{changes:[[id,layout]]}, KeyboardLayoutsChanged{keyboard_layouts{names,current_idx}}, KeyboardLayoutSwitched{idx}, OverviewOpenedOrClosed{is_open}, ConfigLoaded{failed}, ScreenshotCaptured, CastsChanged, CastStartedOrChanged, CastStopped`.
- VERIFIED(src 26.4.0) — события **`OutputsChanged` нет**. Ветка форка мёртвая → в S3c удалить; выходы перечитывать запросом `Outputs` (например, по `WorkspacesChanged`). Hotplug напрямую не отслеживается.
- VERIFIED(src 26.4.0) — `KeyboardLayoutSwitched{idx}` существует, форк его не обрабатывал → Q8: индикатор раскладки в форке не обновлялся при переключении (если niri не шлёт ещё и `KeyboardLayoutsChanged`). Исправление — S3c.
- VERIFIED(src 26.4.0) — `ConfigLoaded{failed}` приходит при каждом подключении к event-stream и при перезагрузке конфига.
- VERIFIED(src 26.4.0) — действия `PowerOffMonitors {}` и `PowerOnMonitors {}` есть; `Quit{skip_confirmation}`; `SwitchLayout{layout: "Next"|"Prev"|{"Index":N}}`; `FocusWorkspace{reference}`, `MoveWindowToWorkspace{window_id?, reference, focus}`, где `reference` — `{"Id":N}|{"Index":N}|{"Name":S}`; `FocusWorkspaceUp/Down {}`; `ToggleOverview {}`; `LoadConfigFile`.
- VERIFIED(src 26.4.0) — ответ `Outputs` — словарь `имя → Output{name, make, model, serial?, physical_size?, modes, current_mode?, is_custom_mode, vrr_supported, vrr_enabled, logical?{x,y,width,height,scale,transform}}`.
- VERIFIED (`niri validate` живого config.kdl, 2026-10-17) — отсутствующий `include optional=true` → только WARN «optional include not found», конфиг валиден.
- ОПРОВЕРГНУТО (живая сессия kurva-lenovo 2026-10-17 + niri 26.04 `docs/wiki/Window-Effects.md` «Xray», `Configuration:-Layer-Rules.md` «background-effect») — blur для layer-shell через layer-rule работает, но включает xray по умолчанию и действует на всю поверхность. Слой `caelestia-drawers` на весь выход (Top) → все не полноэкранные окна закрыты размытыми обоями; полноэкранные видны (рисуются над Top). Правило удалено из `nix/niri/caelestia.kdl` (U53). Фигурный blur возможен только через `ext-background-effect` от самого шелла — см. Q17.
- VERIFIED (живая сессия 2026-10-17, `niri msg --json version`) — `{"cli":"26.04 (Nixpkgs)","compositor":"26.04 (Nixpkgs)"}`, совпадает с фикстурами. Выходы: eDP-1 1920x1080 и DP-2 3440x1440 (второй монитор есть).

## Окружение
- 2026-10-16 — S1: `nix build -L .#default` на чистом upstream (a3a8fe59) упал не из-за кода: quickshell 0.3.2 (input `quickshell`, нет в бинарном кэше) собирается из исходников и падает с `No space left on device`. На `/` (там же `/nix`, build-dir `/nix/var/nix/b`) свободно 650M из 125G. Нужно освободить место (решение человека: `nix-collect-garbage`, удаление старых поколений и т. п.), затем повторить сборку.
- 2026-10-16 — Правки flake (devShell-инструменты, `checks.package`) вычисляются (`nix eval` ок); сборка не проверена.
- 2026-10-16 — S1 закрыт: человек освободил место (на / 33G). `nix build .#default` (чистый upstream + правки flake) → `/nix/store/dv3mg159…-caelestia-shell-1.0.0`. `nix flake check -L` (x86_64-linux) — зелёный.
- `nix flake check --all-systems` падает на `armv6l-linux`: «cannot bootstrap GHC» (quickshell → pipewire → … → pandoc → ghc). Проблема upstream/nixpkgs, не порта; гейт — только x86_64-linux. Предупреждение `unknown flake output 'homeManagerModules'` — из upstream, не трогаем.
- devShell: niri 26.04 (nixpkgs), qmllint/qtdeclarative 6.11.2, clang-tools 21.1.8, cmake 4.4.3. Версия niri в живой сессии пользователя — записать по фикстурам (S2).
- 2026-10-16 — Агент работает от пользователя `claude-agent` без `NIRI_SOCKET`: L3a (вложенный niri) и запись фикстур агенту недоступны; всё рантайм-поведение — через человека (L3b).
- 2026-10-16 — S3a: `Services/hypr{extras,devices}` удалены (U10). До S4 рантайм шелла сломан: `services/Hypr.qml` ссылается на `HyprExtras`. Это ожидаемо по плану; сборка C++ и `nix flake check` зелёные.

## Отличия `Caelestia.Niri` от fork-legacy (S3a)
- Пространство имён `caelestia::niri`, URI `Caelestia.Niri`, логирование через категории `caelestia.niri.{socket,ipc}`.
- `NiriRequestSocket`: колбэк и `processQueue()` вызывались дважды, когда приходили и `errorOccurred`, и `disconnected` → теперь ровно один раз.
- `handleWindowClosed`: при закрытии сфокусированного окна индекс фокуса указывал на чужое окно → фокус сбрасывается.
- `handleWindowsChanged` / `handleWindowOpenedOrChanged`: индекс фокуса пересчитывается после сортировки (был устаревшим).
- `handleWindowFocusChanged`: `focusedWindowChanged` эмитился дважды → один раз.
- Для тестов: публичные `processEvent()`, `applyResponse()`, статический `actionPayload()`, конструктор `NiriIpc(autoConnect=false, parent)`.
- Ветка `OutputsChanged` оставлена с пометкой UNVERIFIED (решится по фикстурам в S3c).
- 2026-10-16 — S3b: тесты `plugin/tests/niri/tst_niriipc.cpp`. `replayFixtures` автоматически берёт **каждый** каталог `tests/fixtures/niri/*` с `workspaces.after.json`: снимок → проигрывание `event-stream.jsonl` → сравнение с `*.after.json` (воркспейсы: output/idx/is_active/is_focused; порядок окон по воркспейсам; фокус окна; раскладка). Пока есть только `synthetic-basic` (ручная, по схеме src 26.4.0). Тесты: `CAELESTIA_BUILD_TESTS=ON` (по умолчанию OFF, чтобы не трогать сборку пакета), `checks.unit` во flake.
- Формат: `niri msg --json <query>` печатает **развёрнутый** ответ (массив/объект/null), event-stream — по одному событию `{"Type":{...}}` на строку (src 26.4.0, `src/ipc/client.rs`).
- ~~Известный долг: `actionPayload("switch-layout", …)` и generic-числовой аргумент~~ — 2026-10-16 S4-cpp: `SwitchLayout{layout:"Next"|"Prev"|{"Index":N}}` и `MoveWindowToWorkspace{window_id,reference:{Id},focus}` сверены с `niri-ipc/src/lib.rs` 26.4.0, покрыты тестами. Generic `{"id":N}` для прочих действий остаётся — новые действия добавлять только с тестом payload.

## Фикстуры (S2, записаны 2026-10-16)
Как записаны: `scripts/port/record-niri-fixtures.sh` — изолированный headless sway (pixman) → вложенный niri 26.04 (winit) с `tests/fixtures/niri/config.kdl`; к сессии пользователя не подключается (свой `XDG_RUNTIME_DIR`, сброшены `WAYLAND_DISPLAY`/`NIRI_SOCKET`/`DBUS_SESSION_BUS_ADDRESS`). Окна — `foot --app-id fixture-N sleep 3600`. Сценарии: idle, windows, workspaces, fullscreen, kb-switch, overview, config-reload.
- VERIFIED(fixture kb-switch) — **Q8**: `switch-layout` даёт только `KeyboardLayoutSwitched{idx}`, `KeyboardLayoutsChanged` не приходит. Баг форка воспроизведён: `replayFixtures(kb-switch)` падает (индекс остаётся 0) → исправление в S3c.
- VERIFIED(fixture fullscreen) — **Q3, данные для эвристики**: в настоящем фуллскрине `layout.window_size` и `tile_size` **в точности** равны логическому размеру выхода (1276×693; без фуллскрина 626×677). `toggle-windowed-fullscreen` в IPC никак не виден (layout не меняется). Флага в IPC нет. Решение по Q3 всё ещё за человеком.
- VERIFIED(fixtures) — event-stream при подключении сначала присылает полное состояние: `WorkspacesChanged, WindowsChanged, OverviewOpenedOrClosed, KeyboardLayoutsChanged, ConfigLoaded, CastsChanged`.
- VERIFIED(fixture overview) — при открытии overview приходит `WindowFocusChanged{id:null}`, при закрытии фокус возвращается (`WindowFocusChanged{id:3}`). UI, завязанный на фокусное окно, будет «мигать» на время overview.
- VERIFIED(fixture config-reload) — `load-config-file` даёт `ConfigLoaded{failed:false}`.
- VERIFIED(fixture windows) — смена фокуса и перестановка колонок дают `WorkspaceActiveWindowChanged` и `WindowLayoutsChanged`; новое окно — `WindowOpenedOrChanged`, закрытие — `WindowClosed`.
- VERIFIED(src niri 26.4.0: `src/layout/tile.rs:869`, `floating.rs:336`) — `tile_pos_in_workspace_view` заполняется только для плавающих окон; у тайловых всегда `null` (не особенность вложенной сессии). U62: в area picker привязка только к плавающим окнам. UNVERIFIED: координаты «workspace view» совпадают с локальными координатами экрана (struts/exclusive zone).
- UNVERIFIED(nested) — multi-monitor: у winit-бэкенда niri ровно один выход, сценарий в изоляции не записать.
- 2026-10-16 — S3c: ветка `OutputsChanged` удалена (события нет в niri 26.04). `Outputs` перезапрашивается при каждом `WorkspacesChanged`, если сокет подключён (воркспейсы меняются при hotplug выходов). UNVERIFIED: что niri шлёт `WorkspacesChanged` при hotplug — в изоляции не проверить (winit, один выход).
- 2026-10-16 — `ConfigLoaded{failed}` → сигнал `NiriIpc.configLoaded(bool failed)`. Он приходит и при каждом переподключении event-stream, поэтому потребители (GameMode, U47) должны быть идемпотентны.

## Шорткаты (S5b)
- VERIFIED(src niri-config 26.4.0, `binds.rs`) — у `Bind` нет триггера на отпускание клавиши. Upstream `launcher` (toggle on release + `launcherInterrupt`) на niri не воспроизводим → launcher по нажатию. Следствие вынужденное, не развилка.
- VERIFIED(`niri validate`) — `nix/niri/caelestia.kdl` валиден для niri 26.04.
- VERIFIED (живая сессия 2026-10-17) — `caelestia-shell ipc show` / `ipc call drawers list` / `isOpen launcher` попадают в запущенный инстанс сервиса.
- 2026-10-16 — `drawers toggle sidebar|utilities` не блокируется при фуллскрине (upstream-шорткаты блокировали). Оставлено как в upstream IPC, отличие записано в COMPOSITOR_API.md.

## Focus grab (S5c, U21/U29)
- 2026-10-16 — `HyprlandFocusGrab` эмулируется в `modules/drawers/ContentWindow.qml`: та же формула `active` (+ отсоединённый popout вместо отдельного grab в `bar/popouts/Wrapper.qml`); пока активен — `keyboardFocus: Exclusive` и маска ввода на весь экран; нажатие вне бара/рамки/детей `Panels` вызывает тот же сброс, что `onCleared` в upstream. Форк grab не реализовывал (TODO в `fork-legacy:modules/drawers/Drawers.qml:65`). Вынужденное следствие (протокола нет), не развилка.
- Отличия от Hyprland: (1) нажатие вне панелей поглощается шеллом и не доходит до окна под курсором; (2) пока grab активен, hover/scroll по окнам приложений недоступны; (3) «внутри» = bounding box детей `Panels` (обёртки могут быть чуть больше видимой панели).
- UNVERIFIED — niri отдаёт клавиатуру layer-surface `Top` с `Exclusive` (ожидается по протоколу) и возвращает фокус окну после снятия. UNVERIFIED — отсоединённый popout: `Binding` в Wrapper.qml переопределяет фокус на `OnDemand`; получает ли он клавиатуру без клика на niri. → VERIFY.md.

## Бар: активное окно, статус, раскладки (S6c)
- 2026-10-16 — U28: `KbLayoutModel` берёт список/индекс раскладок из niri (`Compositor.kbLayouts/kbLayoutIndex`), переключение — `SwitchLayout{Index}`. Разбор xkb XML через `xmllint /usr/share/X11/...` удалён: niri отдаёт полные имена, код — `Compositor.kbCode` (base.lst из `CAELESTIA_XKB_RULES_PATH`). Дедупликация убрана — индексы обязаны совпадать с индексами niri. fhs-allowlist → 0.
- 2026-10-16 — U26: заголовок/иконка из `Compositor.activeToplevel` (`title`, `app_id`); живое превью скрыто флагом `supports.toplevelCapture` (false) до решения Q9.

## S7: idle, яркость
- VERIFIED(fixture outputs.json) — у выхода niri нет числового `id` (поля: name, make, model, serial, logical, modes, …). `Brightness.getMonitor("id:N")` на niri ничего не находит; `model:`/`serial:`/имя работают.
- 2026-10-16 — U56: строковые idle-действия из конфига: `"dpms off"`/`"dpms on"` → `power-off-monitors`/`power-on-monitors`; прочие строки были командами диспетчера Hyprland — на niri предупреждение в лог, без действия. UNVERIFIED: `power-on-monitors` по `returnAction` (niri и так будит мониторы при вводе) → VERIFY.md.
- 2026-10-16 — U53 (часть «layerrule»): `Colours.reloadHyprRules` — no-op (вызовы и таймеры сохранены ради минимального диффа), `Connections` к `configReloaded` удалён. VERIFIED(src niri-config 26.4.0 `layer_rule.rs`, `niri validate`): `layer-rule { match namespace="^caelestia-drawers$"; background-effect { blur true } }` — пример в `nix/niri/caelestia.kdl`. Аналога `ignore_alpha` нет. `setMode` через `caelestia scheme` CLI не тронут — аудит CLI (U36/U53/U54) за человеком.

## windowinfo (S7, U49)
- 2026-10-16 — Details: `address` → id окна niri; позиция — только для плавающих (`tile_pos_in_workspace_view`); монитор — выход воркспейса окна, вместо числового id — `model` (id у выходов нет); строки «Initial title/class», «Xwayland», «Pinned» скрыты (полей нет в niri 26.04, фикстура windows.json); фуллскрин — эвристика Q3, «maximised» неразличим.
- 2026-10-16 — Buttons: сетка 10 номеров → существующие воркспейсы выхода окна (`workspacesFor`), перенос по `{Id}`; «Pin» скрыт `supports.windowPin`; «Kill» → `close-window` (Q16).
- Preview: захват выключен до Q9 (`captureSource: null`).
- Q13 (объединение с NiriThing) не затронут — это S10.

## Упаковка (S8)
- 2026-10-16 — `nix/default.nix`: `hyprland` убран из аргументов и runtimeDeps; `niri` в runtimeDeps не нужен — шелл не вызывает CLI niri, только сокет `$NIRI_SOCKET`. Замыкание `nix build .#default` не содержит путей hyprland (`nix path-info -r ./result`). `CAELESTIA_XKB_RULES_PATH` уже задаётся обёрткой.
- VERIFIED(src niri 26.4.0 `src/main.rs:277-290`) — niri с feature `systemd` делает `systemctl --user import-environment WAYLAND_DISPLAY DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE NIRI_SOCKET`, поэтому user-сервис `caelestia` из hm-module получает `NIRI_SOCKET` без изменений модуля. VERIFIED (живая сессия 2026-10-17): `systemctl --user show-environment` содержит `NIRI_SOCKET=/run/user/1000/niri.wayland-1.<pid>.sock`.

## Воркспейсы бара (S6b, по Q2=a, Q5=a, Q7)
- 2026-10-17 — «Номер» воркспейса в баре = `idx` на выходе этого бара; клик фокусирует по `{Id}` (ссылка `{Index}` разрешается на сфокусированном выходе — для бара другого монитора было бы неверно); позиция за пределами существующих → последний (всегда пустой) воркспейс выхода. `SpecialWorkspaces.qml` удалён, оверлей спецворкспейсов убран; в Nexus скрыты «Per monitor» и «Windows on special workspaces».
- 2026-10-17 — Q7: новый ключ `bar.workspaces.ignoredWindows` (QStringList, по умолчанию пусто; точное совпадение или `^…$`-regex по `app_id` или `title`), `ignoredTags` на niri не используется. `Compositor.toplevelsForWs(wsId, ignoredWindows)`, `isWindowIgnored`, `workspaceAt(output, idx)`.
- Иконки воркспейсов (`workspaceIcons`) матчатся по имени именованного воркспейса niri, у безымянных — по позиции (как числовые имена в upstream).

## GameMode (U47, Q15 = a)
- 2026-10-17 — `Compositor.setGameMode(on)` пишет `$XDG_CONFIG_HOME/niri/caelestia-gamemode.kdl` (первая строка — маркер on/off) и после записи делает `load-config-file`; `Compositor.gameMode` читается из файла (FileView, watchChanges). Пользователь подключает **в конце** своего `niri.kdl`: `include optional=true "caelestia-gamemode.kdl"`.
- VERIFIED(src niri-config 26.4.0 `lib.rs`: include с `optional`, части сливаются через `merge_with`; `niri validate` на конфиге с включённым/выключенным файлом и отсутствующим optional-include) — валидно. Содержимое: `animations { off }`, `blur { off }`, `layout { gaps 0; focus-ring { off }; border { width 1 }; shadow { off } }`, `window-rule { geometry-corner-radius 0 }`.
- VERIFIED(src) — опции tearing в niri-config 26.4.0 нет; `allow_tearing` не переносится.
- UNVERIFIED — что поздний `window-rule { geometry-corner-radius 0 }` перебивает скругление из правил пользователя, и что `border { width 1 }` не включает рамку, если пользователь её выключил (`off` в его конфиге) → VERIFY.md.

## Smoke-запуск (L3a, 2026-10-17)
- `scripts/port/smoke-shell.sh` — сборка `./result` запускается во вложенной изолированной сессии (headless sway → niri winit, временный HOME). Результат: `Configuration Loaded`, QML-ошибок (TypeError/ReferenceError/не найденных типов) нет.
- VERIFIED(src niri 26.4.0 `src/backend/winit.rs:198-206`) — winit-бэкенд без DRM-ноды отдаёт linux-dmabuf v3; quickshell 0.3.2 вызывает `get_default_feedback` (нужен v4) и падает сразу после загрузки. Это ограничение тестового окружения (tty-бэкенд на железе отдаёт v4+ с feedback), поэтому IPC-вызовы в изоляции не проверить.

## hm-module (S8, Q-NIX1 = c, Q-NIX2)
- 2026-10-17 — `programs.caelestia.settingsMode = "managed" | "seed"` (по умолчанию managed — как upstream). seed: `home.activation.caelestiaSeedSettings` (после `linkGeneration`) копирует сгенерированный JSON, если файла нет; оставшийся симлинк в `/nix/store` от managed заменяется копией. Restart-trigger сервиса — только в managed.
- 2026-10-17 — `programs.caelestia.niri.enable` пишет `~/.config/niri/caelestia.kdl` из `nix/niri/caelestia.kdl` (опция `niri.config` для своей версии); `spawn "caelestia-shell"` заменяется абсолютным путём бинаря пакета, чтобы IPC попадал в инстанс этого пакета. Внутри — бинды (layer-rule blur удалён 2026-10-17, см. «ОПРОВЕРГНУТО» выше) и последним `include optional=true "caelestia-gamemode.kdl"`. Пример перенесён из `docs/port/niri-binds.example.kdl` в `nix/niri/caelestia.kdl` (единый источник).
- VERIFIED(src niri-config 26.4.0 `lib.rs`: база include = `path.parent()` без canonicalize) — относительный include из симлинка `~/.config/niri/caelestia.kdl` ищется в `~/.config/niri`, а не в `/nix/store`.
- VERIFIED(eval) — модуль вычислен в `home-manager` (github master) для обоих режимов; сгенерированный KDL проходит `niri validate`.
- UNVERIFIED — gpu-screen-recorder на NixOS: захват монитора (`-w <выход>`) идёт через KMS и требует `gsr-kms-server` с capability; NixOS-модуль `programs.gpu-screen-recorder.enable = true` ставит wrapper. Без него вероятен отказ/запрос пароля. Проверить вживую (VERIFY.md → U45).
- 2026-10-19 — U41: после ~3 блокировок экран блокировки «лагает»: значок замка застревает в начальной анимации, фон пустой, сквозь прозрачную поверхность виден красный фон заблокированной сессии niri (niri FAQ). Исправление агента: поверхность блокировки непрозрачная (`m3surface`), фон на niri — обои вместо `ScreencopyView` (`Compositor.supports.lockScreencopy: false`). UNVERIFIED — причина зависания: захват экрана, который Quickshell запрашивает до подтверждения блокировки (`session_lock.cpp`, `updateSurfaces(false)` перед `manager->lock()`); журнал человека не смотрели. Проверить: 5+ блокировок подряд без лагов. Если лаги останутся — нужен `journalctl --user -u caelestia`.

## Keep awake на три положения (F16, просьба человека 2026-10-22)
- 2026-10-22 — `IdleInhibitor.mode = "off" | "noSleep" | "noLock"` (PersistentProperties). `noLock` = Wayland
  idle-inhibitor (как прежний `enabled`): не срабатывают таймауты с `respectInhibitors` и собственный idle niri.
  `noSleep` (и `noLock`) — `IdleMonitors` выключает таймауты, чей `idleAction` — suspend/suspendThenHibernate/
  hibernate/hybrid-sleep (имена как в `SessionManager::exec`, в т.ч. `systemctl suspend`); блокировка и DPMS остаются.
  Произвольные скрипты, которые усыпляют систему, не распознаются.
- `enabled` теперь только для чтения (= mode ≠ off); IPC `toggle/enable/disable` сохранены, включение → `noLock`.
  Новые IPC: `getMode`, `setMode <mode>`, `cycle`. UI — новый `components/controls/TriStateSwitch.qml` (стиль StyledSwitch).
- В `IdleMonitors.qml` сервис берётся через `import qs.services as Services`: `Quickshell.Wayland` тоже экспортирует тип `IdleInhibitor`.
- 2026-10-29 — жалоба человека: «не блокировать» иногда не работает, экран гаснет. VERIFIED(src niri v26.04
  `src/niri.rs` `refresh_idle_inhibit`): niri учитывает inhibitor, только если у его поверхности есть
  `surface_primary_scanout_output`, т.е. она реально выводится; наша поверхность — прозрачная 0×0 PanelWindow, и под
  полноэкранным окном (видео, игра) inhibitor перестаёт действовать. Исправление: в `noLock` `IdleMonitors` сам
  выключает все таймауты (шелл — единственный idle-менеджер, F19); Wayland-inhibitor оставлен для внешних клиентов.
  UNVERIFIED — что именно полноэкранное окно было причиной у человека (журнал не смотрели).
- Известно: режим в PersistentProperties переживает только hot-reload QML, после перезапуска `caelestia.service`
  сбрасывается в `off` (upstream-поведение). Хранить в файле — не делали, ждёт решения человека.

## Профили питания через power-switch (F17, просьба человека 2026-10-23)
- 2026-10-23 — на ноутбуке вместо power-profiles-daemon (его там нет, стоит TLP) поповер батареи переключает профили
  `power-switch` (input `power-switch` в nixos-config, 4 профиля: supersave/powersave/balanced/stationary).
  Новый сервис `services/PowerSwitch.qml` общается только с CLI: `power-switch list` (метки + текущий «▸»),
  `power-switch <профиль>`; после применения — повторный `list`. Доступен, только если CLI есть в PATH **и**
  `UPower.displayDevice.isLaptopBattery` → на desktop остаётся upstream-переключатель на 3 кнопки.
- Конфликт 3/4 кнопок: upstream-пилюля не трогается (только `visible`), рядом новая
  `modules/bar/popouts/PowerSwitchProfiles.qml` в том же стиле (Repeater, индикатор едет по x, промежуток
  `spacing.large` вместо `largeIncreased`, чтобы 4 кнопки влезли в `batteryWidth` 250). Под пилюлей — метка профиля.
  Иконки: supersave `energy_savings_leaf`, powersave `eco`, balanced `balance`, stationary `power`; неизвестные — `tune` в конце.
- IPC: `powerSwitch get | set <профиль> | list`.
- UNVERIFIED — формат `power-switch list` в текущей ревизии (182a8471; в store desktop только старая версия с hypridle,
  исходник по git+ssh агенту недоступен): разбор `^\s*(▸)?\s*имя:\s*метка`.
- UNVERIFIED — `sudo power-tlp-apply` без пароля из шелла (без tty); в старой версии так и вызывался из биндов.
- UNVERIFIED — PATH сервиса `caelestia.service` содержит `/run/current-system/sw/bin` и `/run/wrappers/bin` (sudo).

## Иконки приложений в списке окон рабочих столов (F18, просьба человека 2026-10-23)
- 2026-10-23 — upstream рисует под рабочим столом Material-глиф категории (`Icons.getAppCategoryIcon`, запасной —
  `terminal`), поэтому у разных приложений одинаковые значки. Порт: делегат в `Workspace.qml` показывает иконку из
  .desktop (`DesktopEntries.heuristicLookup(app_id).icon` → `Quickshell.iconPath(…, true)`), обесцвеченную и
  тонированную в цвет глифа (`MultiEffect`: saturation -1, colorization 0.5; `ColouredIcon` трея давал плоский
  силуэт — человек: «не читаемые»). Одна иконка на приложение (дедупликация по `app_id`), `maxWindowIcons` — по приложениям, глиф — только если
  иконка не найдена в теме. Правила `bar.workspaces.windowIcons` теперь влияют только на запасной глиф.

## Таймауты простоя из профилей power-switch (F19, просьба человека 2026-10-24)
- 2026-10-24 — экран и сон конфликтовали: старый power-switch держал таймауты на профиль в hypridle (свой процесс,
  перезапускался при переключении), а шелл одновременно выполнял таймауты из shell.json. Решение человека: таймауты задаёт
  профиль power-switch, выполняет только шелл, keep awake (F16) их перебивает.
- power-switch (с ревизии с `idle`) хранит у профиля `idle = { lock; dpms; sleep; }` (сек, 0 — выкл.) и отдаёт их
  `power-switch idle` → `lock=N dpms=N sleep=N` (пусто — у профиля нет таймаутов). `PowerSwitch.idleTimeouts` строит из
  них список в формате `general.idle.timeouts` (lock → `"lock"`, dpms → `"dpms off"`/`"dpms on"`, sleep → `["suspend"]`,
  как `systemctl suspend` в старом hypridle). `IdleMonitors` берёт его вместо shell.json, если сервис доступен и таймауты есть;
  иначе — shell.json, как в upstream. Глобальные `inhibitWhenAudio`/`inhibitWhenCharging` и keep awake действуют как прежде:
  `noSleep` пропускает sleep, `noLock` (Wayland inhibitor) — все три.
- Обновление: после `power-switch <профиль>` из шелла; из CLI/биндов — FileView на `/var/lib/power-profiles/current`.
  UNVERIFIED — FileView продолжает следить после замены файла через rename (power-tlp-apply пишет `current.tmp` → `mv`);
  запасной путь — refresh при открытии поповера.
- Яркость (dim из старого hypridle) не переносилась: в шелле нет такого idle-действия.

## Геолокация через GeoClue2 (F20, просьба человека 2026-12-05)
- Источник места — `services.locationProvider`: `Auto` (по умолчанию: GeoClue, если он есть на системной шине и дал точку,
  иначе поиск по IP, как в upstream), `GeoClue` (только он, без IP), `Ip`. Период — `services.locationInterval` (минуты, 30).
- Клиент — `Caelestia.Services.GeoClue` (QtDBus, все вызовы асинхронные): `GetClient` → `DesktopId` =
  `caelestia-shell`, `RequestedAccuracyLevel` = 8 (exact) → `Start` → первая `LocationUpdated` → чтение `Location` → `Stop`.
  Между проверками клиент остановлен, Wi-Fi ради шелла не сканируется. Таймаут 60 с; по таймауту читается прежняя точка клиента.
- Погода: `weatherLocation` по-прежнему главнее всего. Пусто → точка GeoClue (округление до 0.01°, ≈1 км, чтобы дрожание
  точки не перезапрашивало погоду), нет точки → IP. Ответ ip-api, пришедший после точки GeoClue, отбрасывается.
- NixOS: `services.geoclue2.enable` + `appConfig."caelestia-shell" = { isAllowed = true; isSystem = true; }` (без агента).
- VERIFIED (busctl, desktop, 2026-12-05): интерфейс `org.freedesktop.GeoClue2.Manager` имеет `GetClient`; в `geoclue.conf`
  NixOS Wi-Fi-база — `api.beacondb.net`. UNVERIFIED: весь путь до точки (у агента `GetClient` на desktop не ответил за 25 с,
  секции `caelestia-shell` там нет) и то, что `LocationUpdated` приходит при повторном `Start` без смены места — на этот
  случай по таймауту читается свойство `Location` клиента.
- Неверное место (жалоба 2026-12-05: Петах-Тиква вместо Ашдода, ≈40 км). Клиент брал первую же `LocationUpdated` и
  останавливался. Теперь грубая точка (точность хуже 1 км) придерживается до 25 с в ожидании более точной, берётся лучшая;
  в настройках точка шире 5 км подписана «GeoClue, approximate … ±N km». UNVERIFIED: что на ноутбуке первая точка была
  грубой (догадка по IP внутри GeoClue/beacondb), а следом приходит Wi-Fi-точка; и что место взято не из ip-api
  (нет точки GeoClue → IP). Если Wi-Fi вокруг нет в базе beacondb, точнее не станет — тогда место задаётся вручную.


## Свои места и переключение по Wi-Fi (F25, просьба человека 2026-12-05)
- `services/Location.qml`: список мест `{name, lat, lon, aps: [{bssid, ssid}]}` и выбранное вручную имя — в
  `~/.local/state/caelestia/places.json` (не в shell.json: это данные, а не настройки, и shell.json бывает read-only).
- Порядок: место, выбранное вручную → место, чьи точки доступа слышны сейчас (больше всего совпавших BSSID, хватает одной)
  → GeoClue → IP. Пока место подставлено, GeoClue не опрашивается. `weatherLocation` для погоды по-прежнему главнее.
- Сопоставление по BSSID (адрес точки доступа), а не по SSID: одно имя носят сотни роутеров провайдера/сети кафе. SSID
  хранится только для показа. Запоминаются 12 самых сильных точек на момент сохранения.
- Что слышно — `nmcli -t -f BSSID,SSID,SIGNAL device wifi list --rescan no` (результат последнего скана NetworkManager, свой
  скан не запускается): при старте, раз в `locationInterval`, и через 5 с после строки `nmcli monitor` с `connected`/`unavailable`.
- VERIFIED (headless, поддельный nmcli, desktop): Home → Work → нет точек → GeoClue; выбор вручную и `auto` через IPC.
  UNVERIFIED: точный текст строк `nmcli monitor` на живой системе; раздел «My places» на живом экране.
- Адреса (просьба 2026-12-05: улицы и дома с подсказками): Photon, `https://photon.komoot.io/api/?q=…&limit=5` — геокодер на
  данных OSM, рассчитанный на поиск по мере ввода (Nominatim автодополнение запрещает; Open-Meteo знает только города).
  VERIFIED (curl + headless, 2026-12-05): ответ GeoJSON, `properties.{name,street,housenumber,city,country}`,
  `geometry.coordinates` = [lon, lat]; `lang` принимает только en/de/fr (`lang=ru` → 400), без него названия местные.
  Запрос уходит через 450 мс после паузы во вводе, от 3 символов; набранный текст уходит на сторонний сервис.
  Своё место в запрос не подмешивается (без `lat`/`lon`), поэтому в адресе лучше писать город.
- Погода: место, выбранное вручную, теперь главнее `services.weatherLocation` (просьба 2026-12-05); место по Wi-Fi и GeoClue
  по-прежнему уступают ему. Место, сохранённое по адресу/координатам, сразу становится выбранным. UNVERIFIED на живом экране.
- Известное ограничение: раздача с телефона, запомненная как точка места, «переедет» вместе с телефоном — перезапомнить
  Wi-Fi кнопкой у места, когда раздача выключена.
## Обои-карта (F21, просьба человека 2026-12-05)
- Картинку рисует сервер карт `mangamapd` (amo-launcher-pixel, `GET /wallpaper`), шелл только спрашивает и показывает:
  `services/MapWallpaper.qml` + `Caelestia.Services.MapServer` (GET в файл, PUT, заголовок `Authorization: Bearer`).
  Адрес и токен — из `~/.config/manga-isomap/server.env` (`SERVER=`, `TOKEN=`), того же файла, что у скриптов карты;
  адрес можно переопределить в `background.mapWallpaper.server`. Токен в shell.json не хранится.
- F23 (просьба человека 2026-12-05: не отсылать к файлу в `~/.config`, а настраивать из интерфейса или секретом agenix):
  токен берётся по порядку — файл `background.mapWallpaper.tokenFile` (пусто → `$CAELESTIA_MAP_TOKEN_FILE`), токен, введённый
  в настройках (`~/.local/state/caelestia/mapwallpaper/token`, 0600, пишет `MapServer.writeSecret`), `TOKEN` из `server.env`.
  В shell.json по-прежнему только путь, не токен. Страница говорит, чего не хватает (адрес / токен / файл не читается).
  Опцию в hm-модуль не добавлял: хватает `systemd.environment` и `settings`; инструкция для agenix — README, раздел niri port.
  VERIFIED (headless, desktop): нечитаемый файл → `status` = `error unable to read the token file …`; появление файла
  подхватывается само. UNVERIFIED: смена `/run/agenix` при `switch` (симлинк на новое поколение) — на этот случай файл
  перечитывается после неудачного запроса; поле Token на живом экране.
- Настройки `background.mapWallpaper`: `enabled`, `place` ("" — где устройство, `phone`, имя сохранённой точки, `lat,lon`),
  `zoom` 1–3, `turn` 0–3, `hour` (−1 — текущий час), `ink`/`paper`/`accent` (пусто — `m3onSurface`/`m3surface`/`m3primary`).
- Карта подменяет `Wallpapers.current` и не трогает `caelestia wallpaper`: выбранные обои и цветовая схема остаются
  прежними (иначе схема считалась бы с карты, а карта рисуется в цветах схемы — круг).
- Размер — у самого большого экрана (в пикселях); на остальных картинка обрезается. Картинки — в
  `~/.cache/caelestia/mapwallpaper` (48 последних), имя — md5 запроса; без связи с сервером показывается уже скачанное.
- Сохранённые точки общие с телефоном: один список на сервере. Изменение уходит одной точкой (`POST /places/set`,
  `POST /places/del?n=`, с 2026-12-05), сервер отвечает списком — устройства не затирают точки друг друга. Скрипты телефона
  (`manga-place`, `manga-map`) копят изменения в `places.pending` и забирают список сервера. Для старого сервера (404/405)
  шелл читает список и шлёт `PUT` целиком. Слежение телефона (`/track`) на `/wallpaper` не влияет; «идти за телефоном» = место `phone`.
- Метки (пина) на обоях нет: сервер рисует картинки без неё.


## Масштаб по прожитому дню (F27, просьба человека 2026-12-05)
- Отдельный режим `background.mapWallpaper.day` (Follow my day): карта охватывает всё, где сегодня были это устройство и
  телефон; `zoom` в режиме — самый близкий масштаб (день на одном месте). Работает для Place = This device / Phone; для
  сохранённой точки и координат режим не применяется. `dayTrail` — рисовать ли след.
- Данные дня копит сервер (amo-launcher-pixel, `server/day.go`): точки трекера (`/loc`) и место спрашивающего (`/day?as=<hostname>`,
  шелл шлёт его с каждым запросом; точность хуже 1 км не записывается) — след устройства, прорежённый до шага 40 м.
  День начинается в 4:00 (`-day-hour`); старше — забывается, вчерашний след не хранится. Это журнал перемещений за текущий
  день на собственном сервере человека: без него режим невозможен; дольше дня ничего не хранится.
- `/day` отвечает центром и масштабом (`{lat, lon, zoom, points, km}`), шелл затем просит обычную `/wallpaper` с ними — картинки
  кэшируются как раньше, по настоящему запросу. `info=1&trail=…&mark=…` отдаёт след в долях картинки и место метки (карта
  запрошена по центру, а метка нужна там, где устройство). В режиме `info` перечитывается каждые `locationInterval` минут.
- Широкие масштабы 4–7 (полуразмер 4,5 / 12 / 35 / 100 км) добавлены в `bin/manga-isomap` и `isomap.jq`: без зданий; дороги по
  рангу (чем шире карта, тем крупнее дорога), железные дороги, реки, названия населённых пунктов. Масштабы 1–3 рисуются как
  прежде (версия картинок v15 не менялась). Телефонный `/map` ограничен масштабами 1–3.
- Старый сервер (нет `/day` → 404): режим отключается до смены адреса, карта остаётся на своём масштабе, в настройках подпись.
- VERIFIED (2026-12-05): `go test` (выбор охвата, след, смена дня); живые данные Overpass — масштабы 5 и 7 вокруг Ашдода
  просмотрены глазами; сквозной прогон headless (настоящий `mangamapd`, девять точек Ашдод → Тель-Авив): `/day` → масштаб 6,
  30 км, на скриншоте карта с линией следа, кружком начала и меткой в конце.
- UNVERIFIED: вид на настоящем экране (толщина линии, размер подписей на 2560 px); поведение при поездке (карта
  перерисовывается при росте охвата — область 1–2 мин на отрисовку); масштабы 4 и 6 глазами отдельно не смотрел; озёра-
  отношения (Кинерет, Мёртвое море) на широких картах не рисуются; что hostname ноутбука не совпадёт с именем другого устройства.

## Метка места на обоях-карте (F26, просьба человека 2026-12-05)
- Картинка — это квадрат карты, в который попало место, а не кадр с местом в центре (`main.go`: `s.render(cellOf(p), …)`;
  центр квадрата — `W/2, H*0.55`). Поэтому метку «в центре» рисовать нельзя: где место в картинке, говорит сервер.
- amo-launcher-pixel (`manga-isomap/server`): `/wallpaper?info=1` теперь отдаёт `pin` — `[x, y]` в долях картинки для запрошенного
  поворота (тот же `view.pins`, что у страницы телефона), `null` — место вне картинки. Правка там не закоммичена агентом;
  `go test` зелёный. Серверу на desktop нужно обновление.
- Шелл: `modules/background/MapPin.qml` (над картинкой, под погодой), выключатель `background.mapWallpaper.pin` (Mark the
  place). Ответ без `pin` (старый сервер или сохранённый рядом с картинкой .json) — метки нет, `info` спрашивается заново раз
  на картинку. Строка «Метки (пина) на обоях нет» из F21 этим отменена.
- VERIFIED (headless + скриншот, поддельный сервер с `pin: [0.3, 0.6]`): метка встаёт в нужную точку. UNVERIFIED: вид на
  настоящей карте (контраст, размер) и что `pins` даёт верное место для картинки обоев.

## Анимация обоев-карты (F22, просьба человека 2026-12-05)
- Рисует шелл, не сервер: два шейдера в `Caelestia.Services` (`shaders/mapsea.frag`, `mapsky.frag`, перенос шейдеров и
  Canvas страницы manga из amo-launcher-pixel) и слои `modules/background/MapSea.qml` (под картинкой) и `MapSky.qml` (над ней).
  Слои лежат в рамке самой картинки (`MapLayer.qml`), поэтому берег и растр совпадают с ней и при обрезке на другом экране.
- Море: сервер вырезает его из картинки. Под картинкой всегда заливка цветом «бумаги» карты (она же — на экране блокировки);
  где сервер сообщил линию берега (`/wallpaper?…&info=1` → `{sea, coast, swap, dark}`, хранится рядом с картинкой как `.json`) —
  шейдер моря: зыбь, прибой, барашки при ветре, круги от дождя, туман сглаживает. Старый сервер `info` не знает → только заливка.
- Небо по погоде шелла (`Weather.cc`, код WMO; добавлен `wind_direction_10m`): облака (переменная облачность/пасмурно), туман
  (45, 48), дождь шести степеней, снег двух, порывы (ветер ≥ 35 км/ч), гроза (95–99). Соответствие кодов — как на телефоне
  через его таблицу WMO → wttr. Дождь и снег — не поштучно, как на телефоне, а по клеткам (не больше одного на клетку, та же
  плотность на площадь): стоимость на пиксель не растёт с числом капель.
- Погода — места погоды шелла, а не места на карте: для `phone` и сохранённых точек она может не совпасть.
- Настройки `background.mapWallpaper.animation`: `enabled`, `sea`, `clouds`, `fog`, `rain`, `snow`, `wind`, `thunder`, `fps`
  (потолок, 14), `pauseProfile` (профиль power-switch, на котором и ниже всё стоит; пусто — никогда; по умолчанию `powersave`).
  Порядок профилей — `PowerSwitch.profiles` (от экономного к мощному). Без power-switch пауза не наступает.
- На паузе: море, облака и туман стоят, дождь/снег/порывы/гроза не рисуются. `enabled = false`: заливка моря и больше ничего.
- Кадры — только пока что-то движется, 4–14 в секунду по погоде (как на телефоне), один таймер на все экраны; при ясной
  безветренной погоде вдали от моря кадров нет.
- UNVERIFIED: нагрузка на GPU/батарею на ноутбуке; вид на тёмной схеме и ночью (`swap`/`dark`) — проверено только на
  светлых цветах днём (скриншоты в безэкранном sway, погода подменялась).
