import sys, io, os
import lupa.lua51 as lupa
HERE=os.path.dirname(os.path.abspath(__file__))
ADDON=os.path.dirname(HERE)
# The recorder addon is a local test tool, not part of this repository.
PROBE=r'L:\Games\World of Warcraft\_forever_\Interface\AddOns\AutoShotProbe\AutoShotProbe.lua'
def rd(p): return io.open(p,encoding='utf-8').read()
mock=rd(os.path.join(HERE,'mock.lua'))
def world(cls='HUNTER',loc='enUS',pre='',addons=('cue',)):
    L=lupa.LuaRuntime(unpack_returned_tuples=True)
    L.execute(mock); L.execute(rd(os.path.join(HERE,'libmock.lua'))); L.execute(f'T.class="{cls}"; T.locale="{loc}"; AutoShotHelperDB={{standMs=700}}; '+pre)
    load=L.eval('function(src,name,addon,ns) local f,e=loadstring(src,name); if not f then error(e) end; f(addon,ns) end')
    if 'cue' in addons:
        ns=L.table()
        L.globals().NS=ns
        for f in ('Locale.lua','Core.lua','Options.lua','Minimap.lua','Learn.lua'): load(rd(os.path.join(ADDON,f)),'@'+f,'AutoShotHelper',ns)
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
check(L,'cl.shown and math.abs(cl.points[1][4]-200*(1-1.0/2))<1e-6','cue line at 1000 ms before')
L.execute('step(0.9)'); check(L,'#T.sounds==0','silent early')
L.execute('step(0.2)'); check(L,'#T.sounds==1 and T.sounds[1].kit==120 and T.sounds[1].vol==1 and T.sounds[1].ch=="Master" and math.abs(T.sounds[1].at-(t0+1.0))<0.02','signal 1.0 s before the shot')
L.execute('step(1)'); check(L,'#T.sounds==1 and not zone.shown and not cl.shown','marks gone, one signal')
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
L.execute('T.settings.AutoShotHelper_zone:SetValue(false); fire("PLAYER_SWING",2,2); step(0.1)'); check(L,'not zone.shown and not cl.shown','zone off'); L.execute('n=#T.sounds; step(2)'); check(L,'#T.sounds==n+1','sound works with zone off')
L.execute('T.settings.AutoShotHelper_zone:SetValue(true); fire("PLAYER_SWING",0.5,2); step(0.6)'); check(L,'true','swing shorter than the zone')
for d,r,shown in ((6,'false',True),(20,'true',False),(50,'false',True),(3,'false',True),(20,'true',False)):
    L.execute(f'T.target=1; T.dist={d}; T.inRange={r}; step(0.1)'); check(L,('strip.shown and strip.color[1]==1 and strip.color[2]==0.2' if shown else 'not strip.shown'),f'range {d} yd')
L.execute('T.inRange=false; T.callbacks["EditMode.Enter"](); step(.1)'); check(L,'not strip.shown','no strip in Edit Mode'); L.execute('T.callbacks["EditMode.Exit"](); step(.1)'); check(L,'strip.shown','strip back')
L.execute('T.inRange=nil; step(0.1)'); check(L,'not strip.shown','dead/friendly target')
L.execute('T.inRange=false; step(.1)'); check(L,'strip.shown','out of reach again'); L.execute('T.settings.AutoShotHelper_range:SetValue(false); step(0.1)'); check(L,'not strip.shown','range off')
L.execute('T.settings.AutoShotHelper_timerSize:SetValue(16)'); check(L,'T.label.font[2]==16','text size'); L.execute('T.settings.AutoShotHelper_timerSize:SetValue(10)'); check(L,'T.label.font[2]==10','text size back')
L.execute('T.settings.AutoShotHelper_blizzardBars:SetValue(false)'); check(L,'T.cvar==false','CVar switch')
L.execute('SlashCmdList.AUTOSHOTHELPER("")'); check(L,'T.opened==77','slash opens options')
L.execute('issecretvalue=function(v) return v==999 end; fire("PLAYER_SWING",999,2); step(.1)'); check(L,'not zone.shown','hidden duration')
L=world(cls='PRIEST'); check(L,'not T.registered and #T.prints==0 and AutoShotHelperDB==nil and #T.bar.textures==0' if False else 'not T.registered and #T.prints==0 and T.bar.textures==nil','other class: nothing'); L.execute('SlashCmdList.AUTOSHOTHELPER("")'); check(L,'#T.prints==1','other class: message')
L=world(pre='T.cvar=false'); check(L,'#T.prints==1 and T.prints[1]:find("turned off")~=nil','bars off message')
L=world(pre='SwingTimerRangedFrame=nil'); check(L,'#T.prints==1 and T.prints[1]:find("not found")~=nil','no bar'); L.execute('fire("START_AUTOREPEAT_SPELL"); fire("PLAYER_SWING",2,2); step(2.1)'); check(L,'#T.sounds==1','sound works without the bar')
L=world(pre='AutoShotHelperDB={standMs=650, sound="bad", volume=20}'); check(L,'NS.db.standMs==650 and NS.db.sound==true and NS.db.volume==20 and NS.db.version==1','saved settings kept, broken repaired')
L=world(pre='AutoShotHelperDB={version=2, soundKit=3175, shotKit=120, volume=100}'); check(L,'NS.db.soundKit==120 and NS.db.shotKit==120','removed sound falls back, kept sound stays')
L=world(pre='AutoShotHelperDB={version=2, volume=500}'); check(L,'NS.db.volume==100','volume above 100 % from v0.3/0.4 clamped to 100')

L=world(pre='AutoShotHelperDB=nil'); check(L,'NS.db.standMs==600 and NS.DEFAULTS.standMs==600','new player starts at 600 ms')
# ---- options that depend on a checkbox
L=world()
check(L,'T.inits.AutoShotHelper_soundKit.parent==T.inits.AutoShotHelper_sound and T.inits.AutoShotHelper_leadMs.parent==T.inits.AutoShotHelper_sound and T.inits.AutoShotHelper_movingOnly.parent==T.inits.AutoShotHelper_sound','stop-signal options sit under their checkbox')
check(L,'T.inits.AutoShotHelper_shotKit.parent==T.inits.AutoShotHelper_shotSound and T.inits.AutoShotHelper_volume.parent==nil','shot sound under its checkbox, volume shared')
check(L,'T.inits.AutoShotHelper_soundKit.predicate()==true and T.inits.AutoShotHelper_shotKit.predicate()==false','enabled only while the checkbox is on')
L.execute('T.settings.AutoShotHelper_sound:SetValue(false); T.settings.AutoShotHelper_shotSound:SetValue(true)'); check(L,'T.inits.AutoShotHelper_leadMs.predicate()==false and T.inits.AutoShotHelper_shotKit.predicate()==true','follows the checkboxes')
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
L.execute('step(0.9); fire("PLAYER_SWING",2,2)'); check(L,'late.shown and late.text=="+0.40"','second number replaces it')
L.execute('step(0.7)'); check(L,'late.shown and late.text=="+0.40"','the first number\'s timer does not hide the second')
L.execute('step(0.9)'); check(L,'not late.shown','second hidden on its own time')
L.execute('step(1.0); fire("PLAYER_SWING",2,2)'); check(L,'late.shown and late.text=="+0.60"','shown again')
L.execute('T.callbacks["EditMode.Enter"]()'); check(L,'not late.shown','Edit Mode hides it'); L.execute('T.callbacks["EditMode.Exit"]()')
L.execute('step(2.5); T.callbacks["EditMode.Enter"](); fire("PLAYER_SWING",2,2)'); check(L,'not late.shown','not shown in Edit Mode'); L.execute('T.callbacks["EditMode.Exit"]()')
L.execute('step(2); fire("WEAPON_SLOT_CHANGED"); step(0.5); fire("PLAYER_SWING",2,2)'); check(L,'not late.shown','weapon changed: no number')
L.execute('T.settings.AutoShotHelper_lateText:SetValue(false); step(2.5); fire("PLAYER_SWING",2,2)'); check(L,'not late.shown','option off')
L.execute('T.settings.AutoShotHelper_lateText:SetValue(true); T.settings.AutoShotHelper_timerSize:SetValue(16); step(2.5); fire("PLAYER_SWING",2,2)'); check(L,'late.shown and late.font[2]==18','follows the time text size')
L.execute('fire("STOP_AUTOREPEAT_SPELL"); step(2.5); fire("PLAYER_SWING",2,2)'); check(L,'late.text=="+0.50"','Auto Shot off: no new number')
# ---- learning the stand-still time
CYCLE = """
function cycle(lead, late, opts)
  opts = opts or {}
  step(0.2); T.speed = 7; fire("PLAYER_STARTED_MOVING")
  step(2.05 - 0.2 - lead); T.speed = 0; fire("PLAYER_STOPPED_MOVING")
  if opts.error then fire("UI_ERROR_MESSAGE", 50, "Target needs to be in front of you") end
  if opts.cast then fire("UNIT_SPELLCAST_START", "player", "x", opts.cast) end
  if opts.event then fire(opts.event, "player", 1) end
  step(lead + late); fire("PLAYER_SWING", opts.dur or 2.05, 2)
end
function begin() T.latency = 70; fire("START_AUTOREPEAT_SPELL"); fire("PLAYER_SWING", 2.05, 2) end
"""
def lworld(pre=''):
    L=world(pre=pre); L.execute(CYCLE); L.execute('begin()'); return L
L=lworld()
check(L,'NS.db.learn==true and #NS.db.samples==0','learning on by default, no stops yet')
L.execute('for i=1,8 do cycle(0.83, 0.02) end; n=#T.prints; fire("PLAYER_REGEN_ENABLED")')
check(L,'#NS.db.samples==8 and NS.db.samples[1].ms==760 and NS.db.samples[1].late==false','on-time stops recorded without latency')
check(L,'NS.db.standMs==700 and #T.prints==n','early stops alone change nothing')
L.execute('for i=1,3 do cycle(0.80, 0.5) end; fire("PLAYER_REGEN_ENABLED")')
check(L,'NS.db.samples[11].late==true and NS.db.samples[11].ms==730','late stop recorded')
check(L,'NS.db.standMs==740 and #T.prints==n+1 and T.prints[#T.prints]:find("700 ms → 740 ms")~=nil','late stops make the zone longer, with a message')
check(L,'math.abs(T.bar.textures[1].width-200*(0.74+0.07)/2.05)<1e-6','zone redrawn with the learned time')
L.execute('fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.standMs==740 and #T.prints==n+1','nothing new, no change')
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
L.execute('cycle(0.80, 0.5); fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.standMs==740','two late stops: longer')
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
L=lworld(); L.execute('for i=1,7 do cycle(0.4, 0.5) end; fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.standMs==700','fewer than 8 stops: wait')
L=lworld(); L.execute('for i=1,10 do cycle(0.62, 0.02) end; fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.standMs==650 and NS.db.samples[1].ms==550','on time with shorter stops: zone shrinks by one step')
L=lworld(); L.execute('T.settings.AutoShotHelper_learn:SetValue(false); for i=1,10 do cycle(0.97, 0.5) end; fire("PLAYER_REGEN_ENABLED")'); check(L,'NS.db.standMs==700','learning off')
L.execute('T.settings.AutoShotHelper_standMs:SetValue(800)'); check(L,'#NS.db.samples==0 and NS.db.standMs==800','slider by hand forgets the stops')
# the in-game stops from 2026-12-21 (latency removed): on time 687..937, late 307..525
L.execute("""s={}; for _,v in ipairs({687,700,733,760,800,850,900,937,700}) do s[#s+1]={ms=v,late=false} end
for _,v in ipairs({307,400,450,500,525,480}) do s[#s+1]={ms=v,late=true} end""")
check(L,'NS.BestStandMs(s, 700)==690 and NS.BestStandMs(s, 600)==600 and NS.BestStandMs(s, 500)==530','real data: 530..690 fits, the nearest to the current time wins')
L=world(pre='AutoShotHelperDB={standMs=3000, samples="x"}'); check(L,'NS.db.standMs==1000 and type(NS.db.samples)=="table"','bad saved values fixed')
# minimap button and addon menu
L=world(); check(L,'T.dbicon.objects.AutoShotHelper~=nil and T.dbicon.shown.AutoShotHelper and T.dbicon.compartment.AutoShotHelper and T.dbicon.broker.icon==132369','button and menu entry by default')
check(L,'T.settings.AutoShotHelper_minimapButton~=nil and T.settings.AutoShotHelper_addonMenu~=nil','minimap options exist')
L.execute('T.settings.AutoShotHelper_minimapButton:SetValue(false); T.settings.AutoShotHelper_addonMenu:SetValue(false)'); check(L,'not T.dbicon.shown.AutoShotHelper and AutoShotHelperDB.minimap.hide==true and not T.dbicon.compartment.AutoShotHelper and AutoShotHelperDB.minimap.showInCompartment==nil','both off, saved')
L.execute('T.dbicon.broker.OnClick(nil,"LeftButton")'); check(L,'T.opened==77','click opens options')
L.execute('T.opened=nil; T.combat=true; T.dbicon.broker.OnClick(nil,"LeftButton")'); check(L,'T.opened==nil and T.prints[#T.prints]:find("after the fight")~=nil','no options in combat')
L.execute('tt={lines={}}; function tt:AddLine(t) self.lines[#self.lines+1]=t end; T.dbicon.broker.OnTooltipShow(tt)'); check(L,'#tt.lines==2','tooltip')
L=world(pre='AutoShotHelperDB={version=2, minimap={hide=true}}'); check(L,'not T.dbicon.shown.AutoShotHelper and not T.dbicon.compartment.AutoShotHelper','saved choice kept after reload')
L=world(pre='T.compartmentAvailable=false'); check(L,'T.settings.AutoShotHelper_addonMenu==nil and T.settings.AutoShotHelper_minimapButton~=nil','no menu option without the game menu')
R=world(loc='ruRU'); E=world()
R.execute('keys={} for k,v in pairs(NS.L) do keys[#keys+1]=k..type(v) end for k in pairs(NS.L.SOUNDS) do keys[#keys+1]="s."..k end table.sort(keys) K=table.concat(keys,",")')
E.execute('keys={} for k,v in pairs(NS.L) do keys[#keys+1]=k..type(v) end for k in pairs(NS.L.SOUNDS) do keys[#keys+1]="s."..k end table.sort(keys) K=table.concat(keys,",")')
assert R.eval('K')==E.eval('K')
same=[k for k in E.eval('NS.L').keys() if k!='SOUNDS' and R.eval('NS.L')[k]==E.eval('NS.L')[k]]; print('untranslated in ruRU:',same)
if os.path.exists(PROBE):
    # probe together with the addon
    L=world(addons=('cue','probe'),pre='AutoShotProbeDB={log={"old"},volume=100,chat=true}; T.target=1; T.dist=20; T.inRange=true')
    L.execute('fire("START_AUTOREPEAT_SPELL"); step(.6); fire("PLAYER_SWING",2,2); fire("PLAYER_STARTED_MOVING"); step(1.5); fire("PLAYER_STOPPED_MOVING"); fire("PLAYER_STARTED_TURNING"); step(.2); fire("PLAYER_STOPPED_TURNING"); T.inRange=false T.dist=9.2 step(.1) fire("UI_ERROR_MESSAGE",57,"Target too close") fire("UI_ERROR_MESSAGE",57,"Target too close") T.inRange=true T.dist=9.6 step(.5); fire("UNIT_SPELLCAST_SUCCEEDED","player","x",2973) fire("UNIT_SPELLCAST_SUCCEEDED","player","x",75) fire("PLAYER_SWING",2,2); fire("STOP_AUTOREPEAT_SPELL"); SlashCmdList.AUTOSHOTPROBE("")')
    for l in L.eval('AutoShotProbeDB.log').values(): print('   ',l)
    check(L,'AutoShotProbeDB.chat==false and AutoShotProbeDB.volume==nil and AutoShotProbeDB.log[1]=="old"','probe migrated, old log kept')
    check(L,'not table.concat(AutoShotProbeDB.log,"\\n"):find("ERROR")','probe has no errors')
print('OK, checks:',tests)
