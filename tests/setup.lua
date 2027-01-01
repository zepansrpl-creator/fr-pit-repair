-- Setup ustawiany ręcznie, na prawdziwych pozycjach i zakresach Mazdy MX-5 Cup. Uruchom z katalogu projektu: luajit tests/setup.lua
do -- ta sama atrapa gry co w tests/test.lua
  local f = assert(io.open('tests/test.lua', 'rb')); local src = f:read('*a'); f:close()
  src = src:sub(1, src:find('-- 1. klawiatura', 1, true) - 1):gsub('local E\n', 'E = nil\n')
  for _, n in ipairs({ 'boot', 'crash', 'park', 'run', 'shown', 'calls' }) do src = src:gsub('local function ' .. n .. '%(', 'function ' .. n .. '(') end
  assert(loadstring(src .. '\nLOGIC = L'))()
end
local L = LOGIC
local pass, fail = 0, 0
local function check(name, c) if c then pass = pass + 1 else fail = fail + 1; print('FAIL: ' .. name) end return c end

-- setup.ini auta ks_mazda_mx5_cup: nazwa, MIN, MAX, STEP, SHOW_CLICKS, jednostka
local MX5 = {}
for i, w in ipairs({ 'LF', 'RF', 'LR', 'RR' }) do
  local front = i < 3
  MX5[#MX5 + 1] = { 'PRESSURE_' .. w, 15, 40, 1, 0, 'psi' }
  MX5[#MX5 + 1] = { 'CAMBER_' .. w, front and -3.8 or -2.2, front and 0.8 or 1.5, 1, 0, '°' }
  MX5[#MX5 + 1] = { 'TOE_OUT_' .. w, front and -60 or -170, front and 60 or 0, front and 10 or 5, 2, '' }
  MX5[#MX5 + 1] = { 'SPRING_RATE_' .. w, front and 37 or 62, front and 58 or 107, front and 7 or 15, 0, 'N/mm' }
  MX5[#MX5 + 1] = { 'ROD_LENGTH_' .. w, front and 150 or -200, front and 400 or 100, 10, 2, '' }
  MX5[#MX5 + 1] = { 'DAMP_BUMP_' .. w, front and 4000 or 5000, front and 9500 or 9400, front and 500 or 400, 2, '' }
  MX5[#MX5 + 1] = { 'DAMP_REBOUND_' .. w, front and 4000 or 5000, front and 9500 or 9400, front and 500 or 400, 2, '' }
end
for _, x in ipairs({ { 'ARB_FRONT', 25500, 43500, 4500, 2, '' }, { 'ARB_REAR', 0, 4800, 4800, 2, '' }, { 'FUEL', 5, 50, 1, 0, 'L' }, { 'BRAKE_POWER_MULT', 80, 100, 1, 0, '%' } }) do MX5[#MX5 + 1] = x end

-- Tak samo zapisuje te wartości gra: pochylenie w dziesiątych stopnia, SHOW_CLICKS=2 jako numer kliku od MIN
local function spinners(rows)
  local r = { { name = 'COMPOUND', label = 'Tyres', min = 0, max = 2, step = 1, value = 0, displayMultiplier = 1, visible = true, readOnly = false, items = { 'Slick', 'Medium', 'Wet' } } }
  for _, x in ipairs(rows) do
    local name, lo, hi, step, mode, unit = unpack(x)
    local sp = { name = name, label = name, units = unit, showClicksMode = mode, visible = true, readOnly = false, displayMultiplier = 1, step = step, min = lo, max = hi }
    if name:find('^CAMBER') then sp.min, sp.max, sp.displayMultiplier = math.floor(lo * 10 + 0.5), math.floor(hi * 10 + 0.5), 0.1
    elseif mode == 2 then sp.min, sp.max, sp.step = 0, math.floor((hi - lo) / step + 0.5), 1 end
    sp.value = sp.min + math.floor((sp.max - sp.min) / sp.step / 2) * sp.step
    r[#r + 1] = sp
  end
  return r
end

local function game(rows, more)
  return function()
    E.setup = spinners(rows or MX5)
    ac.getSetupSpinners = function() local r = {}; for i, x in ipairs(E.setup) do local c = {}; for k, v in pairs(x) do c[k] = v end; r[i] = c end return r end
    ac.onSetupFile = function(f) E.setupFile = f end
    ac.tryToOpenRaceMenu = function(tab) if E.noMenu then return false end; E.opened, E.sim.isInMainMenu = tab, true; return true end
    ac.SpawnSet = { Pits = 'PIT' }
    ac.log = function(x) E.log = E.log or {}; E.log[#E.log + 1] = x end
    physics.teleportCarTo = function(_, where, keep) E.calls[#E.calls + 1] = { 'teleport', where, keep }; E.car.isInPit, E.car.isInPitlane, E.car.speedKmh = true, true, 0; E.jumped(0) end
    E.sim.isInMainMenu, E.sim.currentSessionIndex, E.sim.currentSessionTime = true, 0, 60000
    ui.drawRectFilled = function(a, b, c) E.rects = E.rects or {}; E.rects[#E.rects + 1] = { x = a.x, y = a.y, w = b.x - a.x, h = b.y - a.y, c = c } end
    if more then more() end
  end
end
local function sp(name) for _, x in ipairs(E.setup) do if x.name == name then return x end end end
local function set(name, d) local x = sp(name); x.value = math.max(x.min, math.min(x.max, x.value + d * x.step)); return x.value end
local function menu(f) E.sim.isInMainMenu = true; run(0.5); if f then f() end; run(0.5); E.sim.isInMainMenu = false; run(1.6) end
local function drive(sec) E.car.isInPit, E.car.isInPitlane, E.car.speedKmh, E.car.speedMs = false, false, 100, 28; run(sec or 1) end
local function stop() park(); run(0.3) end
local function start(o) o = o or {}; o.game = o.game or game(o.rows, o.more); o.cfg = o.cfg or {}; if o.cfg.MANUAL_SETUP == nil then o.cfg.MANUAL_SETUP = 1 end; boot(o); E.car.isInPit, E.car.isInPitlane = true, true; run(1.5) end
local function ready(o, f) start(o); if f then f() end; menu(); drive(1); stop() end -- setup zamknięty, auto znowu w boksie
local function file() E.setupFile('load', 'a.ini') end
local function held() E.calls = {}; run(0.1); return calls('lockUserControlsFor') > 0 and calls('forceUserBrakesFor') > 0 end
local function press(k) E.keys[k] = true; run(0.06); E.keys[k] = nil; run(0.06) end
local function text() return table.concat(E.text, '|') end

-- Kierowca z klawiaturą: patrzy na napisy i na wskazówkę względem zielonego pola
local DIAL = { 'Pompuj koło', 'Spuszczaj powietrze', 'Obracaj śrubę', 'Skręcaj drążek', 'Kręć nakrętką', 'Kręć śrubą', 'Kręć pokrętłem' }
local function needle()
  local n, z
  for _, r in ipairs(E.rects or {}) do
    if math.abs(r.h / r.w - 22 / 6) < 0.05 and r.w < 20 then n = r.x + r.w / 2 end
    if r.c and r.c.mult == 0.55 then z = r end
  end
  return n, z
end
local LESS, MORE = { 'Spuszczaj powietrze', 'w minus', ': zbieżnie', 'niżej', 'mniej' }, { 'Pompuj koło', 'w plus', ': rozbieżnie', 'wyżej', 'więcej' }
local function turning(s) -- który punkt jest teraz wybrany: 1 mniej, 2 więcej, 3 nakrętka blokująca
  if s:find('Zablokuj nakrętką, trzymaj', 1, true) then return 3 end
  for i, list in ipairs({ LESS, MORE }) do for _, x in ipairs(list) do if s:find(x, 1, true) then return i end end end
end
local function robot(put, each, most, o)
  o = o or {}
  put = put or function(v) E.keys.sp = v or nil end
  local beat, steps, last, t, turn, mid = 0, {}, nil, 0, false, nil
  local done = run(most or 400, function()
    beat, t = beat + 1, t + 0.02
    local s = text()
    if each and each(s) then return true end
    local head = E.text[1] or ''
    if not s:find('Co robisz', 1, true) and head ~= last and head ~= '' then last = head; steps[#steps + 1] = head:gsub('%s+%d+/%d+$', '') .. '' end
    local on, dial = false, false
    for _, x in ipairs(DIAL) do if s:find(x, 1, true) and s:find('trzymaj', 1, true) then dial = true end end
    E.keys.r = nil
    MOUSE = o.mouse and (turning(s) or math.floor(beat / 50) % 5 + 1) or nil -- kursor: podpowiadany punkt albo kolejne śruby
    if s:find('Co robisz', 1, true) or s:find('Zmień listę', 1, true) then
      if o.list then on = beat % 10 < 4 else on = false; E.keys.t = beat % 10 < 4 or nil end
    else
      E.keys.t = nil
      local now, goal = s:match('jest ([%+%-]?[%d%.]+)[^|]*, ma być ([%+%-]?[%d%.]+)')
      if o.pick and not now and turning(s) then put(false); E.rects = {}; return false end -- odczyt na chwilę zasłonięty
      if o.pick and now and turning(s) then -- sam wybiera kierunek i nakrętkę
        now, goal = tonumber(now), tonumber(goal)
        local sel, n, z = turning(s), needle()
        local edge = z and turn and turning(s) < 3 and z.w * 0.2 or -1
        local good = z and n and n > z.x + edge and n < z.x + z.w - edge or not z and math.abs(now - goal) < 0.15 * (s:find('kliki', 1, true) and 1 or s:find('°', 1, true) and 0.1 or 1)
        local want = good and (s:find('Najpierw', 1, true) and sel or 3) or now < goal and 2 or now > goal and 1 or n and z and (n < z.x and 2 or 1) or sel
        if head:find('Ciśnienie w oponie', 1, true) and good then want = sel end
        if want == sel then turn = not (good and sel < 3); on = turn else E.keys.r = beat % 6 < 3 or nil; put(false); E.rects = {}; return s:find('Naprawa skończona', 1, true) ~= nil end
        put(on); E.rects = {}
        return false
      end
      if s:find('Wybierz', 1, true) then E.keys.r = beat % 8 < 3 or nil end
      local lo, hi = s:match('od (%d+) do (%d+) Nm')
      if lo then mid = (tonumber(lo) + tonumber(hi)) / 2 end
      if o.pick and mid and (lo or s:find('|%d+ Nm|')) and not dial then -- ekspert: tylko liczba na kluczu
        on = (tonumber(s:match('|(%d+) Nm|')) or 0) < mid
      elseif s:find('Puść ', 1, true) or s:find('PUŚĆ', 1, true) then on = false
      elseif s:find('Naciskaj', 1, true) then on = beat % 8 < 4
      elseif dial then local n, z = needle(); on = not (n and z and n > z.x + z.w * 0.15 and n < z.x + z.w * 0.85)
      elseif s:find('Pompuj:', 1, true) then on = beat % 12 < 6
      else on = s:find('Naciśnij', 1, true) ~= nil or s:find('Przytrzymaj', 1, true) ~= nil or s:find('Trzymaj', 1, true) ~= nil or s:find('trzymaj', 1, true) ~= nil or s:find('puść na zielonym', 1, true) ~= nil end
    end
    put(on)
    E.rects = {}
    return s:find('Naprawa skończona', 1, true) ~= nil
  end)
  put(false); E.keys.t, E.keys.r = nil, nil
  return done, steps, t
end
local function saw(steps, x) for _, s in ipairs(steps) do if s:find(x, 1, true) then return true end end return false end

---------------------------------------------------------------- logika
do
  local t = L.tuneOf
  check('koła i strony', t('PRESSURE_RF').place == 1 and t('CAMBER_LR').place == 2 and t('TOE_OUT_RR').id == 'toeSet' and t('ROD_LENGTH_LF').id == 'height' and t('SPRING_RATE_LF').id == 'spring')
  check('amortyzatory', t('DAMP_FAST_REBOUND_LF').what == 'FASTREBOUND' and t('DAMP_BUMP_RR').what == 'BUMP' and t('PACKER_RANGE_LF').what == 'PACKER' and t('BUMP_STOP_RATE_LR').id == 'spring')
  check('od spodu', t('ARB_FRONT').part == 'arbF' and t('ARB_REAR').part == 'arbR' and t('DIFF_POWER').part == 'diff' and t('FINAL_GEAR_RATIO').what == 'FINAL' and t('INTERNAL_GEAR_3').gear == 2 and t('GEAR_3').gear == 3)
  check('skrzydła, kabina, laptop', t('WING_1').place == 'front' and t('WING_2').place == 'rear' and t('WING_1', 'Rear wing').place == 'rear' and t('FRONT_BIAS').id == 'knob' and t('BRAKE_POWER_MULT').what == 'BRAKE' and t('ENGINE_LIMITER').id == 'flash' and t('CUSTOM_SCRIPT_ITEM_3').place == 'laptop')
  check('trzeci element bolidu', t('SPRING_RATE_HF').place == 'front' and t('DAMP_BUMP_HR').place == 'rear' and t('ROD_LENGTH_HF').third)
  for _, x in ipairs(MX5) do local c = t(x[1]); check('każda pozycja MX-5 ma swoją czynność: ' .. x[1], x[1] == 'FUEL' or c.what and L.TEXT.PL['v_' .. c.what] and c.place ~= 'laptop') end
  check('wzorce', L.among('PRESSURE_LF', L.words('fuel, pressure_*')) and not L.among('CAMBER_LF', L.words('PRESSURE_*')) and L.among('front_bias', L.words('FRONT_BIAS')))
  local x = { name = 'CAMBER_LF', value = -20, displayMultiplier = 0.1, units = '°' }
  check('wartości jak w menu', L.tuneValue(x, -20) == '-2°' and L.tuneValue(x, -17) == '-1.7°' and L.tuneValue({ units = 'psi' }, 30) == '30 psi' and L.tuneValue({ units = '%' }, 100) == '100%' and L.tuneValue({ items = { '4.6', '4.5' }, min = 0 }, 1) == '4.5' and L.tuneValue({}, 0) == '0')
  local text = L.tuneSave('ks_mazda_mx5_cup', 1, 1000, false, { A = 1, B = -17 })
  local ref, free = L.tuneLoad(text, 'ks_mazda_mx5_cup', 1, 1090)
  check('zapamiętany setup', ref and ref.A == 1 and ref.B == -17 and free == false and not L.tuneLoad(text, 'ks_mazda_mx5_cup', 2, 1000) and not L.tuneLoad(text, 'inne', 1, 1000) and not L.tuneLoad(text, 'ks_mazda_mx5_cup', 1, 1200) and not L.tuneLoad('', 'x', 0, 0))
end

---------------------------------------------------------------- wyłączone = bez zmian
ready({ cfg = { MANUAL_SETUP = 0 } }); menu(function() set('ARB_FRONT', 1); set('CAMBER_LF', -3) end)
check('wyłączone: nic nie blokuje', not held() and not shown('Setup')); run(13); E.keys.sp = true; run(0.7); E.keys.sp = nil; run(0.1); check('wyłączone: bez wiersza', shown('Co robisz') and not shown('Setup') and not shown('menu gry'))
do local ok = pcall(function() start({ game = function() end }); run(2) end); check('gra bez odczytu setupu: skrypt działa', ok and not held()) end

---------------------------------------------------------------- jedno wczytanie, potem zamknięte
start(); check('menu: setup jest jeszcze otwarty', shown('Setup wczytaj i ustaw teraz'))
E.setupFile('load', 'moj.ini'); set('ARB_FRONT', 1); set('PRESSURE_LF', -4); run(1); E.setupFile('load', 'drugi.ini'); set('CAMBER_RF', 5); menu(function() set('SPRING_RATE_LR', 1) end)
check('przed wyjazdem wszystko wolno', not held() and shown('Setup wczytaj i ustaw teraz')); drive(0.5); check('po wyjeździe zamknięty', shown('Setup zamknięty: następne zmiany')); drive(8); stop(); check('w boksie bez pracy', not held() and not shown('Setup zmieniony'))
menu(function() check('menu: ostrzeżenie', shown('Każdą zmianę w tym menu')); set('ARB_FRONT', -2); run(0.4); check('menu: koszt od razu', shown('Do zrobienia ręcznie przy aucie: 1') and shown('przedni stabilizator -2')) end)
check('lista otwiera się sama', shown('Co robisz') and shown('Setup: pod autem') and shown('przedni stabilizator -2')); check('blokada przy liście', held()); press('bk'); check('zamknięta lista: panel zostaje', shown('Setup zmieniony w menu gry') and shown('cofnij te zmiany') and held()); run(20); check('nie znika po czasie', shown('Setup zmieniony w menu gry') and held())
menu(function() set('ARB_FRONT', 2) end); check('cofnięte: wolny', not held() and not shown('Setup zmieniony') and not shown('Co robisz'))

-- wczytanie drugiego pliku = mnóstwo pracy, a nie nowy setup
start(); E.setupFile('load', 'a.ini'); menu(); drive(1); stop(); menu(function() E.setupFile('load', 'b.ini'); set('PRESSURE_LF', 2); set('PRESSURE_RF', 2); set('TOE_OUT_LR', -3) end); check('drugie wczytanie: do zrobienia ręcznie', shown('Co robisz') and shown('Setup: lewy przód') and shown('Setup: lewy tył') and held())
-- kto wyjechał bez wczytania, ma je jeszcze raz
start(); menu(); drive(0.5); check('bez pliku: jedno wczytanie zostaje', shown('raz możesz jeszcze wczytać')); stop(); menu(function() check('menu mówi o wczytaniu', shown('Raz możesz jeszcze wczytać')); E.setupFile('load', 'a.ini'); for _, x in ipairs(MX5) do set(x[1], 1) end end); check('późne wczytanie wolne', not held() and shown('to było jedyne wczytanie')); menu(function() E.setupFile('load', 'b.ini'); set('ARB_REAR', -1); set('CAMBER_LF', 2) end); check('następne już nie', held() and shown('Setup: pod autem'))

---------------------------------------------------------------- każda pozycja MX-5 po kolei, od zmiany w menu do wyjazdu
local seconds = {}
for _, x in ipairs(MX5) do
  local name = x[1]
  if name ~= 'FUEL' then
    ready({ jack = true }); local before = sp(name).value
    menu(function() set(name, 2); if sp(name).value == before then set(name, -2) end end)
    local shownTime = text():match('ok%. (%d:%d%d)')
    local ok, steps, t = robot(); run(0.5)
    check(name .. ': zrobione', ok); check(name .. ': wolny', not held() and not shown('Setup zmieniony'))
    check(name .. ': auto na ziemi, nic nie zostaje', E.lift < 0.006 and (function() for _, c in ipairs(E.copies) do if not c.dead then return false end end return true end)())
    check(name .. ': bez napraw w grze', calls('reset') == 0 and calls('susp') == 0 and calls('body') == 0 and calls('compound') == 0)
    seconds[#seconds + 1] = string.format('%-18s %-7s %5.1f s  %s', name, tostring(shownTime), t, table.concat(steps, ' > '))
    menu(function() check(name .. ': setup w grze nietknięty', sp(name).value ~= before) end); check(name .. ': drugi raz nie pyta', not held())
  end
end
if VERBOSE then print(table.concat(seconds, '\n')) end
ready(); menu(function() set('FUEL', 10); sp('COMPOUND').value = 1 end); check('paliwo i opony zostają w menu', not held() and not shown('Setup zmieniony'))

---------------------------------------------------------------- cały drugi setup, uszkodzone auto, poziomy trudności
ready({ jack = true }, function() E.setupFile('load', 'a.ini') end); menu(function() for _, x in ipairs(MX5) do set(x[1], x[1]:find('^ARB_REAR') and -1 or 1); if x[1]:find('^ARB_REAR') then set(x[1], 1) end end end)
do
  local n = 0; for _, x in ipairs({ 'lewy przód', 'prawy przód', 'lewy tył', 'prawy tył', 'pod autem' }) do if shown('Setup: ' .. x) then n = n + 1 end end
  check('lista według miejsc', n == 5); local ok, steps, t = robot(); check('cały setup ręcznie', ok); run(0.5); check('i wolny', not held())
  local wheels, lifts = 0, 0; for _, s in ipairs(steps) do if s:find('Zdejmij koło') then wheels = wheels + 1 elseif s:find('Wsuń podnośnik') then lifts = lifts + 1 end end
  check('każde koło zdjęte raz, dwa podniesienia: ' .. wheels .. ', ' .. lifts, wheels == 4 and lifts == 2); if VERBOSE then print(string.format('cały setup: %.0f s, %d kroków', t, #steps)) end
end
ready({ jack = true }); crash(60, 0.5); menu(function() set('SPRING_RATE_RF', 1); set('ROD_LENGTH_RF', 2) end)
do local ok, steps = robot(); check('naprawa i setup razem', ok and saw(steps, 'Wyjmij krzywy wahacz') and saw(steps, 'Załóż amortyzator') and saw(steps, 'Wysokość zawieszenia') and saw(steps, 'Zdejmij część')); local n = 0; for _, s in ipairs(steps) do if s:find('Zdejmij koło') then n = n + 1 end end; check('jedno zdjęcie koła', n == 1); run(1); check('wahacz naprawiony', calls('susp') == 1 and not held()) end
check('koło z setupem nie trafia do rekordów', E.saved.rec == '' or not E.saved.rec:find('^1~') and not E.saved.rec:find('^2~'))

---------------------------------------------------------------- wczytanie pliku, którego gra nie zgłosiła
local function shift(d) for _, x in ipairs(MX5) do if x[1] ~= 'FUEL' then local s = sp(x[1]); s.value = (s.value + d > s.max or s.value + d < s.min) and s.value - d or s.value + d end end end
start(); shift(1); run(0.5); menu(); drive(0.5); check('wczytanie widać po wartościach', shown('Setup zamknięty: następne zmiany')); stop(); menu(function() shift(-1) end); check('drugie już ręcznie', held() and shown('Setup: pod autem'))
start(); menu(); drive(0.5); stop(); menu(function() shift(1) end); check('późne wczytanie po wartościach', not held() and shown('to było jedyne wczytanie')); menu(function() shift(1) end); check('następne ręcznie', held())
start(); for _, x in ipairs({ 'CAMBER_LF', 'CAMBER_RF', 'TOE_OUT_LF', 'ARB_FRONT', 'PRESSURE_LF', 'PRESSURE_RF' }) do set(x, 1); run(0.3) end; menu(); drive(0.5); check('pojedyncze zmiany to nie wczytanie', shown('raz możesz jeszcze wczytać'))

---------------------------------------------------------------- wolne pozycje, pokrętła w kokpicie, edycja bez zgłoszonego menu
ready({ cfg = { SETUP_FREE = 'PRESSURE_*, brake_power_mult' } }); menu(function() set('PRESSURE_LF', 2); set('PRESSURE_RR', -2); set('BRAKE_POWER_MULT', -2) end); check('SETUP_FREE: wolne', not held() and not shown('Setup zmieniony')); menu(function() set('ARB_FRONT', 1) end); check('SETUP_FREE: reszta nie', held() and shown('Setup: pod autem'))
ready(); set('BRAKE_POWER_MULT', -3); run(3); check('pokrętło w kokpicie to nie praca', not held()); menu(); check('po menu też nie', not held()); drive(1); set('BRAKE_POWER_MULT', 2); run(3); stop(); menu(); check('w czasie jazdy też nie', not held() and not shown('Setup zmieniony'))
menu(function() set('BRAKE_POWER_MULT', 1) end); set('BRAKE_POWER_MULT', 1); run(1); check('zmiana z menu dalej czeka', held()); menu(function() set('BRAKE_POWER_MULT', -2) end); check('i daje się cofnąć', not held())
ready({ more = function() ac.isSetupAvailableToEdit = function() return E.editable or false end end }); E.editable = true; set('CAMBER_LF', -2); run(1.5); check('setup otwarty do edycji, choć gra nie zgłasza menu', shown('Co robisz') and shown('Setup: lewy przód') and held()); E.editable = false; robot(); run(0.5); check('i zrobione', not held())

---------------------------------------------------------------- powrót na serwer
do
  start(); E.setupFile('load', 'a.ini'); set('ARB_FRONT', 1); set('CAMBER_LF', -4); menu(); drive(1); local kept, arb, cam = E.saved.tune, sp('ARB_FRONT').value, sp('CAMBER_LF').value
  check('setup zapamiętany', kept:find('ARB_FRONT=' .. arb, 1, true) and kept:find('CAMBER_LF=' .. cam, 1, true)); local again = { tune = kept }
  start({ saved = again }); check('powrót: menu pokazuje różnice', shown('Do zrobienia ręcznie przy aucie: 2')); E.sim.isInMainMenu = false; run(1.6); check('powrót: dlaczego', shown('Co robisz') and shown('Setup: pod autem') and held()); press('bk'); check('powrót: wyjaśnienie', shown('Wracasz do tej samej sesji') and shown('Setup zmieniony'))
  menu(function() sp('ARB_FRONT').value, sp('CAMBER_LF').value = arb, cam end); check('ustawiony jak był: wolny', not held() and not shown('Setup zmieniony'))
  start({ saved = again }); menu(function() shift(1) end); check('powrót nie daje nowego wczytania', held()); check('powrót: praca wystarczy', (robot()) and (function() run(0.5); return not held() end)())
  start({ saved = again, more = function() E.sim.currentSessionIndex = 1 end }); menu(); check('następna sesja: od nowa', not held() and shown('Setup wczytaj i ustaw teraz'))
  start({ saved = again, more = function() E.sim.currentSessionTime = 900000 end }); menu(); check('serwer po restarcie: od nowa', not held() and shown('Setup wczytaj i ustaw teraz'))
  start({ saved = again, carid = 'inne_auto' }); menu(); check('inne auto: od nowa', not held() and shown('Setup wczytaj i ustaw teraz'))
end

---------------------------------------------------------------- sesje i pola startowe
ready(); E.session(); run(5); menu(); check('nowa sesja: nic do zrobienia', not held()); menu(function() set('ARB_FRONT', 1) end); check('nowa sesja: dalej ręcznie', held())
ready({}, function() E.setupFile('load', 'a.ini') end); E.sim.isInMainMenu = true; E.session(); run(1); shift(1); run(5); E.sim.isInMainMenu = false; run(1.6); check('gra przywróciła setup: bez pracy', not held()); menu(function() E.setupFile('load', 'b.ini'); shift(-1) end); check('po tym jedno wczytanie', not held()); menu(function() set('ARB_FRONT', 1) end); check('potem ręcznie', held())
local function grid() ready(); E.car.isInPit, E.car.isInPitlane = false, false; E.sim.timeToSessionStart = 30000; run(1); E.calls = {} end
grid(); menu(function() set('ARB_FRONT', 1); run(0.5); check('pola startowe: ostrzeżenie w menu', shown('albo wystartujesz z boksu')) end); check('pola startowe: ostrzeżenie, bez blokady', shown('albo wystartujesz z boksu') and calls('lockUserControlsFor') == 0 and not shown('Co robisz'))
menu(function() set('ARB_FRONT', -1) end); run(8); check('cofnięte: cisza', not shown('wystartujesz z boksu')); E.sim.timeToSessionStart = -20; run(1); check('start bez zmian: zostaje na polu', calls('teleport') == 0)
grid(); menu(function() set('ARB_FRONT', 1) end); E.sim.timeToSessionStart = -20; run(0.3); check('start z boksu', calls('teleport') == 1 and E.car.isInPit); run(1); check('po przeniesieniu lista', shown('Co robisz') and held()); robot(); run(0.5); check('i można jechać', not held()); drive(3); check('w wyścigu już bez przenoszenia', calls('teleport') == 0)
grid(); E.sim.timeToSessionStart = -20; run(0.5); drive(5); stop(); menu(function() set('CAMBER_LF', -1) end); check('w wyścigu zmiana w boksie jest zwykłą pracą', held() and calls('teleport') == 0)

---------------------------------------------------------------- zmiana zdania w trakcie, przerwanie
local function till(x) return (robot(nil, function(s) return s:find(x, 1, true) end)) end
local function clean() for _, c in ipairs(E.copies) do if not c.dead then return false end end for _, v in pairs(E.vis) do if v == false then return false end end return E.lift < 0.006 end
ready({ jack = true }); menu(function() set('SPRING_RATE_LF', 1) end); check('do wyjęcia', till('Wyjmij amortyzator')); menu(function() set('CAMBER_RR', -2) end); check('zmiana w trakcie: nowa lista', shown('Zmień listę prac') and shown('Setup w menu się zmienił') and shown('Setup: prawy tył'))
do local ok, steps = robot(); run(0.5); check('obie zrobione', ok and saw(steps, 'Załóż amortyzator') and saw(steps, 'Pochylenie koła') and not held() and clean()) end
for _, at in ipairs({ 'Odkręć nakrętki', 'Zdejmij koło', 'Odkręć amortyzator', 'Wyjmij amortyzator', 'Załóż amortyzator', 'Przykręć amortyzator' }) do
  ready({ jack = true }); local was = sp('SPRING_RATE_RF').value; menu(function() set('SPRING_RATE_RF', 1) end); check('dochodzi do: ' .. at, till(at)); menu(function() sp('SPRING_RATE_RF').value = was end); check('cofnięta w trakcie: lista, ' .. at, shown('Zmień listę prac'))
  local ok, steps = robot(); run(1); check('cofnięta przy „' .. at .. '”: auto złożone, wolny | ' .. text():sub(1, 90), ok and not held() and clean()); if at:find('^[ZP]') and at ~= 'Zdejmij koło' then check('wraca stary amortyzator: ' .. at, saw(steps, 'Załóż z powrotem: sprężyna') and saw(steps, 'Wyjmij amortyzator') == (at == 'Przykręć amortyzator') and not saw(steps, 'Zdejmij koło')) end
end
for _, at in ipairs({ 'Załóż amortyzator', 'Przykręć amortyzator' }) do
  ready({ jack = true }); menu(function() set('SPRING_RATE_RF', 1) end); till(at); menu(function() set('SPRING_RATE_RF', -3) end); local ok, steps = robot(); run(1); check('inna sprężyna przy „' .. at .. '”: bez drugiego zdejmowania koła', ok and not held() and clean() and not saw(steps, 'Zdejmij koło'))
end
for _, at in ipairs({ 'Odkręć: przedni', 'Przełóż łącznik', 'Dokręć: przedni' }) do
  ready({ jack = true }); menu(function() set('ARB_FRONT', 1) end); check('dochodzi do: ' .. at, till(at)); menu(function() set('ARB_FRONT', -1) end); local ok, steps = robot(); run(1); check('stabilizator cofnięty przy „' .. at .. '”', ok and not held() and clean() and saw(steps, 'Ustaw jak było') == (at == 'Dokręć: przedni'))
end
ready({ jack = true }); menu(function() set('CAMBER_LF', -3) end); press('t'); run(0.4); E.keys.sp = true; run(0.6); E.keys.sp = nil; run(0.1); E.keys.bk = true; run(1); E.keys.bk = nil; run(0.3); check('przerwane kręcenie: zmiana dalej czeka', shown('Setup zmieniony w menu gry') and held() and clean()); E.keys.sp = true; run(0.7); E.keys.sp = nil; run(0.1); check('od nowa', (robot())); run(0.5); check('i wolny', not held())
ready({ jack = true }); menu(function() set('SPRING_RATE_LR', 1) end); till('Odkręć nakrętki'); E.keys.bk = true; run(1); E.keys.bk = nil; run(0.1); check('przerwane na podnośniku: najpierw w dół', shown('Opuść auto')); robot(nil, function(s) return s:find('Co robisz', 1, true) end, 20); run(1); check('potem znów lista', shown('Co robisz') and E.lift < 0.01 and held())

---------------------------------------------------------------- lista jest otwarta, a setup się zmienia
do
  ready({ jack = true }); crash(60); run(0.2); menu(function() set('ARB_FRONT', 1) end); check('lista ze zderzakiem i setupem', shown('Setup: pod autem') and shown('Nadwozie: przód'))
  for _ = 1, 12 do if text():find('|Nadwozie: przód|<  ', 1, true) then break end press('d') end; press('r'); check('zderzak odznaczony', shown('<  zostaw  >'))
  menu(function() set('ARB_FRONT', 1); set('CAMBER_LF', -2) end); check('lista pokazuje nowe wartości', shown('Setup: lewy przód') and shown('przedni stabilizator +2') and shown('Lista zmieniona')); check('wybór kierowcy zostaje', text():find('Nadwozie: przód|zostaw', 1, true) ~= nil)
  local ok, steps = robot(); run(1); check('zrobione według nowej listy', ok and not held() and not saw(steps, 'uszkodzoną część') and saw(steps, 'Pochylenie koła') and E.car.damage[0] == 60)
  ready(); menu(function() set('ARB_FRONT', 1) end); check('lista otwarta', shown('Co robisz')); menu(function() set('ARB_FRONT', -1) end); check('cofnięte przy otwartej liście: sama się zamyka i auto jest wolne', not shown('Co robisz') and not held())
  ready({ jack = true }); menu(function() set('ARB_FRONT', 1); set('CAMBER_LF', -2) end); press('t'); run(0.5); press('bk'); check('lista w trakcie', shown('Zmień listę prac')); menu(function() set('TOE_OUT_RR', 2) end); check('lista w trakcie odświeżona', shown('Zmień listę prac') and shown('Setup: prawy tył')); ok, steps = robot(); run(1); check('i zrobiona', ok and not held() and saw(steps, 'Zbieżność') and clean())
end

---------------------------------------------------------------- wiersz „Zmień setup (menu gry)”
do
  local function openList() E.keys.sp = true; run(0.7); E.keys.sp = nil; run(0.1) end
  ready(); run(13); openList(); press('u'); check('wiersz do menu gry', shown('Zmień setup (menu gry)')); press('sp'); run(0.1); check('otwiera setup', E.opened == 'setup' and E.sim.isInMainMenu); set('ARB_REAR', 1); run(0.5); E.sim.isInMainMenu = false; run(1.6); check('po powrocie lista', shown('Co robisz') and shown('Setup: pod autem'))
  ready(); run(13); E.noMenu = true; openList(); press('u'); press('sp'); run(0.1); check('gra nie otwiera: podpowiedź', shown('Otwórz menu gry klawiszem ESC') and shown('Co robisz'))
end

---------------------------------------------------------------- poziomy trudności i urządzenia
local SOME = { 'PRESSURE_LF', 'PRESSURE_RR', 'CAMBER_LF', 'TOE_OUT_RR', 'DAMP_BUMP_RF', 'SPRING_RATE_LF', 'ROD_LENGTH_LF', 'ROD_LENGTH_RR', 'ARB_REAR', 'ARB_FRONT', 'BRAKE_POWER_MULT' }
local function change(list) return function() for i, name in ipairs(list) do local was = sp(name).value; set(name, i % 2 == 0 and 2 or -2); if sp(name).value == was then set(name, 1) end end end end
for _, lv in ipairs({ 'LATWY', 'TRUDNY', 'EKSPERT' }) do
  local pick = lv ~= 'LATWY'
  ready({ jack = true, cfg = { DIFFICULTY = lv } }, file); menu(change(SOME)); check(lv .. ': praca', held()); local ok, steps, t = robot(nil, nil, 600, { pick = pick }); run(0.5); check(lv .. ': wszystko zrobione | ' .. text():sub(1, 140), ok and not held()); run(1); check(lv .. ': auto złożone', clean())
  if VERBOSE then print(string.format('%s: %.0f s', lv, t)) end
end
local DEV = {
  pad = { function(v) E.pad.A = v or nil end }, kierownica = { function(v) E.btn.Action.name = 'Button 5'; E.btn.Action.on = v or false end }, mysz = { function(v) E.ui.mousePos = vec2(960, 900); E.ui.mouseDelta = vec2(v and 1 or 0, 0); E.ui.isMouseLeftKeyDown = v or false end },
  VR = { function(v) E.vr.hands[1].triggerIndex = v and 1 or 0 end, { vr = true } },
}
for name, d in pairs(DEV) do
  local o = d[2] or {}; o.jack = true; ready(o, file); menu(change(SOME)); check(name .. ': lista', shown('Co robisz'))
  if name == 'mysz' then press('t'); render.createMouseRay = function() local k = 0; return { sphere = function() k = k + 1; return k == MOUSE and 1 or -1 end } end end -- mysz: listę zatwierdza przycisk, resztę klik
  E.calls = {}
  local ok = robot(d[1], function() if name == 'VR' then for _, c in ipairs(E.calls) do if c[1] == 'msg' and (tostring(c[2]) .. tostring(c[3])):find('Naprawa skończona', 1, true) then return true end end end end, 400, { list = true, mouse = name == 'mysz' }); run(1); check(name .. ': cały setup | ' .. text():sub(1, 120), ok and not held()); check(name .. ': czysto', clean())
end

---------------------------------------------------------------- inne auta: V8, GT3 i bolid
local V8, GT3, F1 = {}, {}, {}
for _, x in ipairs(MX5) do if x[1] ~= 'ARB_FRONT' and x[1] ~= 'ARB_REAR' then V8[#V8 + 1] = x; GT3[#GT3 + 1] = x; F1[#F1 + 1] = x end end
for _, w in ipairs({ 'LF', 'RF', 'LR', 'RR' }) do
  for _, l in ipairs({ V8, GT3 }) do l[#l + 1] = { 'DAMP_FAST_BUMP_' .. w, 0, 20, 1, 0, '' }; l[#l + 1] = { 'DAMP_FAST_REBOUND_' .. w, 0, 20, 1, 0, '' } end
  GT3[#GT3 + 1] = { 'PACKER_RANGE_' .. w, 10, 60, 5, 0, 'mm' }; GT3[#GT3 + 1] = { 'BUMP_STOP_RATE_' .. w, 100, 900, 100, 0, '' }
end
for _, x in ipairs({ { 'ARB_FRONT', 0, 8, 1, 0, '' }, { 'ARB_REAR', 0, 8, 1, 0, '' }, { 'WING_2', 5, 20, 1, 0, '°' }, { 'FRONT_BIAS', 50, 75, 1, 0, '%' }, { 'FINAL_GEAR_RATIO', 0, 6, 1, 0, '' } }) do V8[#V8 + 1] = x; GT3[#GT3 + 1] = x; F1[#F1 + 1] = x end
for _, x in ipairs({ { 'WING_1', 0, 10, 1, 0, '' }, { 'DIFF_POWER', 10, 90, 5, 0, '%' }, { 'DIFF_COAST', 10, 90, 5, 0, '%' }, { 'DIFF_PRELOAD', 0, 200, 10, 0, 'Nm' }, { 'ENGINE_LIMITER', 90, 100, 1, 0, '%' }, { 'GEAR_2', 0, 8, 1, 0, '' }, { 'GEAR_3', 0, 8, 1, 0, '' }, { 'TRACTION_CONTROL', 0, 11, 1, 0, '' }, { 'CUSTOM_SCRIPT_ITEM_4', 0, 5, 1, 0, '' } }) do GT3[#GT3 + 1] = x; F1[#F1 + 1] = x end
for _, x in ipairs({ { 'SPRING_RATE_HF', 50, 200, 10, 0, 'N/mm' }, { 'ROD_LENGTH_HR', 0, 30, 1, 2, '' }, { 'DAMP_BUMP_HF', 0, 10, 1, 2, '' }, { 'DAMP_FAST_REBOUND_HR', 0, 10, 1, 2, '' } }) do F1[#F1 + 1] = x end
for name, rows in pairs({ V8 = V8, GT3 = GT3, bolid = F1 }) do
  local open = name == 'bolid'
  ready({ jack = true, rows = rows, open = open }, function() E.car.isOpenWheeler = open; E.car.enginePosition = open and 2 or 1; E.setupFile('load', 'a.ini') end)
  menu(function() for _, x in ipairs(rows) do if x[1] ~= 'FUEL' then local was = sp(x[1]).value; set(x[1], 1); if sp(x[1]).value == was then set(x[1], -1) end end end end); check(name .. ': praca', held())
  local ok, steps, t = robot(nil, nil, 900); run(1); check(name .. ': wszystko zrobione | ' .. text():sub(1, 120), ok and not held() and clean())
  if name ~= 'V8' then check(name .. ': dyferencjał, biegi, laptop, przednie skrzydło', saw(steps, 'Zmień: dyferencjał') and saw(steps, 'Zmień: 2. bieg') and saw(steps, 'Wgraj z laptopa') and saw(steps, 'Przednie skrzydło')) end
  if VERBOSE then print(string.format('%s: %.0f s, %d kroków', name, t, #steps)) end
end

---------------------------------------------------------------- inne ustawienia serwera
for _, c in ipairs({ { MANUAL_PIT = 0 }, { USE_JACK = 0 }, { MECHANIC = 0 }, { EFFECTS = 0 }, { SHOW_OTHERS = 0, TEAM_HELP = 0 }, { FAULTS = 'WSZYSTKO', FAULT_CHANCE = 0 }, { NUTS = 1 } }) do
  local name = next(c) .. '=' .. tostring(c[next(c)]); c.MANUAL_SETUP = 1; ready({ jack = true, cfg = c }, file); menu(change(SOME)); local ok = robot(nil, nil, 400); run(1); check(name .. ': zrobione | ' .. text():sub(1, 100), ok and not held() and clean())
end
ready({ jack = true, cfg = { LANGUAGE = 'EN', MANUAL_SETUP = 1 } }, file); menu(change(SOME)); check('EN: lista', shown('Setup: front left') and shown('What are you doing')); press('t'); run(1); check('EN: pierwszy krok', shown('Slide the jack in') or shown('SPACE'))
-- zgubione koło: najpierw nowe koło, a sprężyna przy okazji
ready({ jack = true }); E.car.suspensionDamage[1] = 0; menu(function() set('SPRING_RATE_RF', 1) end); do local ok = robot(); check('po zgubieniu koła też działa', ok) end

---------------------------------------------------------------- kierowca, który ciągle zmienia zdanie
do
  local all, menus = 0, 0
  for try = 1, 40 do
    math.randomseed(try); local lv = ({ 'LATWY', 'NORMALNY' })[try % 2 + 1]
    ready({ jack = true, cfg = { DIFFICULTY = lv } }, file); math.randomseed(try * 7919)
    if math.random() < 0.4 then crash(math.random() < 0.5 and 60 or 0, math.random() < 0.6 and 0.5 or 0) end
    local function some(n) for _ = 1, n do local x = MX5[math.random(#MX5)][1]; if x ~= 'FUEL' then set(x, math.random(-3, 3)) end end end
    menu(function() some(math.random(1, 7)) end)
    if shown('Co robisz') then press('t') else E.keys.sp = true; run(0.7); E.keys.sp = nil; run(0.1); if shown('Co robisz') then press('t') end end
    for _ = 1, 14 do
      local wait, start = 0.4 + 3 * math.random(), E.t; robot(nil, function() return E.t - start > wait end)
      local r = math.random()
      if r < 0.45 then menus = menus + 1; menu(function() some(math.random(1, 3)) end); press('t')
      elseif r < 0.8 then press('bk'); if shown('Zmień listę prac') then all = all + 1; for _ = 1, 3 do for _ = 1, math.random(1, 6) do press('d') end; if not shown('1/') then press('r') end end; if not E.sim.isInMainMenu then press('t') else E.sim.isInMainMenu = false; run(1.6); press('t') end elseif shown('Co robisz') then press('t') end
      elseif r < 0.9 then E.keys.bk = true; run(1); E.keys.bk = nil; run(0.1); if shown('Co robisz') then press('t') end
      else run(1) end
    end
    local n = 0; repeat n = n + 1; if E.sim.isInMainMenu then E.sim.isInMainMenu = false; run(1.6) end; if shown('Przytrzymaj') and shown('otworzyć listę') then E.keys.sp = true; run(0.7); E.keys.sp = nil; run(0.1) end; robot(nil, nil, 200); run(2) until n > 6 or not held() and clean()
    local hid, hang = '', 0; for name, v in pairs(E.vis) do if v == false then hid = hid .. ' ' .. name end end; for _, c in ipairs(E.copies) do if not c.dead then hang = hang + 1 end end
    check('zmienia zdanie ' .. try .. ': lift ' .. string.format('%.3f', E.lift) .. ', schowane' .. hid .. ', luzem ' .. hang .. ' | ' .. text():sub(1, 140), not held() and clean())
  end
  check('było dużo zmian: ' .. all .. ', w menu ' .. menus, all > 60 and menus > 100)
end

print(string.format('%d OK, %d błędów', pass, fail))
assert(fail == 0)
