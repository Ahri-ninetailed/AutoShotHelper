local _, ns = ...

local L = {
    -- Chat messages
    HUNTER_ONLY = "this addon works on hunters only.",
    BAR_OFF = "Blizzard's swing bars are turned off, so there is nothing to mark. Turn them on in /ash.",
    BAR_MISSING = "Blizzard's ranged swing bar was not found, so the marks cannot be shown.",
    OPTIONS_FAILED = "could not create the options window: ",
    OPTIONS_UNAVAILABLE = "the options window is unavailable.",
    OPTIONS_COMBAT = "the options window can be opened after the fight.",
    MINIMAP_HINT = "Click: options",
    LEARNED = "stand-still time %d ms → %d ms: this fits your last %d stops better.",

    -- Options: bar
    SECTION_BAR = "Bar",
    BLIZZARD_BAR = "Show Blizzard's swing bars",
    BLIZZARD_BAR_TIP = "The game's own swing bars. The marks of this addon are drawn on the ranged one, so it has to be on.\n\nMove the bar in Edit Mode.",
    ZONE = "Mark when to stand still",
    ZONE_TIP = "An orange part at the end of the ranged bar. Run while the bar has not reached it, stand while it is inside, and the shot will not be late.",
    STAND = "Stand-still time",
    STAND_TIP = "How long the orange part lasts. If your shots come late even though you stop right before it, make it longer.",
    LEARN = "Learn from my shots",
    LEARN_TIP = "After each fight the addon checks your recent stops: how long before the shot you stopped and whether the shot came on time. If they show that a different stand-still time fits you better, it moves the time a little: by at most 50 ms per fight, and only when several stops agree.\n\nOnly stops after running count. A stop does not count if an error, a spell, a stun or a change of attack speed could have delayed the shot. Moving the slider by hand or switching the network delay makes the addon forget the old stops.",
    LATENCY = "Add network delay",
    LATENCY_TIP = "Makes the orange part longer by your current delay to the game server.",
    RANGE = "Warn when the target is out of reach",
    RANGE_TIP = "A thin red strip along the bottom of the ranged bar while Auto Shot cannot reach the target: it is too close or too far.\n\nNo strip: you can shoot.",
    LATE = "Show how late the shot was",
    LATE_TIP = "If a shot comes late, for example because you were still running, a red number above the bar shows for a moment by how much: +0.42 means 0.42 seconds later than it could have been.\n\nNo number: the shot was on time.",
    TIMER_SIZE = "Time text size",
    TIMER_SIZE_TIP = "Size of the seconds shown on the ranged bar.",

    -- Options: sound
    SECTION_SOUND = "Sounds",
    SOUND = "Stop signal before the shot",
    SOUND_TIP = "A sound a little before the orange part begins, so that you have time to stop.",
    SOUND_PICK = "Which sound",
    SOUND_PICK_TIP = "Pick a sound to hear it.",
    VOLUME = "Volume",
    VOLUME_TIP = "Volume of both signals; a signal plays when you move the slider.\n\nThe game never plays a sound louder than its Master volume. To make the signal stand out, lower the game's Sound Effects and Music volume in Options > Audio: this addon's sounds do not depend on them.",
    LEAD = "How early",
    LEAD_TIP = "How long before the orange part the sound plays. A thin line on the bar shows the moment. If you do not manage to stop in time, make it longer.",
    MOVING_ONLY = "Only while moving",
    MOVING_ONLY_TIP = "Play the stop signal only if you are moving at that moment: if you are already standing, there is nothing to stop.",

    -- Options: shot
    SHOT = "Shot signal",
    SHOT_TIP = "A sound at the moment of each automatic shot: you can run again.",

    -- Options: minimap
    SECTION_MINIMAP = "Minimap",
    MINIMAP_BUTTON = "Minimap button",
    MINIMAP_BUTTON_TIP = "A button at the minimap that opens these options. Button collectors such as Leatrix Plus can gather it.",
    COMPARTMENT = "Addon menu at the minimap",
    COMPARTMENT_TIP = "Adds this addon to the game's addon menu next to the minimap.",

    MS = "%d ms",
    PERCENT = "%d%%",

    SOUNDS = {
        coins = "Coins",
        raidWarning = "Raid warning",
        chain = "Chain",
    },
}

if GetLocale() == "ruRU" then
    L.HUNTER_ONLY = "аддон работает только на охотнике."
    L.BAR_OFF = "полосы атаки Blizzard выключены, поэтому отмечать не на чем. Включите их в /ash."
    L.BAR_MISSING = "полоса дальнего боя Blizzard не найдена, поэтому отметок не будет."
    L.OPTIONS_FAILED = "не удалось создать окно настроек: "
    L.OPTIONS_UNAVAILABLE = "окно настроек недоступно."
    L.OPTIONS_COMBAT = "окно настроек можно открыть после боя."
    L.MINIMAP_HINT = "Нажмите: настройки"
    L.LEARNED = "время стояния %d мс → %d мс: так оно лучше подходит к вашим последним остановкам (%d)."

    L.SECTION_BAR = "Полоса"
    L.BLIZZARD_BAR = "Показывать полосы атаки Blizzard"
    L.BLIZZARD_BAR_TIP = "Собственные полосы атаки игры. Аддон рисует отметки на полосе дальнего боя, поэтому она должна быть включена.\n\nПередвинуть полосу можно в режиме редактирования."
    L.ZONE = "Отмечать, когда стоять"
    L.ZONE_TIP = "Оранжевый кусок в конце полосы дальнего боя. Бегите, пока полоса до него не дошла, и стойте, пока она внутри: тогда выстрел не опоздает."
    L.STAND = "Сколько стоять"
    L.STAND_TIP = "Длина оранжевого куска. Если выстрел опаздывает, хотя вы остановились прямо перед ним, увеличьте её."
    L.LEARN = "Подстраивать под мои выстрелы"
    L.LEARN_TIP = "После каждого боя аддон смотрит на ваши последние остановки: за сколько до выстрела вы остановились и вышел ли выстрел вовремя. Если по ним видно, что вам подходит другое время, аддон немного его сдвигает: не больше чем на 50 мс за бой и только если это подтверждают несколько остановок.\n\nСчитаются только остановки после бега. Остановка не считается, если выстрел могли задержать ошибка, заклинание, оглушение или смена скорости атаки. Если сдвинуть ползунок вручную или переключить учёт задержки сети, аддон забудет старые остановки."
    L.LATENCY = "Добавлять задержку сети"
    L.LATENCY_TIP = "Удлиняет оранжевый кусок на вашу текущую задержку до сервера игры."
    L.RANGE = "Предупреждать, если цель вне досягаемости"
    L.RANGE_TIP = "Тонкая красная полоска по низу полосы дальнего боя, пока автострельба не достаёт до цели: она слишком близко или слишком далеко.\n\nПолоски нет: можно стрелять."
    L.LATE = "Показывать опоздание выстрела"
    L.LATE_TIP = "Если выстрел опоздал, например потому что вы ещё бежали, над полосой на мгновение появляется красная цифра, на сколько: +0.42 значит на 0,42 секунды позже, чем мог.\n\nЦифры нет: выстрел вышел вовремя."
    L.TIMER_SIZE = "Размер цифр времени"
    L.TIMER_SIZE_TIP = "Размер секунд на полосе дальнего боя."

    L.SECTION_SOUND = "Звуки"
    L.SOUND = "Сигнал «остановись» перед выстрелом"
    L.SOUND_TIP = "Звук чуть раньше оранжевого куска, чтобы вы успели остановиться."
    L.SOUND_PICK = "Какой звук"
    L.SOUND_PICK_TIP = "Выберите звук, и он сразу прозвучит."
    L.VOLUME = "Громкость"
    L.VOLUME_TIP = "Громкость обоих сигналов; при движении ползунка сигнал проигрывается.\n\nИгра не играет звук громче своей общей громкости. Чтобы сигнал выделялся, убавьте в игре громкость звуковых эффектов и музыки (Options > Audio): на звуки этого аддона они не влияют."
    L.LEAD = "Насколько раньше"
    L.LEAD_TIP = "За сколько до оранжевого куска звучит сигнал. Этот момент отмечен на полосе тонкой линией. Если не успеваете остановиться, увеличьте."
    L.MOVING_ONLY = "Только на бегу"
    L.MOVING_ONLY_TIP = "Подавать сигнал, только если в этот момент вы двигаетесь: если вы уже стоите, останавливаться не нужно."

    L.SHOT = "Сигнал выстрела"
    L.SHOT_TIP = "Звук в момент каждого автоматического выстрела: можно снова бежать."

    L.SECTION_MINIMAP = "Миникарта"
    L.MINIMAP_BUTTON = "Кнопка у миникарты"
    L.MINIMAP_BUTTON_TIP = "Кнопка у миникарты, которая открывает эти настройки. Сборщики кнопок вроде Leatrix Plus могут её собрать."
    L.COMPARTMENT = "Меню аддонов у миникарты"
    L.COMPARTMENT_TIP = "Добавляет этот аддон в игровое меню аддонов рядом с миникартой."

    L.MS = "%d мс"

    L.SOUNDS = {
        coins = "Монеты",
        raidWarning = "Объявление рейду",
        chain = "Цепочка",
    }
end

ns.L = L
