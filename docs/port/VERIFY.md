# Проверка в живой сессии niri (L3b, выполняет человек)

Формат: команда → ожидаемый результат → [ ] отметка. Пункты добавляет агент по мере закрытия задач.

## S2 — фикстуры niri

Основные сценарии агент записывает сам в изолированной сессии: `nix develop -c scripts/port/record-niri-fixtures.sh`.
От человека — только то, что изолированно не воспроизвести:

- [ ] (опционально, если есть второй монитор) multi-monitor: сейчас скрипт поддерживает только вложенный niri с одним выходом; при необходимости агент добавит режим записи из живой сессии.
- [x] Сверить версию niri в системе: `niri --version` → 26.04 (проверено агентом 2026-10-16).

## S5b — шорткаты через IPC
Подключить `nix/niri/caelestia.kdl` (через HM: `programs.caelestia.niri.enable = true`, в конце `niri.kdl` — `include "caelestia.kdl"`) и запустить шелл (`caelestia-shell`).

- [x] `caelestia-shell ipc show` → видны цели `drawers` (с `showAll`), `nexus`, `lock`, `picker`, `mpris`, `brightness` (с `increase`/`decrease`), `notifs`, `toaster`. (2026-10-17, kurva-lenovo: все есть, плюс `wallpaper`, `audio`, `idleInhibitor`, `gameMode`; `drawers list` → bar/osd/session/launcher/dashboard/utilities/sidebar; `isOpen launcher` → 0)
- [x] `caelestia-shell ipc call drawers toggle launcher` → открывается/закрывается launcher на сфокусированном выходе. (2026-10-25, через Mod+D)
- [x] Mod+Space из примера → то же самое, launcher переключается по нажатию. (2026-10-25: у человека Mod+D — работает)
- [ ] XF86MonBrightnessUp/Down → яркость меняется на шаг из конфига.

## S5c — эмуляция focus grab
- [x] Открыть launcher (`caelestia-shell ipc call drawers toggle launcher`) → можно сразу печатать, без клика. (2026-10-25 ✓)
- [x] Клик по окну приложения при открытом launcher/sidebar/session → панель закрывается (сам клик в окно не попадает — ожидаемо). (2026-10-25 ✓)
- [x] Клик внутри открытой панели (кнопки sidebar, поле launcher) → панель не закрывается. (2026-10-25 ✓)
- [x] После закрытия панели фокус клавиатуры возвращается окну приложения. (2026-10-25 ✓)
- [ ] Отсоединить popout (winfo) → клик снаружи закрывает его; ввод с клавиатуры в отсоединённом popout (wirelesspassword) работает. (2026-10-25: отложено человеком)
- [x] Полноэкранное окно (`niri msg action fullscreen-window`) → рамка/бар скрываются, панели закрываются. (2026-10-25: ведёт себя иначе, человек считает текущее поведение корректным — принято)

## S6 — бар
- [x] Прокрутка колесом над воркспейсами бара → `focus-workspace-up/down` на сфокусированном выходе; на первом воркспейсе прокрутка вверх ничего не делает. (2026-10-25 ✓)
- [x] Caps Lock / Num Lock → иконки в баре и popout меняются (sysfs LED, опрос). (2026-10-25 ✓)
- [ ] Popout раскладок: список совпадает с `niri msg keyboard-layouts`, клик переключает раскладку, активная подписана верно; код в статус-иконке (`us`/`ru`) соответствует.
- [ ] Активное окно: заголовок и иконка по `app_id`; при открытом overview — «Desktop» (ожидаемо, niri снимает фокус).

## S7 — idle, уведомления
- [ ] Idle-таймаут с `dpms off` → мониторы гаснут; при движении мыши включаются, в логе шелла нет ошибок.
- [ ] Уведомление при полноэкранном окне: поведение по `notifs.fullscreen` (Off — не показывается); на обычном окне показывается.
- [ ] Визуализатор фона с autoHide: скрыт при тайловом окне на активном воркспейсе, виден при только плавающих/пустом.
- [ ] Area picker (`caelestia-shell ipc call picker open`): наведение на плавающее окно подсвечивает его рамку точно по краям (проверка UNVERIFIED «workspace view == координаты экрана», в т.ч. с баром\/exclusive zone); на тайловых окнах привязки нет — ожидаемо.
- [ ] windowinfo (detached popout из «активного окна»): детали окна корректны (id, размер, воркспейс, выход, pid, floating); «Move to workspace» показывает воркспейсы выхода окна и переносит окно; Float/Tile и Kill (вежливое закрытие) работают.

## S8 — упаковка
- [x] `systemctl --user show-environment | grep NIRI_SOCKET` в сессии niri → переменная есть (иначе сервису шелла нужен `programs.caelestia.systemd.environment`). (2026-10-17: есть)
- [ ] Воркспейсы бара: на каждом мониторе — свои воркспейсы; клик по номеру на баре несфокусированного монитора переключает воркспейс именно на нём; клик по номеру за последним воркспейсом → пустой воркспейс этого монитора.
- [ ] `bar.workspaces.ignoredWindows: ["^steam_app_.*$"]` (пример) → такие окна не делают воркспейс «занятым» и не показываются иконками.

## U47 — GameMode
Добавить в конец `niri.kdl`: `include optional=true "caelestia-gamemode.kdl"`.
- [ ] Utilities → Game mode вкл → анимации/blur/gaps/тени выключены, углы квадратные; `~/.config/niri/caelestia-gamemode.kdl` начинается с `(on)`.
- [ ] Выкл → настройки niri восстановлены, файл содержит только заголовок `(off)`; перезапуск шелла не переключает режим и не показывает тост.
- [ ] Если у вас рамка (`border`) выключена — game mode её не включает (UNVERIFIED).

## S9 — интеграция (системный flake)
В HM-конфиге: `programs.caelestia = { enable = true; settingsMode = "seed"; niri.enable = true; };`, в конце `hosts/kurva-lenovo/config/niri.kdl`: `include "caelestia.kdl"`.
- [~] (2026-10-17: симлинк ✓, `niri validate` ✓, shell.json обычный файл ✓; сохранение из Nexus — не проверено) После `home-manager`/`nixos-rebuild switch`: `~/.config/niri/caelestia.kdl` — симлинк, `niri validate` без ошибок; `~/.config/caelestia/shell.json` — обычный файл (seed), сохранение настроек из Nexus работает.
- [~] `systemctl --user status caelestia` → active; бар, панели, воркспейсы на месте. (2026-10-17: active ✓; БАГ — не полноэкранные окна не видны, вместо них размытые обои: layer-rule blur на весь слой drawers. Исправлено в U53, проверено после switch)
- [x] После switch без layer-rule blur: тайловые и плавающие окна видны, панели шелла поверх них. (2026-10-17, подтвердил человек)

## U45 — запись экрана (Q10 = b)
- [ ] Утилиты → Record fullscreen: запись идёт с текущего монитора, уведомление «Recording started».
- [ ] Стоп: файл появился в `~/Videos/Recordings/recording_*.mp4`, уведомление с Watch/Open/Delete работает.
- [ ] Record region: открывается slurp; Esc отменяет без ошибки; выбранная область пишется.
- [ ] With sound: в файле есть звук.
- [ ] Пауза/продолжение.
- [ ] Если старт падает (уведомление «Recording failed») — включить `programs.gpu-screen-recorder.enable = true` в NixOS-конфиге.

## F16 — Keep awake на три положения (2026-10-22)
- [ ] Утилиты → Keep awake: переключатель на 3 положения (луна / перечёркнутая луна / открытый замок), клик по трети дорожки выбирает положение, клик по текущему — следующее.
- [ ] «Не уходить в сон» (середина): через 3 мин экран блокируется, через 5 мин гаснет, через 10 мин сна НЕТ.
- [ ] «Не блокировать» (справа): ни блокировки, ни гашения, ни сна; подпись «Preventing screen lock».
- [ ] «Не блокировать» + полноэкранное окно (видео в F11) дольше таймаута dpms профиля: экран не гаснет (фикс 2026-10-29).
- [ ] `caelestia-shell ipc call idleInhibitor setMode noSleep` / `getMode` / `cycle`; старые `toggle`/`enable` включают «не блокировать».

## F17 — Профили power-switch в поповере батареи (2026-10-23)
- [ ] Ноутбук: поповер батареи — 4 кнопки (лист / eco / весы / вилка), подсвечен текущий профиль из `power-switch status`, под пилюлей его метка.
- [ ] Клик по кнопке: индикатор переезжает, приходит уведомление power-switch, `power-switch status` показывает новый профиль (без запроса пароля).
- [ ] Профиль сменён из терминала → при следующем открытии поповера подсвечен он.
- [ ] Desktop: прежняя пилюля на 3 кнопки (power-profiles-daemon).

## F22 — Анимация обоев-карты (2026-12-05)
- [ ] Нужен обновлённый `mangamapd` (с `info=1`); прибрежная точка: вместо дыры — море с волнами, берег совпадает с картинкой.
- [ ] Settings → Wallpaper & style → Map wallpaper → Animation: у эффектов, которые сейчас на карте, подпись «On the map now».
- [ ] Выключатели Sea / Clouds / Fog / Rain / Snow / Gusts / Thunder убирают свой эффект; «Animate the map» — всё сразу (море — заливка).
- [ ] `power-switch powersave` → подпись «Standing still…», море и облака замерли, дождь пропал; `power-switch balanced` → движение вернулось.
- [ ] «Stand still to save power» = Never → движется на любом профиле.
- [ ] Тёмная схема и ночь: цвета моря/облаков совпадают с картинкой (UNVERIFIED).
- [ ] Нагрузка: `nvtop`/`powertop` при дожде и при ясной погоде; экран блокировки — на месте моря цвет воды, не чёрное.

## F27 — Масштаб по прожитому дню (2026-12-05)
- [ ] После обновления `mangamapd` на desktop: Map wallpaper → Follow my day вкл. Весь день дома — карта на масштабе Scale, под выключателем «Today stayed in one place».
- [ ] Телефон с трекером (OwnTracks → `/loc`) съездил в другой район/город: через ≤ `locationInterval` минут карта шире (город/область без зданий, с названиями городов), на ней линия следа от кружка (начало дня) до метки; под выключателем «Today went N km across».
- [ ] Ноутбук переехал без телефона (дом → работа): обе точки на одной карте (след ноутбука хранится под его hostname).
- [ ] Draw the day's trail выкл. — линии нет, охват остаётся. После 4 утра следующего дня — снова ближний масштаб.
- [ ] Place = сохранённая точка — «Only for a map of where this device or the phone is»; старый сервер — «The map server is too old to follow the day», карта как без режима.
- [ ] Широкие карты: читаемость на светлой и тёмной схеме, ночью; море анимируется; первая отрисовка области — 1–2 мин.

## F26 — Метка места на карте (2026-12-05)
- [ ] После обновления `mangamapd` на desktop: на обоях-карте булавка там, где место (сверить с известным домом/улицей), при всех четырёх Camera.
- [ ] Map wallpaper → Mark the place выкл. — метки нет; со старым сервером под выключателем «The map server is too old…».

## F25 — Свои места (2026-12-05)
- [ ] Settings → Language & region → My places: New place «Дом», второе поле пустое, Save place — место с координатами и «Wi-Fi: N (имена)».
- [ ] New place «Работа» + «32.09, 34.88» или название города (поиск Open-Meteo: города, не улицы) — место без Wi-Fi; кнопка Wi-Fi у места запоминает/забывает точки вокруг.
- [ ] Address or coordinates: набрать улицу и дом с городом — под полем до 5 подсказок; выбрать, Save place — место выбрано, погода и карта по нему.
- [ ] Weather location задан (не Auto) + выбрать своё место в Place — погода идёт по своему месту; Place → Auto — снова по Weather location.
- [ ] Place → выбрать место: погода и обои-карта переходят на него; Auto дома: «Now: Дом, by the Wi-Fi around».
- [ ] Уехать/выключить Wi-Fi: через ≤ `locationInterval` минут место снова по Location source.
- [ ] `caelestia-shell ipc call location status` / `list` / `place Дом` / `place auto`.

## F24 — Отпечаток после разблокировки (2026-12-05)
- [ ] Заблокировать, не трогать датчик ~35 с (FP ERROR), сразу ввести пароль. После входа `fprintd-verify` работает (датчик не занят), `sudo` принимает палец.

## F20 — точность места (2026-12-05)
- [ ] Settings → Language & region → Location source: «GeoClue: …, ±N m» в Ашдоде; если «approximate … ±N km» или «by IP address» — сообщить агенту.

## F23 — Адрес и токен карты из настроек / agenix (2026-12-05)
- [ ] Без адреса и токена: под выключателем «Not set up: enter the server's address below», в Wallpaper & style — «Not set up».
- [ ] Server → Address и Token (точки вместо символов) + Enter: карта появляется; `~/.local/state/caelestia/mapwallpaper/token` — 0600, в shell.json токена нет.
- [ ] Очистить Token + Enter — токен забыт (файл удалён).
- [ ] agenix по README: `CAELESTIA_MAP_TOKEN_FILE=/run/agenix/mangamapd-token` — под Token file «From $CAELESTIA_MAP_TOKEN_FILE», под Token «Not used: the token file below is».
- [ ] Token file с несуществующим путём — «Cannot be read: …»; после `nixos-rebuild switch` карта продолжает обновляться.

## F21 — Обои-карта (2026-12-05)
- [ ] Адрес и токен сервера заданы (см. F23), WireGuard поднят.
- [ ] Settings → Wallpaper & style → Map wallpaper → включить: через 1–2 мин (первая отрисовка) фон — карта в цветах темы.
- [ ] Scale ×2/×1/×0.5, Camera N/E/S/W — картинка меняется; Place: This device / Phone / сохранённая точка.
- [ ] «Light by time of day» выкл. + Hour — освещение карты под заданный час.
- [ ] Saved places: имя + Enter сохраняет текущее место; якорь, «погода отсюда», удаление; список виден на телефоне.
- [ ] Точка, сохранённая на телефоне, не пропадает после сохранения/удаления точки в шелле, и наоборот (нужны обновлённые `mangamapd` и скрипты телефона).
- [ ] Выключить — возвращаются прежние обои; схема цветов при включении/выключении не меняется.
- [ ] `caelestia-shell ipc call mapWallpaper status` / `refresh` / `toggle`.

## F20 — GeoClue2 (2026-12-05)
- [ ] После switch: `systemctl status geoclue` активируется при старте шелла; в `/etc/geoclue/geoclue.conf` есть `[caelestia-shell]`.
- [ ] Settings → Language & region → Location: «GeoClue: <координаты>, ±N m» (не «by IP address»).
- [ ] Weather location = Auto (`weatherLocation` пуст): город в dashboard — фактический, а не по IP.
- [ ] Location source = IP address → подпись «Approximate, by IP address»; обратно Auto → снова GeoClue.
- [ ] Location check: поставить 5 мин, `journalctl -u geoclue -f` — запросы примерно раз в 5 мин.

## F19 — Таймауты простоя из профиля power-switch (2026-10-24)
- [ ] `pgrep -a hypridle` пусто (второго idle-менеджера нет).
- [ ] `power-switch idle` печатает `lock=… dpms=… sleep=…` текущего профиля; `caelestia-shell ipc call powerSwitch get` — тот же профиль.
- [ ] Профиль supersave (экран 2м): без ввода экран гаснет через ~2 мин, блокировка и сон — по его таймаутам, а не по shell.json.
- [ ] `power-switch balanced` из терминала → таймауты сменились без перезапуска шелла (FileView, UNVERIFIED).
- [ ] Keep awake «no sleep»: экран гаснет и блокируется, но сна нет. «no lock»: ничего не происходит.
- [ ] `caelestia-shell ipc call powerSwitch list` / `get` / `set powersave`.

## F18 — Иконки приложений под рабочими столами (2026-10-23)
- [ ] Несколько окон одного приложения на рабочем столе — одна иконка.
- [ ] Иконки читаемы (видны детали, не сплошной силуэт), оттенок в цвет темы.
- [ ] Бар слева: под занятым рабочим столом иконки приложений (браузер, терминал, Telegram…) в цвет темы (монохромные), а не одинаковые глифы.
- [ ] Окно без .desktop / иконки (например, `foot --app-id test`) — прежний глиф, без пустого места.
- [ ] Открытие/закрытие окна — иконка плавно появляется/исчезает, высота столбца не скачет.
