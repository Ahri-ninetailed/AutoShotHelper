local _, ns = ...

local L = {
    -- Chat messages
    HUNTER_ONLY = "this addon works on hunters only.",
    WELCOME = "stand still while the bar is in the orange part; when you run, a sound warns you a little before it. To see it now, type /ash test. Options: /ash or the minimap button.",
    BAR_OFF = "Blizzard's swing bars are turned off, so the marks are not shown (the sounds still work). Turn them on in the game's Options > Advanced Options > Swing Timer.",
    BAR_MISSING = "Blizzard's ranged swing bar was not found, so the marks cannot be shown.",
    OPTIONS_FAILED = "could not create the options window: ",
    OPTIONS_UNAVAILABLE = "the options window is unavailable.",
    OPTIONS_COMBAT = "the options window can be opened after the fight.",
    MINIMAP_HINT = "Click: options",
    MINIMAP_HINT_STATS = "Right-click: statistics",
    STATS_NONE = "no shots since you logged in (%s).",
    RESTART_FOR_STATS = "the statistics will work after a full restart of the game: a new file of the addon is loaded only when the game starts.",
    -- %s with a number of shots: L.SHOTS(n), "1 shot", "5 shots".
    STATS_SINCE = "since you logged in (%s): %s.",
    STATS_PERIOD = "last %d fights: %s.",
    STATS_RAN = "After running: %s, %d of them late, %s s lost ≈ %s shots (%d%%).",
    STATS_STOOD = "Without running: %s, %d of them late, %s s lost (not facing the target, out of reach and the like).",
    SHOTS = function(n) return n == 1 and "1 shot" or n .. " shots" end,
    STATS_REACT = "You usually stop %s s after the stop signal; \"How early\" is %d ms.",
    DECIMAL = ".",
    LEARNED = "Stand-still time %d ms → %d ms: this fits your last %d stops better.",
    LEARNED_LEAD = "How early %d ms → %d ms: this fits how soon you stop after the signal (last %d stops).",
    TEST_START = "a preview of the ranged bar with your settings, for 30 seconds. Run and stop to try the marks and the signals. Its shots are pretend: nothing is learned or counted. Type /ash test again to end it.",
    TEST_END = "the preview is over.",
    TEST_UNAVAILABLE = "the preview works out of combat and outside Edit Mode.",
    TEST_FAILED = "could not show the preview: ",
    TEST_BARS_OFF = "in a fight these marks will not show: Blizzard's swing bars are turned off. Turn them on in the game's Options > Advanced Options > Swing Timer.",

    -- Options: bar
    SECTION_BAR = "Bar",
    ZONE = "Mark when to stand still",
    ZONE_TIP = "An orange part at the end of the ranged bar. Run while the bar has not reached it, stand while it is inside, and the shot will not be late. If the shot is late, the orange part stays after the bar empties: keep standing until the shot.\n\nThe marks are drawn on the game's own ranged swing bar: turn it on in Options > Advanced Options > Swing Timer, and do not set its visibility to Hidden in Edit Mode.\n\nTo see the marks out of combat, type /ash test.",
    ZONE_RED = "Turn red while I run in it",
    ZONE_RED_TIP = "The orange part turns red while you move inside it: the shot is already being held up, stop now. It turns orange again as soon as you stand still.\n\nIf you stop before it, you never see red.",
    STAND = "Stand-still time",
    STAND_TIP = "How long the orange part lasts. If your shots come late even though you stop right before it, make it longer.\n\n\"Fit the length to my shots\" below moves it for you; what you set by hand becomes its new starting point.",
    LEARN = "Fit the length to my shots",
    LEARN_TIP = "After each fight the addon checks your recent stops: how long before the shot you stopped and whether the shot came on time. If they show that a different stand-still time fits you better, it moves the time a little: by at most 50 ms per fight and only when several stops agree. It never raises the time above 800 ms; a longer time you set by hand stays unless your stops show that less is enough.\n\nOnly stops after running count. A stop does not count if an error, a spell with a cast time, a stun or a change of attack speed could have delayed the shot; instant spells such as Arcane Shot do not delay it. Moving the slider by hand or switching the network delay makes the addon forget the old stops.\n\nTurned off, the length stays as it is.",
    LATENCY = "Add network delay",
    LATENCY_TIP = "Makes the orange part longer by your current delay to the game server.",
    RANGE = "Warn when out of reach",
    RANGE_TIP = "A thin red strip along the bottom of the ranged bar while Auto Shot cannot reach the target: it is too close or too far.\n\nNo strip: you can shoot.",
    LATE = "Show how late the shot was",
    LATE_TIP = "If a shot comes late, a red number above the bar shows for a moment by how much: +0.42 means 0.42 seconds later than it could have been. About +0.2 usually means you were not facing the target or it was out of reach; about +0.5 means you stopped too late.\n\nNo number: the shot was on time.",
    TIMER_SIZE = "Time text size",
    TIMER_SIZE_TIP = "Size of the seconds shown on the ranged bar.",

    -- Options: sound
    SECTION_SOUND = "Sounds",
    SOUND = "Stop signal before the shot",
    SOUND_TIP = "A sound a little before the orange part begins, so that you have time to stop. Pick the sound in the list next to it.",
    SOUND_PICK = "Which sound",
    SOUND_PICK_TIP = "Pick a sound to hear it.",
    VOLUME = "Volume",
    VOLUME_TIP = "Volume of both signals; a signal plays when you move the slider.\n\nThe game never plays a sound louder than its Master volume. To make the signal stand out, lower the game's Sound Effects and Music volume in Options > Audio: this addon's sounds do not depend on them.",
    LEAD = "How early",
    LEAD_TIP = "How long before the orange part the stop signal plays. A thin line on the bar shows the moment. If you do not manage to stop in time, make it longer.\n\n\"Fit to my reaction\" below sets it for you.\n\nThe signal never plays sooner than 0.25 s after the previous shot: on a fast bow it comes then, and if that is already inside the orange part, it does not play.",
    LEARN_LEAD = "Fit to my reaction",
    LEARN_LEAD_TIP = "The addon sets \"How early\" for you. It notes how soon after the signal you stop while running, and after each fight moves the time so that about 8 stops out of 10 come before the orange part: by at most 50 ms per fight and once it has 10 stops. By itself it keeps the time between 200 and 500 ms; a time you set by hand outside them stays unless your stops ask to bring it back. Stops by a stun or a spell do not count, nor stops sooner than 0.15 s after the signal: that soon you stopped by the bar, not by the sound. Moving the slider by hand makes it forget the old stops.\n\nTurned off, the time stays as it is.",
    MOVING_ONLY = "Only when I run",
    MOVING_ONLY_TIP = "Play the stop signal only if you have moved since the previous shot. When you stand and shoot, it is not needed. If you ran and stopped a little early, it still plays.",

    -- Options: shot
    SHOT = "Shot signal",
    SHOT_TIP = "A sound at the moment of each automatic shot: you can run again. Pick the sound in the list next to it.",
    SHOT_MOVING_ONLY_TIP = "Play the shot signal only if you moved before this shot, that is, while you run between shots. When you stand and shoot, it stays silent. The shot after which you start running is silent too: before it you were standing.",

    -- Options: statistics
    SECTION_STATS = "Chat and statistics",
    STATS = "Running and late shots",
    STATS_BUTTON = "Show in chat",
    STATS_TIP = "Shows in the chat how many shots came late since you logged in, after running and without it, and how much time that cost. It adds up the red numbers above the bar, so you can see whether running between shots pays off. \"After running\" means you moved since the previous shot; the time to turn back to the target counts there too.\n\nAlso: right-click the minimap button or type /ash stats. It starts over each time you log in; /reload keeps it.",
    STATS_REPORT = "Statistics after fights",
    STATS_REPORT_TIP = "Every few fights in which you shot, shows the same statistics in the chat, but only for those fights: you can see whether you are getting better.",
    STATS_EVERY = "How often",
    STATS_EVERY_TIP = "After how many fights to show the statistics. Only fights in which you shot count.",
    EVERY_FIGHTS = "every %d fights",
    LEARN_MESSAGES = "Report learning in chat",
    LEARN_MESSAGES_TIP = "A line in the chat each time the addon moves \"Stand-still time\" or \"How early\" after a fight.\n\nTurned off, the learning goes on quietly: the sliders show the values.",

    -- Options: minimap
    SECTION_MINIMAP = "Minimap",
    MINIMAP_BUTTON = "Minimap button",
    MINIMAP_BUTTON_TIP = "A button at the minimap: a click opens these options, a right-click shows the statistics in the chat. Button collectors such as Leatrix Plus can gather it.",
    COMPARTMENT = "Addon menu at the minimap",
    COMPARTMENT_TIP = "Adds this addon to the game's addon menu next to the minimap.",

    MS = "%d ms",
    PERCENT = "%d%%",

    SOUNDS = {
        coins = "Coins",
        raidWarning = "Raid warning",
        chain = "Chain",
        countdownEnd = "Countdown end",
        timerTick = "Timer tick",
        alarm1 = "Alarm clock 1",
        alarm2 = "Alarm clock 2",
        bossEmote = "Boss emote",
        bossWhisper = "Boss whisper",
        roleCheck = "Role check",
        friendOnline = "Friend online",
        click = "Click",
        waypoint = "Map waypoint",
        lossOfControl = "Loss of control",
        trapReady = "Trap ready",
        bobber = "Fishing bobber",
        pvpUpdate = "PvP update",
        gmWarning = "GM warning",
    },
}

if GetLocale() == "ruRU" then
    L.HUNTER_ONLY = "аддон работает только на охотнике."
    L.WELCOME = "стойте, пока полоса в оранжевом куске; если бежите, звук предупредит заранее. Посмотреть прямо сейчас: /ash test. Настройки: /ash или кнопка у миникарты."
    L.BAR_OFF = "полосы атаки Blizzard выключены, поэтому отметок не видно (звуки работают). Включите их в настройках игры: расширенные настройки (Advanced Options), Swing Timer."
    L.BAR_MISSING = "полоса дальнего боя Blizzard не найдена, поэтому отметок не будет."
    L.OPTIONS_FAILED = "не удалось создать окно настроек: "
    L.OPTIONS_UNAVAILABLE = "окно настроек недоступно."
    L.OPTIONS_COMBAT = "окно настроек можно открыть после боя."
    L.MINIMAP_HINT = "Клик: настройки"
    L.MINIMAP_HINT_STATS = "Правый клик: статистика"
    L.STATS_NONE = "с входа в игру (%s) выстрелов не было."
    L.RESTART_FOR_STATS = "статистика заработает после полного перезапуска игры: новый файл аддона загружается только при запуске."
    L.STATS_SINCE = "с входа в игру (%s): %s."
    L.STATS_PERIOD = "за последние %d боёв: %s."
    L.STATS_RAN = "После бега: %s, опоздали %d, потеряно %s с ≈ %s выстрела (%d%%)."
    L.STATS_STOOD = "Без бега: %s, опоздали %d, потеряно %s с (не лицом к цели, цель вне досягаемости и т. п.)."
    -- 1 выстрел, 2 выстрела, 5 выстрелов, 11 выстрелов, 21 выстрел.
    L.SHOTS = function(n)
        local last, lastTwo = n % 10, n % 100
        if last == 1 and lastTwo ~= 11 then return n .. " выстрел" end
        if last >= 2 and last <= 4 and (lastTwo < 12 or lastTwo > 14) then return n .. " выстрела" end
        return n .. " выстрелов"
    end
    L.STATS_REACT = "После сигнала «остановись» вы обычно встаёте через %s с; «Насколько раньше» сейчас %d мс."
    L.DECIMAL = ","
    L.LEARNED = "«Сколько стоять»: %d мс → %d мс, так лучше подходит к вашим последним остановкам (%d)."
    L.LEARNED_LEAD = "«Насколько раньше»: %d мс → %d мс, так лучше подходит к тому, как быстро вы останавливаетесь после сигнала (последние остановки: %d)."
    L.TEST_START = "предпросмотр полосы дальнего боя с вашими настройками, на 30 секунд. Побегайте и остановитесь, чтобы попробовать отметки и сигналы. Выстрелы здесь понарошку: ничего не подстраивается и не считается. Закончить: ещё раз /ash test."
    L.TEST_END = "предпросмотр закончен."
    L.TEST_UNAVAILABLE = "предпросмотр работает вне боя и не в режиме редактирования."
    L.TEST_FAILED = "не удалось показать предпросмотр: "
    L.TEST_BARS_OFF = "в бою этих отметок не будет: полосы атаки Blizzard выключены. Включите их в настройках игры: расширенные настройки (Advanced Options), Swing Timer."

    L.SECTION_BAR = "Полоса"
    L.ZONE = "Отмечать, когда стоять"
    L.ZONE_TIP = "Оранжевый кусок в конце полосы дальнего боя. Бегите, пока полоса до него не дошла, и стойте, пока она внутри: тогда выстрел не опоздает. Если выстрел опаздывает, кусок остаётся и после того, как полоса опустела: стойте до выстрела.\n\nОтметки рисуются на собственной полосе дальнего боя игры: включите её в настройках игры (расширенные настройки, Swing Timer) и не ставьте ей видимость «скрыто» в режиме редактирования.\n\nЧтобы посмотреть отметки вне боя, введите /ash test."
    L.ZONE_RED = "Краснеть, если бегу в куске"
    L.ZONE_RED_TIP = "Оранжевый кусок становится красным, пока вы двигаетесь внутри него: выстрел уже задерживается, остановитесь. Как только вы встали, он снова оранжевый.\n\nЕсли остановиться до куска, красного вы не увидите."
    L.STAND = "Сколько стоять"
    L.STAND_TIP = "Длина оранжевого куска. Если выстрел опаздывает, хотя вы остановились прямо перед ним, увеличьте её.\n\nГалочка «Подстраивать длину» ниже двигает её сама; то, что вы поставите вручную, станет новой точкой отсчёта."
    L.LEARN = "Подстраивать длину"
    L.LEARN_TIP = "После каждого боя аддон смотрит на ваши последние остановки: за сколько до выстрела вы остановились и вышел ли выстрел вовремя. Если по ним видно, что вам подходит другое время, аддон немного его сдвигает: не больше чем на 50 мс за бой и только если это подтверждают несколько остановок. Выше 800 мс он время не поднимает; если вы сами поставили больше, оно останется, пока остановки не покажут, что хватит и меньше.\n\nСчитаются только остановки после бега. Остановка не считается, если выстрел могли задержать ошибка, заклинание с временем каста, оглушение или смена скорости атаки; мгновенные заклинания вроде Arcane Shot его не задерживают. Если сдвинуть ползунок вручную или переключить учёт задержки сети, аддон забудет старые остановки.\n\nЕсли выключить, длина останется как есть."
    L.LATENCY = "Добавлять задержку сети"
    L.LATENCY_TIP = "Удлиняет оранжевый кусок на вашу текущую задержку до сервера игры."
    L.RANGE = "Предупреждать о дистанции"
    L.RANGE_TIP = "Тонкая красная полоска по низу полосы дальнего боя, пока автострельба не достаёт до цели: она слишком близко или слишком далеко.\n\nПолоски нет: можно стрелять."
    L.LATE = "Показывать опоздание выстрела"
    L.LATE_TIP = "Если выстрел опоздал, над полосой на мгновение появляется красная цифра, на сколько: +0.42 значит на 0,42 секунды позже, чем мог. Около +0.2 обычно значит, что вы стояли не лицом к цели или она была вне досягаемости; около +0.5 — что остановились слишком поздно.\n\nЦифры нет: выстрел вышел вовремя."
    L.TIMER_SIZE = "Размер цифр времени"
    L.TIMER_SIZE_TIP = "Размер секунд на полосе дальнего боя."

    L.SECTION_SOUND = "Звуки"
    L.SOUND = "Сигнал «остановись»"
    L.SOUND_TIP = "Звук чуть раньше оранжевого куска, чтобы вы успели остановиться. Звук выбирается в списке рядом."
    L.SOUND_PICK = "Какой звук"
    L.SOUND_PICK_TIP = "Выберите звук, и он сразу прозвучит."
    L.VOLUME = "Громкость"
    L.VOLUME_TIP = "Громкость обоих сигналов; при движении ползунка сигнал проигрывается.\n\nИгра не играет звук громче своей общей громкости. Чтобы сигнал выделялся, убавьте в игре громкость звуковых эффектов и музыки (в настройках игры, раздел звука): на звуки этого аддона они не влияют."
    L.LEAD = "Насколько раньше"
    L.LEAD_TIP = "За сколько до оранжевого куска звучит сигнал «остановись». Этот момент отмечен на полосе тонкой линией. Если не успеваете остановиться, увеличьте.\n\nГалочка «Подстраивать под мою реакцию» ниже ставит это время сама.\n\nСигнал никогда не звучит раньше чем через 0,25 с после предыдущего выстрела: на быстром луке он звучит тогда, а если это уже внутри оранжевого куска, не звучит вовсе."
    L.LEARN_LEAD = "Подстраивать под мою реакцию"
    L.LEARN_LEAD_TIP = "Аддон сам ставит «Насколько раньше». Он замечает, через сколько после сигнала вы останавливаетесь на бегу, и после каждого боя сдвигает время так, чтобы примерно 8 остановок из 10 приходились до оранжевого куска: не больше чем на 50 мс за бой и не раньше, чем наберётся 10 остановок. Сам он держит время от 200 до 500 мс; если вы поставили его вручную за этими пределами, оно останется, пока остановки не попросят вернуть. Не считаются остановки из-за оглушения или заклинания, а также раньше чем через 0,15 с после сигнала: так быстро встают по полосе, а не по звуку. Если сдвинуть ползунок вручную, аддон забудет старые остановки.\n\nЕсли выключить, время останется как есть."
    L.MOVING_ONLY = "Только когда я бегаю"
    L.MOVING_ONLY_TIP = "Подавать сигнал «остановись», только если после прошлого выстрела вы двигались. Если вы стоите и стреляете, он не нужен. Если бежали и остановились чуть раньше сигнала, он всё равно прозвучит."

    L.SHOT = "Сигнал выстрела"
    L.SHOT_TIP = "Звук в момент каждого автоматического выстрела: можно снова бежать. Звук выбирается в списке рядом."
    L.SHOT_MOVING_ONLY_TIP = "Подавать сигнал выстрела, только если перед этим выстрелом вы двигались, то есть когда вы бегаете между выстрелами. Если стоите и стреляете, он молчит. Выстрел, после которого вы только начинаете бежать, тоже без звука: перед ним вы стояли."

    L.SECTION_STATS = "Чат и статистика"
    L.STATS = "Бег и опоздания"
    L.STATS_BUTTON = "Показать в чате"
    L.STATS_TIP = "Показывает в чате, сколько выстрелов опоздало с входа в игру, после бега и без него, и сколько времени это стоило. Это сумма красных цифр над полосой: по ней видно, окупается ли бег между выстрелами. «После бега» значит, что после прошлого выстрела вы двигались; сюда входит и время, чтобы развернуться к цели.\n\nЕщё: правый клик по кнопке у миникарты или команда /ash stats. Начинается заново при каждом входе в игру; /reload её не сбрасывает."
    L.STATS_REPORT = "Статистика после боёв"
    L.STATS_REPORT_TIP = "Раз в несколько боёв, где вы стреляли, показывает в чате ту же статистику, но только за эти бои: видно, становится ли лучше."
    L.STATS_EVERY = "Как часто"
    L.STATS_EVERY_TIP = "Через сколько боёв показывать статистику. Считаются только бои, где вы стреляли."
    L.EVERY_FIGHTS = "раз в %d боёв"
    L.LEARN_MESSAGES = "Сообщать о подстройке"
    L.LEARN_MESSAGES_TIP = "Строка в чате каждый раз, когда аддон после боя сдвигает «Сколько стоять» или «Насколько раньше».\n\nЕсли выключить, подстройка продолжит работать молча: значения видны на ползунках."

    L.SECTION_MINIMAP = "Миникарта"
    L.MINIMAP_BUTTON = "Кнопка у миникарты"
    L.MINIMAP_BUTTON_TIP = "Кнопка у миникарты: клик открывает эти настройки, правый клик показывает статистику в чате. Сборщики кнопок вроде Leatrix Plus могут её собрать."
    L.COMPARTMENT = "Меню аддонов у миникарты"
    L.COMPARTMENT_TIP = "Добавляет этот аддон в игровое меню аддонов рядом с миникартой."

    L.MS = "%d мс"

    L.SOUNDS = {
        coins = "Монеты",
        raidWarning = "Объявление рейду",
        chain = "Цепочка",
        countdownEnd = "Отсчёт: конец",
        timerTick = "Таймер",
        alarm1 = "Будильник 1",
        alarm2 = "Будильник 2",
        bossEmote = "Предупреждение босса",
        bossWhisper = "Шёпот босса",
        roleCheck = "Проверка ролей",
        friendOnline = "Друг в сети",
        click = "Щелчок",
        waypoint = "Метка на карте",
        lossOfControl = "Потеря контроля",
        trapReady = "Ловушка готова",
        bobber = "Поплавок",
        pvpUpdate = "PvP",
        gmWarning = "Сообщение ГМ",
    }
end

ns.L = L
