# Auto Shot Helper

**For hunters: shows on the game's own ranged swing bar when to stand still, so that Auto Shot is never late.**

On WoW Forever, Auto Shot winds up at the end of each swing, and you have to stand still while it does. If you are still running, the shot comes about half a second late. Auto Shot Helper marks on Blizzard's Ranged Swing Timer when to stand still, warns you a little earlier with a thin line and a sound, and learns from your own shots how long you really have to stand.

*Русское описание ниже.*

## Features

- **Orange zone: stand still.** An orange zone at the end of the game's own ranged swing bar. Run until the bar reaches it, stand still while the bar is in it, and move again as soon as the shot fires. If the shot is late, the zone stays after the bar ends: keep standing until the shot. The bar keeps its Edit Mode position, size and visibility; the addon only adds its marks.
- **Red if you are still running.** If the bar is already in the zone and you are still running, the zone turns red: the shot is being held up, stop now. As soon as you stand still, it is orange again. If you stop before the zone, you never see red. Can be turned off.
- **Thin line: time to stop.** A thin line on the bar a little before the orange zone. When the bar reaches it, let go of the movement keys, and you will be standing before the zone begins. You choose how early it warns. It never comes sooner than 0.25 s after the previous shot: on a fast bow it is closer to the zone, and if there is no room at all, it does not show.
- **Stop signal.** A sound at the same moment, when the bar reaches the thin line. The orange zone, the thin line and the sound do not depend on each other: turn on the ones you like. Choose from 18 game sounds (chain by default). By default it plays only when you run between shots, so it stays quiet while you stand and shoot (it still plays if you stopped a little early); this can be turned off. It plays only while Auto Shot is on.
- **Preview.** Type `/ash test` out of combat: a copy of the ranged bar with all the marks plays for 30 seconds at your bow's speed, where your bar is (just above it if your bar is always on screen). A bar shown only in combat has no place yet before your first fight after logging in: then the copy shows a little below the middle of the screen. Run and stop to try the marks and the signals; its shots are not real, so nothing is learned or counted. `/ash test` again ends it.
- **Network delay included.** The orange zone is made longer by your current delay to the game server, taken again before every shot.
- **Fits itself to you.** Two things are learned, and each can be turned off on its own:
  - **To your shots: how long to stand.** Each time you run between two shots and then stand, the addon notes how long before the shot you stopped and whether the shot came on time. After a fight it changes the length of the zone if another length fits you better: by at most 50 ms per fight, only when several stops agree, and never above 800 ms by itself (a longer zone set by hand stays until your stops show that less is enough). Stops do not count if the shot could have been delayed by an error, a spell with a cast time, a stun or a change of attack speed; instant spells such as Arcane Shot do not delay it.
  - **To your reaction: how early to warn.** The addon notes how fast you stop running after the thin line or the stop signal, and moves them so that you are standing before the zone about 8 times out of 10 or more: by at most 50 ms per fight, and by itself between 200 and 500 ms (a time set by hand outside these stays until your stops show it should come back). Stops before that moment or within 0.15 s after it do not count: there you saw it coming. If you always stop right at the thin line, the time hardly changes: it already suits you.

  Each change is reported in the chat; that can be turned off too.
- **Shot signal (optional).** A sound at the moment of each shot: you can run again. It can also play only when you run between shots. Off by default.
- **Red number: late shot.** If a shot comes late, a red number such as **+0.42** appears above the bar for a moment: the shot came 0.42 seconds later than it could have. About +0.2 usually means you were not facing the target or it was out of reach; about +0.5 means you stopped too late.
- **Statistics.** Right-click the minimap button, type `/ash stats` or press the button in the options: the chat shows how many shots came late since you logged in, after running and without it, how much time that cost, and how fast you stop after the thin line or the stop signal (stops right at that moment or before it do not count). So you can see whether running between shots pays off. It can also come to the chat by itself every few fights (20 by default), for those fights only, to show whether you are getting better; this is off by default.
- **Red strip: out of reach.** A thin red strip along the bottom of the bar while Auto Shot cannot reach your target, whether it is too close or too far. The game itself decides, so the strip is exact. No strip: you can shoot.
- **Time text size.** The seconds on the ranged bar can be made bigger or smaller, and the red number with them.
- **Clear on any bar size.** The lines stay visible even on a bar made small in Edit Mode. In Edit Mode the marks are hidden.
- **Minimap button** that opens the options (right-click: statistics). Button collectors such as Leatrix Plus pick it up. The addon is also in the game's addon menu at the minimap. Both can be turned off.
- **Lightweight and safe.** Timing comes only from the game's swing event. No Blizzard functions are overridden or hooked: the addon only adds its own marks to the bar and, if you ask, changes the size of its seconds.
- Works only on hunters; on other characters it stays silent.
- English and Russian.

## How to use

1. Turn on the game's swing bars: **Options → Advanced Options → Swing Timer**.
2. Place the **Ranged** swing bar where you like in Edit Mode. Its visibility must be Always or In Combat, not Hidden.
3. Start Auto Shot and fight: run until the bar reaches the thin line or you hear the stop signal, then stop and stand until the shot fires. To see how it looks first, type `/ash test`.

Options: **Options → AddOns → Auto Shot Helper**, the minimap button, or type `/ash` (or `/autoshothelper`). The options window does not open in combat.

- **Bar: what you see.** The orange zone and its red color, the thin line, the red strip, the red number, the time text size.
- **When to stop.** The stand-still time (600 ms by default), fitting it to your shots, and the network delay; how early the thin line and the stop signal warn you (350 ms before the zone by default) and fitting that to your reaction.
- **Sounds: what you hear.** The volume of both signals; the stop signal and the shot signal, each with its sound and "only when I run".
- **Chat and statistics.** The statistics in the chat, the statistics every few fights, and the learning messages.
- **Minimap.** The minimap button and the entry in the addon menu.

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

В WoW Forever автоматический выстрел готовится в конце каждого цикла, и всё это время нужно стоять на месте. Если вы ещё бежите, выстрел выходит примерно на полсекунды позже. Auto Shot Helper отмечает на полосе дальнего боя Blizzard, когда нужно стоять, чуть раньше предупреждает чёрточкой и звуком и по вашим же выстрелам узнаёт, сколько на самом деле нужно стоять.

## Возможности

- **Оранжевая зона: стойте.** Оранжевая зона в конце собственной полосы дальнего боя игры. Бегите, пока полоса до неё не дошла, стойте, пока полоса в ней, и снова бегите, как только выстрел вышел. Если выстрел опаздывает, зона остаётся и после конца полосы: стойте до выстрела. Полоса сохраняет положение, размер и видимость из режима редактирования; аддон только добавляет свои отметки.
- **Краснеет, если вы ещё бежите.** Если полоса уже в зоне, а вы ещё бежите, зона становится красной: выстрел задерживается, остановитесь. Как только вы встали, она снова оранжевая. Если остановиться до зоны, красного вы не увидите. Можно отключить.
- **Чёрточка: пора остановиться.** Тонкая чёрточка на полосе чуть раньше оранжевой зоны. Когда полоса дошла до неё, отпускайте кнопки бега: так вы встанете ещё до зоны. За сколько она предупреждает, можно настроить. Она не бывает раньше чем через 0,25 с после прошлого выстрела: на быстром луке она ближе к зоне, а если места совсем нет, её не будет.
- **Сигнал «остановись».** Звук в тот же момент, когда полоса доходит до чёрточки. Оранжевая зона, чёрточка и звук друг от друга не зависят: включайте то, что вам удобно. На выбор 18 звуков игры (по умолчанию цепочка). По умолчанию он звучит, только когда вы бегаете между выстрелами, а пока вы стоите и стреляете, молчит (если остановились чуть раньше, всё равно прозвучит); это можно отключить. Звучит, только пока включена автострельба.
- **Предпросмотр.** Команда `/ash test` вне боя: копия полосы дальнего боя со всеми отметками 30 секунд крутится со скоростью вашего лука там, где стоит ваша полоса (если ваша полоса видна всегда, то прямо над ней). У полосы, которая видна только в бою, до первого боя после входа в игру места ещё нет: тогда копия появляется чуть ниже середины экрана. Побегайте и остановитесь, чтобы попробовать отметки и сигналы; выстрелы там ненастоящие, в подстройку и статистику они не идут. Ещё раз `/ash test` — закончить.
- **С учётом задержки сети.** Оранжевая зона удлиняется на вашу текущую задержку до сервера игры, она берётся заново перед каждым выстрелом.
- **Подстраивается под вас.** Подстроек две, и каждую можно отключить отдельно:
  - **Под выстрелы: сколько стоять.** Каждый раз, когда вы бежите между выстрелами и встаёте, аддон запоминает, за сколько до выстрела вы остановились и вышел ли выстрел вовремя. После боя он меняет длину зоны, если вам подходит другая: не больше чем на 50 мс за бой, только если это подтверждают несколько остановок, и сам не ставит больше 800 мс (если вы поставили больше вручную, так и останется, пока остановки не покажут, что хватит и меньше). Остановка не считается, если выстрел могла задержать ошибка, заклинание с временем каста, оглушение или смена скорости атаки; мгновенные заклинания вроде Arcane Shot его не задерживают.
  - **Под реакцию: за сколько предупреждать.** Аддон замечает, как быстро вы останавливаетесь на бегу после чёрточки или сигнала «остановись», и сдвигает их так, чтобы примерно 8 раз из 10 или чаще вы успевали встать до зоны: не больше чем на 50 мс за бой, а сам держит время от 200 до 500 мс (если вы поставили меньше или больше вручную, так и останется, пока остановки не покажут, что пора вернуться). Остановки до этого момента или в первые 0,15 с после него не считаются: значит, вы видели его заранее. Если вы всегда встаёте точно по чёрточке, время почти не меняется: оно вам уже подходит.

  О каждом изменении аддон пишет в чат; это тоже можно отключить.
- **Сигнал выстрела (по желанию).** Звук в момент каждого выстрела: можно снова бежать. Его тоже можно включить, только когда вы бегаете между выстрелами. По умолчанию выключен.
- **Красная цифра: опоздание.** Если выстрел опоздал, над полосой на мгновение появляется красная цифра, например **+0.42**: выстрел вышел на 0,42 секунды позже, чем мог. Около +0.2 обычно значит, что вы стояли не лицом к цели или она была вне досягаемости; около +0.5 — что остановились слишком поздно.
- **Статистика.** Правый клик по кнопке у миникарты, команда `/ash stats` или кнопка в настройках: в чате появится, сколько выстрелов опоздало с входа в игру, после бега и без него, сколько времени это стоило и как быстро вы встаёте после чёрточки или сигнала «остановись» (остановки точно в этот момент или раньше не в счёт). По ней видно, окупается ли бег между выстрелами. Ещё она может сама приходить в чат раз в несколько боёв (по умолчанию раз в 20), только за эти бои, чтобы видеть, становится ли лучше; по умолчанию это выключено.
- **Красная полоска: не достать.** Тонкая красная полоска по низу полосы, пока автострельба не достаёт до цели: она слишком близко или слишком далеко. Решает сама игра, поэтому полоска точная. Полоски нет: можно стрелять.
- **Размер цифр времени.** Секунды на полосе дальнего боя можно сделать крупнее или мельче, вместе с ними меняется и красная цифра.
- **Видно на полосе любого размера.** Линии не пропадают, даже если полосу уменьшить в режиме редактирования. В самом режиме редактирования отметки скрыты.
- **Кнопка у миникарты**, которая открывает настройки (правый клик: статистика). Сборщики кнопок вроде Leatrix Plus её подбирают. Аддон есть и в игровом меню аддонов у миникарты. И то и другое можно отключить.
- **Лёгкий и безопасный.** Время берётся только из события игры о выстреле. Функции Blizzard не переопределяются и не перехватываются: аддон только добавляет на полосу свои отметки и, если попросить, меняет размер её цифр.
- Работает только на охотнике; на других персонажах молчит.
- Английский и русский языки.

## Как пользоваться

1. Включите полосы атаки игры: в настройках игры **Options → Advanced Options → Swing Timer** (в русском клиенте — расширенные настройки).
2. Поставьте полосу **Ranged** (дальний бой) куда удобно в режиме редактирования. Её видимость должна быть «всегда» или «в бою», не «скрыто».
3. Включите автострельбу и деритесь: бегите, пока полоса не дошла до чёрточки или не прозвучал сигнал «остановись», потом остановитесь и стойте до выстрела. Чтобы сначала посмотреть, как это выглядит, введите `/ash test`.

Настройки: **Настройки → AddOns → Auto Shot Helper**, кнопка у миникарты или команда `/ash` (или `/autoshothelper`). В бою окно настроек не открывается.

- **Полоса: то, что видно.** Оранжевая зона и её красный цвет, чёрточка, красная полоска, красная цифра, размер цифр времени.
- **Когда остановиться.** Сколько стоять (по умолчанию 600 мс), подстройка этого под выстрелы и задержка сети; за сколько предупреждают чёрточка и сигнал «остановись» (по умолчанию за 350 мс до зоны) и подстройка этого под реакцию.
- **Звуки: то, что слышно.** Громкость обоих сигналов; сигнал «остановись» и сигнал выстрела, у каждого свой звук и «только когда я бегаю».
- **Чат и статистика.** Статистика в чате, статистика раз в несколько боёв и сообщения о подстройке.
- **Миникарта.** Кнопка у миникарты и пункт в меню аддонов.

Звуки работают, даже если полосы атаки игры выключены; полоса нужна только для отметок.

Игра не играет звук громче своей общей громкости. Чтобы сигнал выделялся, убавьте в игре громкость звуковых эффектов и музыки: на звуки аддона они не влияют.

## Установка

Через приложение CurseForge или скачайте архив из [GitHub Releases](https://github.com/Ahri-ninetailed/AutoShotHelper/releases) и распакуйте папку `AutoShotHelper` в `World of Warcraft\_forever_\Interface\AddOns`.

Версия игры: **WoW Forever**.

Для кнопки у миникарты используются LibStub, CallbackHandler, LibDataBroker и LibDBIcon.

Исходный код и сообщения об ошибках: [GitHub](https://github.com/Ahri-ninetailed/AutoShotHelper)

Лицензия: **все права защищены** (All Rights Reserved). Исходный код открыт для чтения, но копировать, изменять или выкладывать его можно только с разрешения автора ([LICENSE](https://github.com/Ahri-ninetailed/AutoShotHelper/blob/main/LICENSE)).
