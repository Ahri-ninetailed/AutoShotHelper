local _, ns = ...

local L = {
    -- Chat messages
    HUNTER_ONLY = "this addon works on hunters only.",
    WELCOME = "stand still while the bar is in the orange zone; if you are running, a thin line and a sound warn you a little before it. To see it now, type /ash test. Options: /ash or the minimap button.",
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
    STATS_REACT = "You usually stop %s s after the thin line or the stop signal (stops right at that moment or before it do not count); it is now %d ms before the orange zone.",
    DECIMAL = ".",
    LEARNED = "\"Stand-still time\": %d ms → %d ms, to fit your last %d stops.",
    LEARNED_LEAD = "\"How early to warn\": %d ms → %d ms, to fit how fast you stop (last %d stops).",
    TEST_START = "a 30-second preview of the ranged bar with your settings. Run and stop to see the marks and hear the signals. The shots are not real: nothing is learned or counted. To end it sooner, type /ash test again.",
    TEST_END = "the preview is over.",
    TEST_UNAVAILABLE = "the preview works out of combat and outside Edit Mode.",
    TEST_FAILED = "could not show the preview: ",
    TEST_BARS_OFF = "in a fight these marks will not show: Blizzard's swing bars are turned off. Turn them on in the game's Options > Advanced Options > Swing Timer.",

    -- Options: bar
    SECTION_BAR = "Bar",
    ZONE = "Orange zone: stand still",
    ZONE_TIP = "An orange zone at the end of the ranged bar. Run until the bar reaches it, then stand still while the bar is in it, and the shot will not be late. If the shot is late anyway, the zone stays after the bar ends: keep standing until the shot. How long it is, you set in the \"When to stop\" section.\n\nThe marks are drawn on the game's own ranged swing bar: turn it on in Options > Advanced Options > Swing Timer, and do not set its visibility to Hidden in Edit Mode.\n\nTo see the marks out of combat, type /ash test.",
    ZONE_RED = "Turn red if I am still running",
    ZONE_RED_TIP = "If the bar is already in the zone and you are still running, the zone turns red: the shot is being held up, stop now. As soon as you stand still, it is orange again.\n\nIf you stop before the zone, you never see red.",
    LINE = "Thin line: time to stop",
    LINE_TIP = "A thin line on the bar a little before the orange zone. When the bar reaches it, let go of the movement keys, and you will be standing before the zone begins. How early it comes, you set in the \"When to stop\" section.\n\nThe stop signal in the Sounds section plays at the same moment. The zone, the line and the sound do not depend on each other: keep the ones you like.",
    RANGE = "Red strip: out of reach",
    RANGE_TIP = "A thin red strip along the bottom of the ranged bar while Auto Shot cannot reach the target: it is too close or too far.\n\nNo strip: you can shoot.",
    LATE = "Red number: late shot",
    LATE_TIP = "If a shot comes late, a red number shows above the bar for a moment. For example, +0.42 means 0.42 seconds later than it could have been. About +0.2 usually means you were not facing the target or it was out of reach; about +0.5 means you stopped too late.\n\nNo number: the shot was on time.",
    TIMER_SIZE = "Time text size",
    TIMER_SIZE_TIP = "Size of the seconds shown on the ranged bar. The red number of a late shot changes with it.",

    -- Options: timing
    SECTION_TIMING = "When to stop",
    STAND = "Stand-still time",
    STAND_TIP = "How long to stand still before the shot. This is the length of the orange zone; the network delay is added to it if \"Add network delay\" below is on. The thin line and the stop signal are counted from it too, even if the zone is turned off.\n\nIf your shots come late even though you stop right before the zone, make it longer.\n\n\"Fit to my shots\" below finds the right time for you, starting from what you set.",
    LEARN = "Fit to my shots",
    LEARN_TIP = "The addon sets \"Stand-still time\" for you. After each fight it checks your recent stops: how long before the shot you stopped and whether the shot came on time. If another time fits you better, it moves the time: by at most 50 ms per fight and only when several stops agree. By itself it never goes above 800 ms; a longer time you set by hand stays until your stops show that less is enough.\n\nOnly stops after running count. A stop does not count if the shot could have been delayed by an error (such as not facing the target), a spell with a cast time, a stun or a change of attack speed. Instant spells such as Arcane Shot do not delay it. If you move the slider by hand or switch \"Add network delay\", the addon forgets the old stops.\n\nTurned off, the time stays as it is.",
    LATENCY = "Add network delay",
    LATENCY_TIP = "Adds your current delay to the game server to \"Stand-still time\". It is usually best to leave this on.\n\nIf you switch it, the addon forgets the old stops and learns the time anew.",
    LEAD = "How early to warn",
    LEAD_TIP = "How long before the orange zone the thin line stands on the bar and the stop signal plays. This one time serves both. If you do not manage to stop in time, make it longer.\n\n\"Fit to my reaction\" below sets it for you.\n\nThis moment never comes sooner than 0.25 s after the previous shot. On a fast bow it is therefore closer to the zone, and if there is no room at all, there is no line and no sound.",
    LEARN_LEAD = "Fit to my reaction",
    LEARN_LEAD_TIP = "The addon sets \"How early to warn\" for you. It notes how fast you stop running after the thin line or the stop signal, and after each fight moves them so that you are standing before the zone about 8 times out of 10 or more: by at most 50 ms per fight and once it has 10 stops.\n\nBy itself it keeps the time between 200 and 500 ms. If you set less or more by hand, that stays until your stops show it should come back.\n\nStops by a stun or a spell do not count, nor stops before that moment or within 0.15 s after it: there you saw it coming. If you always stop right at the thin line, the time hardly changes: it already suits you.\n\nIf you move the slider by hand, the addon forgets the old stops.\n\nTurned off, the time stays as it is.",

    -- Options: sound
    SECTION_SOUND = "Sounds",
    SOUND = "Stop signal",
    SOUND_TIP = "A sound a little before the orange zone, so that you have time to stop. It plays when the bar reaches the thin line, but does not depend on it: you can keep only one of them. How early it plays, you set in the \"When to stop\" section.\n\nPick the sound in the list next to it.",
    SOUND_PICK = "Which sound",
    SOUND_PICK_TIP = "Pick a sound to hear it.",
    VOLUME = "Volume",
    VOLUME_TIP = "Volume of both signals; a signal plays when you move the slider.\n\nThe game never plays a sound louder than its Master volume. To make the signal stand out, lower the game's Sound Effects and Music volume in Options > Audio: this addon's sounds do not depend on them.",
    MOVING_ONLY = "Only when I run",
    MOVING_ONLY_TIP = "Play the stop signal only if you have moved since the previous shot. When you stand and shoot, you do not need it. If you stopped a little before the signal, it still plays.\n\nThis is only about the sound and does not change the thin line.",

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
    LEARN_MESSAGES = "Report time changes in chat",
    LEARN_MESSAGES_TIP = "A line in the chat each time the addon changes \"Stand-still time\" or \"How early to warn\" after a fight.\n\nTurned off, it goes on quietly: the sliders show the values.",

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
    L.WELCOME = "стойте, пока полоса в оранжевой зоне; если вы бежите, чёрточка и звук предупредят чуть раньше. Посмотреть прямо сейчас: /ash test. Настройки: /ash или кнопка у миникарты."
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
    L.STATS_REACT = "Вы обычно встаёте через %s с после чёрточки или сигнала «остановись» (остановки точно в этот момент или раньше не в счёт); сейчас он за %d мс до оранжевой зоны."
    L.DECIMAL = ","
    L.LEARNED = "«Сколько стоять»: %d мс → %d мс, под ваши последние остановки (%d)."
    L.LEARNED_LEAD = "«За сколько предупреждать»: %d мс → %d мс, под то, как быстро вы останавливаетесь (последние остановки: %d)."
    L.TEST_START = "предпросмотр полосы дальнего боя с вашими настройками на 30 секунд. Побегайте и остановитесь, чтобы увидеть отметки и услышать сигналы. Выстрелы ненастоящие: в подстройку и статистику они не идут. Закончить раньше: ещё раз /ash test."
    L.TEST_END = "предпросмотр закончен."
    L.TEST_UNAVAILABLE = "предпросмотр работает вне боя и не в режиме редактирования."
    L.TEST_FAILED = "не удалось показать предпросмотр: "
    L.TEST_BARS_OFF = "в бою этих отметок не будет: полосы атаки Blizzard выключены. Включите их в настройках игры: расширенные настройки (Advanced Options), Swing Timer."

    L.SECTION_BAR = "Полоса"
    L.ZONE = "Оранжевая зона: стойте"
    L.ZONE_TIP = "Оранжевая зона в конце полосы дальнего боя. Бегите, пока полоса до неё не дошла, и стойте, пока полоса в ней: тогда выстрел не опоздает. Если он всё же опаздывает, зона остаётся и после конца полосы: стойте до выстрела. Длина зоны настраивается в разделе «Когда остановиться».\n\nОтметки рисуются на собственной полосе дальнего боя игры: включите её в настройках игры (расширенные настройки, Swing Timer) и не ставьте ей видимость «скрыто» в режиме редактирования.\n\nЧтобы посмотреть отметки вне боя, введите /ash test."
    L.ZONE_RED = "Краснеть, если я ещё бегу"
    L.ZONE_RED_TIP = "Если полоса уже в зоне, а вы ещё бежите, зона становится красной: выстрел задерживается, остановитесь. Как только вы встали, она снова оранжевая.\n\nЕсли остановиться до зоны, красного вы не увидите."
    L.LINE = "Чёрточка: пора остановиться"
    L.LINE_TIP = "Тонкая чёрточка на полосе чуть раньше оранжевой зоны. Когда полоса дошла до неё, отпускайте кнопки бега: так вы встанете ещё до зоны. За сколько она предупреждает, настраивается в разделе «Когда остановиться».\n\nВ этот же момент звучит сигнал «остановись» из раздела «Звуки». Зона, чёрточка и звук друг от друга не зависят: оставьте то, что вам удобно."
    L.RANGE = "Красная полоска: не достать"
    L.RANGE_TIP = "Тонкая красная полоска по низу полосы дальнего боя, пока автострельба не достаёт до цели: она слишком близко или слишком далеко.\n\nПолоски нет: можно стрелять."
    L.LATE = "Красная цифра: опоздание"
    L.LATE_TIP = "Если выстрел опоздал, над полосой на мгновение появляется красная цифра. Например, +0.42 значит на 0,42 секунды позже, чем мог бы. Около +0.2 обычно значит, что вы стояли не лицом к цели или она была вне досягаемости; около +0.5 — что вы остановились слишком поздно.\n\nЦифры нет: выстрел вышел вовремя."
    L.TIMER_SIZE = "Размер цифр времени"
    L.TIMER_SIZE_TIP = "Размер секунд на полосе дальнего боя. Вместе с ними меняется и красная цифра опоздания."

    L.SECTION_TIMING = "Когда остановиться"
    L.STAND = "Сколько стоять"
    L.STAND_TIP = "Сколько нужно стоять перед выстрелом. Это длина оранжевой зоны; если ниже включено «Добавлять задержку сети», к ней прибавляется задержка. От неё же отсчитываются чёрточка и сигнал «остановись», даже если сама зона выключена.\n\nЕсли выстрел опаздывает, хотя вы остановились прямо перед зоной, увеличьте это время.\n\nГалочка «Подстраивать под выстрелы» ниже подбирает время сама, начиная с того, что вы поставили."
    L.LEARN = "Подстраивать под выстрелы"
    L.LEARN_TIP = "Аддон сам ставит «Сколько стоять». После каждого боя он смотрит на ваши последние остановки: за сколько до выстрела вы встали и вышел ли выстрел вовремя. Если вам подходит другое время, он сдвигает его: не больше чем на 50 мс за бой и только если это подтверждают несколько остановок. Сам он не ставит больше 800 мс; если вы поставили больше вручную, так и останется, пока остановки не покажут, что хватит и меньше.\n\nСчитаются только остановки после бега. Остановка не считается, если выстрел могла задержать ошибка (например, цель не перед вами), заклинание с временем каста, оглушение или смена скорости атаки. Мгновенные заклинания вроде Arcane Shot его не задерживают. Если сдвинуть ползунок вручную или переключить «Добавлять задержку сети», аддон забудет старые остановки.\n\nЕсли выключить, время останется как есть."
    L.LATENCY = "Добавлять задержку сети"
    L.LATENCY_TIP = "Прибавляет к «Сколько стоять» вашу текущую задержку до сервера игры. Обычно лучше оставить включённой.\n\nЕсли переключить, аддон забудет старые остановки и начнёт подстраивать время заново."
    L.LEAD = "За сколько предупреждать"
    L.LEAD_TIP = "За сколько до оранжевой зоны стоит чёрточка и звучит сигнал «остановись». Это время у них общее. Если не успеваете встать, увеличьте.\n\nГалочка «Подстраивать под реакцию» ниже ставит это время сама.\n\nЭтот момент не бывает раньше чем через 0,25 с после прошлого выстрела. Поэтому на быстром луке он ближе к зоне, а если места совсем нет, не будет ни чёрточки, ни звука."
    L.LEARN_LEAD = "Подстраивать под реакцию"
    L.LEARN_LEAD_TIP = "Аддон сам ставит «За сколько предупреждать». Он замечает, как быстро вы останавливаетесь на бегу после чёрточки или сигнала «остановись», и после каждого боя сдвигает их так, чтобы примерно 8 раз из 10 или чаще вы успевали встать до зоны: не больше чем на 50 мс за бой и не раньше, чем наберётся 10 остановок.\n\nСам он держит время от 200 до 500 мс. Если вы поставили меньше или больше вручную, так и останется, пока ваши остановки не покажут, что пора вернуться.\n\nНе считаются остановки из-за оглушения или заклинания, а также остановки до этого момента или в первые 0,15 с после него: значит, вы видели его заранее. Если вы всегда встаёте точно по чёрточке, время почти не меняется: оно вам уже подходит.\n\nЕсли сдвинуть ползунок вручную, аддон забудет старые остановки.\n\nЕсли выключить, время останется как есть."

    L.SECTION_SOUND = "Звуки"
    L.SOUND = "Сигнал «остановись»"
    L.SOUND_TIP = "Звук чуть раньше оранжевой зоны, чтобы вы успели остановиться. Он звучит, когда полоса доходит до чёрточки, но от неё не зависит: можно оставить что-то одно. За сколько он предупреждает, настраивается в разделе «Когда остановиться».\n\nКакой будет звук, выбирается в списке рядом."
    L.SOUND_PICK = "Какой звук"
    L.SOUND_PICK_TIP = "Выберите звук, и он сразу прозвучит."
    L.VOLUME = "Громкость"
    L.VOLUME_TIP = "Громкость обоих сигналов; при движении ползунка сигнал проигрывается.\n\nИгра не играет звук громче своей общей громкости. Чтобы сигнал выделялся, убавьте в игре громкость звуковых эффектов и музыки (в настройках игры, раздел звука): на звуки этого аддона они не влияют."
    L.MOVING_ONLY = "Только когда я бегаю"
    L.MOVING_ONLY_TIP = "Подавать сигнал «остановись», только если после прошлого выстрела вы двигались. Когда вы стоите и стреляете, он не нужен. Если вы остановились чуть раньше сигнала, он всё равно прозвучит.\n\nЭто только про звук, на чёрточку не влияет."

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
    L.LEARN_MESSAGES_TIP = "Строка в чате каждый раз, когда аддон после боя меняет «Сколько стоять» или «За сколько предупреждать».\n\nЕсли выключить, подстройка продолжит работать молча: значения видны на ползунках."

    L.SECTION_MINIMAP = "Миникарта"
    L.MINIMAP_BUTTON = "Кнопка у миникарты"
    L.MINIMAP_BUTTON_TIP = "Кнопка у миникарты: клик открывает эти настройки, правый клик показывает статистику в чате. Аддоны, которые собирают такие кнопки, например Leatrix Plus, её подхватят."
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
