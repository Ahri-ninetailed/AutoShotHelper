import sys, io, os
import lupa.lua51 as lupa
HERE=os.path.dirname(os.path.abspath(__file__))
ADDON=os.path.dirname(HERE)
# The recorder addon is a local test tool, not part of this repository.
PROBE=r'L:\Games\World of Warcraft\_forever_\Interface\AddOns\AutoShotProbe\AutoShotProbe.lua'
def rd(p): return io.open(p,encoding='utf-8').read()
mock=rd(os.path.join(HERE,'mock.lua'))
def world(cls='HUNTER',loc='enUS',pre='',addons=('addon',)):
    L=lupa.LuaRuntime(unpack_returned_tuples=True)
    L.execute(mock); L.execute(rd(os.path.join(HERE,'libmock.lua'))); L.execute(f'T.class="{cls}"; T.locale="{loc}"; AutoShotHelperDB={{standMs=700, leadMs=250, movingOnly=false}}; '+pre)
    load=L.eval('function(src,name,addon,ns) local f,e=loadstring(src,name); if not f then error(e) end; f(addon,ns) end')
    if 'addon' in addons:
        ns=L.table()
        L.globals().NS=ns
        for f in ('Locale.lua','Core.lua','Options.lua','Minimap.lua','Learn.lua','Stats.lua'): load(rd(os.path.join(ADDON,f)),'@'+f,'AutoShotHelper',ns)
        L.execute('fire("ADDON_LOADED","AutoShotHelper")')
    if 'probe' in addons:
        load(rd(PROBE),'@Probe','AutoShotProbe',L.table())
        L.execute('fire("ADDON_LOADED","AutoShotProbe")')
    L.execute('fire("PLAYER_LOGIN")')
    return L
tests=0
def check(L,expr,what):
    global tests; tests+=1
    r=L.eval(expr)
    if r is not True: print('FAIL',what,'->',r, '|', expr); sys.exit(1)

L=world()
check(L,'T.registered==true and #T.prints==0','loads quietly, options registered')
for r in L.eval('T.rows').values(): print('  ',' | '.join(str(x) for x in r.values()))
L.execute('zone,zl,cl=T.bar.textures[1],T.bar.textures[2],T.bar.textures[3]; for _,f in ipairs(T.frames) do if f.parent==SwingTimerRangedFrame then rf=f end end; strip=rf.textures[1]')
check(L,'not zone.shown and not cl.shown and not strip.shown','nothing drawn at start')
L.execute('fire("START_AUTOREPEAT_SPELL"); t0=T.now; fire("PLAYER_SWING",2.0,2)')
check(L,'zone.shown and math.abs(zone.width-200*0.75/2)<1e-6','zone = 700+50 ms')
check(L,'cl.shown and math.abs(cl.points[1][4]-200*(1-1.0/2))<1e-6','signal line at 1000 ms before')
L.execute('step(0.9)'); check(L,'#T.sounds==0','silent early')
L.execute('step(0.2)'); check(L,'#T.sounds==1 and T.sounds[1].kit==1212 and T.sounds[1].vol==1 and T.sounds[1].ch=="Master" and math.abs(T.sounds[1].at-(t0+1.0))<0.02','signal 1.0 s before the shot')
L.execute('step(1)'); check(L,'#T.sounds==1 and zone.shown and not cl.shown','bar ended, no shot yet: zone stays, signal line goes')
L.execute('step(1.35)'); check(L,'zone.shown','still waiting 1.45 s after the bar ended')
L.execute('step(0.1)'); check(L,'#T.sounds==1 and not zone.shown','gone 1.5 s after the bar ended, one signal')
L.execute('fire("PLAYER_SWING",1.5,0); fire("PLAYER_SWING",1.5,1); step(1.6)'); check(L,'#T.sounds==1 and not zone.shown','melee ignored')
L.execute('fire("STOP_AUTOREPEAT_SPELL"); fire("PLAYER_SWING",2,2); step(2.1)'); check(L,'#T.sounds==1','silent with Auto Shot off')
L.execute('fire("START_AUTOREPEAT_SPELL"); T.settings.AutoShotHelper_movingOnly:SetValue(true); fire("PLAYER_SWING",2,2); step(2.1)'); check(L,'#T.sounds==1','moving only: standing is silent')
L.execute('fire("PLAYER_STARTED_MOVING"); fire("PLAYER_SWING",2,2); step(2.1)'); check(L,'#T.sounds==2','moving only: moving sounds')
L.execute('T.settings.AutoShotHelper_volume:SetValue(40); T.settings.AutoShotHelper_volume:SetValue(35); step(0.5)'); check(L,'#T.sounds==3 and T.sounds[3].vol==0.35','volume preview once, 0.35')
L.execute('T.settings.AutoShotHelper_soundKit:SetValue(8959); step(0.5)'); check(L,'#T.sounds==4 and T.sounds[4].kit==8959','pick plays the sound')
L.execute('T.settings.AutoShotHelper_volume:SetValue(100); step(0.5)'); check(L,'#T.sounds==5 and T.sounds[5].vol==1','100 %: one copy at full volume')
L.execute('T.settings.AutoShotHelper_volume:SetValue(35); step(0.5)')
L.execute('T.settings.AutoShotHelper_shotSound:SetValue(true); T.settings.AutoShotHelper_shotKit:SetValue(120); step(.5); fire("PLAYER_SWING",2,2)'); check(L,'T.sounds[#T.sounds].kit==120 and T.sounds[#T.sounds].at==T.now','shot sound')
L.execute('T.settings.AutoShotHelper_standMs:SetValue(1000)'); check(L,'math.abs(zone.width-200*1.05/2)<1e-6','live zone change')
L.execute('T.settings.AutoShotHelper_addLatency:SetValue(false)'); check(L,'math.abs(zone.width-100)<1e-6','latency off')
L.execute('T.bar.width=300; step(0.02)'); check(L,'math.abs(zone.width-150)<1e-6','bar resized')
L.execute('T.callbacks["EditMode.Enter"](); step(0.02)'); check(L,'not zone.shown','hidden in Edit Mode')
L.execute('T.callbacks["EditMode.Exit"](); step(0.02)'); check(L,'zone.shown','back after Edit Mode')
L.execute('fire("WEAPON_SLOT_CHANGED")'); check(L,'not zone.shown','hidden after weapon change')
L.execute('T.settings.AutoShotHelper_zone:SetValue(false); fire("PLAYER_SWING",2,2); step(0.1)'); check(L,'not zone.shown and cl.shown','zone off: the line stays'); L.execute('n=#T.sounds; step(2)'); check(L,'#T.sounds==n+1','sound works with zone off')
L.execute('T.settings.AutoShotHelper_zone:SetValue(true); fire("PLAYER_SWING",0.5,2); step(0.6)'); check(L,'true','swing shorter than the zone')
for d,r,shown in ((6,'false',True),(20,'true',False),(50,'false',True),(3,'false',True),(20,'true',False)):
    L.execute(f'T.target=1; T.dist={d}; T.inRange={r}; step(0.1)'); check(L,('strip.shown and strip.color[1]==1 and strip.color[2]==0.2' if shown else 'not strip.shown'),f'range {d} yd')
L.execute('T.inRange=false; T.callbacks["EditMode.Enter"](); step(.1)'); check(L,'not strip.shown','no strip in Edit Mode'); L.execute('T.callbacks["EditMode.Exit"](); step(.1)'); check(L,'strip.shown','strip back')
L.execute('T.inRange=nil; step(0.1)'); check(L,'not strip.shown','dead/friendly target')
# the swing timer has no answer for some targets; Auto Shot's own range then decides
L.execute('T.inRange=nil; T.spellInRange=false; step(0.1)'); check(L,'strip.shown','no swing answer, Auto Shot out of range: strip')
L.execute('T.spellInRange=true; step(0.1)'); check(L,'not strip.shown','no swing answer, Auto Shot in range: no strip')
L.execute('T.spellInRange=false; T.dead=true; step(0.1)'); check(L,'not strip.shown','dead target: no strip')
L.execute('T.dead=false; T.hostile=false; step(0.1)'); check(L,'not strip.shown','friendly target: no strip')
L.execute('T.hostile=nil; T.inRange=true; step(0.1)'); check(L,'not strip.shown','the swing timer answers: it decides')
L.execute('T.inRange=false; T.spellInRange=true; step(0.1)'); check(L,'strip.shown','the swing timer says out of reach: strip, whatever the spell says')
L.execute('T.inRange=nil; T.spellInRange=nil; step(0.1)')
L.execute('T.inRange=false; step(.1)'); check(L,'strip.shown','out of reach again'); L.execute('T.settings.AutoShotHelper_range:SetValue(false); step(0.1)'); check(L,'not strip.shown','range off')
L.execute('T.settings.AutoShotHelper_timerSize:SetValue(16)'); check(L,'T.label.font[2]==16','text size'); L.execute('T.settings.AutoShotHelper_timerSize:SetValue(10)'); check(L,'T.label.font[2]==10','text size back')
check(L,'T.settings.AutoShotHelper_blizzardBars==nil','no checkbox for the game\'s own bars')
L.execute('SlashCmdList.AUTOSHOTHELPER("")'); check(L,'T.opened==77','slash opens options')
L.execute('issecretvalue=function(v) return v==999 end; fire("PLAYER_SWING",999,2); step(.1)'); check(L,'not zone.shown','hidden duration')
L=world(cls='PRIEST'); check(L,'not T.registered and #T.prints==0 and T.bar.textures==nil','other class: nothing'); L.execute('SlashCmdList.AUTOSHOTHELPER("")'); check(L,'#T.prints==1','other class: message')
L=world(pre='T.cvar=false'); check(L,'#T.prints==1 and T.prints[1]:find("turned off")~=nil and T.prints[1]:find("Advanced Options")~=nil','bars off message')
L=world(pre='T.cvar=false; AutoShotHelperDB={barOffSaid=true}'); check(L,'#T.prints==0','bars off: said only once')
L=world(pre='AutoShotHelperDB={barOffSaid=true}'); check(L,'#T.prints==0 and AutoShotHelperDB.barOffSaid==nil','bars on again: will be said again next time')
L=world(pre='T.cvar=false; AutoShotHelperDB={zone=false, range=false, lateText=false}'); check(L,'#T.prints==0','bars off but no marks wanted: silent')
L=world(pre='function SwingTimerRangedFrame:GetStatusBar() error("boom") end'); check(L,'#T.prints==1 and T.prints[1]:find("boom")~=nil','bar unusable: one message')
L.execute('fire("ADDON_LOADED","Blizzard_SwingTimer"); fire("START_AUTOREPEAT_SPELL"); fire("PLAYER_SWING",2,2); step(2.1)'); check(L,'#T.prints==1 and #T.sounds==1','no second try, sound still works')
L=world(pre='SwingTimerRangedFrame=nil'); check(L,'#T.prints==1 and T.prints[1]:find("not found")~=nil','no bar'); L.execute('fire("START_AUTOREPEAT_SPELL"); fire("PLAYER_SWING",2,2); step(2.1)'); check(L,'#T.sounds==1','sound works without the bar')
L=world(pre='AutoShotHelperDB={standMs=650, sound="bad", volume=20}'); check(L,'NS.db.standMs==650 and NS.db.sound==true and NS.db.volume==20 and NS.db.version==1','saved settings kept, broken repaired')
L=world(pre='AutoShotHelperDB={version=2, soundKit=3175, shotKit=120, volume=100}'); check(L,'NS.db.soundKit==1212 and NS.db.shotKit==120','removed sound falls back to the default (chain), kept sound stays')
L=world(pre='AutoShotHelperDB={version=2, volume=500}'); check(L,'NS.db.volume==100','volume above 100 % from v0.3/0.4 clamped to 100')

L=world(pre='AutoShotHelperDB=nil'); check(L,'NS.db.standMs==600 and NS.DEFAULTS.standMs==600','new player starts at 600 ms')
check(L,'NS.db.leadMs==350 and NS.db.movingOnly==true and NS.db.soundKit==1212 and NS.db.shotSound==false','new player: 350 ms before the zone, the stop signal only when running, chain')
check(L,'#T.prints==1 and T.prints[1]:find("stand still while the bar is in the orange zone")~=nil and T.prints[1]:find("/ash")~=nil','first run: one welcome line')
L2=world(pre='AutoShotHelperDB={}'); check(L2,'#T.prints==0','settings already saved (next login, or a 1.0.0 player): no welcome')
# ---- options that depend on a checkbox
L=world()
check(L,'(function() for _,i in pairs(T.inits) do if i.parent or i.predicate then return false end end return true end)()','no Blizzard parent link anywhere (it taints the settings search)')
check(L,'T.inits.AutoShotHelper_sound.template=="SettingsCheckboxDropdownControlTemplate" and T.inits.AutoShotHelper_soundKit==T.inits.AutoShotHelper_sound and T.inits.AutoShotHelper_sound.found=="Chain"','stop signal: checkbox with its sound list')
check(L,'T.inits.AutoShotHelper_shotSound.template=="SettingsCheckboxDropdownControlTemplate" and T.inits.AutoShotHelper_shotKit==T.inits.AutoShotHelper_shotSound and T.inits.AutoShotHelper_shotSound.found=="Chain"','shot signal: checkbox with its sound list')
check(L,'T.inits.AutoShotHelper_stopLine.template==nil and NS.DEFAULTS.stopLine==true','thin line: a plain checkbox of its own, on by default')
FORSTOP='(function(d,i) return d.indented==i and #d.follows==2 and d.follows[1]==T.settings.AutoShotHelper_stopLine and d.follows[2]==T.settings.AutoShotHelper_sound end)(T.inits.AutoShotHelper_%s.data,%s)'
check(L,'T.inits.AutoShotHelper_leadMs.template=="AutoShotHelperChildSliderTemplate" and '+FORSTOP%('leadMs','false'),'how early to warn: our slider row for the line and the stop signal')
check(L,'T.inits.AutoShotHelper_learnLead.template=="AutoShotHelperChildCheckboxTemplate" and '+FORSTOP%('learnLead','true'),'fit to my reaction: our checkbox row for both, indented under it')
for k in ('learn','addLatency'): check(L,'(function(i) return i.template=="AutoShotHelperChildCheckboxTemplate" and i.data.indented==true and #i.data.follows==0 and i.data.usable()==true end)(T.inits.AutoShotHelper_%s)'%k,k+': indented under the stand-still time, always usable')
L.execute('order="" for _,r in ipairs(T.rows) do order=order..tostring(r[2]).."|" end')
check(L,'order:find("Bar|Orange zone: stand still|Turn red if I am still running|Thin line: time to stop|Red strip: out of reach|Red number: late shot|Time text size|When to stop|Stand-still time|Fit to my shots|Add network delay|How early to warn|Fit to my reaction|Sounds|Volume|Stop signal|Only when I run|Shot signal|Only when I run|",1,true)==1','the rows in order: what you see, when, what you hear')
check(L,'T.inits.AutoShotHelper_movingOnly.template=="AutoShotHelperChildCheckboxTemplate" and T.inits.AutoShotHelper_movingOnly.data.follows[1]==T.settings.AutoShotHelper_sound and T.inits.AutoShotHelper_movingOnly.data.indented==true','only when I run: our checkbox row under the stop signal')
L.execute('row=newRow("AutoShotHelperChildCheckboxTemplate"); row:Init(T.inits.AutoShotHelper_movingOnly)')
check(L,'row.Text.text=="Only when I run" and row.Checkbox.checked==false and row.Checkbox.enabled==true and row.Text.textColor[1]==1 and row.desaturated==0 and row.Text.fontObject=="GameFontNormalSmall" and row.Text.points[1][4]==15+37','checkbox row under a checkbox: label indented and small, value, enabled')
L.execute('row.Tooltip.tooltipFunc()'); check(L,'T.tooltip[1]=="Only when I run" and T.tooltip[2]:find("moved since the previous shot")~=nil','checkbox row: tooltip')
L.execute('row.Checkbox:Click()'); check(L,'NS.db.movingOnly==true and T.uiSounds==1','click saves the value')
L.execute('row.Tooltip.scripts.OnMouseUp()'); check(L,'NS.db.movingOnly==false and row.Checkbox.checked==false','click on the label toggles it')
L.execute('T.settings.AutoShotHelper_sound:SetValue(false)'); check(L,'row.Checkbox.enabled==false and row.Text.textColor[1]==0.5 and row.desaturated==1','greyed out while the stop signal is off')
L.execute('row.Tooltip.scripts.OnMouseUp()'); check(L,'NS.db.movingOnly==false','greyed: the label does nothing')
L.execute('T.settings.AutoShotHelper_sound:SetValue(true); T.settings.AutoShotHelper_movingOnly:SetValue(true)'); check(L,'row.Checkbox.enabled==true and row.Checkbox.checked==true','follows the checkbox above and changes from elsewhere')
L.execute('row:Release(); T.settings.AutoShotHelper_movingOnly:SetValue(false)'); check(L,'row.Checkbox.checked==true and row.data==nil','released: follows nothing')
L.execute('row:Init(T.inits.AutoShotHelper_movingOnly)'); check(L,'row.Checkbox.checked==false','reused frame shows the current value')
L.execute('srow=newRow("AutoShotHelperChildSliderTemplate"); srow:Init(T.inits.AutoShotHelper_leadMs)')
check(L,'srow.Text.text=="How early to warn" and srow.Text.fontObject=="GameFontNormal" and srow.Text.points[1][4]==37 and srow.SliderWithSteppers.Slider.value==250 and srow.SliderWithSteppers.label=="250 ms" and srow.SliderWithSteppers.lo==0 and srow.SliderWithSteppers.hi==1000 and srow.SliderWithSteppers.enabled==true','slider row: label, value, range')
L.execute('srow.SliderWithSteppers:Drag(400)'); check(L,'NS.db.leadMs==400','dragging saves the value')
L.execute('T.settings.AutoShotHelper_leadMs:SetValue(300)'); check(L,'srow.SliderWithSteppers.Slider.value==300 and NS.db.leadMs==300','change from elsewhere moves the slider, no loop')
L.execute('T.settings.AutoShotHelper_sound:SetValue(false)'); check(L,'srow.SliderWithSteppers.enabled==true','the stop signal off: the line still uses it')
L.execute('T.settings.AutoShotHelper_stopLine:SetValue(false)'); check(L,'srow.SliderWithSteppers.enabled==false and srow.Text.textColor[1]==0.5','both off: greyed out')
L.execute('T.settings.AutoShotHelper_sound:SetValue(true)'); check(L,'srow.SliderWithSteppers.enabled==true','the sound alone: enabled again')
L.execute('T.settings.AutoShotHelper_sound:SetValue(false); T.settings.AutoShotHelper_stopLine:SetValue(true); T.settings.AutoShotHelper_zone:SetValue(false)'); check(L,'srow.SliderWithSteppers.enabled==true','the zone off: the line still uses it')
L.execute('T.settings.AutoShotHelper_zone:SetValue(true); T.settings.AutoShotHelper_sound:SetValue(true)'); check(L,'srow.SliderWithSteppers.enabled==true','all on again')
L.execute('srow:Release(); T.settings.AutoShotHelper_leadMs:SetValue(500)'); check(L,'srow.SliderWithSteppers.Slider.value==300 and NS.db.leadMs==500','released: follows nothing')
L.execute('T.settings.AutoShotHelper_leadMs:SetValue(250)')
# the list gives the same frame to different rows: label and indent must follow
L.execute('frow=newRow("AutoShotHelperChildSliderTemplate"); frow:Init(T.inits.AutoShotHelper_statsEvery)'); check(L,'frow.Text.fontObject=="GameFontNormalSmall" and frow.Text.points[1][4]==52 and frow.Text.textColor[1]==0.5','one frame: "How often", indented, grey')
L.execute('frow:Release(); frow:Init(T.inits.AutoShotHelper_leadMs)'); check(L,'frow.Text.fontObject=="GameFontNormal" and frow.Text.points[1][4]==37 and frow.Text.textColor[1]==1 and frow.Text.text=="How early to warn"','then "How early to warn": not indented, usable')
L.execute('frow:Release(); frow:Init(T.inits.AutoShotHelper_statsEvery)'); check(L,'frow.Text.fontObject=="GameFontNormalSmall" and frow.Text.points[1][4]==52 and frow.Text.textColor[1]==0.5','and back'); L.execute('frow:Release()')
L.execute('lrow=newRow("AutoShotHelperChildCheckboxTemplate"); lrow:Init(T.inits.AutoShotHelper_addLatency); NS.db.samples={{ms=600,late=false}}; lrow.Checkbox:Click()'); check(L,'lrow.Text.text=="Add network delay" and lrow.Checkbox.enabled==true and NS.db.addLatency==false and #NS.db.samples==0','network delay in our row: a click saves it and forgets the old stops')
L.execute('T.settings.AutoShotHelper_addLatency:SetValue(true)'); check(L,'lrow.Checkbox.checked==true','and it follows Defaults')
L.execute('T.settings.AutoShotHelper_sound:SetValue(false); T.settings.AutoShotHelper_shotSound:SetValue(true); step(0.5)')
L.execute('n=#T.sounds; T.settings.AutoShotHelper_volume:SetValue(60); step(0.5)'); check(L,'#T.sounds==n+1 and T.sounds[#T.sounds].kit==1212','volume preview plays the shot signal when the stop signal is off')
# ---- lines stay visible on a small bar
L=world(); L.execute('zone,zl,cl=T.bar.textures[1],T.bar.textures[2],T.bar.textures[3]; for _,f in ipairs(T.frames) do if f.parent==SwingTimerRangedFrame then rf=f end end; strip=rf.textures[1]; px=768/1080')
check(L,'math.abs(cl.width-2*px)<1e-9 and math.abs(zl.width-3*px)<1e-9 and math.abs(strip.height-4*px)<1e-9','full size: lines in whole pixels, signal line 2 px')
L.execute('T.scale=0.5; T.callbacks["EditMode.Enter"](); T.callbacks["EditMode.Exit"]()')
check(L,'math.abs(strip.height-2*px/0.5)<1e-9','Edit Mode exit resizes the strip')
L.execute('fire("PLAYER_SWING",2,2)')
check(L,'math.abs(cl.width-2*px/0.5)<1e-9 and math.abs(zl.width-2*px/0.5)<1e-9 and cl.shown','half size: both lines still 2 px')
L.execute('T.scale=0.3; fire("PLAYER_SWING",2,2)'); check(L,'math.abs(cl.width*0.3/px-2)<1e-9','tiny bar: 2 px')
L.execute('T.scale=2; fire("PLAYER_SWING",2,2)'); check(L,'math.abs(cl.width*2/px-3)<1e-9 and math.abs(zl.width*2/px-6)<1e-9','big bar: lines grow with it')
# the range strip keeps its share of a low bar (Edit Mode height)
L=world(); L.execute('for _,f in ipairs(T.frames) do if f.parent==SwingTimerRangedFrame then rf=f end end; strip=rf.textures[1]; px=768/1080; T.bar.height=22; T.callbacks["EditMode.Enter"](); T.callbacks["EditMode.Exit"]()')
check(L,'math.abs(strip.height-4*px)<1e-9','standard height: strip unchanged, 3 units')
L.execute('T.bar.height=7; T.callbacks["EditMode.Enter"](); T.callbacks["EditMode.Exit"]()'); check(L,'math.abs(strip.height-2*px)<1e-9','lowest bar: strip is two pixels')
L.execute('T.bar.height=13; fire("PLAYER_SWING",2,2)'); check(L,'math.abs(strip.height-2*px)<1e-9','classic height: two pixels')
L.execute('T.bar.height=52; fire("PLAYER_SWING",2,2)'); check(L,'math.abs(strip.height-4*px)<1e-9','tall bar: never thicker than 3 units')
L.execute('T.target=true; T.inRange=false; T.bar.height=7; rf.scripts.OnUpdate(rf,0.1)'); check(L,'strip.shown and math.abs(strip.height-2*px)<1e-9','height changed while out of reach: resized when shown')
# ---- how late the shot was
FIND = 'for _,f in ipairs(T.frames) do if f.parent==SwingTimerRangedFrame then rf=f end end; late=rf.fontStrings[1]'
L=world(); L.execute(FIND)
check(L,'late~=nil and not late.shown','late number hidden at start')
L.execute('fire("START_AUTOREPEAT_SPELL"); step(3); fire("PLAYER_SWING",2,2)'); check(L,'not late.shown','first shot after Auto Shot on: no number')
L.execute('step(2.42); fire("PLAYER_SWING",2,2)'); check(L,'late.shown and late.text=="+0.42" and late.font[2]==12 and late.font[3]=="OUTLINE" and late.textColor[1]==1','late shot: +0.42 above the bar')
L.execute('step(1.4)'); check(L,'late.shown','still shown after 1.4 s')
L.execute('step(0.2)'); check(L,'not late.shown','gone after 1.5 s')
L.execute('step(0.45); fire("PLAYER_SWING",2,2)'); check(L,'not late.shown','on time (+0.05): no number')
L.execute('step(2.1); fire("PLAYER_SWING",2,2)'); check(L,'not late.shown','+0.10: no number')
L.execute('step(5); fire("PLAYER_SWING",2,2)'); check(L,'not late.shown','3 s late (other cause): no number')
L.execute('fire("PLAYER_SWING",0.5,2); step(0.8); fire("PLAYER_SWING",0.5,2)'); check(L,'late.shown and late.text=="+0.30"','first number')
L.execute('step(0.9); fire("PLAYER_SWING",0.5,2)'); check(L,'late.shown and late.text=="+0.40"','second number replaces it')
L.execute('step(0.7)'); check(L,'late.shown and late.text=="+0.40"','the first number\'s timer does not hide the second')
L.execute('step(0.9)'); check(L,'not late.shown','second hidden on its own time')
L.execute('fire("PLAYER_SWING",2,2); step(2.6); fire("PLAYER_SWING",2,2)'); check(L,'late.shown and late.text=="+0.60"','shown again')
L.execute('step(1.6); fire("PLAYER_SWING",2,2); step(2.4); fire("PLAYER_SWING",1.6,2)'); check(L,'not late.shown','attack speed changed half-way: no number')
L.execute('step(2.0); fire("PLAYER_SWING",1.6,2)'); check(L,'late.shown and late.text=="+0.40"','same speed again: shown')
L.execute('T.callbacks["EditMode.Enter"]()'); check(L,'not late.shown','Edit Mode hides it'); L.execute('T.callbacks["EditMode.Exit"]()')
L.execute('step(2.5); T.callbacks["EditMode.Enter"](); fire("PLAYER_SWING",2,2)'); check(L,'not late.shown','not shown in Edit Mode'); L.execute('T.callbacks["EditMode.Exit"]()')
L.execute('step(2); fire("WEAPON_SLOT_CHANGED"); step(0.5); fire("PLAYER_SWING",2,2)'); check(L,'not late.shown','weapon changed: no number')
L.execute('T.settings.AutoShotHelper_lateText:SetValue(false); step(2.5); fire("PLAYER_SWING",2,2)'); check(L,'not late.shown','option off')
L.execute('T.settings.AutoShotHelper_lateText:SetValue(true); T.settings.AutoShotHelper_timerSize:SetValue(16); step(2.5); fire("PLAYER_SWING",2,2)'); check(L,'late.shown and late.font[2]==18','follows the time text size')
L.execute('fire("STOP_AUTOREPEAT_SPELL"); step(2.5); fire("PLAYER_SWING",2,2)'); check(L,'late.text=="+0.50"','Auto Shot off: no new number')
# "only when I run": any movement since the last shot counts
L=world(); L.execute('fire("START_AUTOREPEAT_SPELL"); T.settings.AutoShotHelper_movingOnly:SetValue(true); fire("PLAYER_SWING",2,2); step(1.95)'); check(L,'#T.sounds==0','only when I run: stood the whole swing, silent')
L.execute('fire("PLAYER_SWING",2,2); step(0.1); fire("PLAYER_STARTED_MOVING"); step(0.3); fire("PLAYER_STOPPED_MOVING"); step(1.55)'); check(L,'#T.sounds==1','ran and stopped before the signal: still plays')
L.execute('fire("PLAYER_SWING",2,2); step(1.95)'); check(L,'#T.sounds==1','next swing standing: silent again')
L=world(); L.execute('fire("START_AUTOREPEAT_SPELL"); NS.db.sound=false; T.settings.AutoShotHelper_shotSound:SetValue(true); T.settings.AutoShotHelper_shotMovingOnly:SetValue(true); n=#T.sounds; fire("PLAYER_SWING",2,2); step(2); fire("PLAYER_SWING",2,2)')
check(L,'#T.sounds==n','shot signal only when I run: standing, silent')
L.execute('step(0.2); fire("PLAYER_STARTED_MOVING"); step(0.5); fire("PLAYER_STOPPED_MOVING"); step(1.3); fire("PLAYER_SWING",2,2)'); check(L,'#T.sounds==n+1 and T.sounds[#T.sounds].kit==1212','ran before the shot: plays')
L.execute('step(2); fire("PLAYER_SWING",2,2)'); check(L,'#T.sounds==n+1','stood again: silent')
L.execute('T.settings.AutoShotHelper_shotMovingOnly:SetValue(false); step(2); fire("PLAYER_SWING",2,2)'); check(L,'#T.sounds==n+2','turned off: every shot')
check(L,'T.inits.AutoShotHelper_shotMovingOnly.template=="AutoShotHelperChildCheckboxTemplate" and T.inits.AutoShotHelper_shotMovingOnly.data.follows[1]==T.settings.AutoShotHelper_shotSound and T.inits.AutoShotHelper_shotMovingOnly.data.indented==true and NS.DEFAULTS.shotMovingOnly==false','its row sits under the shot signal, off by default')
# statistics
L=world(); L.execute('NS.ShowStats()'); check(L,'T.prints[#T.prints]:find("no shots since you logged in")~=nil','statistics: no shots yet')
L.execute('fire("START_AUTOREPEAT_SPELL"); fire("PLAYER_SWING",2,2)')
L.execute('step(2.02); fire("PLAYER_SWING",2,2)')
L.execute('step(2.2); fire("PLAYER_SWING",2,2)')
L.execute('step(0.3); fire("PLAYER_STARTED_MOVING"); step(1.0); fire("PLAYER_STOPPED_MOVING"); step(0.72); fire("PLAYER_SWING",2,2)')
L.execute('for i=1,2 do step(0.3); fire("PLAYER_STARTED_MOVING"); step(1.5); fire("PLAYER_STOPPED_MOVING"); step(0.7); fire("PLAYER_SWING",2,2) end')
check(L,'NS.db.stats.shots==5 and NS.db.stats.ran==3 and NS.db.stats.ranLate==2 and math.abs(NS.db.stats.ranLost-1.0)<0.03 and NS.db.stats.stoodLate==1 and math.abs(NS.db.stats.stoodLost-0.2)<0.02','counts the shots, the running and the red numbers (the first shot has nothing to compare with)')
L.execute('n=#T.prints; T.dbicon.broker.OnClick(nil,"RightButton")')
check(L,'#T.prints==n+3 and T.prints[n+1]:find("since you logged in %(%d%d:%d%d%): 5 shots")~=nil','right-click on the minimap button shows them')
check(L,'T.prints[n+2]:find("After running: 3 shots, 2 of them late, 1.0 s lost ≈ 0.5 shots %(17%%%)")~=nil','running: late shots, time lost, share of shots')
check(L,'T.prints[n+3]:find("Without running: 2 shots, 1 of them late, 0.2 s lost")~=nil','standing: late shots and time lost')
L.execute('NS.db.reactions={300,320,340,360,400}; n=#T.prints; SlashCmdList.AUTOSHOTHELPER(" Stats ")')
check(L,'#T.prints==n+4 and T.prints[n+4]:find("stop 0.34 s after the thin line or the stop signal %(stops right at that moment or before it do not count%); it is now 250 ms before the orange zone")~=nil','/ash stats, with the usual reaction once there are 5 stops')
L.execute('T.opened=nil; SlashCmdList.AUTOSHOTHELPER("")'); check(L,'T.opened==77','/ash alone still opens the options')
L2=world(); L2.execute('NS.ShowStats=nil; SlashCmdList.AUTOSHOTHELPER("stats"); T.dbicon.broker.OnClick(nil,"RightButton"); T.buttons["Running and late shots"]()'); check(L2,'#T.prints==3 and T.prints[3]:find("full restart of the game")~=nil','updated without a restart: a message, not an error')
L.execute('n=#T.prints; T.buttons["Running and late shots"]()'); check(L,'#T.prints==n+4','the button in the options shows them')
L.execute('NS.db.learnLead=false; n=#T.prints; NS.ShowStats(); NS.db.learnLead=true'); check(L,'#T.prints==n+3','"Fit to my reaction" off: no reaction line, the saved reactions would be old')
L.execute('fire("PLAYER_ENTERING_WORLD", false, true)'); check(L,'NS.db.stats.shots==5','/reload keeps them')
L.execute('fire("PLAYER_ENTERING_WORLD", true, false)'); check(L,'NS.db.stats.shots==0','a new login starts over')
L.execute('NS.db.stats="x"; NS.ShowStats()'); check(L,'type(NS.db.stats)=="table" and T.prints[#T.prints]:find("no shots")~=nil','bad saved statistics fixed')
R=world(loc='ruRU'); R.execute('NS.db.stats={since=0, shots=4, ran=2, ranLate=1, ranLost=0.5, ranLostShots=0.26, stoodLate=0, stoodLost=0}; NS.ShowStats()')
check(R,'T.prints[#T.prints-1]:find("потеряно 0,5 с ≈ 0,3 выстрела %(13%%%)")~=nil','Russian: decimal comma')
check(R,'T.prints[#T.prints-2]:find("%): 4 выстрела%.$")~=nil and T.prints[#T.prints-1]:find("После бега: 2 выстрела,")~=nil and T.prints[#T.prints]:find("Без бега: 2 выстрела,")~=nil','Russian: shots counted with the right word')
check(R,'NS.L.SHOTS(1)=="1 выстрел" and NS.L.SHOTS(3)=="3 выстрела" and NS.L.SHOTS(5)=="5 выстрелов" and NS.L.SHOTS(11)=="11 выстрелов" and NS.L.SHOTS(12)=="12 выстрелов" and NS.L.SHOTS(21)=="21 выстрел" and NS.L.SHOTS(22)=="22 выстрела" and NS.L.SHOTS(111)=="111 выстрелов" and NS.L.SHOTS(0)=="0 выстрелов"','Russian plurals')
L1=world(); L1.execute('NS.db.stats={since=0, shots=1, ran=1, ranLate=1, ranLost=0.5, ranLostShots=0.25, stoodLate=0, stoodLost=0}; NS.ShowStats()')
check(L1,'T.prints[#T.prints-2]:find("%): 1 shot%.$")~=nil and T.prints[#T.prints-1]:find("After running: 1 shot, 1 of them late")~=nil and T.prints[#T.prints]:find("Without running: 0 shots,")~=nil','English: 1 shot, 0 shots')
# chat: learning messages and the statistics every few fights
L=world(); check(L,'NS.db.learnMessages==true and NS.db.statsReport==false and NS.db.statsEvery==20','chat defaults: learning reported, no statistics after fights, every 20')
check(L,'T.inits.AutoShotHelper_statsEvery.template=="AutoShotHelperChildSliderTemplate" and T.inits.AutoShotHelper_statsEvery.data.follows[1]==T.settings.AutoShotHelper_statsReport and T.inits.AutoShotHelper_statsEvery.data.indented==true','how often: our slider row under its checkbox')
L1=world(pre='AutoShotHelperDB={statsEvery=200}'); check(L1,'NS.db.statsEvery==50','bad saved interval fixed')
FIGHT = """
function fight(shots, ran)
  fire("PLAYER_REGEN_DISABLED")
  for i = 1, shots do
    if ran then step(0.3); fire("PLAYER_STARTED_MOVING"); step(1.5); fire("PLAYER_STOPPED_MOVING"); step(0.7) else step(2.02) end
    fire("PLAYER_SWING", 2, 2)
  end
  fire("PLAYER_REGEN_ENABLED")
end
"""
L=world(); L.execute(FIGHT); L.execute('fire("START_AUTOREPEAT_SPELL"); fire("PLAYER_SWING",2,2); T.settings.AutoShotHelper_statsReport:SetValue(true); T.settings.AutoShotHelper_statsEvery:SetValue(5); n=#T.prints')
L.execute('for i=1,4 do fight(2) end; fire("PLAYER_REGEN_DISABLED"); fire("PLAYER_REGEN_ENABLED")'); check(L,'#T.prints==n and NS.db.statsPeriod.fights==4','4 fights with shots and one without: nothing yet')
L.execute('fight(2, true)'); check(L,'#T.prints==n+3 and T.prints[n+1]:find("last 5 fights: 10 shots")~=nil and T.prints[n+2]:find("After running: 2 shots, 2 of them late")~=nil','5th fight with shots: the statistics for those 5 fights')
check(L,'NS.db.statsPeriod.fights==0 and NS.db.statsPeriod.shots==0 and NS.db.stats.shots==10','then that count starts over; the count since login goes on')
L.execute('T.settings.AutoShotHelper_statsReport:SetValue(false); n=#T.prints; for i=1,5 do fight(1) end'); check(L,'#T.prints==n and NS.db.statsPeriod.fights==0','report off: silent, the count still starts over')
L.execute('T.settings.AutoShotHelper_statsReport:SetValue(true); fight(1); fight(1); T.settings.AutoShotHelper_statsEvery:SetValue(10)'); check(L,'NS.db.statsPeriod.fights==0','changing how often starts the count over')
L.execute('fire("PLAYER_REGEN_DISABLED"); step(2.02); fire("PLAYER_SWING",2,2); T.settings.AutoShotHelper_statsEvery:SetValue(5); step(2.02); fire("PLAYER_SWING",2,2); fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.statsPeriod.fights==1 and NS.db.statsPeriod.shots==1','changed during a fight: that fight still counts, with the shots after the change')
PERIOD = 'AutoShotHelperDB.statsPeriod={shots=3, fights=0, ran=0, ranLate=0, ranLost=0, ranLostShots=0, stoodLate=0, stoodLost=0, fightStart=2}; '
L=world(pre=PERIOD+'T.combat=true'); L.execute('fire("PLAYER_ENTERING_WORLD", false, true)'); check(L,'NS.db.statsPeriod.fightStart==2 and NS.db.statsPeriod.fights==0','/reload in a fight: the fight goes on')
L.execute('fire("START_AUTOREPEAT_SPELL"); fire("PLAYER_SWING",2,2); step(2.02); fire("PLAYER_SWING",2,2); T.combat=false; fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.statsPeriod.fights==1 and NS.db.statsPeriod.shots==4 and NS.db.statsPeriod.fightStart==nil','then it counts, with its shots from before the /reload')
L=world(pre=PERIOD); L.execute('fire("PLAYER_ENTERING_WORLD", false, true)'); check(L,'NS.db.statsPeriod.fights==1 and NS.db.statsPeriod.fightStart==nil','the fight ended during the /reload: counted then')
# ---- learning the stand-still time
CYCLE = """
function cycle(lead, late, opts)
  opts = opts or {}
  step(0.2); T.speed = 7; fire("PLAYER_STARTED_MOVING")
  step(2.05 - 0.2 - lead); T.speed = 0; fire("PLAYER_STOPPED_MOVING")
  if opts.error then fire("UI_ERROR_MESSAGE", 50, "Target needs to be in front of you") end
  if opts.cast then fire("UNIT_SPELLCAST_START", "player", "x", opts.cast) end
  if opts.event then fire(opts.event, "player", 1) end
  if opts.instant then fire("UNIT_SPELLCAST_SUCCEEDED", "player", "x", opts.instant) end
  step(lead + late); fire("PLAYER_SWING", opts.dur or 2.05, 2)
end
function begin() T.latency = 70; fire("START_AUTOREPEAT_SPELL"); fire("PLAYER_SWING", 2.05, 2) end
"""
def lworld(pre=''):
    # No moment to stop: these checks are about the zone, not the reaction.
    L=world(pre=pre); L.execute('NS.db.sound=false; NS.db.stopLine=false'); L.execute(CYCLE); L.execute('begin()'); return L
L=lworld()
check(L,'NS.db.learn==true and NS.db.learnLead==true and #NS.db.samples==0','both kinds of learning on by default, no stops yet')
L1=world(pre='AutoShotHelperDB={learn=false, leadMs=300}'); check(L1,'NS.db.learn==false and NS.db.learnLead==true and NS.db.leadMs==300','saved settings from 1.0.0: reaction learning on, the rest kept')
L.execute('for i=1,8 do cycle(0.83, 0.02) end; n=#T.prints; fire("PLAYER_REGEN_ENABLED")')
check(L,'#NS.db.samples==8 and NS.db.samples[1].ms==760 and NS.db.samples[1].late==false','on-time stops recorded without latency')
check(L,'NS.db.standMs==700 and #T.prints==n','early stops alone change nothing')
L.execute('for i=1,3 do cycle(0.80, 0.5) end; fire("PLAYER_REGEN_ENABLED")')
check(L,'NS.db.samples[11].late==true and NS.db.samples[11].ms==730','late stop recorded')
check(L,'NS.db.standMs==750 and #T.prints==n+1 and T.prints[#T.prints]:find("700 ms → 750 ms")~=nil','late stops make the zone longer (740 + 20 margin, at most 50), with a message')
check(L,'math.abs(T.bar.textures[1].width-200*(0.75+0.07)/2.05)<1e-6','zone redrawn with the learned time')
L.execute('fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.standMs==750 and #T.prints==n+1','nothing new, no change')
# what must not count
L.execute('k=#NS.db.samples; cycle(0.8, 0.5, {error=true}); cycle(0.8, 0.5, {cast=2643})'); check(L,'#NS.db.samples==k','error or cast: not counted')
L.execute('cycle(0.8, 0.02, {cast=75})'); check(L,'#NS.db.samples==k+1','Auto Shot itself does not spoil')
L.execute('k=#NS.db.samples; step(2.05); fire("PLAYER_SWING", 2.05, 2)'); check(L,'#NS.db.samples==k','standing all the time: not counted')
L.execute('step(0.5); T.speed=7; fire("PLAYER_STARTED_MOVING"); step(1.6); fire("PLAYER_SWING", 2.05, 2)'); check(L,'#NS.db.samples==k','still running at the shot: not counted')
L.execute('T.speed=0; fire("PLAYER_STOPPED_MOVING"); cycle(0.8, 3)'); check(L,'#NS.db.samples==k','very late (other cause): not counted')
L.execute('fire("STOP_AUTOREPEAT_SPELL"); cycle(0.8, 0.5)'); check(L,'#NS.db.samples==k','Auto Shot off: not counted')
L.execute('fire("START_AUTOREPEAT_SPELL"); fire("PLAYER_SWING", 2.05, 2); fire("PLAYER_SWING", 2.05, 1)'); check(L,'#NS.db.samples==k','melee swing ignored')
L.execute('for i=1,60 do cycle(0.9, 0.02) end'); check(L,'#NS.db.samples==40','only the last 40 stops kept')
# one odd stop must not move the time; several must
L=lworld(); L.execute('for i=1,8 do cycle(0.83, 0.02) end; cycle(0.80, 0.5); fire("PLAYER_REGEN_ENABLED")'); check(L,'#NS.db.samples==9 and NS.db.standMs==700','one late stop: no change')
L.execute('cycle(0.80, 0.5); fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.standMs==750','two late stops: longer')
L=lworld(); L.execute('for i=1,8 do cycle(0.83, 0.02) end; for i=1,2 do cycle(0.67, 0.02) end; fire("PLAYER_REGEN_ENABLED")'); check(L,'#NS.db.samples==10 and NS.db.samples[10].ms==600 and NS.db.standMs==700','two on-time stops inside the zone: no change')
L.execute('cycle(0.67, 0.02); fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.standMs==650','three: shorter')
# stuns and speed changes
L=lworld(); L.execute('k=#NS.db.samples; cycle(0.8, 0.5, {event="LOSS_OF_CONTROL_ADDED"}); cycle(0.8, 0.5, {event="PLAYER_CONTROL_LOST"})'); check(L,'#NS.db.samples==k','stunned or lost control: not counted')
L.execute('cycle(0.8, 0.02, {dur=1.6}); cycle(0.8, 0.02)'); check(L,'#NS.db.samples==k','attack speed changed (both cycles around it): not counted')
L.execute('cycle(0.8, 0.02)'); check(L,'#NS.db.samples==k+1','same speed again: counted')
L.execute('T.settings.AutoShotHelper_addLatency:SetValue(false)'); check(L,'#NS.db.samples==0','switching the network delay forgets the stops')
# limits
L=lworld(); L.execute('for i=1,10 do cycle(0.97, 0.5) end; fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.standMs==750','at most 50 ms per fight')
L.execute('fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.standMs==800','next fight: next step')
L.execute('for i=1,10 do cycle(0.97, 0.5) end; fire("PLAYER_REGEN_ENABLED"); fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.standMs==800','learning never goes above 800 ms')
L.execute('T.settings.AutoShotHelper_standMs:SetValue(950)'); check(L,'NS.db.standMs==950','by hand it still can')
L=lworld(); L.execute('T.settings.AutoShotHelper_standMs:SetValue(900); for i=1,5 do cycle(0.99, 0.5) end; for i=1,5 do cycle(1.03, 0.02) end; fire("PLAYER_REGEN_ENABLED"); fire("PLAYER_REGEN_ENABLED")')
check(L,'NS.db.standMs==900 and NS.BestStandMs(NS.db.samples, 900)==930','900 set by hand, the stops ask for 930: learning neither raises it nor pulls it down to 800')
L=lworld(); L.execute('T.settings.AutoShotHelper_standMs:SetValue(900); for i=1,10 do cycle(0.75, 0.02) end; fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.standMs==850','900 set by hand, the stops ask for less: it comes down')
L=lworld(); L.execute('for i=1,7 do cycle(0.4, 0.5) end; fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.standMs==700','fewer than 8 stops: wait')
L=lworld(); L.execute('for i=1,10 do cycle(0.62, 0.02) end; fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.standMs==650 and NS.db.samples[1].ms==550','on time with shorter stops: zone shrinks by one step')
L=lworld(); L.execute('T.settings.AutoShotHelper_learn:SetValue(false); for i=1,10 do cycle(0.97, 0.5) end; fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.standMs==700','learning off')
L=lworld(); L.execute('T.settings.AutoShotHelper_learnLead:SetValue(false); for i=1,10 do cycle(0.97, 0.5) end; fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.standMs==750','reaction learning off: length learning still works')
L.execute('T.settings.AutoShotHelper_standMs:SetValue(800)'); check(L,'#NS.db.samples==0 and NS.db.standMs==800','slider by hand forgets the stops')
# the in-game stops from 2026-12-21 (latency removed): on time 687..937, late 307..525
L.execute("""s={}; for _,v in ipairs({687,700,733,760,800,850,900,937,700}) do s[#s+1]={ms=v,late=false} end
for _,v in ipairs({307,400,450,500,525,480}) do s[#s+1]={ms=v,late=true} end""")
check(L,'NS.BestStandMs(s, 700)==690 and NS.BestStandMs(s, 600)==600 and NS.BestStandMs(s, 500)==530','real data: 530..690 fits, the nearest to the current time wins')
L=world(pre='AutoShotHelperDB={standMs=3000, samples="x"}'); check(L,'NS.db.standMs==1000 and type(NS.db.samples)=="table"','bad saved values fixed')
# ---- review fixes 2026-12-21
# after /reload in a fight Auto Shot is already on and START_AUTOREPEAT_SPELL does not come
L=world(); L.execute(FIND)
L.execute('fire("PLAYER_SWING",2,2); step(2.05); fire("PLAYER_SWING",2,2); step(2.05)'); check(L,'#T.sounds==2','reload in a fight: stop signal works')
L.execute('step(0.4); fire("PLAYER_SWING",2,2)'); check(L,'late.shown and late.text=="+0.45"','reload in a fight: late number works')
L.execute('fire("STOP_AUTOREPEAT_SPELL"); n=#T.sounds; fire("PLAYER_SWING",2,2); step(2.1)'); check(L,'#T.sounds==n','a ranged swing after Auto Shot was turned off does not turn it back on')
L=world(); L.execute(CYCLE); L.execute('T.latency=70; fire("PLAYER_SWING", 2.05, 2); for i=1,3 do cycle(0.83, 0.02) end'); check(L,'#NS.db.samples==3','reload in a fight: stops still counted')
# a very fast bow: no stop signal at the moment of the shot
L=world(pre='AutoShotHelperDB={standMs=700, leadMs=250, movingOnly=false, soundKit=120}'); L.execute('zone,cl=T.bar.textures[1],T.bar.textures[3]; fire("START_AUTOREPEAT_SPELL"); fire("PLAYER_SWING",0.8,2); step(0.05)')
check(L,'#T.sounds==0 and not cl.shown and zone.shown','0.8 s cycle, zone 0.75 + 0.25 early: no signal, no line')
L.execute('step(0.8); NS.db.shotSound=true; t0=T.now; fire("PLAYER_SWING",1.2,2); step(1.25)'); check(L,'#T.sounds==2 and T.sounds[1].kit==1212 and T.sounds[2].kit==120 and math.abs(T.sounds[2].at-(t0+0.25))<0.02','1.2 s: the signal would come 0.2 s after the shot: it comes 0.25 s after it instead')
L.execute('t1=T.now; fire("PLAYER_SWING",1.3,2); step(0.1)'); check(L,'cl.shown','1.3 s: room for the signal, line shown')
L.execute('step(1.25)'); check(L,'#T.sounds==4 and T.sounds[4].kit==120 and math.abs(T.sounds[4].at-(t1+0.3))<0.02','1.3 s: signal 0.3 s after the shot')
L.execute('NS.db.leadMs=600; NS.Refresh(); t2=T.now; fire("PLAYER_SWING",1.3,2); step(1.25)'); check(L,'#T.sounds==6 and T.sounds[6].kit==120 and math.abs(T.sounds[6].at-(t2+0.25))<0.02','600 ms before the zone on a 1.3 s bow: 0.25 s after the shot, not silent')
# Auto Shot turned off while the zone waits for the shot
L=world(); L.execute('zone=T.bar.textures[1]; fire("START_AUTOREPEAT_SPELL"); fire("PLAYER_SWING",2,2); step(2.1)'); check(L,'zone.shown','waiting for the shot')
L.execute('fire("STOP_AUTOREPEAT_SPELL"); step(0.02)'); check(L,'not zone.shown','Auto Shot off: no shot is coming, zone goes at once')
# the UI scale changes the strip's thickness
L=world(); L.execute('for _,f in ipairs(T.frames) do if f.parent==SwingTimerRangedFrame then rf=f end end; strip=rf.textures[1]; px=768/1080; T.scale=0.5; fire("UI_SCALE_CHANGED")')
check(L,'math.abs(strip.height-2*px/0.5)<1e-9','UI scale change resizes the strip')
# learning: hidden spell IDs, instant spells
L=lworld(); L.execute('issecretvalue=function(v) return v==999 end; k=#NS.db.samples; cycle(0.8, 0.5, {cast=999})'); check(L,'#NS.db.samples==k','hidden spell ID: counted as another spell, no error')
L.execute('issecretvalue=function(v) return v==998 end; cycle(0.8, 0.5, {instant=998})'); check(L,'#NS.db.samples==k','hidden instant spell ID: counted as Multi-Shot')
L.execute('issecretvalue=nil; cycle(0.8, 0.5, {instant=3044})'); check(L,'#NS.db.samples==k+1','instant spell such as Arcane Shot: the stop counts')
L.execute('cycle(0.8, 0.5, {instant=2643})'); check(L,'#NS.db.samples==k+1','Multi-Shot: not counted')
L.execute('C_Spell.GetSpellName=function(id) if id==2643 or id==14290 then return "Multi-Shot" end return "Spell"..id end; cycle(0.8, 0.5, {instant=14290})'); check(L,'#NS.db.samples==k+1','another rank of Multi-Shot: not counted')
L.execute('cycle(0.8, 0.02, {instant=75})'); check(L,'#NS.db.samples==k+2','Auto Shot\'s own success does not spoil')
# learning: setting off after the bar ended, before the news of the shot came
L=lworld(); L.execute('k=#NS.db.samples; step(0.2); T.speed=7; fire("PLAYER_STARTED_MOVING"); step(2.05-0.2-0.8); T.speed=0; fire("PLAYER_STOPPED_MOVING"); step(0.8+0.2); T.speed=7; fire("PLAYER_STARTED_MOVING"); step(0.3); fire("PLAYER_SWING",2.05,2)')
check(L,'#NS.db.samples==k+1 and NS.db.samples[k+1].late==true and NS.db.samples[k+1].ms==730','set off after the bar ended: the stop before it still counts')
L.execute('T.speed=0; fire("PLAYER_STOPPED_MOVING"); step(0.2); T.speed=7; fire("PLAYER_STARTED_MOVING"); step(2.05-0.2-0.8); T.speed=0; fire("PLAYER_STOPPED_MOVING"); step(0.8+0.2); T.speed=7; fire("PLAYER_STARTED_MOVING"); step(0.1); T.speed=0; fire("PLAYER_STOPPED_MOVING"); step(0.3); fire("PLAYER_SWING",2.05,2)')
check(L,'#NS.db.samples==k+1','set off and stopped again before the shot: not counted')
L.execute('step(0.2); T.speed=7; fire("PLAYER_STARTED_MOVING"); step(0.5); T.speed=0; fire("PLAYER_STOPPED_MOVING"); step(0.3); T.speed=7; fire("PLAYER_STARTED_MOVING"); step(1.05); fire("PLAYER_SWING",2.05,2)')
check(L,'#NS.db.samples==k+1','set off again before the bar ended: not counted')
# learning off: nothing recorded
L=lworld(); L.execute('T.settings.AutoShotHelper_learn:SetValue(false); for i=1,3 do cycle(0.83,0.02) end'); check(L,'#NS.db.samples==0','learning off: stops not recorded')
# the margin: settles 20 ms above the shortest on-time stop and stays there
L=lworld(); L.execute('for i=1,10 do cycle(0.66, 0.02) end; for i=1,4 do fire("PLAYER_REGEN_ENABLED") end')
check(L,'NS.db.samples[1].ms==590 and NS.db.standMs==610','shortest on-time stop 590 ms: settles at 610 and stays')
# minimap button and addon menu
L=world(); check(L,'T.dbicon.objects.AutoShotHelper~=nil and T.dbicon.shown.AutoShotHelper and T.dbicon.compartment.AutoShotHelper and T.dbicon.broker.icon==132369','button and menu entry by default')
check(L,'T.settings.AutoShotHelper_minimapButton~=nil and T.settings.AutoShotHelper_addonMenu~=nil','minimap options exist')
L.execute('T.settings.AutoShotHelper_minimapButton:SetValue(false); T.settings.AutoShotHelper_addonMenu:SetValue(false)'); check(L,'not T.dbicon.shown.AutoShotHelper and AutoShotHelperDB.minimap.hide==true and not T.dbicon.compartment.AutoShotHelper and AutoShotHelperDB.minimap.showInCompartment==nil','both off, saved')
L.execute('T.dbicon.broker.OnClick(nil,"LeftButton")'); check(L,'T.opened==77','click opens options')
L.execute('T.opened=nil; T.combat=true; T.dbicon.broker.OnClick(nil,"LeftButton")'); check(L,'T.opened==nil and T.prints[#T.prints]:find("after the fight")~=nil','no options in combat')
L.execute('tt={lines={}}; function tt:AddLine(t) self.lines[#self.lines+1]=t end; T.dbicon.broker.OnTooltipShow(tt)'); check(L,'#tt.lines==3','tooltip: click and right-click')
L=world(pre='AutoShotHelperDB={version=2, minimap={hide=true}}'); check(L,'not T.dbicon.shown.AutoShotHelper and not T.dbicon.compartment.AutoShotHelper','saved choice kept after reload')
L=world(pre='T.compartmentAvailable=false'); check(L,'T.settings.AutoShotHelper_addonMenu==nil and T.settings.AutoShotHelper_minimapButton~=nil','no menu option without the game menu')

# ---- learning leadMs from the reaction to the line and the stop signal
# Zone 700 + 70 ms latency; the signal plays leadMs before it. react(r): run,
# stop r seconds after the signal, shot on time.
REACT = """
function signalLead() return NS.db.standMs / 1000 + 0.07 + NS.db.leadMs / 1000 end
function react(r, opts) cycle(signalLead() - r, 0.02, opts) end
function said(text) for _, line in ipairs(T.prints) do if line:find(text, 1, true) then return true end end return false end
"""
def rworld(pre=''):
    L=world(pre=pre); L.execute(CYCLE); L.execute(REACT); L.execute('begin()'); return L
L=rworld(); check(L,'NS.db.leadMs==250 and #NS.db.reactions==0','no reactions yet')
L.execute('for i=1,9 do react(0.4) end; fire("PLAYER_REGEN_ENABLED")')
check(L,'#NS.db.reactions==9 and NS.db.reactions[1]==400 and NS.db.leadMs==250','9 reactions recorded (400 ms), not enough yet')
L.execute('react(0.4); fire("PLAYER_REGEN_ENABLED")')
check(L,'NS.db.leadMs==300 and said("\\"How early to warn\\": 250 ms → 300 ms")','10: the signal comes earlier, at most 50 ms per fight, with a message')
L.execute('fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.leadMs==350','next fight: next step')
L.execute('fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.leadMs==400','reaches the reaction')
L.execute('fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.leadMs==400 and not said("400 ms → ")','stays there')
L.execute('k=#NS.db.reactions; for i=1,3 do react(0.4) end'); check(L,'#NS.db.reactions==k+3 and NS.db.reactions[#NS.db.reactions]==400','the same reaction from an earlier signal: still 400, no runaway')
# what is not a reaction
L=rworld(); L.execute('react(0.05); react(0.12); react(0.9)'); check(L,'#NS.db.reactions==0','stopping by the bar (under 0.15 s) or running on (over 0.8 s): not counted')
L.execute('react(0.3, {event="LOSS_OF_CONTROL_ADDED"}); react(0.3, {event="PLAYER_CONTROL_LOST"}); react(0.3, {cast=2643})'); check(L,'#NS.db.reactions==0','stun, lost control or a cast: not counted')
L.execute('react(0.3, {instant=3044}); react(0.3, {error=true}); react(0.3, {cast=75})'); check(L,'#NS.db.reactions==3','instant spell, facing error or Auto Shot itself: still a reaction')
L.execute('k=#NS.db.reactions; step(2.05); fire("PLAYER_SWING", 2.05, 2)'); check(L,'#NS.db.reactions==k','standing at the signal: nothing to measure')
L.execute('step(0.2); T.speed=7; fire("PLAYER_STARTED_MOVING"); step(1.83); fire("PLAYER_SWING", 2.05, 2); T.speed=0; fire("PLAYER_STOPPED_MOVING"); step(2.05); fire("PLAYER_SWING", 2.05, 2)'); check(L,'#NS.db.reactions==k','running through the shot: the stop belongs to no signal')
L.execute('fire("STOP_AUTOREPEAT_SPELL"); react(0.3)'); check(L,'#NS.db.reactions==k','Auto Shot off: not counted')
L=rworld(); L.execute('react(0.16)'); check(L,'#NS.db.reactions==1 and NS.db.reactions[1]==160','0.16 s: a reaction')
PV = 'for _,f in ipairs(T.frames) do if f.kind=="StatusBar" then pb=f end end; pf=pb.parent; pz,ptitle,ptime=pb.textures[3],pb.fontStrings[1],pb.fontStrings[2]; for _,f in ipairs(T.frames) do if f.parent==pf and f~=pb then prf=f end end; plate=prf.fontStrings[1]; pb.width=200'
OFF='T.settings.AutoShotHelper_sound:SetValue(false); '
LINEOFF='T.settings.AutoShotHelper_stopLine:SetValue(false); '
REACT12='for i=1,12 do react(0.4) end; fire("PLAYER_REGEN_ENABLED")'
L=rworld(); L.execute(OFF+REACT12); check(L,'#T.sounds==0 and #NS.db.reactions==12 and NS.db.leadMs==300','stop signal off, the line on: silent, learns from the line')
L=rworld(); L.execute(LINEOFF+REACT12); check(L,'#T.sounds==12 and #NS.db.reactions==12 and NS.db.leadMs==300','the line off, the sound on: learns from the sound')
L=rworld(); L.execute(OFF+LINEOFF+REACT12); check(L,'#T.sounds==0 and #NS.db.reactions==0 and NS.db.leadMs==250','both off: nothing to react to')
L=rworld(); L.execute(OFF+'T.settings.AutoShotHelper_zone:SetValue(false); '+REACT12); check(L,'#NS.db.reactions==12 and NS.db.leadMs==300','the thin line alone, no zone and no sound: learns from it')
L=lworld(); L.execute('T.settings.AutoShotHelper_zone:SetValue(false); for i=1,10 do cycle(0.97, 0.5) end; fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.standMs==750','the zone off: the stand-still time still learns, the line and the sound are counted from it')
L=rworld(); L.execute(OFF+'SwingTimerRangedFrame.shown=false; '+REACT12); check(L,'#NS.db.reactions==0','no sound and the game hides the bar: the line was not seen')
L=rworld(); L.execute('SwingTimerRangedFrame.shown=false; '+REACT12); check(L,'#NS.db.reactions==12','the bar hidden, the sound on: learns from the sound')
L=rworld(); L.execute(LINEOFF+'T.settings.AutoShotHelper_volume:SetValue(0); '+REACT12); check(L,'#T.sounds==0 and #NS.db.reactions==0','volume 0 and no line: nothing was noticed')
L=rworld(); L.execute('T.settings.AutoShotHelper_volume:SetValue(0); '+REACT12); check(L,'#T.sounds==0 and #NS.db.reactions==12','volume 0 with the line: learns from the line')
L=rworld(); L.execute(OFF+'issecretvalue=function(v) return v==true end; react(0.4); issecretvalue=nil'); check(L,'#NS.db.reactions==0','hidden visibility: no error, not counted')
L=rworld(); L.execute(REACT12+'; NS.db.sound=false; n=#T.prints; NS.ShowStats()'); check(L,'T.prints[#T.prints]:find("thin line or the stop signal")~=nil','statistics: the reaction line with the thin line alone')
L.execute('NS.db.stopLine=false; NS.ShowStats()'); check(L,'T.prints[#T.prints]:find("thin line or the stop signal")==nil','both off: no reaction line')
# the line on the bar without the sound, and the other way round
LINE='line=T.bar.textures[3]; zone=T.bar.textures[1]; fire("START_AUTOREPEAT_SPELL"); fire("PLAYER_STARTED_MOVING"); fire("PLAYER_SWING",2,2); step(0.02)'
L=world(); L.execute(LINE+'; x=line.points[1][4]'); check(L,'line.shown and zone.shown','both on: the line shows')
L.execute(OFF+'step(0.02)'); check(L,'line.shown and line.points[1][4]==x','the sound off: the line stays in its place')
L.execute('step(1.9)'); check(L,'#T.sounds==0','and nothing plays')
L=world(); L.execute(LINE+'; '+LINEOFF+'step(0.02)'); check(L,'not line.shown and zone.shown','the line off: only the zone shows')
L.execute('step(1.9)'); check(L,'#T.sounds==1','and the stop signal still plays')
L=world(); L.execute(LINE+'; x=line.points[1][4]; T.settings.AutoShotHelper_zone:SetValue(false); step(0.02)'); check(L,'line.shown and line.points[1][4]==x and not zone.shown and not T.bar.textures[2].shown','the zone off: the line stays in its place')
L.execute('T.bar.width=100; step(0.02)'); check(L,'math.abs(line.points[1][4]-x/2)<1e-9','and follows a resized bar'); L.execute('T.bar.width=200')
L.execute('step(2.1)'); check(L,'not line.shown and not zone.shown','the bar ended: the line is gone, no zone waits')
# every combination of the three, with and without time to warn: each shows or plays by itself
for z in (True,False):
    for l in (True,False):
        for snd in (True,False):
            for lead in (250,0):
                lua=lambda v: str(v).lower()
                L=world(pre=f'AutoShotHelperDB={{standMs=700, leadMs={lead}, movingOnly=false, zone={lua(z)}, stopLine={lua(l)}, sound={lua(snd)}}}'); L.execute(LINE)
                name=f'zone {z}, line {l}, sound {snd}, {lead} ms to warn'
                check(L,f'zone.shown=={lua(z)} and T.bar.textures[2].shown=={lua(z)}',name+': the zone')
                check(L,f'line.shown=={lua(l)}',name+': the line')
                L.execute('step(1.9)'); check(L,f'#T.sounds=={int(snd)}',name+': the sound')
                L=world(pre=f'T.rangedSpeed=2; AutoShotHelperDB={{standMs=700, leadMs={lead}, movingOnly=false, zone={lua(z)}, stopLine={lua(l)}, sound={lua(snd)}}}'); L.execute('SlashCmdList.AUTOSHOTHELPER("test")'); L.execute(PV); L.execute('step(0.02)')
                check(L,f'pz.shown=={lua(z)} and pb.textures[5].shown=={lua(l)}',name+': the same in the preview')
# a setting changed when the moment to stop has already passed: silent this time
L=world(pre='AutoShotHelperDB={standMs=700, leadMs=250, movingOnly=false, stopLine=false, sound=false}'); L.execute(LINE+'; step(1.8); T.settings.AutoShotHelper_sound:SetValue(true); step(0.05)'); check(L,'#T.sounds==0','the sound turned on after its moment: silent')
L.execute('fire("PLAYER_STOPPED_MOVING"); step(0.15); fire("PLAYER_SWING",2,2); step(1.0)'); check(L,'#NS.db.reactions==0','and the stop after it is no reaction')
L.execute('step(0.9)'); check(L,'#T.sounds==1','the next cycle plays it again')
L=world(pre='AutoShotHelperDB={standMs=700, leadMs=250, movingOnly=false}'); L.execute(LINE+'; step(0.9); T.settings.AutoShotHelper_leadMs:SetValue(600); step(0.05)'); check(L,'#T.sounds==0','the moment moved into the past: silent')
L=world(pre='AutoShotHelperDB={standMs=700, leadMs=250, movingOnly=false}'); L.execute(LINE+'; step(0.5); T.settings.AutoShotHelper_leadMs:SetValue(400); step(0.45)'); check(L,'#T.sounds==1','moved but still ahead: plays at the new moment')
L=world(pre='T.rangedSpeed=2; AutoShotHelperDB={standMs=700, leadMs=250, movingOnly=false, stopLine=false, sound=false}'); L.execute('SlashCmdList.AUTOSHOTHELPER("test"); step(1.8); T.settings.AutoShotHelper_sound:SetValue(true); step(0.05)'); check(L,'#T.sounds==0','the same in the preview')
L=world(pre='AutoShotHelperDB={zone=false, version=1}'); check(L,'NS.db.stopLine==false','the zone turned off in 1.2.0, the line with it: no new line now')
L=world(pre='AutoShotHelperDB={zone=false, stopLine=true, version=1}'); check(L,'NS.db.stopLine==true','the line alone, set since: kept')
L=world(pre='T.cvar=false; AutoShotHelperDB={zone=false, range=false, lateText=false, stopLine=true, version=1}'); check(L,'#T.prints==1 and T.prints[1]:find("swing bars are turned off")~=nil','only the line on and the swing bars off: said once')
L=world(pre='AutoShotHelperDB={standMs=640, leadMs=340, sound=false, version=1}'); check(L,'NS.db.stopLine==true and NS.db.sound==false and NS.db.leadMs==340 and NS.db.standMs==640','settings saved by 1.2.0: the line is on, the rest is kept')
L=rworld(); L.execute('T.settings.AutoShotHelper_learnLead:SetValue(false); for i=1,12 do react(0.4) end; fire("PLAYER_REGEN_ENABLED")'); check(L,'#NS.db.reactions==0 and NS.db.leadMs==250','reaction learning off')
L.execute('T.settings.AutoShotHelper_learnLead:SetValue(true); for i=1,10 do react(0.4) end; fire("PLAYER_REGEN_ENABLED"); T.settings.AutoShotHelper_learnLead:SetValue(false); fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.leadMs==300','turned off after a step: the time stays where it is')
L=rworld(); L.execute('T.settings.AutoShotHelper_learn:SetValue(false); for i=1,10 do react(0.4) end; fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.leadMs==300','length learning off: reaction learning still works')
L=lworld(); L.execute('T.settings.AutoShotHelper_learnMessages:SetValue(false); for i=1,10 do cycle(0.97, 0.5) end; n=#T.prints; fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.standMs==750 and #T.prints==n','learning messages off: it learns quietly')
L=rworld(); L.execute('T.settings.AutoShotHelper_learnMessages:SetValue(false); for i=1,10 do react(0.4) end; n=#T.prints; fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.leadMs==300 and #T.prints==n','the same for the reaction')
L=rworld(); L.execute('T.settings.AutoShotHelper_movingOnly:SetValue(true); for i=1,10 do react(0.4) end; fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.leadMs==300','"only when I run" works with it')
L.execute('for i=1,30 do react(0.4) end'); check(L,'#NS.db.reactions==20','only the last 20 kept')
L.execute('T.settings.AutoShotHelper_leadMs:SetValue(500)'); check(L,'#NS.db.reactions==0 and NS.db.leadMs==500','slider by hand forgets the reactions')
# the rule itself
L=world()
L.execute('function rep(v,n,t) t=t or {} for i=1,n do t[#t+1]=v end return t end')
check(L,'NS.WantedLeadMs(rep(200,8,rep(700,2)))==200','8 of 10 in time: two slow ones do not move it')
check(L,'NS.WantedLeadMs(rep(200,7,rep(700,3)))==700','three slow ones of 10: they decide')
check(L,'NS.WantedLeadMs(rep(333,10))==340','rounded up to 10 ms')
check(L,'NS.LearnedTime(250,700,200,500)==500 and NS.LearnedTime(290,160,200,500)==200','by itself learning stays between the limits')
check(L,'NS.LearnedTime(600,700,200,500)==600 and NS.LearnedTime(600,300,200,500)==300','a time set by hand above them stays, and comes down when asked')
check(L,'NS.LearnedTime(100,90,200,500)==100 and NS.LearnedTime(100,160,200,500)==160','a time set by hand below them stays, and goes up when asked')
L=rworld(); L.execute('for i=1,10 do react(0.7) end; for i=1,6 do fire("PLAYER_REGEN_ENABLED") end'); check(L,'NS.db.leadMs==500','slow reactions: it stops at 500')
L=rworld(); L.execute('T.settings.AutoShotHelper_leadMs:SetValue(600); for i=1,10 do react(0.65) end; fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.leadMs==600','600 set by hand, the reactions ask for 650: not pulled down to 500')
L.execute('for i=1,20 do react(0.3) end; fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.leadMs==550','the reactions ask for less: it comes down')
L.execute("""me={} for _,v in ipairs({110,110,110,120,130,130,130,140,150,170,170,170,180,180,210,210,230,230,240,250,260,260,270,290,290,290,290,300,310,330,370,370,370,370,380,380,380,380,410,440,440,440,450,510,530,600,640,700}) do me[#me+1]=v end""")
check(L,'NS.WantedLeadMs(me)==410','the user\'s 48 reactions from 2026-12-21: 410 ms')
L=rworld(pre='AutoShotHelperDB={standMs=700, leadMs=260}'); L.execute('for i=1,10 do react(0.25) end; fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.leadMs==260','a 10 ms difference is noise: no change')
L=world(pre='AutoShotHelperDB={standMs=700, reactions="x"}'); check(L,'type(NS.db.reactions)=="table"','bad saved reactions fixed')
L=world(pre='AutoShotHelperDB.reactions={104, 147, 150, 300, 900, "x"}'); check(L,'#NS.db.reactions==2 and NS.db.reactions[1]==150 and NS.db.reactions[2]==300','saved reactions under 0.15 s (from 1.0.1 tests) or broken: dropped')
check(L,'T.inits.AutoShotHelper_leadMs.data.options.steps==100','the time before the zone moves in 10 ms steps')
# ---- the zone turns red while running inside it
ORANGE, RED = 'zone.color[2]==0.55', 'zone.color[2]==0.12'
L=world(); L.execute('zone,zl=T.bar.textures[1],T.bar.textures[2]; fire("START_AUTOREPEAT_SPELL"); fire("PLAYER_SWING",2,2)')
check(L,'NS.db.zoneRed==true and '+ORANGE,'on by default, orange at first')
L.execute('step(0.5); fire("PLAYER_STARTED_MOVING"); step(0.6)'); check(L,ORANGE,'running before the zone (0.9 s left, zone 0.75 s): orange')
L.execute('step(0.2)'); check(L,RED+' and zl.color[2]==0.35','running inside the zone: red, its edge too')
L.execute('fire("PLAYER_STOPPED_MOVING"); step(0.02)'); check(L,ORANGE,'stopped: orange again at once')
L.execute('fire("PLAYER_STARTED_MOVING"); step(0.8)'); check(L,'zone.shown and '+RED,'the bar ended and the shot waits while you run: still red')
L.execute('fire("PLAYER_STOPPED_MOVING"); step(0.3); fire("PLAYER_SWING",2,2); step(0.02)'); check(L,ORANGE,'the next cycle starts orange')
L.execute('fire("PLAYER_STARTED_MOVING"); step(1.5)'); check(L,RED,'red again')
L.execute('T.settings.AutoShotHelper_zoneRed:SetValue(false)'); check(L,ORANGE,'turned off: orange at once')
L.execute('step(0.1)'); check(L,ORANGE,'turned off: stays orange')
L.execute('T.settings.AutoShotHelper_zoneRed:SetValue(true); step(0.02)'); check(L,RED,'turned on again')
L.execute('fire("STOP_AUTOREPEAT_SPELL"); step(0.02)'); check(L,ORANGE,'Auto Shot off: no shot is held up, not red')
check(L,'T.inits.AutoShotHelper_zoneRed.template=="AutoShotHelperChildCheckboxTemplate" and T.inits.AutoShotHelper_zoneRed.data.follows[1]==T.settings.AutoShotHelper_zone and T.inits.AutoShotHelper_zoneRed.data.indented==true','its row sits under the zone checkbox')
L=world(pre='AutoShotHelperDB=nil'); check(L,'T.prints[1]:find("/ash test")~=nil','the welcome line tells about the preview')
# ---- /ash test: a copy of the bar with the marks, out of combat
def pworld(pre=''):
    L=world(pre=pre); L.execute('n=#T.prints; SlashCmdList.AUTOSHOTHELPER("test")'); L.execute(PV); return L
L=pworld(pre='T.rangedSpeed=2')
check(L,'#T.prints==n+1 and T.prints[n+1]:find("preview of the ranged bar")~=nil and pf.shown and pf.strata=="HIGH"','/ash test: shown, with a line in the chat')
check(L,'pf.points[1][1]=="CENTER" and pf.points[1][2]==UIParent and pf.points[1][5]==-150 and pf.width==426 and pf.height==30','Blizzard\'s bar not placed yet: below the middle of the screen, at the default size')
check(L,'pb.barTexture.atlas=="ui-swingtimerbar-filling-ranged" and ptitle.text=="Ranged" and ptime.text=="2.0"','looks like Blizzard\'s ranged bar')
L.execute('step(0.02)'); check(L,'pz.shown and math.abs(pz.width-200*0.75/2)<1e-6','the zone on it, as on the real bar')
L.execute('step(0.96)'); check(L,'math.abs(pb.value-0.49)<0.011 and #T.sounds==0 and ptime.text=="1.0"','the bar fills, the time counts down')
L.execute('step(0.03)'); check(L,'#T.sounds==1','the stop signal plays at its time')
L.execute('step(1.0)'); check(L,'pb.value<0.02 and not plate.shown and ptime.text=="2.0"','stood still: the pretend shot on time, the next cycle begins')
L.execute('step(0.5); fire("PLAYER_STARTED_MOVING"); step(1.0)'); check(L,'pz.color[2]==0.12','running inside its zone: red')
L.execute('fire("PLAYER_STOPPED_MOVING"); step(0.02)'); check(L,'pz.color[2]==0.55','stopped: orange')
L.execute('step(0.5)'); check(L,'pz.shown and pb.value==0 and ptime.text=="0.0"','the bar ended: it empties, the zone waits for the shot')
L.execute('step(0.3)'); check(L,'plate.shown and plate.text=="+0.26"','stopped 0.49 s before the end with a 0.75 s zone: the pretend shot +0.26')
check(L,'#NS.db.samples==0 and #NS.db.reactions==0 and (NS.db.stats==nil or NS.db.stats.shots==0)','nothing learned or counted')
L.execute('step(30)'); check(L,'not pf.shown and not pz.shown and T.prints[#T.prints]:find("preview is over")~=nil','over after 30 seconds')
L.execute('SlashCmdList.AUTOSHOTHELPER("test")'); check(L,'pf.shown','again')
L.execute('SlashCmdList.AUTOSHOTHELPER(" Test ")'); check(L,'not pf.shown and T.prints[#T.prints]:find("preview is over")~=nil','/ash test again ends it')
L.execute('T.combat=true; SlashCmdList.AUTOSHOTHELPER("test")'); check(L,'not pf.shown and T.prints[#T.prints]:find("out of combat")~=nil','not in combat'); L.execute('T.combat=false')
L.execute('SlashCmdList.AUTOSHOTHELPER("test"); fire("PLAYER_REGEN_DISABLED")'); check(L,'not pf.shown','a fight begins: it ends')
L.execute('SlashCmdList.AUTOSHOTHELPER("test"); T.callbacks["EditMode.Enter"]()'); check(L,'not pf.shown','Edit Mode: it ends')
L.execute('SlashCmdList.AUTOSHOTHELPER("test")'); check(L,'not pf.shown and T.prints[#T.prints]:find("Edit Mode")~=nil','not in Edit Mode'); L.execute('T.callbacks["EditMode.Exit"]()')
L.execute('SlashCmdList.AUTOSHOTHELPER("test"); fire("PLAYER_SWING",2,2)'); check(L,'not pf.shown','a real shot: it ends')
L.execute('fire("PLAYER_SWING",2,1); SlashCmdList.AUTOSHOTHELPER("test"); fire("PLAYER_SWING",2,1)'); check(L,'pf.shown','a melee swing does not end it')
L.execute('T.settings.AutoShotHelper_standMs:SetValue(900); step(0.02)'); check(L,'math.abs(pz.width-200*0.95/2)<1e-6','follows the options at once')
L.execute('T.settings.AutoShotHelper_timerSize:SetValue(16)'); check(L,'ptime.font[2]==16','follows the time text size')
L.execute('SlashCmdList.AUTOSHOTHELPER("test"); T.settings.AutoShotHelper_zone:SetValue(false); SlashCmdList.AUTOSHOTHELPER("test"); step(0.1)'); check(L,'pf.shown and not pz.shown','zone off: the bar without it, as in a fight')
# the signals as set: "only when I run", the shot signal
L=pworld(pre='T.rangedSpeed=2; AutoShotHelperDB={standMs=700, leadMs=250, movingOnly=true, shotSound=true, shotKit=120}')
L.execute('step(2.1)'); check(L,'#T.sounds==1 and T.sounds[1].kit==120','standing, "only when I run": no stop signal; the shot signal at the pretend shot')
L.execute('step(0.2); fire("PLAYER_STARTED_MOVING"); step(0.4); fire("PLAYER_STOPPED_MOVING"); step(1.4)'); check(L,'#T.sounds==3 and T.sounds[2].kit==1212 and #NS.db.reactions==0','ran: the stop signal plays, no reaction is learned')
L=pworld(pre='T.rangedSpeed=2; AutoShotHelperDB={standMs=700, leadMs=250, movingOnly=false, sound=false}'); L.execute('step(0.02)'); check(L,'pb.textures[5].shown','the stop signal off: the preview shows the line')
L.execute('step(1.2)'); check(L,'#T.sounds==0','and is silent')
# placed over Blizzard's bar when the game has placed it
L=world(pre='SwingTimerRangedFrame.center={700,180}; SwingTimerRangedFrame.width=500; SwingTimerRangedFrame.height=36; SwingTimerRangedFrame.alpha=0.8; T.typeLabel.shown=false; T.label.shown=true; function SwingTimerRangedFrame:GetEffectiveScale() return 1.5 end')
L.execute('SlashCmdList.AUTOSHOTHELPER("test")'); L.execute(PV)
check(L,'pf.points[1][1]=="BOTTOM" and pf.points[1][2]==UIParent and pf.points[1][3]=="BOTTOMLEFT" and pf.points[1][4]==700 and pf.points[1][5]==180+18+4','Blizzard\'s bar on the screen (Always): just above it, anchored to the screen, not to Blizzard\'s frame')
check(L,'pf.width==500 and pf.height==36 and pf.scale==1.5 and pf.alpha==0.8','its size, scale and opacity')
check(L,'not ptitle.shown and not pb.textures[2].shown and ptime.shown','title hidden in Edit Mode: hidden here too')
L.execute('T.rangedSpeed=3; SlashCmdList.AUTOSHOTHELPER("test"); SlashCmdList.AUTOSHOTHELPER("test"); step(0.02)'); check(L,'math.abs(pz.width-200*0.75/3)<1e-6','the bow\'s own speed')
L.execute('SwingTimerRangedFrame.shown=false; SlashCmdList.AUTOSHOTHELPER("test"); SlashCmdList.AUTOSHOTHELPER("test")'); check(L,'pf.points[1][1]=="CENTER" and pf.points[1][4]==700 and pf.points[1][5]==180','Blizzard\'s bar hidden (In Combat, out of it): right on its place')
L.execute('SwingTimerRangedFrame.shown=true; SwingTimerRangedFrame.center={700,500}; UIParent.height=768; SlashCmdList.AUTOSHOTHELPER("test"); SlashCmdList.AUTOSHOTHELPER("test")'); check(L,'pf.points[1][1]=="TOP" and pf.points[1][5]==500-18-4','no room above it at the top of the screen (768/1.5=512 in its units): just below it')
L.execute('SwingTimerRangedFrame.alpha=0; SlashCmdList.AUTOSHOTHELPER("test"); SlashCmdList.AUTOSHOTHELPER("test")'); check(L,'pf.alpha==0.5','Blizzard\'s bar made invisible (a vehicle): the copy still at least half visible')
L.execute('issecretvalue=function(v) return v==700 end; SlashCmdList.AUTOSHOTHELPER("test"); SlashCmdList.AUTOSHOTHELPER("test")'); check(L,'pf.points[1][1]=="CENTER" and pf.points[1][2]==UIParent and pf.points[1][5]==-150','hidden centre: below the middle of the screen, no error')
L.execute('issecretvalue=function(v) return v==3 end; SlashCmdList.AUTOSHOTHELPER("test"); SlashCmdList.AUTOSHOTHELPER("test")'); check(L,'ptime.text=="2.0"','hidden bow speed: 2.0 s, no error'); L.execute('issecretvalue=nil')
L.execute('T.scale=0.5; fire("UI_SCALE_CHANGED"); step(0.1)'); check(L,'pf.shown','UI scale changed during the preview: no error')
L=world(pre='SwingTimerRangedFrame=nil'); L.execute('SlashCmdList.AUTOSHOTHELPER("test")'); L.execute(PV); L.execute('step(0.02)'); check(L,'pf.shown and pz.shown and ptime.text=="2.0" and math.abs(pz.width-200*0.75/2)<1e-6','works without Blizzard\'s bar too; no ranged weapon: 2.0 s cycles')
L=world(pre='function SwingTimerRangedFrame:GetStatusBar() error("boom") end'); L.execute('SlashCmdList.AUTOSHOTHELPER("test")'); L.execute(PV); L.execute('step(0.02)'); check(L,'pf.shown and pz.shown','works after a failed attach to Blizzard\'s bar')
L=world(pre='T.cvar=false'); L.execute('n=#T.prints; SlashCmdList.AUTOSHOTHELPER("test")'); check(L,'#T.prints==n+2 and T.prints[n+1]:find("preview")~=nil and T.prints[n+2]:find("these marks will not show")~=nil and T.prints[n+2]:find("Swing Timer")~=nil','swing bars off: the preview says the marks will not show in a fight')
L=world(); L.execute('n=#T.prints; SlashCmdList.AUTOSHOTHELPER("test")'); check(L,'#T.prints==n+1','swing bars on: no such line')
# the copy, like Blizzard's bar, drops the zone 1.5 s after the bar ended
L=pworld(pre='T.rangedSpeed=2'); L.execute('step(0.5); fire("PLAYER_STARTED_MOVING"); step(2.5)'); check(L,'pz.shown and pz.color[2]==0.12','running on after the bar ended: the zone waits, red')
L.execute('step(1.1)'); check(L,'not pz.shown','1.6 s after the end: gone, as on Blizzard\'s bar')
L.execute('step(2)'); check(L,'not pz.shown','still running: stays gone')
L.execute('fire("PLAYER_STOPPED_MOVING"); step(0.8)'); check(L,'pz.shown and pz.color[2]==0.55 and pb.value<0.1','stood the whole zone: the pretend shot, the next cycle shows it again')
# the preview leaves the saved settings exactly as they were
DUMP = """function dump(v) if type(v)~="table" then return tostring(v) end local keys={} for k in pairs(v) do keys[#keys+1]=tostring(k) end table.sort(keys) local out={} for _,k in ipairs(keys) do out[#out+1]=k.."="..dump(v[k] or v[tonumber(k)]) end return "{"..table.concat(out,",").."}" end"""
L=world(pre='T.rangedSpeed=2; AutoShotHelperDB={standMs=700, leadMs=250, movingOnly=true, shotSound=true}'); L.execute(DUMP); L.execute('before=dump(AutoShotHelperDB); SlashCmdList.AUTOSHOTHELPER("test")')
L.execute('for i=1,6 do step(0.3); fire("PLAYER_STARTED_MOVING"); step(1.3); fire("PLAYER_STOPPED_MOVING"); step(0.6) end; step(30)')
check(L,'#T.sounds>=8 and dump(AutoShotHelperDB)==before','after runs, stops, signals and pretend shots the saved data is byte for byte the same')
# red on the real bar when the zone is longer than the whole cycle
L=world(); L.execute('zone=T.bar.textures[1]; fire("START_AUTOREPEAT_SPELL"); fire("PLAYER_SWING",0.6,2); step(0.02)'); check(L,'zone.width==200 and zone.color[2]==0.55','fast bow: the zone covers the whole bar, orange while standing')
L.execute('fire("PLAYER_STARTED_MOVING"); step(0.02)'); check(L,'zone.color[2]==0.12','any movement there: red')
R=world(loc='ruRU'); E=world()
R.execute('keys={} for k,v in pairs(NS.L) do keys[#keys+1]=k..type(v) end for k in pairs(NS.L.SOUNDS) do keys[#keys+1]="s."..k end table.sort(keys) K=table.concat(keys,",")')
E.execute('keys={} for k,v in pairs(NS.L) do keys[#keys+1]=k..type(v) end for k in pairs(NS.L.SOUNDS) do keys[#keys+1]="s."..k end table.sort(keys) K=table.concat(keys,",")')
assert R.eval('K')==E.eval('K')
same=[k for k in E.eval('NS.L').keys() if k!='SOUNDS' and R.eval('NS.L')[k]==E.eval('NS.L')[k]]; print('untranslated in ruRU:',same)
# Texts: a setting named in a text must be called exactly that in the window,
# and one thing has one name everywhere.
import re
NOTLABELS={'«скрыто»','«После бега»','«остановись»','"After running"'}
for W,pat in ((E,r'"[A-Z][^"]*"'),(R,r'«[^»]+(?:«[^»]*»)?[^»]*»')):
    T_=dict(W.eval('NS.L').items()); labels={v for v in T_.values() if isinstance(v,str)}
    for k,v in T_.items():
        if not isinstance(v,str) or not (k.endswith('_TIP') or k.startswith('LEARNED')): continue
        for q in re.findall(pat,v):
            tests+=1
            if q not in NOTLABELS and q[1:-1] not in labels: print('FAIL text',k,'names',q,'- no such setting'); sys.exit(1)
ALL=''.join(v for W in (E,R) for v in W.eval('NS.L').values() if isinstance(v,str))+rd(os.path.join(ADDON,'README.md'))
for old in ('кусок','куске','куска','orange part','"How early"','How long before the zone','асколько раньше','понарошку'):
    tests+=1
    if old in ALL: print('FAIL old wording is still there:',old); sys.exit(1)
if os.path.exists(PROBE):
    # probe together with the addon
    L=world(addons=('addon','probe'),pre='AutoShotProbeDB={log={"old"},volume=100,chat=true}; T.target=1; T.dist=20; T.inRange=true')
    L.execute('fire("START_AUTOREPEAT_SPELL"); step(.6); fire("PLAYER_SWING",2,2); fire("PLAYER_STARTED_MOVING"); step(1.5); fire("PLAYER_STOPPED_MOVING"); fire("PLAYER_STARTED_TURNING"); step(.2); fire("PLAYER_STOPPED_TURNING"); T.inRange=false T.dist=9.2 step(.1) fire("UI_ERROR_MESSAGE",57,"Target too close") fire("UI_ERROR_MESSAGE",57,"Target too close") T.inRange=true T.dist=9.6 step(.5); fire("UNIT_SPELLCAST_SUCCEEDED","player","x",2973) fire("UNIT_SPELLCAST_SUCCEEDED","player","x",75) fire("PLAYER_SWING",2,2); fire("STOP_AUTOREPEAT_SPELL"); SlashCmdList.AUTOSHOTPROBE("")')
    for l in L.eval('AutoShotProbeDB.log').values(): print('   ',l)
    check(L,'AutoShotProbeDB.chat==false and AutoShotProbeDB.volume==nil and AutoShotProbeDB.log[1]=="old"','probe migrated, old log kept')
    check(L,'not table.concat(AutoShotProbeDB.log,"\\n"):find("ERROR")','probe has no errors')
print('OK, checks:',tests)
