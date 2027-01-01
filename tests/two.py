"""Dwóch graczy: dwie niezależne kopie skryptu wymieniają wiadomości. Uruchom: python3 tests/two.py (pip install lupa)"""
import lupa.luajit21 as lj, sys
src = open('tests/test.lua').read(); src = src[:src.index('-- 1. klawiatura')]
for n in ('boot', 'crash', 'park', 'run', 'shown', 'calls'): src = src.replace('local function %s(' % n, 'function %s(' % n)
src = src.replace('local E\n', 'E=nil\n')
NAMES = ['Maciej', 'Jan', 'Ola']
ok = bad = 0
def check(n, c):
    global ok, bad
    if c: ok += 1
    else: bad += 1; print('FAIL:', n)
class Player:
    all = []
    def __init__(s, i, opt='{}'):
        s.i = i; Player.all.append(s); s.r = lj.LuaRuntime(encoding='utf-8'); s.r.execute(src); s.r.execute('boot(%s)' % opt)
        s.r.execute("ac.getDriverName=function(i) if i==0 then return '%s' end return E.others[i] and E.others[i].driver end; E.car.sessionID=%d; LOG={}; ac.log=function(x) LOG[#LOG+1]=x end" % (NAMES[i], 10 + i))
        s.r.execute('''function other(i, id, name) local w={}; for k=0,3 do w[k]={position=vec3(k%2==0 and 0.8 or -0.8,0.33,k<2 and 1.3 or -1.3),tyreWidth=0.28} end
          local b=mat4x4.translation(vec3()); function b:clone() return mat4x4.translation(vec3()) end
          E.others[i]={index=i,sessionID=id,isConnected=true,isInPitlane=true,driver=name,team='FR',position=vec3(5,0,5),wheels=w,bodyTransform=b,worldToLocal=mat4x4.translation(vec3()),aabbCenter=vec3(0,0.6,0),aabbSize=vec3(2,1.2,4.6),enginePosition=1} end
          sel=function(x) for i,v in ipairs(E.text) do if v:find(x,1,true) then return true end end return false end''')
        s.sent = {}
    def ev(s, x): return s.r.eval(x)
    def text(s): return ' | '.join(str(x) for x in s.r.globals().E.text.values())
    def has(s, x): return x in s.text()
    def key(s, k, v): s.r.execute('E.keys.%s=%s' % (k, 'true' if v else 'nil'))
def world(n, opts=None):
    P = [Player(i, (opts or {}).get(i, '{}')) for i in range(n)]
    for a in P:
        k = 0
        for b in P:
            if a is not b: k += 1; a.r.execute("other(%d,%d,'%s')" % (k, 10 + b.i, NAMES[b.i])); a.__dict__.setdefault('idx', {})[b.i] = k
    return P
def frame(P, cut=()):
    for p in P: p.r.execute('run(0.02)')
    for a in P:
        net = a.r.globals().E.net
        for name in list(net):
            L = net[name].sent; n = len(L)
            for q in range(a.sent.get(name, 0) + 1, n + 1):
                m = {k: v for k, v in L[q].items()}
                if a.i in cut: continue
                for b in P:
                    if b is a or b.i in cut: continue
                    e = b.r.globals().E
                    e.net[name].cb(e.others[b.idx[a.i]], b.r.table_from(m))
            a.sent[name] = n
def run(P, sec, until=None, cut=(), each=None):
    for _ in range(int(sec / 0.02)):
        if each: each()
        frame(P, cut)
        if until and until(): return True
    return until is None
def press(P, p, k, t=0.06): p.key(k, True); run(P, t); p.key(k, False); run(P, 0.08)
def robot(p, st):  # czyta podpowiedzi jak kierowca
    s = p.text()
    if 'PUŚĆ' in s or 'Puść ' in s: on = False
    elif 'Co robisz' in s: on = False
    else: on = any(x in s for x in ('Naciśnij', 'puść na zielonym', 'Trzymaj', 'Pompuj')) or ('Przytrzymaj' in s and 'pomagać' not in s and 'wybrać' not in s and 'otworzyć' not in s)
    if 'Pompuj' in s: st['n'] = st.get('n', 0) + 1; on = st['n'] % 12 < 6
    p.key('sp', on)
def start(P, jack=False):
    a, b = P[0], P[1]
    a.r.execute('E.car.damage[0]=60; E.car.suspensionDamage[0]=0.5; E.car.wheels[3].isBlown=true')
    b.r.execute('E.car.isInPitlane=true'); run(P, 2.2); a.r.execute('park()'); run(P, .2)
    press(P, a, 'sp', .7); press(P, a, 'sp')
def pick(P, b, what):
    b.key('sp', True); run(P, .8); b.key('sp', False); run(P, .1)
    return b.text()

# 1. kolega bierze prawy tył, ja robię lewy przód
for jack in (False, True):
    o = '{jack=true}' if jack else '{}'
    P = world(2, {0: o, 1: o}); a, b = P; start(P)
    check('właściciel zaczął', a.has('lewa strona' if jack else 'lewy przód')); run(P, .5)
    check('kolega widzi propozycję', b.has('Maciej:') and b.has('żeby wybrać pracę'))
    txt = pick(P, b, ''); check('lista wolnych prac: ' + txt[:160], 'Co robisz przy aucie: Maciej' in txt and 'Koło (prawy tył)' in txt and 'Nadwozie: przód' in txt and 'lewy przód' not in txt)
    press(P, b, 'sp'); run(P, 1.5); check('pracuje przy prawym tyle: ' + b.text()[:80], b.has('prawa strona' if jack else 'prawy tył') and b.has('Wsuń podnośnik' if jack else 'Odkręć nakrętki'))
    check('widzę kolegę', a.has('Jan: koło (prawy tył)')); check('nikt nie rusza auta kolegi', b.ev('E.car.fuel') == 33)
    sa, sb = {}, {}; seen = {'off': False, 'wait': False, 'both': False}
    def both():
        robot(a, sa); robot(b, sb)
        v = a.r.globals().E.vis
        if v['TYRE_RR'] is False: seen['off'] = True
        if v['TYRE_RR'] is False and v['TYRE_LF'] is False: seen['both'] = True
        if a.has('Czekasz na kolegę'): seen['wait'] = True
    done = run(P, 90, lambda: a.has('Naprawa skończona'), each=both)
    check('całość skończona', done); check('zdjęte koło kolegi widać u mnie', seen['off']); check('oba koła zdjęte naraz', jack or seen['both'])
    a.key('sp', False); b.key('sp', False); run(P, 4)
    A = a.r.globals().E
    calls = [[y for y in x.values()] for x in A.calls.values()]
    check('nowa opona prawy tył: %s' % [c for c in calls if c[0] == 'compound'], any(c[0] == 'compound' and c[2] == 3 for c in calls)); check('wahacz naprawiony', A.car.suspensionDamage[0] == 0 and A.car.damage[0] == 0)
    check('wszystko wróciło', A.vis['TYRE_RR'] is True and A.vis['TYRE_LF'] is True and b.r.globals().E.vis['TYRE_RR'] is True)
    check('śmieci usunięte', all(c.dead for c in A.copies.values()) and all(c.dead for c in b.r.globals().E.copies.values()))
    check('czat z nazwiskiem: %s' % (A.chat[1] if len(A.chat) else ''), len(A.chat) == 1 and '[Jan]' in A.chat[1]); check('Jan nic nie naprawił u siebie', not [1 for x in b.r.globals().E.calls.values() if x[1] in ('compound', 'susp', 'reset')])
    check('rekord Jana w obu tabelach', '~Jan~' in A.saved.rec and '~Jan~' in b.r.globals().E.saved.rec)
    check('Jan ma znów swoje auto', b.r.globals().E.cam.dead)
    if jack: check('auto opuszczone', A.lift < 0.005)
    run(P, 1); check('nie pyta dalej o auto Macieja', not b.has('Maciej:'))

# 1b. właściciel zmienia listę, gdy kolega pracuje: jego praca zostaje, reszta według nowego wyboru
P = world(2, {0: '{jack=true}', 1: '{jack=true}'}); a, b = P; start(P); run(P, .5); pick(P, b, ''); press(P, b, 'sp'); run(P, 1); sa, sb = {}, {}
run(P, 6, lambda: a.has('Odkręć sworzeń'), each=lambda: (robot(a, sa), robot(b, sb))); a.key('sp', False); press(P, a, 'bk'); check('lista przy koledze', a.has('Zmień listę prac'))
lock = False
for _ in range(14):
    lock = lock or a.has('robi Jan')
    if a.has('Nadwozie: przód') and not lock: pass
    press(P, a, 'd')
check('praca kolegi zablokowana', lock); was = b.text()[:40]; robot(b, sb); run(P, 1, each=lambda: robot(b, sb)); check('kolega pracuje dalej przy otwartej liście', b.text()[:40] != was or b.has('prawy tył'))
for _ in range(14):
    if a.r.eval("(function() for i,x in ipairs(E.text) do if x:find('^<  ') then return E.text[i-1] end end return '' end)()") == 'Nadwozie: przód': break
    press(P, a, 'u')
press(P, a, 'r'); press(P, a, 't'); run(P, .3); check('kolega ma dalej swoją pracę: ' + b.text()[:60], b.has('prawy tył') or b.has('prawa strona') or b.has('Gotowe'))
check('koniec po zmianie: ' + a.text()[:80], run(P, 90, lambda: a.has('Naprawa skończona'), each=lambda: (robot(a, sa), robot(b, sb)))); a.key('sp', False); b.key('sp', False); run(P, 3); A = a.r.globals().E
check('zderzak został, koło kolegi założone', A.car.damage[0] == 60 and any(x[1] == 'compound' and x[3] == 3 for x in A.calls.values()) and A.lift < .005 and A.car.suspensionDamage[0] == 0)

# 2. kolega byle jak dokręca: luźne koło mam ja
P = world(2); a, b = P; start(P); run(P, .5); pick(P, b, ''); press(P, b, 'sp'); run(P, 1)
sa, sb = {}, {'h': 0}
def sloppy():
    robot(a, sa); robot(b, sb); s = b.text()
    if 'puść na zielonym' in s: sb['h'] += .02; b.key('sp', sb['h'] < .6); sb['h'] = 0 if sb['h'] > .7 else sb['h']
check('skończone', run(P, 120, lambda: a.has('Naprawa skończona'), each=sloppy)); check('bez rekordu Jana', '~Jan~' not in a.r.globals().E.saved.rec); a.key('sp', False)
a.r.execute('E.car.isInPit,E.car.isInPitlane,E.car.speedKmh,E.car.speedMs=false,false,100,28'); run(P, 14); check('luźne koło u mnie', a.has('Koło jest luźne'))

# 3. kolega wychodzi w połowie: praca wraca do mnie
for how in ('quit', 'net'):
    P = world(2); a, b = P; start(P); run(P, .5); pick(P, b, ''); press(P, b, 'sp'); run(P, 1); sb = {}
    check('zdjął koło', run(P, 20, lambda: a.r.globals().E.vis['TYRE_RR'] is False, each=lambda: robot(b, sb))); b.key('sp', False); run(P, .2)
    if how == 'quit': press(P, b, 'bk', 1.0); run(P, 1); check('Jan wolny', not b.has('Zdejmij') and b.r.globals().E.cam.dead is True)
    else: run(P, 7, cut=(1,))
    check('koło wróciło na auto (%s)' % how, a.r.globals().E.vis['TYRE_RR'] is True); sa = {}
    cut = (1,) if how == 'net' else ()
    check('robię wszystko sam (%s)' % how, run(P, 90, lambda: a.has('Naprawa skończona'), cut=cut, each=lambda: robot(a, sa)))
    if how == 'net': run(P, 8, cut=cut); check('Jan po zerwaniu wraca do siebie', not b.has('Załóż') and not b.has('Odkręć'))

# 4. czekam na kolegę, a potem przerywam dopiero po nim
P = world(2); a, b = P; start(P); run(P, .5); pick(P, b, ''); press(P, b, 'sp'); run(P, 1); sa = {}
check('czekam', run(P, 60, lambda: a.has('Czekasz na kolegę'), each=lambda: robot(a, sa))); a.key('sp', False); run(P, .1); check('na kogo: ' + a.text()[:120], a.has('Jan: koło (prawy tył)')); press(P, a, 'bk', 1.0); check('nie mogę przerwać', a.has('Kolega jeszcze pracuje'))
sb = {}; check('po nim koniec', run(P, 40, lambda: a.has('Naprawa skończona'), each=lambda: robot(b, sb)))

# 5. trzech graczy: dwóch pomaga, nie biorą tej samej pracy; właściciel przerywa po ich wyjściu
P = world(3); a, b, c = P; start(P); c.r.execute('E.car.isInPitlane=true'); run(P, 1)
b.key('sp', True); c.key('sp', True); run(P, .8); b.key('sp', False); c.key('sp', False); run(P, .1); b.key('sp', True); c.key('sp', True); run(P, .06); b.key('sp', False); c.key('sp', False); run(P, 2)
w = [p.has('prawy tył') and p.has('Odkręć') for p in (b, c)]; check('tylko jeden dostał koło: %s' % w, sum(w) == 1); lost = c if w[0] else b; run(P, .3); check('drugi widzi, co zostało', lost.has('żeby wybrać pracę'))
S = [{}, {}, {}]
lost.key('sp', True); run(P, .8); lost.key('sp', False); run(P, .1); check('został zderzak', lost.has('Nadwozie: przód') and not lost.has('prawy tył')); press(P, lost, 'sp'); run(P, 1)
check('we trzech', run(P, 90, lambda: a.has('Naprawa skończona'), each=lambda: [robot(p, S[p.i]) for p in P])); run(P, 3); check('zrobione', a.r.globals().E.car.damage[0] == 0 and a.r.globals().E.vis['BODY'] is True)

# 6. obaj naprawiają swoje auta jednocześnie
P = world(2); a, b = P
for p in P: p.r.execute('E.car.damage[0]=60'); 
run(P, 2.2)
for p in P: p.r.execute('park()'); p.key('sp', True)
run(P, .8); [p.key('sp', False) for p in P]; run(P, .1); [p.key('sp', True) for p in P]; run(P, .06); [p.key('sp', False) for p in P]; run(P, .2)
check('każdy przy swoim', a.has('Odkręć uszkodzoną część') and b.has('Odkręć uszkodzoną część')); S = [{}, {}]; fin = set()
def both2():
    for p in P:
        if p.has('Naprawa skończona'): fin.add(p.i)
        robot(p, S[p.i])
run(P, 30, lambda: len(fin) == 2, each=both2); run(P, 2); check('obaj skończyli', len(fin) == 2 and a.r.globals().E.car.damage[0] == 0 and b.r.globals().E.car.damage[0] == 0)
# 7. podnośnik na stronę: oba lewe koła, właściciel podnosi, kolega dostaje tylne lewe już w górze
P = world(2, {0: '{jack=true}', 1: '{jack=true}'}); a, b = P
a.r.execute('E.car.suspensionDamage[0]=0.5; E.car.wheels[2].isBlown=true'); b.r.execute('E.car.isInPitlane=true'); run(P, 2.2); a.r.execute('park()'); run(P, .2); press(P, a, 'sp', .7); press(P, a, 'sp'); run(P, 1)
check('lewa strona', a.has('lewa strona')); check('kolega czeka, aż auto będzie w górze', not b.has('żeby wybrać pracę')); sa, sb = {}, {}
check('w górze', run(P, 20, lambda: a.has('Odkręć nakrętki'), each=lambda: robot(a, sa))); a.key('sp', False); run(P, 1); pick(P, b, ''); press(P, b, 'sp'); run(P, 1)
check('kolega nie podnosi drugi raz: ' + b.text()[:60], b.has('Odkręć nakrętki') and b.has('lewy tył')); A = a.r.globals().E; low, both_off, jacks = [9], [False], [0]
def sides():
    robot(a, sa); robot(b, sb); n = {'TYRE_LF', 'TYRE_LR'}
    if any(A.vis[x] is False for x in n): low[0] = min(low[0], A.lift)
    if all(A.vis[x] is False for x in n): both_off[0] = True
    jacks[0] = max(jacks[0], sum(1 for c in A.copies.values() if c.id.find('jackArm') >= 0 and not c.dead))
check('koniec', run(P, 90, lambda: a.has('Naprawa skończona'), each=sides)); a.key('sp', False); b.key('sp', False); run(P, 4)
check('obaj na jednym podnośniku: %s %s' % (both_off, jacks), both_off[0] and jacks[0] == 1); check('auto nie opadło w trakcie: %.3f' % low[0], low[0] > 0.08); check('na ziemi', A.lift < 0.005 and all(c.dead for c in A.copies.values()) and all(c.dead for c in b.r.globals().E.copies.values()))
# 8. awarie: ja leżę pod autem, kolega robi silnik, a rywal z innego zespołu widzi maskę i zderzak zdjęte z mojego auta
o = "{jack=true,cfg={FAULTS='WSZYSTKO',FAULT_CHANCE=0,DIAGNOSTICS='LATWA',TEST_MODE=1}}"
P = world(3, {0: o, 1: o, 2: o}); a, b, c = P
HOOD = "E.nodes[#E.nodes+1]={'HOOD',{'HOOD'},vec3(),{vec3(-0.5,0.8,1),vec3(0.5,0.8,1),vec3(0,0.85,1.5)},{0,1,2},80}"
for p in P: p.r.execute(HOOD)
c.r.execute("for _,x in pairs(E.others) do x.team='INNY' end; E.sim.cameraPosition=vec3(5,1,3)")
for n in ('cewki', 'wydech'): a.r.execute("E.click='%s'; E.panel(); E.click=nil" % n)
a.r.execute('E.car.damage[0]=60'); b.r.execute('E.car.isInPitlane=true'); run(P, 2.2); a.r.execute('park()'); run(P, .2); press(P, a, 'sp', .7); press(P, a, 'sp'); run(P, 1)
txt = pick(P, b, ''); check('kolega może wziąć silnik: ' + txt[:140], 'Cewki' in txt and 'Nadwozie: przód' in txt)
while not b.has('<  weź') or b.text().split('|')[2].strip() not in ('Nadwozie: przód',):
    n = [x.strip() for x in b.text().split('|')]; want = [k for k, x in enumerate(n) if x == 'Cewki']
    break
P2 = b.text(); press(P, b, 'd'); press(P, b, 'sp'); run(P, 1.5); check('kolega przy masce: ' + b.text()[:60], b.has('Podnieś maskę') or b.has('Odkręć: cewki') or b.has('Odkręć uszkodzoną'))
sa, sb, saw = {}, {}, {'hood': 0, 'bump': 0, 'label': set()}
def all3():
    robot(a, sa); robot(b, sb)
    if b.has('żeby wybrać') : b.key('sp', True)
    v = c.r.globals().E.vis
    if v['HOOD'] is False: saw['hood'] = 1
    if v['BODY'] is False: saw['bump'] = 1
    for x in c.r.globals().E.text.values():
        if 'pracuje pod' in str(x) or 'naprawia' in str(x): saw['label'].add(str(x).split('   ')[0])
check('awarie we dwóch', run(P, 160, lambda: a.has('Naprawa skończona'), each=all3)); a.key('sp', False); b.key('sp', False); run(P, 8)
check('rywal widział maskę i zderzak: %s' % saw, saw['hood'] and saw['bump']); check('rywal widział, co robię', any('wydech' in x for x in saw['label']))
print(c.r.globals().E.vis['HOOD'],c.r.globals().E.vis['BODY'],[(p.i,x.id) for p in P for x in p.r.globals().E.copies.values() if not x.dead][:9]); check('u rywala wszystko wróciło', c.r.globals().E.vis['HOOD'] is True and c.r.globals().E.vis['BODY'] is True); check('auto na ziemi', a.r.globals().E.lift < .005)
check('nic nie leży', all(all(x.dead for x in p.r.globals().E.copies.values()) for p in P))
# 9. wspólny plan awarii: wszyscy dostają to samo na tym samym okrążeniu, także ten, kto dołączy później
o = "{cfg={FAULTS='WSZYSTKO',FAULTS_FROM='LOSOWE',FAULT_LAPS=4,DIAGNOSTICS='LATWA'}}"
P = world(3, {0: o, 1: o, 2: o}); a, b, c = P
for k, p in enumerate(P): p.r.execute('math.randomseed(%d); E.car.rpm,E.car.speedKmh,E.car.speedMs,E.car.gear,E.car.lapCount,E.car.splinePosition=6000,150,42,3,0,0.5' % (k * 77 + 5)); p.got = []
run(P, 30, cut=(2,)); run(P, 30)
for lap in range(1, 24):
    for p in P: p.r.execute('E.car.lapCount,E.car.splinePosition=%d,0.94' % lap)
    before = [len(p.r.globals().LOG) for p in P]; run(P, .1)
    for p, n in zip(P, before): p.got += [(lap, str(p.r.globals().LOG[q]).split('fault: ')[1]) for q in range(n + 1, len(p.r.globals().LOG) + 1) if 'fault: ' in str(p.r.globals().LOG[q])]
check('ten sam plan: %s' % a.got, len(a.got) >= 3 and a.got == b.got == c.got)
# 10. setup ręczny: kolega widzi, że zmieniam setup, ale może wziąć tylko naprawy
GAME = """game=function() E.setup={}; for _,x in ipairs({{'SPRING_RATE_LF',44,37,58},{'CAMBER_LF',-17,-38,8},{'CAMBER_RR',-10,-22,15},{'ARB_FRONT',2,0,4}}) do E.setup[#E.setup+1]={name=x[1],label=x[1],value=x[2],min=x[3],max=x[4],step=1,displayMultiplier=1,units='',visible=true,readOnly=false} end
  ac.getSetupSpinners=function() local r={}; for i,x in ipairs(E.setup) do local c={}; for k,v in pairs(x) do c[k]=v end; r[i]=c end return r end; E.sim.currentSessionTime=60000; E.sim.isInMainMenu=true end"""
o = '{jack=true,cfg={MANUAL_SETUP=1},%s}' % GAME
P = world(2, {0: o, 1: o}); a, b = P; run(P, 1.5)
for p in P: p.r.execute('E.sim.isInMainMenu=false')
run(P, 1.5)
for p in P: p.r.execute('E.car.speedKmh,E.car.speedMs=60,16')
run(P, 1); b.r.execute('E.car.speedKmh,E.car.speedMs,E.car.isInPitlane=0,0,true'); a.r.execute('E.car.damage[0]=60; park()'); run(P, 2.2)
a.r.execute("E.sim.isInMainMenu=true"); run(P, .5); a.r.execute("E.setup[1].value=51; E.setup[2].value=-20; E.setup[4].value=3"); run(P, .5); a.r.execute("E.sim.isInMainMenu=false"); run(P, 1.7)
check('lista z setupem: ' + a.text()[:120], a.has('Setup: lewy przód') and a.has('Setup: pod autem')); press(P, a, 't'); run(P, 1); txt = pick(P, b, '')
check('kolega: tylko zderzak: ' + txt[:160], 'Nadwozie: przód' in txt and 'etup' not in txt and 'pod autem' not in txt and 'lewy przód' not in txt); press(P, b, 'sp'); run(P, 1); check('kolega przy zderzaku', b.has('Odkręć uszkodzoną część'))
sa, sb, told = {}, {}, set()
def tune():
    s = a.text()
    if 'jest ' in s and 'ma być' in s: # podziałka: kręcić, aż wartość się zgodzi
        x = s.split('jest ')[1]; same = x.split(',')[0] == x.split('ma być ')[1].split(' |')[0]; sa['eq'] = sa.get('eq', 0) + 1 if same else 0
        a.key('sp', 'Puść' not in s and ('Zablokuj' in s or sa['eq'] < 8))
    elif 'Naciskaj' in s: sa['n'] = sa.get('n', 0) + 1; a.key('sp', sa['n'] % 8 < 4)
    else: robot(a, sa)
    robot(b, sb)
    for w in b.text().split(' | '):
        if 'Maciej' in w: told.add(w)
check('setup i zderzak we dwóch: ' + a.text()[:80], run(P, 120, lambda: a.has('Naprawa skończona'), each=tune)); a.key('sp', False); b.key('sp', False); run(P, 3)
A = a.r.globals().E; check('kolega widział, że zmieniam setup: %s' % sorted(told), any('zmienia setup' in x for x in told)); check('zderzak cały, auto wolne', A.car.damage[0] == 0 and A.lift < .005 and not a.has('Setup zmieniony'))
check('nic nie leży po setupie', all(all(x.dead for x in p.r.globals().E.copies.values()) for p in P)); check('u kolegi setup bez zmian', not b.has('Setup zmieniony'))
for q in Player.all: check('bez błędów mechanika', not any('failed' in str(x) for x in q.r.globals().LOG.values()))
print(ok, 'OK,', bad, 'błędów'); sys.exit(bad > 0)
