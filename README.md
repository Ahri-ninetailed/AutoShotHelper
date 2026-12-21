# Auto Shot Helper

**For hunters: shows on the game's own ranged swing bar when to stand still, so that Auto Shot is never late.**

On WoW Forever, Auto Shot winds up at the end of each swing, and you have to stand still while it does. If you are still running, the shot comes about half a second late. Auto Shot Helper marks the moment to stop on Blizzard's Ranged Swing Timer, warns you with a sound a little before it, and learns from your own shots how long you really have to stand.

*Русское описание ниже.*

## Features

- **Orange stand-still zone.** An orange part at the end of the game's own ranged swing bar. Run while the bar has not reached it, stand while it is inside, and move again as soon as the shot fires. If the shot is late, the orange part stays after the bar empties: keep standing until it comes. The bar keeps its Edit Mode position, size and visibility; the addon only adds its marks.
- **Turns red while you run inside it.** If you are still moving once the bar is inside the orange part, it turns red: the shot is already being held up, stop now. It turns orange again as soon as you stand still. If you stop before it, you never see red. Can be turned off.
- **Preview.** Type `/ash test` out of combat: a copy of the ranged bar with all the marks plays for 30 seconds at your bow's speed, where your bar is (just above it if your bar is always on screen). A bar shown only in combat has no place yet before your first fight after logging in: then the copy shows a little below the middle of the screen. Run and stop to try the marks and the signals; its shots are pretend, so nothing is learned or counted. `/ash test` again ends it.
- **Network delay included.** The zone is made longer by your current delay to the game server, taken again before every shot.
- **Learns from your shots.** Each time you run between two shots and then stand, the addon notes how long before the shot you stopped and whether the shot still came on time. After a fight it adjusts the zone if your recent stops show that a different length fits you better: at most 50 ms per fight, only when several stops agree, and never longer than 800 ms by itself (a longer zone set by hand stays unless your stops show that less is enough). Stops that an error, a spell with a cast time, a stun or a change of attack speed could have spoiled are not counted; instant spells such as Arcane Shot do not delay the shot. It also learns your reaction: how soon after the stop signal you stop while running. Then it plays the signal early enough for about 8 stops out of 10 to come before the zone (at most 50 ms per fight; by itself between 200 and 500 ms, while a time set by hand outside them stays unless your stops ask to bring it back). Stops sooner than 0.15 s after the signal are not counted: that soon you stopped by the bar, not by the sound. Each of the two can be turned off on its own. Each change is reported in the chat; that can be turned off too.
- **Stop signal.** A sound a little before the zone begins, so that you have time to stop; a thin line on the bar marks the moment. Choose the sound (18 game sounds, chain by default) and how early it plays. By default it plays only when you run between shots, so it stays quiet while you stand and shoot (it still plays if you stopped a little early); this can be turned off. It plays only while Auto Shot is on, and never right at the shot: on a fast bow it comes 0.25 s after the shot, and stays silent if even that is inside the zone.
- **Shot signal (optional).** A sound at the moment of each shot: you can run again. It can also play only when you run between shots. Off by default.
- **Late shot number.** If a shot comes late, a red number such as **+0.42** appears above the bar for a moment: the shot came 0.42 seconds later than it could have. About +0.2 usually means you were not facing the target or it was out of reach; about +0.5 means you stopped too late.
- **Statistics.** Right-click the minimap button, type `/ash stats` or press the button in the options: the chat shows how many shots came late since you logged in, after running and without it, how much time that cost, and how soon you stop after the stop signal. So you can see whether running between shots pays off. It can also come to the chat by itself every few fights (20 by default), for those fights only, to show whether you are getting better; this is off by default.
- **Out of reach warning.** A thin red strip along the bottom of the bar while Auto Shot cannot reach your target, whether it is too close or too far. The game itself decides, so the strip is exact. No strip: you can shoot.
- **Time text size.** The seconds on the ranged bar can be made bigger or smaller.
- **Clear on any bar size.** The lines stay visible even on a bar made small in Edit Mode. In Edit Mode the marks are hidden.
- **Minimap button** that opens the options (right-click: statistics). Button collectors such as Leatrix Plus pick it up. The addon is also in the game's addon menu at the minimap. Both can be turned off.
- **Lightweight and safe.** Timing comes only from the game's swing event. No Blizzard functions are overridden or hooked: the addon only adds its own marks to the bar and, if you ask, changes the size of its seconds.
- Works only on hunters; on other characters it stays silent.
- English and Russian.

## How to use

1. Turn on the game's swing bars: **Options → Advanced Options → Swing Timer**.
2. Place the **Ranged** swing bar where you like in Edit Mode. Its visibility must be Always or In Combat, not Hidden.
3. Start Auto Shot and fight: run while the bar is outside the orange zone, stop at the sound or at the zone, and stand until the shot fires. To see how it looks first, type `/ash test`.

Options: **Options → AddOns → Auto Shot Helper**, the minimap button, or type `/ash` (or `/autoshothelper`). The options window does not open in combat.

- **Bar:** the stand-still zone, turning it red while you run in it, its length (default 600 ms), network delay, learning the length, the out of reach strip, the late shot number, the time text size.
- **Sounds:** the volume of both signals; the stop signal with its sound, how early it plays, learning that from your reaction, and "only when I run"; the shot signal with its sound and "only when I run".
- **Chat and statistics:** the statistics in the chat, the statistics every few fights, and the learning messages.
- **Minimap:** the minimap button and the entry in the addon menu.

The sounds work even with the game's swing bars turned off; only the marks need the bar.

The game never plays a sound louder than its overall volume. To make the signal stand out, lower the game's Sound Effects and Music volume: the addon's sounds do not depend on them.

## Installation

Install it with the CurseForge app, or download the archive from [GitHub Releases](https://github.com/Ahri-ninetailed/AutoShotHelper/releases) and unpack the `AutoShotHelper` folder into `World of Warcraft\_forever_\Interface\AddOns`.

Game version: **WoW Forever**.

Uses LibStub, CallbackHandler, LibDataBroker and LibDBIcon for the minimap button.

Source code and bug reports: [GitHub](https://github.com/Ahri-ninetailed/AutoShotHelper)

License: **All Rights Reserved**. The source code is open to read, but copying, changing or republishing it requires the author's permission ([LICENSE](https://github.com/Ahri-ninetailed/AutoShotHelper/blob/main/LICENSE)).

---

# Auto Shot Helper (Русский)

**Для охотников: показывает на собственной полосе дальнего боя игры, когда нужно стоять, чтобы автострельба не опаздывала.**

В WoW Forever автоматический выстрел готовится в конце каждого цикла, и всё это время нужно стоять на месте. Если вы ещё бежите, выстрел выходит примерно на полсекунды позже. Auto Shot Helper отмечает момент остановки на полосе дальнего боя Blizzard, заранее подаёт звуковой сигнал и по вашим же выстрелам узнаёт, сколько на самом деле нужно стоять.

## Возможности

- **Оранжевый кусок «стой».** Оранжевая часть в конце собственной полосы дальнего боя игры. Бегите, пока полоса до неё не дошла, стойте, пока она внутри, и снова двигайтесь, как только выстрел вышел. Если выстрел опаздывает, кусок остаётся и после того, как полоса опустела: стойте, пока он не выйдет. Полоса сохраняет положение, размер и видимость из режима редактирования; аддон только добавляет свои отметки.
- **Краснеет, если вы бежите внутри него.** Если полоса уже в оранжевом куске, а вы всё ещё двигаетесь, кусок становится красным: выстрел уже задерживается, остановитесь. Как только вы встали, он снова оранжевый. Если остановиться до куска, красного вы не увидите. Можно отключить.
- **Предпросмотр.** Команда `/ash test` вне боя: копия полосы дальнего боя со всеми отметками 30 секунд крутится со скоростью вашего лука там, где стоит ваша полоса (если ваша полоса видна всегда, то прямо над ней). У полосы, которая видна только в бою, до первого боя после входа в игру места ещё нет: тогда копия появляется чуть ниже середины экрана. Побегайте и остановитесь, чтобы попробовать отметки и сигналы; выстрелы там понарошку, поэтому ничего не подстраивается и не считается. Ещё раз `/ash test` — закончить.
- **С учётом задержки сети.** Кусок удлиняется на вашу текущую задержку до сервера игры, она берётся заново перед каждым выстрелом.
- **Подстраивается под ваши выстрелы.** Каждый раз, когда вы бежите между выстрелами и встаёте, аддон запоминает, за сколько до выстрела вы остановились и вышел ли выстрел вовремя. После боя он меняет длину куска, если ваши последние остановки показывают, что вам подходит другая: не больше чем на 50 мс за бой, только если это подтверждают несколько остановок, и сам не делает кусок длиннее 800 мс (если вы сами поставили больше, так и останется, пока остановки не покажут, что хватит и меньше). Остановки, которые могли испортить ошибка, заклинание с временем каста, оглушение или смена скорости атаки, не считаются; мгновенные заклинания вроде Arcane Shot выстрел не задерживают. Ещё он узнаёт вашу реакцию: через сколько после сигнала «остановись» вы останавливаетесь на бегу. И подаёт сигнал настолько заранее, чтобы примерно 8 остановок из 10 приходились до куска (не больше чем на 50 мс за бой; сам он держит время от 200 до 500 мс, а поставленное вручную за этими пределами остаётся, пока остановки не попросят вернуть). Остановки раньше чем через 0,15 с после сигнала не считаются: так быстро встают по полосе, а не по звуку. Обе подстройки отключаются по отдельности. О каждом изменении аддон пишет в чат; это тоже можно отключить.
- **Сигнал «остановись».** Звук чуть раньше оранжевого куска, чтобы вы успели остановиться; этот момент отмечен на полосе тонкой линией. Можно выбрать звук (18 звуков игры, по умолчанию цепочка) и насколько раньше он звучит. По умолчанию он звучит, только когда вы бегаете между выстрелами, а пока вы стоите и стреляете, молчит (если остановились чуть раньше, всё равно прозвучит); это можно отключить. Звучит, только пока включена автострельба, и никогда не в момент выстрела: на быстром луке он звучит через 0,25 с после выстрела, а если даже это уже внутри куска, молчит.
- **Сигнал выстрела (по желанию).** Звук в момент каждого выстрела: можно снова бежать. Его тоже можно включить, только когда вы бегаете между выстрелами. По умолчанию выключен.
- **Цифра опоздания.** Если выстрел опоздал, над полосой на мгновение появляется красная цифра, например **+0.42**: выстрел вышел на 0,42 секунды позже, чем мог. Около +0.2 обычно значит, что вы стояли не лицом к цели или она была вне досягаемости; около +0.5 — что остановились слишком поздно.
- **Статистика.** Правый клик по кнопке у миникарты, команда `/ash stats` или кнопка в настройках: в чате появится, сколько выстрелов опоздало с входа в игру, после бега и без него, сколько времени это стоило и через сколько после сигнала «остановись» вы обычно встаёте. По ней видно, окупается ли бег между выстрелами. Ещё она может сама приходить в чат раз в несколько боёв (по умолчанию раз в 20), только за эти бои, чтобы видеть, становится ли лучше; по умолчанию это выключено.
- **Цель вне досягаемости.** Тонкая красная полоска по низу полосы, пока автострельба не достаёт до цели: она слишком близко или слишком далеко. Решает сама игра, поэтому полоска точная. Полоски нет: можно стрелять.
- **Размер цифр времени.** Секунды на полосе дальнего боя можно сделать крупнее или мельче.
- **Видно на полосе любого размера.** Линии не пропадают, даже если полосу уменьшить в режиме редактирования. В самом режиме редактирования отметки скрыты.
- **Кнопка у миникарты**, которая открывает настройки (правый клик: статистика). Сборщики кнопок вроде Leatrix Plus её подбирают. Аддон есть и в игровом меню аддонов у миникарты. И то и другое можно отключить.
- **Лёгкий и безопасный.** Время берётся только из события игры о выстреле. Функции Blizzard не переопределяются и не перехватываются: аддон только добавляет на полосу свои отметки и, если попросить, меняет размер её цифр.
- Работает только на охотнике; на других персонажах молчит.
- Английский и русский языки.

## Как пользоваться

1. Включите полосы атаки игры: в настройках игры **Options → Advanced Options → Swing Timer** (в русском клиенте — расширенные настройки).
2. Поставьте полосу **Ranged** (дальний бой) куда удобно в режиме редактирования. Её видимость должна быть «всегда» или «в бою», не «скрыто».
3. Включите автострельбу и деритесь: бегайте, пока полоса вне оранжевого куска, останавливайтесь по сигналу или на оранжевом и стойте до выстрела. Чтобы сначала посмотреть, как это выглядит, введите `/ash test`.

Настройки: **Настройки → AddOns → Auto Shot Helper**, кнопка у миникарты или команда `/ash` (или `/autoshothelper`). В бою окно настроек не открывается.

- **Полоса:** оранжевый кусок, красный цвет при беге в нём, его длина (по умолчанию 600 мс), задержка сети, подстройка длины, полоска «вне досягаемости», цифра опоздания, размер цифр времени.
- **Звуки:** громкость обоих сигналов; сигнал «остановись» с выбором звука, «насколько раньше», подстройка под реакцию и «только когда я бегаю»; сигнал выстрела с выбором звука и «только когда я бегаю».
- **Чат и статистика:** статистика в чате, статистика раз в несколько боёв и сообщения о подстройке.
- **Миникарта:** кнопка у миникарты и пункт в меню аддонов.

Звуки работают, даже если полосы атаки игры выключены; полоса нужна только для отметок.

Игра не играет звук громче своей общей громкости. Чтобы сигнал выделялся, убавьте в игре громкость звуковых эффектов и музыки: на звуки аддона они не влияют.

## Установка

Через приложение CurseForge или скачайте архив из [GitHub Releases](https://github.com/Ahri-ninetailed/AutoShotHelper/releases) и распакуйте папку `AutoShotHelper` в `World of Warcraft\_forever_\Interface\AddOns`.

Версия игры: **WoW Forever**.

Для кнопки у миникарты используются LibStub, CallbackHandler, LibDataBroker и LibDBIcon.

Исходный код и сообщения об ошибках: [GitHub](https://github.com/Ahri-ninetailed/AutoShotHelper)

Лицензия: **все права защищены** (All Rights Reserved). Исходный код открыт для чтения, но копировать, изменять или выкладывать его можно только с разрешения автора ([LICENSE](https://github.com/Ahri-ninetailed/AutoShotHelper/blob/main/LICENSE)).
