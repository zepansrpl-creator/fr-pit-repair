-- FR Pit Repair
-- Ręczna naprawa auta w boksie po kraksie dla serwerów Assetto Corsa (skrypt online CSP).
-- Hands-on car repair in the pit box after a crash (CSP online script).
--
-- (c) 2026 Maciej Szczepaniak. All rights reserved.
-- Konfiguracja: sekcja [FR_PIT_REPAIR] w CSP Extra Options serwera, opis w README.md.

local VERSION = '0.4.1'

-------------------------------------------------------------------------------
-- 1. Czysta logika (bez API gry), testowana w tests/test.lua
-------------------------------------------------------------------------------

local L = { VERSION = VERSION }

L.DEFAULTS = {
  LANGUAGE = 'EN',         -- EN albo PL (kierowca może przełączyć u siebie)
  NUTS = 5,                -- nakrętki na koło (1 = centralna)
  BODY_MIN = 15,           -- od jakiego uszkodzenia nadwozia (km/h) strefa wymaga naprawy
  SUSP_MIN = 0.05,         -- od jakiego uszkodzenia zawieszenia (0-1)
  ENGINE_MIN = 700,        -- poniżej tylu punktów życia silnik wymaga naprawy (nowy = 1000)
  ENGINE_SECS = 8,         -- czas naprawy silnika
  TAPE_SECS = 4,           -- czas oklejania taśmą
  TAPE_KEEPS = 0.5,        -- ile uszkodzenia zostaje po oklejeniu (0-1)
  BLOCK_AUTO_REPAIR = 1,   -- 1 = zwykły pit stop nie naprawia nadwozia za kierowcę
  KEEP_AFTER_TELEPORT = 1, -- 1 = teleport do boksu w wyścigu nie kasuje uszkodzeń
  WHEEL_LOSS = 1,          -- 1 = źle dokręcone koło może odpaść
  WHEEL_LOSS_M = 1500,     -- po ilu metrach odpada
  FRONT_PART = '?FRONT_BUMPER?, ?BUMPER_FRONT?, ?BUMPER_F, ?BUMPER_F_?', -- nazwy części w modelu auta
  REAR_PART = '?REAR_BUMPER?, ?BUMPER_REAR?, ?BUMPER_R, ?BUMPER_R_?',
  USE_JACK = 1,            -- 1 = przed zdjęciem koła trzeba podnieść auto podnośnikiem
  JACK_PUMPS = 6,          -- ile razy trzeba pompnąć
  JACK_LIFT_M = 0.1,       -- na ile metrów unosi się auto
  CUT_BUMPERS = 1,         -- 1 = gdy zderzak jest wtopiony w karoserię, skrypt wycina go z modelu
  FRONT_CUT_M = 0.5,       -- wysokość cięcia przedniego zderzaka (metry od ziemi)
  REAR_CUT_M = 0.6,        -- to samo dla tylnego
  TEST_MODE = 0,           -- 1 = przyciski symulacji kraksy w panelu
}

function L.readConfig(get)
  local c = {}
  for k, def in pairs(L.DEFAULTS) do
    local v = get(k, def)
    if type(def) == 'number' then v = tonumber(v) or def end
    if v == nil then v = def end
    c[k] = v
  end
  c.LANGUAGE = tostring(c.LANGUAGE):upper() == 'PL' and 'PL' or 'EN'
  c.NUTS = math.max(1, math.min(8, math.floor(c.NUTS)))
  c.JACK_PUMPS = math.max(1, math.min(20, math.floor(c.JACK_PUMPS)))
  c.JACK_LIFT_M = math.max(0.02, math.min(0.2, c.JACK_LIFT_M))
  c.TAPE_KEEPS = math.max(0, math.min(1, c.TAPE_KEEPS))
  return c
end

-- {K} = nazwa klawisza lub przycisku urządzenia, którego kierowca właśnie używa
L.TEXT = {
  PL = {
    title = 'Naprawa auta', prompt = 'Auto jest uszkodzone', promptAct = 'Przytrzymaj {K}, żeby zacząć naprawę',
    jackIn = 'Wsuń podnośnik', jackUp = 'Podnieś auto', jackDown = 'Opuść auto', pump = 'Pompuj: naciskaj {K}',
    nutsOff = 'Odkręć nakrętki', wheelOff = 'Zdejmij koło', armOff = 'Odkręć wahacz', armOut = 'Wyjmij krzywy wahacz', armIn = 'Załóż nowy wahacz',
    armOn = 'Dokręć wahacz', wheelOn = 'Załóż koło', nutsOn = 'Dokręć nakrętki',
    boltsOff = 'Odkręć uszkodzoną część', partOff = 'Zdejmij część', partOn = 'Załóż nową część', panel = 'Wymień uszkodzoną część', boltsOn = 'Przykręć nową część',
    engine = 'Napraw silnik', tape = 'Oklej taśmą', tapeHint = '{K}: oklej taśmą (szybciej, ale mniejszy docisk)',
    tap = 'Naciśnij {K}', hold = 'Przytrzymaj {K}', torque = 'Trzymaj {K} i puść na zielonym', release = 'PUŚĆ {K}!', letGo = 'Puść {K}',
    move = '{K}: inna śruba', moveVR = 'Spójrz na punkt albo dotknij go dłonią', moveMouse = 'Najedź kursorem na punkt',
    nutSwap = 'Wymień zerwane nakrętki', looseWheel = 'luźne koło', quit = '{K}: przerwij', quitNo = 'Najpierw załóż koło i opuść auto',
    w0 = 'lewy przód', w1 = 'prawy przód', w2 = 'lewy tył', w3 = 'prawy tył',
    z0 = 'przód', z1 = 'tył', z2 = 'lewy bok', z3 = 'prawy bok', zengine = 'silnik',
    ok = 'Dobrze: %d Nm', loose = 'Za luźno: %d Nm', strip = 'Zerwany gwint!', done = 'Naprawa skończona: %s',
    crash = 'Uszkodzenia: %s. Zjedź do boksu.', wobble = 'Koło jest luźne, zjedź do boksu!', lost = 'Koło odpadło!',
    pitBusy = 'Poczekaj, aż mechanicy skończą',
    kSpace = 'SPACJA', kBack = 'BACKSPACE', kArrows = '← →', kMouse = 'LEWY PRZYCISK MYSZY', kTrigger = 'SPUST',
    setTitle = 'FR Pit Repair: sterowanie', setLang = 'Język: %s (zmień)', setInfo = 'Klawiatura: spacja, strzałki, T, Backspace.\nPad: A, krzyżak, X, B. Kierownica: przypisz niżej.',
    bAct = 'Akcja', bPrev = 'Poprzednia śruba', bNext = 'Następna śruba', bQuit = 'Przerwij',
    test = 'Test (stań w swoim boksie):', testFront = 'Rozbij przód', testWheel = 'Skrzyw prawe przednie koło', testAll = 'Jedno i drugie', testClear = 'Wyczyść uszkodzenia',
  },
  EN = {
    title = 'Car repair', prompt = 'Your car is damaged', promptAct = 'Hold {K} to start the repair',
    jackIn = 'Slide the jack in', jackUp = 'Raise the car', jackDown = 'Lower the car', pump = 'Pump: keep pressing {K}',
    nutsOff = 'Undo the wheel nuts', wheelOff = 'Take the wheel off', armOff = 'Undo the suspension arm', armOut = 'Take the bent arm out', armIn = 'Fit the new arm',
    armOn = 'Tighten the arm', wheelOn = 'Fit the wheel', nutsOn = 'Tighten the wheel nuts',
    boltsOff = 'Undo the damaged part', partOff = 'Take the part off', partOn = 'Fit the new part', panel = 'Replace the damaged part', boltsOn = 'Bolt the new part on',
    engine = 'Repair the engine', tape = 'Tape it up', tapeHint = '{K}: tape it up (faster, but less downforce)',
    tap = 'Press {K}', hold = 'Hold {K}', torque = 'Hold {K}, let go in the green', release = 'LET GO {K}!', letGo = 'Let go of {K}',
    move = '{K}: another bolt', moveVR = 'Look at a point or touch it with your hand', moveMouse = 'Point at a bolt',
    nutSwap = 'Replace the stripped nuts', looseWheel = 'loose wheel', quit = '{K}: stop', quitNo = 'Fit the wheel and lower the car first',
    w0 = 'front left', w1 = 'front right', w2 = 'rear left', w3 = 'rear right',
    z0 = 'front', z1 = 'rear', z2 = 'left side', z3 = 'right side', zengine = 'engine',
    ok = 'Good: %d Nm', loose = 'Too loose: %d Nm', strip = 'Stripped thread!', done = 'Repair finished: %s',
    crash = 'Damage: %s. Head for the pits.', wobble = 'Loose wheel, come to the pits!', lost = 'You lost a wheel!',
    pitBusy = 'Wait for the crew to finish',
    kSpace = 'SPACE', kBack = 'BACKSPACE', kArrows = '← →', kMouse = 'LEFT MOUSE BUTTON', kTrigger = 'TRIGGER',
    setTitle = 'FR Pit Repair: controls', setLang = 'Language: %s (change)', setInfo = 'Keyboard: space, arrows, T, Backspace.\nGamepad: A, D-pad, X, B. Wheel: assign below.',
    bAct = 'Action', bPrev = 'Previous bolt', bNext = 'Next bolt', bQuit = 'Stop',
    test = 'Test (park in your own box):', testFront = 'Smash the front', testWheel = 'Bend the front right wheel', testAll = 'Both', testClear = 'Clear damage',
  },
}

function L.newDamage()
  return { body = { [0] = 0, 0, 0, 0 }, susp = { [0] = 0, 0, 0, 0 }, lost = { [0] = false, false, false, false }, engine = 1000 }
end

-- Co wymaga naprawy. blown: przebite opony odczytane z gry na żywo.
-- risk / strip: źle dokręcone nakrętki i zerwane gwinty na każdym kole.
function L.needs(D, cfg, blown, risk)
  local n = { wheels = {}, zones = {}, engine = D.engine < cfg.ENGINE_MIN }
  for i = 0, 3 do
    if D.susp[i] >= cfg.SUSP_MIN or D.lost[i] or (blown and blown[i]) or (risk and risk[i] > 0) then n.wheels[#n.wheels + 1] = i end
    if D.body[i] >= cfg.BODY_MIN then n.zones[#n.zones + 1] = i end
  end
  n.any = n.engine or #n.wheels > 0 or #n.zones > 0
  return n
end

-- Lista kroków. kind: tap = naciśnięcie, pump = kolejne naciśnięcia, hold = przytrzymanie, torque = dokręcanie z momentem
-- hasPart(strefa): czy część da się zdjąć z modelu auta; jeśli nie, jest jeden krok wymiany
function L.buildSteps(D, cfg, blown, hasPart, risk, strip)
  local n, s = L.needs(D, cfg, blown, risk), {}
  local function add(id, at, idx, kind, count, secs) s[#s + 1] = { id = id, at = at, idx = idx, kind = kind, n = count, secs = secs } end
  for _, i in ipairs(n.wheels) do
    if cfg.USE_JACK ~= 0 then
      add('jackIn', 'wheel', i, 'tap', 1)
      add('jackUp', 'wheel', i, 'pump', 1)
    end
    -- samo luźne koło: wystarczy dokręcić, bez zdejmowania
    local only = risk and risk[i] > 0 and D.susp[i] < cfg.SUSP_MIN and not D.lost[i] and not (blown and blown[i])
    if only and strip and strip[i] > 0 then add('nutSwap', 'wheel', i, 'hold', math.min(cfg.NUTS, strip[i]), 1.5) end
    if not D.lost[i] and not only then
      add('nutsOff', 'wheel', i, 'hold', cfg.NUTS, 0.6)
      add('wheelOff', 'wheel', i, 'tap', 1)
    end
    if D.susp[i] >= cfg.SUSP_MIN then
      add('armOff', 'wheel', i, 'hold', 2, 0.8)
      add('armOut', 'wheel', i, 'tap', 1)
      add('armIn', 'wheel', i, 'tap', 1)
      add('armOn', 'wheel', i, 'hold', 2, 0.8)
    end
    if not only then add('wheelOn', 'wheel', i, 'tap', 1) end
    add('nutsOn', 'wheel', i, 'torque', cfg.NUTS)
    if cfg.USE_JACK ~= 0 then add('jackDown', 'wheel', i, 'hold', 1, 1.5) end
  end
  for _, z in ipairs(n.zones) do
    add('boltsOff', 'zone', z, 'hold', 4, 0.6)
    s[#s].tape = true
    if not hasPart or hasPart(z) then
      add('partOff', 'zone', z, 'tap', 1)
      add('partOn', 'zone', z, 'tap', 1)
    else add('panel', 'zone', z, 'hold', 1, 3) end
    add('boltsOn', 'zone', z, 'hold', 4, 0.8)
  end
  if n.engine then add('engine', 'engine', 0, 'hold', 1, cfg.ENGINE_SECS) end
  return s
end

-- Moment dokręcania
L.NM_PER_S, L.NM_LOOSE, L.NM_OK, L.NM_OVER, L.NM_MAX = 95, 40, 100, 130, 160
function L.nmState(nm)
  if nm < L.NM_LOOSE then return 'none' end
  if nm < L.NM_OK then return 'loose' end
  if nm <= L.NM_OVER then return 'ok' end
  return 'strip'
end

-- Rozbija tekst z {K} na: przed, klawisz, po
function L.split(text)
  local a, b = text:match('^(.-){K}(.*)$')
  if a then return a, b end
  return text, nil
end

function L.fmtTime(t) return string.format('%d:%02d', math.floor(t / 60), math.floor(t % 60)) end

-- Prostopadłościany { środek, połowa rozmiaru }; każda ściana z obu stron
function L.boxes(list)
  local verts, inds = {}, {}
  for _, b in ipairs(list) do
    for axis = 1, 3 do
      for side = -1, 1, 2 do
        local first = #verts
        local n = { 0, 0, 0 }
        n[axis] = side
        local u, w = axis % 3 + 1, (axis + 1) % 3 + 1
        for _, q in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
          local k = { 0, 0, 0 }
          k[axis], k[u], k[w] = side, q[1], q[2]
          verts[#verts + 1] = { p = b[1] + vec3(k[1] * b[2].x, k[2] * b[2].y, k[3] * b[2].z), n = vec3(n[1], n[2], n[3]) }
        end
        for _, x in ipairs({ 0, 1, 2, 0, 2, 3, 0, 2, 1, 0, 3, 2 }) do inds[#inds + 1] = first + x end
      end
    end
  end
  return verts, inds
end

-- Regulator podnośnika: siła (N) potrzebna, żeby punkt podparcia jechał spokojnie do wysokości target
function L.jackForce(j, y, target, mass, dt)
  local v = (y - (j.y or y)) / dt
  j.y, j.v = y, (j.v or 0) + (v - (j.v or 0)) * 0.6
  local want = math.max(-0.12, math.min(0.12, (target - y) * 5))
  local e = want - j.v
  local g = mass * 9.81
  j.ff = math.max(0, math.min(g * 0.8, (j.ff or g * 0.1) + e * mass * 20 * dt))
  if j.v > 0.6 then j.ff = 0; return 0 end
  return math.max(0, math.min(g, j.ff + e * mass * 2.4))
end

-- Nazwy od siatki w górę, tylko z wnętrza modelu auta. Węzły samej gry (powyżej korzenia modelu) mają własne
-- nazwy i przez nie wszystkie siatki wyglądały na „nie nadwozie”.
function L.insideModel(path)
  local r = {}
  for i, n in ipairs(path) do
    if i > 1 and (n:find('FBX', 1, true) or n:find('KN5', 1, true) or n:find('BODYTR', 1, true) or n:find('^LOD')) then return r end
    r[i] = n
  end
  return { path[1], path[2], path[3] } -- korzeń nierozpoznany: wystarczą nazwy najbliżej siatki
end

-- Czy siatka o takiej ścieżce nazw to nadwozie (a nie wnętrze, szyby, lampy ani koła)
function L.isBodywork(path)
  for _, n in ipairs(path) do
    if n:find('^INT_') then return false end
    for _, w in ipairs({ 'WHEEL', 'SUSP', 'STEER', 'COCKPIT', 'DRIVER', 'INTERIOR', 'SEAT', 'LIGHT', 'BULB', 'BLINK',
      'REFLECT', 'GLASS', 'CRYST', 'WIPER', 'MIRROR', 'FRPR_' }) do
      if n:find(w, 1, true) then return false end
    end
  end
  return true
end

function L.tubes(paths, radius) -- rurki o 8 bokach wzdłuż łamanych; zwraca wierzchołki i indeksy
  local verts, inds, sides = {}, {}, 8
  for _, path in ipairs(paths) do
    for i, p in ipairs(path) do
      local a, b = path[math.max(1, i - 1)], path[math.min(#path, i + 1)]
      local dir = (b - a):normalize()
      local side = vec3(-dir.z, 0, dir.x):normalize()
      local up = vec3(side.y * dir.z - side.z * dir.y, side.z * dir.x - side.x * dir.z, side.x * dir.y - side.y * dir.x)
      local first = #verts
      for q = 0, sides - 1 do
        local n = side * math.cos(q / sides * 2 * math.pi) + up * math.sin(q / sides * 2 * math.pi)
        verts[#verts + 1] = { p = p + n * radius, n = n }
      end
      if i > 1 then
        for q = 0, sides - 1 do
          local q2 = (q + 1) % sides
          local v1, v2, v3, v4 = first - sides + q, first - sides + q2, first + q, first + q2
          -- obie strony, żeby rurka była widoczna niezależnie od kierunku ścianek
          for _, x in ipairs({ v1, v2, v3, v2, v4, v3, v1, v3, v2, v2, v3, v4 }) do inds[#inds + 1] = x end
        end
      end
    end
  end
  return verts, inds
end

if FRPR_TEST then return L end

-------------------------------------------------------------------------------
-- 2. Stan
-------------------------------------------------------------------------------

local sim = ac.getSim()
local my = ac.getCar(0)
local cfg = L.readConfig(function(_, d) return d end)
local lang = cfg.LANGUAGE
local saved = ac.storage({ lang = '' }, 'frpr_')

local D = L.newDamage()           -- uszkodzenia pamiętane przez skrypt
local risk = { [0] = 0, 0, 0, 0 } -- źle dokręcone nakrętki na koło
local strip = { [0] = 0, 0, 0, 0 } -- w tym zerwane gwinty
local riskM = 0                   -- metry od wyjazdu z boksu
local graceUntil = 0              -- do tej chwili nie czytamy uszkodzeń z gry (trwa ich zapis)
local dismissed = false           -- kierowca skończył lub przerwał, nie pytaj do wyjazdu z boksu
local steering = false            -- skrypt przesuwa kierownicę
local now = 0
local R = nil                     -- trwająca naprawa
local J = nil                     -- podnośnik
local note = nil                  -- krótki komunikat { text, till, color }
local startHold = 0
local lastReapply = 0

local function T(key, ...)
  local s = (L.TEXT[lang] or L.TEXT.EN)[key] or L.TEXT.EN[key] or key
  if select('#', ...) > 0 then return string.format(s, ...) end
  return s
end
local function log(s) ac.log('[FRPR] ' .. s) end
local WHITE, YELLOW, GREEN, RED = rgbm(1, 1, 1, 1), rgbm(1, 0.82, 0.12, 1), rgbm(0.35, 0.9, 0.5, 1), rgbm(1, 0.32, 0.25, 1)
local DARK, GREY = rgbm(0.06, 0.07, 0.08, 1), rgbm(0.7, 0.73, 0.77, 1)
local function say(text, secs, color)
  note = { text = text, till = now + (secs or 2), color = color or WHITE }
  if sim.isVRConnected and not R then ac.setMessage('FR Pit Repair', text, nil, secs or 2) end
end

local function blownNow()
  local b = {}
  for i = 0, 3 do b[i] = my.wheels[i].isBlown end
  return b
end
local function yes(v) return v == true or (type(v) == 'string' and v ~= '' and v ~= 'false' and v ~= '0') end
local function crewBusy() return yes(my.isRefueling) or yes(my.isChangingTyres) or yes(my.isRepairing) end

-------------------------------------------------------------------------------
-- 3. Sterowanie: klawiatura, pad, kierownica, mysz, VR
-------------------------------------------------------------------------------

local B = {
  act = ac.ControlButton('fr.pitrepair/Action'),
  prev = ac.ControlButton('fr.pitrepair/Previous bolt'),
  next = ac.ControlButton('fr.pitrepair/Next bolt'),
  quit = ac.ControlButton('fr.pitrepair/Stop'),
}
local dev = sim.isVRConnected and 'vr' or B.act:configured() and 'wheel' or 'kb'
local I = { was = {} }

local function padDown(btn)
  for g = 0, 7 do if ac.isGamepadButtonPressed(g, btn) then return true end end
  return false
end

local function trigger(hand)
  local t = hand.triggerIndex or 0
  if sim.isOpenVRMode or sim.isOpenXRMode then t = math.max(t, hand.openVRAxis[1].x) end
  return t
end

-- Odczyt wszystkich urządzeń; ostatnio użyte decyduje, jaki przycisk pokazujemy
local function poll()
  local uis = ac.getUI()
  local K, G = ui.KeyIndex, ac.GamepadButton
  local kb = not uis.wantCaptureKeyboard
  local function key(k) return kb and ac.isKeyDown(k) end
  local raw = {
    kb = { act = key(K.Space), prev = key(K.Left), next = key(K.Right), quit = key(K.Back), tape = key(K.T) },
    pad = { act = padDown(G.A), prev = padDown(G.DPadLeft), next = padDown(G.DPadRight), quit = padDown(G.B), tape = padDown(G.X) },
    wheel = { act = B.act:down(), prev = B.prev:down(), next = B.next:down(), quit = B.quit:down(), tape = false },
  }
  local vr = sim.isVRConnected and ac.getVR() or nil
  if vr then
    local a = false
    for h = 0, 1 do if vr.hands[h].active and trigger(vr.hands[h]) > 0.5 then a = true end end
    raw.vr = { act = a }
  elseif not uis.wantCaptureMouse then
    raw.mouse = { act = uis.isMouseLeftKeyDown and (I.hover ~= nil or I.mouseHeld) }
  end
  I.mouseHeld = raw.mouse and raw.mouse.act or false
  local r = {}
  for _, d in ipairs({ 'kb', 'pad', 'wheel', 'mouse', 'vr' }) do
    local v = raw[d]
    if v then
      for _, a in ipairs({ 'act', 'prev', 'next', 'quit', 'tape' }) do
        if v[a] then r[a] = true; dev = d end
      end
    end
  end
  for _, a in ipairs({ 'prev', 'next' }) do
    I[a] = r[a] and not I.was[a] or false
    I.was[a] = r[a]
  end
  I.act, I.quit, I.tape, I.vr, I.ui = r.act or false, r.quit or false, r.tape or false, vr, uis
end

local function bound(b, fallback)
  local s = b:configured() and b:boundTo() or nil
  return s and s ~= '' and s or fallback
end

local function keyName(a)
  if a == 'act' then
    if dev == 'pad' then return 'A' end
    if dev == 'wheel' then return bound(B.act, T('kSpace')) end
    if dev == 'mouse' then return T('kMouse') end
    if dev == 'vr' then return T('kTrigger') end
    return T('kSpace')
  elseif a == 'move' then
    if dev == 'pad' then return 'D-pad ← →' end
    if dev == 'wheel' then return bound(B.prev, '←') .. ' / ' .. bound(B.next, '→') end
    return T('kArrows')
  elseif a == 'tape' then return dev == 'pad' and 'X' or 'T'
  elseif a == 'quit' then
    if dev == 'pad' then return 'B' end
    if dev == 'wheel' then return bound(B.quit, T('kBack')) end
    return T('kBack')
  end
end

-------------------------------------------------------------------------------
-- 4. Geometria: gdzie na aucie są śruby i skąd patrzy kamera
-------------------------------------------------------------------------------

local WHEEL_NODES = { [0] = 'WHEEL_LF', 'WHEEL_RF', 'WHEEL_LR', 'WHEEL_RR' }
local parts = {}  -- siatki 3D każdej części: { all = { ref... }, main = { ref... } }
local hidden = {}
local loose = {}  -- zdjęte części: kopie leżące obok auta
local cuts = {}   -- zderzaki wycięte z karoserii

-- To zostaje na aucie po zdjęciu koła
local function staysOn(name)
  name = name:upper()
  for _, w in ipairs({ 'DISC', 'DISK', 'ROTOR', 'CALIPER', 'BRAKE' }) do if name:find(w, 1, true) then return true end end
  return false
end

local function collect(list, meshes, filter)
  for m = 1, meshes:size() do
    if not filter or filter(meshes, m) then list[#list + 1] = meshes:at(m) end
  end
end

-- Gra ignoruje ukrywanie całego węzła koła, dlatego zbieramy pojedyncze siatki
local function getPart(id)
  if parts[id] then return parts[id] end
  local p = { all = {}, main = {} }
  parts[id] = p
  local root = ac.findNodes('carRoot:0')
  if type(id) == 'number' then
    local wheels = root:findNodes(WHEEL_NODES[id])
    local function keep(m, i) return not staysOn(m:name(i)) end
    for n = 1, wheels:size() do collect(p.all, wheels:at(n):findMeshes('?'), keep) end
    if wheels:size() > 0 then collect(p.main, wheels:at(1):findMeshes('?'), keep) end -- pierwszy model = najdokładniejszy
    if #p.all == 0 then
      -- nietypowe nazwy: siatki wielkości koła, wyśrodkowane na piaście
      local w = my.wheels[id]
      local rad = w.tyreRadius and w.tyreRadius > 0.1 and w.tyreRadius or 0.32
      collect(p.all, root:findMeshes('?'), function(m, i)
        local ref = m:at(i)
        local c, size = ref:boundingSphere()
        local pw = c and ref:getParent():getWorldTransformationRaw()
        return pw and keep(m, i) and size > rad * 0.7 and size < rad * 1.8 and pw:transformPoint(c):distance(w.position) < rad * 0.5
      end)
      p.main = p.all
    end
  elseif id == 'z0' or id == 'z1' then
    local names = '{ ' .. (id == 'z0' and cfg.FRONT_PART or cfg.REAR_PART) .. ' }'
    collect(p.all, root:findMeshes(names))
    if #p.all == 0 then collect(p.all, root:findNodes(names):findMeshes('?')) end
  end
  local names = {}
  for i, ref in ipairs(p.all) do names[i] = ref:name() end
  log('part ' .. tostring(id) .. ': ' .. #p.all .. ' meshes ' .. table.concat(names, ', '))
  return p
end

local function setPart(id, visible)
  for _, ref in ipairs(getPart(id).all) do ref:setVisible(visible) end
  local c = cuts[id]
  if c and c.off and visible then
    c.off = false
    for _, m in ipairs(c.meshes) do
      m.ref:setVisible(true)
      if m.orig then m.ref:alterVertices(m.orig); m.orig = nil end
      if m.body then m.body:dispose(); m.body = nil end
    end
  end
  hidden[id] = not visible or nil
end

local function wheelLocal(i)
  local w = my.wheels[i]
  local p = my.worldToLocal:transformPoint(w.position)
  local width = w.tyreWidth
  if not width or width < 0.08 or width > 0.6 then width = 0.25 end
  return p, p.x >= 0 and 1 or -1, width
end

local function makeTargets(st)
  local t = {}
  local function add(p, extra) t[#t + 1] = { p = p, prog = 0, tape = extra } end
  if st.at == 'wheel' then
    local p, s, w = wheelLocal(st.idx)
    local out = s * (w / 2 + 0.02)
    if st.id == 'nutsOff' or st.id == 'nutsOn' or st.id == 'nutSwap' then
      local r = st.n > 1 and 0.075 or 0
      for k = 0, st.n - 1 do
        local a = k * 2 * math.pi / st.n
        add(p + vec3(out, math.cos(a) * r, math.sin(a) * r))
      end
    elseif st.id == 'jackIn' then add(J.saddle + vec3(s * 0.9, 0, 0))
    elseif st.id == 'jackUp' or st.id == 'jackDown' then add(J.handle)
    elseif st.id == 'armOff' or st.id == 'armOn' then
      add(p + vec3(-s * 0.23, -0.1, 0.17)); add(p + vec3(-s * 0.23, -0.1, -0.17))
    elseif st.id == 'armOut' or st.id == 'armIn' then add(p + vec3(-s * 0.02, -0.1, 0))
    else add(p + vec3(out, 0, 0)) end
  elseif st.at == 'zone' then
    local c, d = my.aabbCenter, my.aabbSize
    local many = st.id == 'boltsOff' or st.id == 'boltsOn'
    if st.idx < 2 then
      local z = c.z + (st.idx == 0 and 1 or -1) * (d.z / 2 - 0.1)
      if many then for _, k in ipairs({ -0.36, -0.12, 0.12, 0.36 }) do add(vec3(k * d.x, c.y, z)) end else add(vec3(0, c.y, z)) end
      if st.tape then add(vec3(0, c.y - 0.22, z), true) end
    else
      local _, left = wheelLocal(0)
      local x = (st.idx == 2 and left or -left) * (d.x / 2)
      if many then for _, k in ipairs({ -0.45, -0.15, 0.15, 0.45 }) do add(vec3(x, c.y, k)) end else add(vec3(x, c.y, 0)) end
      if st.tape then add(vec3(x, c.y - 0.22, 0), true) end
    end
  else
    local c, d = my.aabbCenter, my.aabbSize
    local back = my.enginePosition == 2 or my.enginePosition == 3
    add(vec3(0, c.y + d.y * 0.2, c.z + (back and -0.3 or 0.3) * d.z))
  end
  return t
end

local function eyeLocal(st)
  local c, d = my.aabbCenter, my.aabbSize
  if st.at == 'wheel' then
    local p, s = wheelLocal(st.idx)
    if st.id:find('^jack') then
      local k = st.idx < 2 and -1 or 1
      return p + vec3(s * 2.1, 0.75, k * -0.35), p + vec3(s * 0.2, -0.05, k * 0.4)
    end
    return p + vec3(s * 1.3, 0.5, 0.3), p
  elseif st.at == 'zone' and st.idx < 2 then
    local k = st.idx == 0 and 1 or -1
    local z = c.z + k * d.z / 2
    if st.id == 'partOff' or st.id == 'partOn' then return vec3(0.7, c.y + 1, z + k * 3), vec3(-0.75, c.y - 0.1, z) end
    return vec3(0.35, c.y + 0.75, z + k * 1.7), vec3(0, c.y, z)
  elseif st.at == 'zone' then
    local _, left = wheelLocal(0)
    local s = st.idx == 2 and left or -left
    return vec3(s * (d.x / 2 + 1.7), c.y + 0.7, 0), vec3(s * d.x / 2, c.y, 0)
  end
  local t = R.targets[1].p
  return t + vec3(d.x / 2 + 0.7, 0.8, 0), t
end

local function world(p) return my.bodyTransform:transformPoint(p) end

local function groundY()
  if R and R.ground then return R.ground end -- na podnośniku koła wiszą i nie mają kontaktu z ziemią
  local y = my.wheels[0].contactPoint.y
  for i = 1, 3 do y = math.min(y, my.wheels[i].contactPoint.y) end
  return y
end

-- Zderzak wtopiony w karoserię: dzielimy trójkąty siatek na zderzak i resztę auta ---------------

local function upperPath(ref)
  local t = { ref:name():upper() }
  local n = ref:getParent()
  for _ = 1, 14 do
    if n:size() == 0 then break end
    t[#t + 1] = n:name():upper()
    n = n:getParent()
  end
  return L.insideModel(t), t
end

-- Plik modelu, z którego pochodzi siatka. Tniemy wszystkie modele auta (także uproszczone), a obok kładziemy
-- kawałek z najdokładniejszego
local function modelOf(ref)
  for _ = 1, 14 do
    if ref:size() == 0 then return nil end
    local f = ref:getAttribute('$KN5')
    if f then return f end
    ref = ref:getParent()
  end
end

-- Gra trzyma w pamięci kilka modeli auta (LOD), a pokazuje jeden
local function isShown(ref)
  local n = ref:getParent()
  for _ = 1, 14 do
    if n:size() == 0 then break end
    if not n:isActive() then return false end
    n = n:getParent()
  end
  return true
end

local function getCut(id)
  if cuts[id] ~= nil then return cuts[id] or nil end
  cuts[id] = false
  if cfg.CUT_BUMPERS == 0 or (id ~= 'z0' and id ~= 'z1') then return nil end
  local ok, err = pcall(function()
    local k = id == 'z0' and 1 or -1
    local w = my.wheels[id == 'z0' and 0 or 2]
    local rad = w.tyreRadius and w.tyreRadius > 0.1 and w.tyreRadius or 0.32
    local zCut = k * my.worldToLocal:transformPoint(w.position).z + rad + 0.03
    local yCut = id == 'z0' and cfg.FRONT_CUT_M or cfg.REAR_CUT_M
    local c = { meshes = {}, minY = 9 }
    local total, files = 0, {}
    local all = ac.findNodes('carRoot:0'):findMeshes('?')
    local skipped, away, sample = 0, 0, nil
    for m = 1, all:size() do
      local ref = all:at(m)
      local file = modelOf(ref)
      local inside, whole = upperPath(ref)
      if not L.isBodywork(inside) then
        skipped = skipped + 1
        sample = sample or table.concat(whole, ' < ')
      else
        local world0 = ref:getParent():getWorldTransformationRaw():clone()
        local function toCar(p) return my.worldToLocal:transformPoint(world0:transformPoint(p)) end
        local centre, size = ref:boundingSphere()
        local far = centre and toCar(centre).z * k + size < zCut
        local verts, inds = nil, nil
        if far then away = away + 1 end
        if not far then verts, inds = ref:getVertices(), ref:getIndices() end
        if verts and inds and verts:size() > 0 then
          local o = toCar(vec3(0, 0, 0))
          local ex, ey, ez = toCar(vec3(1, 0, 0)) - o, toCar(vec3(0, 1, 0)) - o, toCar(vec3(0, 0, 1)) - o
          local ys, zs, raw = {}, {}, verts.raw
          for v = 0, verts:size() - 1 do
            local p = raw[v].pos
            ys[v] = o.y + ex.y * p.x + ey.y * p.y + ez.y * p.z
            zs[v] = (o.z + ex.z * p.x + ey.z * p.y + ez.z * p.z) * k
          end
          local piece, rest, ir = {}, {}, inds.raw
          for t = 0, inds:size() - 3, 3 do
            local i1, i2, i3 = ir[t], ir[t + 1], ir[t + 2]
            local y = (ys[i1] + ys[i2] + ys[i3]) / 3
            local to = rest
            if (zs[i1] + zs[i2] + zs[i3]) / 3 > zCut and y < yCut then
              to = piece
              if y < c.minY and y > -0.2 then c.minY = y end
            end
            local n = #to
            to[n + 1], to[n + 2], to[n + 3] = i1, i2, i3
          end
          if #piece > 0 then
            local f = (file or '?') .. (isShown(ref) and '' or ' (inactive)')
            files[f] = (files[f] or 0) + #piece / 3
            if files[f] > total then total, c.file = files[f], f end
            c.meshes[#c.meshes + 1] = { ref = ref, piece = piece, others = rest, name = ref:name(), file = f }
          end
        end
      end
    end
    local names = {}
    for i, m in ipairs(c.meshes) do names[i] = m.name end
    log('cut ' .. id .. ': ' .. total .. ' triangles from ' .. #names .. ' meshes, model ' .. tostring(c.file) .. ': ' .. table.concat(names, ', '))
    log(string.format('cut %s: %d meshes in the car, %d skipped by name, %d away, line z %.2f y %.2f, e.g. %s', id, all:size(), skipped, away, zCut, yCut, tostring(sample)))
    if total >= 60 then cuts[id] = c end
  end)
  if not ok then log('cut failed: ' .. tostring(err)) end
  return cuts[id] or nil
end

local function indexBuffer(list)
  local b = ac.IndicesBuffer(#list)
  for i = 1, #list do b.raw[i - 1] = list[i] end
  return b
end

-- Ruch zdjętych części ------------------------------------------------------------------------

local function dropLoose(id)
  local w = loose[id]
  loose[id] = nil
  if w then for _, n in ipairs(w.nodes) do n.node:dispose() end end
end

local function pieceMatrix(w, t)
  local function ease(x) x = math.max(0, math.min(1, x)); return x * x * (3 - 2 * x) end
  local a, b = ease(t / 0.35), ease((t - 0.3) / 0.7)
  local pos = w.hub + w.out * (w.pull * a) + (w.rest - w.hub - w.out * w.pull) * b
  pos.y = pos.y + math.sin(b * math.pi) * 0.12
  return mat4x4.translation(w.hub * -1):mul(mat4x4.rotation(w.angle * b, w.axis)):mul(mat4x4.translation(pos))
end

local function moveLoose(w)
  local m = pieceMatrix(w, w.t)
  for _, n in ipairs(w.nodes) do n.node:getTransformationRaw():set(n.base:mul(m)) end
end

-- Dokłada siatkę do zdjętej części; base to jej położenie, gdy część jest jeszcze na aucie
local function addMesh(w, id, base, material, verts, inds)
  local k = #w.nodes + 1
  local node = ac.findNodes('dynamicRoot:yes'):createNode('frpr_' .. id .. '_' .. k, false)
  w.nodes[k] = { node = node, base = base }
  local copy = node:createMesh('frpr_mesh_' .. id .. '_' .. k, material:materialName(), verts, inds, false, false)
  if copy then copy:assignMaterialFrom(material) end
  return copy
end

local function carDir(x, y, z) return my.bodyTransform:transformVector(vec3(x, y, z)):normalize() end

local function takeWheelOff(i)
  dropLoose(i)
  local ok, err = pcall(function()
    local _, s, width = wheelLocal(i)
    local out, fwd = carDir(s, 0, 0), carDir(0, 0, 1)
    local hub = my.wheels[i].position:clone()
    local rest = hub + out * 0.75 - fwd * 1.0
    rest.y = groundY() + width / 2 + 0.01
    local w = { nodes = {}, hub = hub, out = out, pull = 0.4, rest = rest, axis = fwd, angle = math.pi / 2, t = 0, dir = 1 }
    if mat4x4.rotation(w.angle, w.axis):transformVector(out).y < 0 then w.angle = -w.angle end -- felgą do góry
    w.onBack = function() dropLoose(i); dropLoose('armNew'); setPart(i, true) end
    loose[i] = w
    for _, ref in ipairs(getPart(i).main) do
      local verts, inds = ref:getVertices(), ref:getIndices()
      if verts and inds then addMesh(w, i, ref:getParent():getWorldTransformationRaw():clone(), ref, verts, inds) end
    end
    moveLoose(w)
  end)
  if not ok then log('wheel copy failed: ' .. tostring(err)); dropLoose(i) end
  setPart(i, false)
end

local function putWheelOn(i)
  local w = loose[i]
  if w and #w.nodes > 0 then w.dir = -1 else dropLoose(i); dropLoose('armNew'); setPart(i, true) end
end

local function takeBumperOff(z)
  local id = 'z' .. z
  dropLoose(id)
  local cut = #getPart(id).all == 0 and getCut(id) or nil
  local ok, err = pcall(function()
    local k = z == 0 and 1 or -1
    local c, d = my.aabbCenter, my.aabbSize
    local hub = my.bodyTransform:transformPoint(vec3(0, 0.35, c.z + k * d.z / 2))
    local low = cut and cut.minY or 0.12
    local rest = hub + carDir(0, 0, k) * 0.35 - carDir(1, 0, 0) * (d.x / 2 + 1.15)
    rest.y = hub.y - (my.bodyTransform:transformPoint(vec3(0, low, c.z + k * d.z / 2)).y - groundY()) + 0.01
    local w = { nodes = {}, hub = hub, out = carDir(0, 0, k), pull = 0.45, rest = rest, axis = vec3(0, 1, 0), angle = 0.3 * k, t = 0, dir = 1 }
    w.onBack = function() dropLoose(id); setPart(id, true) end
    loose[id] = w
    if cut then
      cut.off = true
      for n, m in ipairs(cut.meshes) do
        -- osobno dla każdej siatki, żeby jedna nietypowa nie zepsuła całej reszty
        local fine, why = pcall(function()
          local parent = m.ref:getParent()
          -- reszta karoserii bez zderzaka jako osobna kopia w miejscu auta
          if m.file == cut.file and #m.others > 0 then
            local node = ac.findNodes('dynamicRoot:yes'):createNode('frpr_body_' .. k .. '_' .. n, false)
            node:getTransformationRaw():set(parent:getWorldTransformationRaw())
            local body = node:createMesh('frpr_rest_' .. k .. '_' .. n, m.ref:materialName(), m.ref:getVertices(), indexBuffer(m.others), false, false)
            if not body then node:dispose(); error('no mesh') end
            body:assignMaterialFrom(m.ref)
            m.body = node
          end
          if m.file == cut.file then
            addMesh(w, id, parent:getWorldTransformationRaw():clone(), m.ref, m.ref:getVertices(), indexBuffer(m.piece))
          end
          -- oryginał znika na dwa sposoby: ukrycie i ściśnięcie wszystkich wierzchołków do punktu
          local orig, work = m.ref:getVertices(), m.ref:getVertices()
          local p0 = orig.raw[0].pos
          local x, y, z0 = p0.x, p0.y, p0.z
          for v = 0, work:size() - 1 do
            local q = work.raw[v].pos
            q.x, q.y, q.z = x, y, z0
          end
          m.ref:alterVertices(work)
          m.ref:setVisible(false)
          m.orig = orig
        end)
        if not fine then log('bumper mesh ' .. m.name .. ' failed: ' .. tostring(why)) end
      end
    else
      for _, ref in ipairs(getPart(id).all) do
        local verts, inds = ref:getVertices(), ref:getIndices()
        if verts and inds then addMesh(w, id, ref:getParent():getWorldTransformationRaw():clone(), ref, verts, inds) end
      end
    end
    moveLoose(w)
  end)
  if not ok then log('bumper copy failed: ' .. tostring(err)); dropLoose(id); setPart(id, true); say('Bumper: ' .. tostring(err), 8, RED); return end
  setPart(id, false)
  log('bumper off: ' .. #loose[id].nodes .. ' pieces')
  if cfg.TEST_MODE ~= 0 then say('Test: ' .. #loose[id].nodes .. ' + ' .. (cut and #cut.meshes or 0), 6, GREY) end
end

local function putBumperOn(z)
  local w = loose['z' .. z]
  if w then w.dir = -1 else setPart('z' .. z, true) end
end

-- Większość modeli nie ma osobnego wahacza, więc skrypt tworzy własny: krzywy i nowy ------------

local function addShape(w, id, material, list, idx, color)
  local verts = ac.VertexBuffer(#list)
  for v, x in ipairs(list) do
    local q = verts.raw[v - 1]
    q.pos, q.normal, q.uv = x.p, x.n, vec2(0.5, 0.5)
  end
  local copy = addMesh(w, id, my.bodyTransform:clone(), material, verts, indexBuffer(idx))
  if copy then copy:ensureUniqueMaterials():setMaterialTexture('txDiffuse', color) end
end

local function makeArms(i)
  dropLoose('armOld'); dropLoose('armNew')
  local material = getPart(i).main[1]
  if not material then return end
  local ok, err = pcall(function()
    local p, s = wheelLocal(i)
    local joint = p + vec3(-s * 0.02, -0.1, 0)
    local mount = { p + vec3(-s * 0.26, -0.1, 0.17), p + vec3(-s * 0.26, -0.1, -0.17) }
    local mid = { (joint + mount[1]) * 0.5, (joint + mount[2]) * 0.5 }
    local out, fwd = carDir(s, 0, 0), carDir(0, 0, i < 2 and 1 or -1)
    local hub = world(joint)
    local function build(id, paths, color, along, t)
      local list, idx = L.tubes(paths, 0.017)
      local rest = hub + out * 0.4 + fwd * along
      rest.y = groundY() + 0.03
      local w = { nodes = {}, hub = hub, out = out, pull = 0.25, rest = rest, axis = vec3(0, 1, 0), angle = 0.5, t = t, dir = t > 0 and 1 or 0 }
      loose[id] = w
      addShape(w, id, material, list, idx, color)
      moveLoose(w)
    end
    build('armOld', { { mount[1], mid[1] + vec3(0, 0.08, 0.05), joint }, { mount[2], mid[2] + vec3(s * 0.04, -0.06, 0.06), joint } }, rgbm(0.28, 0.16, 0.1, 1), 0.5, 0)
    build('armNew', { { mount[1], mid[1], joint }, { mount[2], mid[2], joint }, { mid[1], mid[2] } }, rgbm(0.75, 0.77, 0.8, 1), -0.08, 1)
  end)
  if not ok then log('arm failed: ' .. tostring(err)); dropLoose('armOld'); dropLoose('armNew') end
end

-- Podnośnik --------------------------------------------------------------------------------------
-- Podnosi auto naprawdę: siłą przyłożoną pod progiem, więc widzą to też inni kierowcy.

local function dropJack()
  if J then for _, n in ipairs(J.nodes) do n.node:dispose() end end
  J = nil
end

local function makeJack(i)
  dropJack()
  local p, s = wheelLocal(i)
  local rad = my.wheels[i].tyreRadius and my.wheels[i].tyreRadius > 0.1 and my.wheels[i].tyreRadius or 0.32
  local z = p.z + (i < 2 and -1 or 1) * (rad + 0.24)
  local floor = my.worldToLocal:transformPoint(vec3(my.position.x, groundY(), my.position.z)).y
  local x = p.x - s * 0.02
  J = { nodes = {}, i = i, slide = 1, h = 0, goal = 0, swing = 0, out = carDir(s, 0, 0), axis = carDir(0, 0, 1),
    point = vec3(x, floor + 0.2, z), hinge = world(vec3(x + s * 0.38, floor + 0.09, z)), grip = world(vec3(x + s * 0.46, floor + 0.1, z)),
    handle = vec3(x + s * 0.8, floor + 0.55, z), saddle = vec3(x, floor + 0.13, z) }
  J.y0 = world(J.point).y
  local ok, err = pcall(function()
    local m = getPart(i).main[1]
    local red, dark, steel = rgbm(0.55, 0.03, 0.02, 1), rgbm(0.03, 0.03, 0.03, 1), rgbm(0.5, 0.52, 0.55, 1)
    local function at(dx, y, dz) return vec3(x + s * dx, floor + y, z + dz) end
    local v, n = L.boxes({ { at(0.2, 0.07, 0.1), vec3(0.32, 0.03, 0.015) }, { at(0.2, 0.07, -0.1), vec3(0.32, 0.03, 0.015) }, { at(0.46, 0.08, 0), vec3(0.07, 0.045, 0.1) } })
    addShape(J, 'jack', m, v, n, red)
    v, n = L.boxes({ { at(-0.08, 0.035, 0.12), vec3(0.035, 0.035, 0.015) }, { at(-0.08, 0.035, -0.12), vec3(0.035, 0.035, 0.015) },
      { at(0.48, 0.035, 0.12), vec3(0.035, 0.035, 0.015) }, { at(0.48, 0.035, -0.12), vec3(0.035, 0.035, 0.015) } })
    addShape(J, 'jack', m, v, n, dark)
    v, n = L.boxes({ { at(0.19, 0.1, 0), vec3(0.2, 0.02, 0.035) }, { at(0, 0.125, 0), vec3(0.05, 0.012, 0.05) } })
    addShape(J, 'jackArm', m, v, n, red)
    v, n = L.tubes({ { at(0.46, 0.1, 0), at(0.86, 0.62, 0) }, { at(0.86, 0.62, -0.1), at(0.86, 0.62, 0.1) } }, 0.014)
    addShape(J, 'jackHandle', m, v, n, steel)
    -- w którą stronę obrót unosi ramię: sprawdzamy zamiast zakładać znak
    local up = mat4x4.rotation(0.1, J.axis):transformVector(J.out * -1).y
    J.sign = up > 0 and 1 or -1
  end)
  if not ok then log('jack model failed: ' .. tostring(err)) end
end

local function jackRise() return J and world(J.point).y - J.y0 or 0 end

local function updateJack(dt)
  if not J then return end
  J.slide = math.max(0, math.min(1, J.slide + (J.away and 1 or J.come and -1 or 0) * dt / 0.7))
  J.h = J.h + (J.goal - J.h) * (1 - math.exp(-7 * dt))
  J.swing = math.max(0, J.swing - dt / 0.3)
  local target = J.h - 0.05 -- pierwsze 5 cm to dojście siodełka do progu
  if not J.away and J.goal > 0 or jackRise() > 0.01 and not J.away then
    local force = target > -0.02 and L.jackForce(J, jackRise(), math.max(0, target), my.mass or 1200, math.max(dt, 0.002)) or 0
    J.top = math.max(J.top or 0, jackRise())
    if force > 0 then
      physics.awakeCar(0)
      -- siła działa przez jeden krok fizyki (3 ms), więc przeliczamy ją na całą klatkę
      physics.addForce(0, J.point, true, vec3(0, force * math.min(dt, 0.05) * 333, 0), false)
    end
  end
  if J.sign then
    local away = J.out * (J.slide * J.slide * (3 - 2 * J.slide) * 0.9)
    local function turn(pivot, a) return mat4x4.translation(pivot * -1):mul(mat4x4.rotation(a, J.axis)):mul(mat4x4.translation(pivot + away)) end
    local arm = turn(J.hinge, J.sign * math.asin(math.min(0.9, J.h / 0.38)))
    local handle = turn(J.grip, -J.sign * 0.5 * math.sin(J.swing * math.pi))
    for k, n in ipairs(J.nodes) do
      n.node:getTransformationRaw():set(n.base:mul(k <= 2 and mat4x4.translation(away) or k == 3 and arm or handle))
    end
  end
  if J.away and J.slide >= 1 then dropJack() end
end

local function updateLoose(dt)
  for _, c in pairs(cuts) do
    if c and c.off then
      for _, m in ipairs(c.meshes) do
        m.ref:setVisible(false)
        if m.body then
          m.body:getTransformationRaw():set(m.ref:getParent():getWorldTransformationRaw())
        end
      end
    end
  end
  for id, w in pairs(loose) do
    if w.dir > 0 and w.t < 1 or w.dir < 0 then
      w.t = math.max(0, math.min(1, w.t + w.dir * dt / 0.9))
      moveLoose(w)
      if w.dir < 0 and w.t <= 0 then
        w.dir = 0
        if w.onBack then w.onBack(id); break end -- lista się zmieniła, reszta w następnej klatce
      end
    end
  end
end

-------------------------------------------------------------------------------
-- 5. Kamera
-------------------------------------------------------------------------------

local cam, camPos, camLook, camShare, camStep = nil, nil, nil, 0, nil

local function updateCamera(dt)
  if R and not cam and not R.noCam then
    local c, err = ac.grabCamera('FR Pit Repair')
    if not c then R.noCam = true; log('camera is busy: ' .. tostring(err)); return end
    cam, camShare, camStep = c, 0, nil
  end
  if not cam then return end
  if not R then
    camShare = sim.isVRConnected and 0 or math.max(0, camShare - dt * 2)
    if camShare <= 0 then cam:dispose(); cam = nil; return end
    cam.ownShare = camShare
    return
  end
  local e, t = eyeLocal(R.step)
  e, t = world(e), world(t)
  if sim.isVRConnected then
    -- VR: bez płynnych przejazdów i bez pochylania horyzontu, żeby nie mdliło
    if camStep ~= R.step.at .. R.step.idx then
      camStep = R.step.at .. R.step.idx
      camPos = vec3(t.x + (e.x - t.x) * 0.75, groundY() + 1.15, t.z + (e.z - t.z) * 0.75)
      camLook = vec3(t.x - camPos.x, 0, t.z - camPos.z):normalize()
    end
    camShare = 1
  else
    local look = (t - e):normalize()
    if not camPos or camStep == nil then camPos, camLook, camStep = e, look, true end
    local k = 1 - math.exp(-6 * dt)
    camPos = camPos + (e - camPos) * k
    camLook = (camLook + (look - camLook) * k):normalize()
    camShare = math.min(1, camShare + dt * 2)
    cam.fov = 50
  end
  cam.transform.position = camPos
  cam.transform.look = camLook
  cam.transform.up = vec3(0, 1, 0)
  cam.ownShare = camShare
end

-------------------------------------------------------------------------------
-- 6. Zapis naprawy do gry
-------------------------------------------------------------------------------

local function writeBody() physics.setCarBodyDamage(0, vec4(D.body[0], D.body[1], D.body[2], D.body[3])) end

local function applyRepairs(fix)
  if not (fix.body or fix.full or fix.engine) then return end
  graceUntil = now + 3
  if fix.full then
    -- Gra nie ma osobnej naprawy zawieszenia: przywracamy całe auto, a potem oddajemy paliwo,
    -- zużycie opon i uszkodzenia, których kierowca nie naprawił.
    local fuel, km = my.fuel, {}
    for i = 0, 3 do km[i] = my.wheels[i].tyreVirtualKM end
    physics.resetCarState(0, 0.5)
    local function restore()
      physics.setCarFuel(0, fuel)
      for i = 0, 3 do physics.setTyresVirtualKM(0, i, fix.newTyre[i] and 0 or km[i]) end
      physics.setCarEngineLife(0, D.engine)
      writeBody()
    end
    setTimeout(restore, 0.2)
    setTimeout(restore, 1)
  else
    if fix.engine then physics.setCarEngineLife(0, D.engine) end
    if fix.body then writeBody() end
  end
end

-------------------------------------------------------------------------------
-- 7. Przebieg naprawy
-------------------------------------------------------------------------------

local function firstOpen(from)
  local n = #R.targets
  for k = 0, n - 1 do
    local i = (from - 1 + k) % n + 1
    if not R.targets[i].done and not R.targets[i].tape then return i end
  end
end

local function enterStep(i)
  R.i, R.step = i, R.steps[i]
  if R.step.id == 'jackIn' then makeJack(R.step.idx) end
  R.targets = makeTargets(R.step)
  R.sel, R.needRelease, R.started = 1, true, false
  if R.step.id == 'armOff' then makeArms(R.step.idx) end
end

local function releaseHands()
  if not sim.isVRConnected then return end
  for h = 0, 1 do ac.setVRHandBusy(h, false) end
end

local function stopRepair(apply)
  if not R then return end
  local r = R
  R = nil
  dismissed = true
  I.hover = nil
  dropJack()
  local ids = {}
  for id in pairs(loose) do ids[#ids + 1] = id end
  for _, id in ipairs(ids) do dropLoose(id) end
  for id in pairs(hidden) do
    if not (type(id) == 'number' and D.lost[id]) then setPart(id, true) end
  end
  releaseHands()
  physics.lockUserControlsFor(0)
  physics.forceUserBrakesFor(0)
  if apply then
    applyRepairs(r.fix)
    riskM = 0
    say(T('done', L.fmtTime(now - r.t0)), 5, GREEN)
  end
end

local function startRepair()
  local steps = L.buildSteps(D, cfg, blownNow(), function(z) return #getPart('z' .. z).all > 0 or getCut('z' .. z) ~= nil end, risk, strip)
  if #steps == 0 then return end
  R = { steps = steps, t0 = now, fix = { newTyre = {} }, quit = 0 }
  note = nil
  R.ground = groundY()
  enterStep(1)
end

local function finishStep()
  local st = R.step
  if st.id == 'jackIn' then J.come = true
  elseif st.id == 'jackUp' then
    log(string.format('jack: car raised by %.3f m, best %.3f m', jackRise(), J.top or 0))
  elseif st.id == 'jackDown' then J.goal, J.h, J.away = 0, 0, true
  elseif st.id == 'wheelOff' then takeWheelOff(st.idx)
  elseif st.id == 'wheelOn' then D.lost[st.idx] = false; putWheelOn(st.idx); R.fix.newTyre[st.idx], R.fix.full = true, true
  elseif st.id == 'nutsOn' then
    local bad, torn = 0, 0
    for _, t in ipairs(R.targets) do
      if t.bad then bad = bad + 1 end
      if t.bad == 'strip' then torn = torn + 1 end
    end
    risk[st.idx], strip[st.idx], D.susp[st.idx] = bad, torn, 0
    risk.told = nil
    physics.setGripDecrease(0, st.idx, 0)
  elseif st.id == 'armOut' then if loose.armOld then loose.armOld.dir = 1 end
  elseif st.id == 'armIn' then if loose.armNew then loose.armNew.dir = -1 end
  elseif st.id == 'partOff' then takeBumperOff(st.idx)
  elseif st.id == 'partOn' then putBumperOn(st.idx)
  elseif st.id == 'boltsOn' then D.body[st.idx], R.fix.body = 0, true
  elseif st.id == 'engine' then D.engine, R.fix.engine = 1000, true end
  if R.i >= #R.steps then stopRepair(true) else enterStep(R.i + 1) end
end

local function finishTape()
  local z = R.step.idx
  D.body[z], R.fix.body = D.body[z] * cfg.TAPE_KEEPS, true
  local i = R.i + 1
  while R.steps[i] and R.steps[i].at == 'zone' and R.steps[i].idx == z do i = i + 1 end
  if R.steps[i] then enterStep(i) else stopRepair(true) end
end

local function completeTarget(t)
  t.done, t.prog = true, 1
  R.needRelease = true
  if sim.isVRConnected and I.hand then ac.setVRHandVibration(I.hand, 0, 0.4, 0.06) end
  if t.tape then finishTape(); return end
  local nextSel = firstOpen(R.sel)
  if nextSel then R.sel = nextSel else finishStep() end
end

-- Wybór śruby myszą, wzrokiem albo dłonią
local function pointSelect()
  I.hover, I.hand = nil, nil
  if I.act and R.started then return end -- w trakcie pracy wybór się nie zmienia
  if I.vr then
    local best, bestD = nil, 0.15
    for h = 0, 1 do
      local hand = I.vr.hands[h]
      if hand.active then
        for i, t in ipairs(R.targets) do
          local d = hand.transform.position:distance(world(t.p))
          if not t.done and d < bestD then best, bestD, I.hand = i, d, h end
        end
      end
    end
    for h = 0, 1 do ac.setVRHandBusy(h, I.hand == h) end
    if not best and now > (R.manualTill or 0) then
      local bestA = 0.97 -- cosinus ok. 14 stopni
      for i, t in ipairs(R.targets) do
        local a = (world(t.p) - sim.headsetPosition):normalize():dot(sim.headsetLook)
        if not t.done and a > bestA then best, bestA = i, a end
      end
    end
    if best then R.sel = best end
  elseif not I.ui.wantCaptureMouse then
    local ray, bestD = render.createMouseRay(), math.huge
    for i, t in ipairs(R.targets) do
      local d = ray:sphere(world(t.p), 0.05)
      if not t.done and d >= 0 and d < bestD then I.hover, bestD = i, d end
    end
    local m = I.ui.mouseDelta
    if I.hover and (math.abs(m.x) + math.abs(m.y) > 0 or I.ui.isMouseLeftKeyDown) then
      R.sel, dev = I.hover, 'mouse'
    end
  end
end

local function moveSel(d)
  local n = #R.targets
  for k = 1, n do
    local i = (R.sel - 1 + d * k) % n + 1
    if not R.targets[i].done then R.sel = i; break end
  end
  R.manualTill = now + 3
end

local function updateRepair(dt)
  physics.lockUserControlsFor(0.5)
  physics.forceUserBrakesFor(0.5, 1)
  for id in pairs(hidden) do setPart(id, false) end -- gra może pokazać część z powrotem przy zmianie LOD

  updateLoose(dt)
  updateJack(dt)
  pointSelect()
  if not (I.act and R.started) then
    if I.prev then moveSel(-1) end
    if I.next then moveSel(1) end
  end

  local act = I.act
  if I.tape and R.step.tape then
    for i, t in ipairs(R.targets) do if t.tape then R.sel = i; act = true end end
  end

  if I.quit then
    R.quit = R.quit + dt
    if R.quit > 0.8 then
      R.quit = 0
      for id in pairs(hidden) do if type(id) == 'number' and not D.lost[id] then say(T('quitNo'), 2, YELLOW); return end end
      if R.step.at == 'wheel' and R.step.id ~= (cfg.USE_JACK ~= 0 and 'jackIn' or 'nutsOff') then say(T('quitNo'), 2, YELLOW); return end
      stopRepair(true)
      return
    end
  else R.quit = 0 end

  local t = R.targets[R.sel]
  local kind = t.tape and 'hold' or R.step.kind
  if R.needRelease and (kind ~= 'pump' or act) then
    if not act then R.needRelease = false end
    if kind ~= 'pump' then return end
    act = false
  elseif kind == 'pump' then R.needRelease = false end
  if kind == 'tap' then
    if act then completeTarget(t) end
  elseif kind == 'pump' then
    if act and t.count ~= cfg.JACK_PUMPS then
      t.count = (t.count or 0) + 1
      t.prog = t.count / cfg.JACK_PUMPS
      J.swing, J.goal = 1, (0.05 + cfg.JACK_LIFT_M) * t.prog
      R.needRelease = true
    end
    -- krok kończy się, gdy auto naprawdę wisi (albo po 4 s, gdyby gra nie pozwoliła go unieść)
    if t.count == cfg.JACK_PUMPS then
      t.wait = (t.wait or 0) + dt
      if jackRise() > cfg.JACK_LIFT_M * 0.75 and t.wait > 0.6 or t.wait > 4 then completeTarget(t) end
    end
  elseif kind == 'hold' then
    R.started = act
    if act then
      t.prog = t.prog + dt / (t.tape and cfg.TAPE_SECS or R.step.secs)
      if R.step.id == 'jackDown' then J.goal = (0.05 + cfg.JACK_LIFT_M) * math.max(0, 1 - t.prog) end
      if t.prog >= 1 then R.started = false; completeTarget(t) end
    end
  else
    if act then
      R.started = true
      t.nm = (t.nm or 0) + dt * L.NM_PER_S
      t.prog = t.nm / L.NM_MAX
    end
    if R.started and (not act or t.nm >= L.NM_MAX) then
      R.started = false
      local s = L.nmState(t.nm)
      if s == 'none' then t.nm, t.prog = 0, 0; return end
      t.bad = s ~= 'ok' and s or nil
      say(s == 'strip' and T('strip') or T(s, math.floor(t.nm + 0.5)), 1.5, s == 'ok' and GREEN or RED)
      local held = act
      completeTarget(t)
      if R then R.needRelease = held end
    end
  end
end

-------------------------------------------------------------------------------
-- 8. Śledzenie uszkodzeń i skutki na torze
-------------------------------------------------------------------------------

local function damageList(withLoose)
  local n, t = L.needs(D, cfg, nil), {}
  for _, i in ipairs(n.wheels) do t[#t + 1] = T('w' .. i) end
  for _, z in ipairs(n.zones) do t[#t + 1] = T('z' .. z) end
  if n.engine then t[#t + 1] = T('zengine') end
  for i = 0, 3 do if withLoose and risk[i] > 0 then t[#t + 1] = T('looseWheel') .. ' (' .. T('w' .. i) .. ')' end end
  return table.concat(t, ', '), #t
end

local knownCount, crashAt = 0, nil
local function trackDamage()
  if now < graceUntil then return end
  local reapply = false
  for i = 0, 3 do
    local b, s = my.damage[i], my.suspensionDamage[i]
    if b > D.body[i] then D.body[i] = b elseif b < D.body[i] - 1 then reapply = true end
    if s > D.susp[i] then D.susp[i] = s end
  end
  if my.engineLifeLeft < D.engine then D.engine = my.engineLifeLeft end
  if reapply then
    if cfg.BLOCK_AUTO_REPAIR ~= 0 then
      if now - lastReapply > 1 then lastReapply = now; writeBody() end
    else
      for i = 0, 3 do D.body[i] = my.damage[i]; D.susp[i] = my.suspensionDamage[i] end
      D.engine = my.engineLifeLeft
    end
  end
  local _, count = damageList()
  if count > knownCount then crashAt = now + 1.5; dismissed = false end
  knownCount = count
  if crashAt and now > crashAt then
    crashAt = nil
    if not my.isInPit then say(T('crash', (damageList())), 6, YELLOW) end
  end
end

local function driveEffects(dt)
  local offset = 0
  if not my.isInPitlane then riskM = riskM + my.speedMs * dt end
  for id in pairs(hidden) do setPart(id, false) end -- odpadnięte koło zostaje ukryte
  for i = 0, 3 do
    -- gra naprawiła zawieszenie bez udziału kierowcy: skrypt udaje krzywy wahacz
    if cfg.BLOCK_AUTO_REPAIR ~= 0 and D.susp[i] >= cfg.SUSP_MIN and my.suspensionDamage[i] < D.susp[i] * 0.5 then
      offset = offset + (i % 2 == 0 and -1 or 1) * 0.03 * math.min(1, D.susp[i] * 2)
    end
    if risk[i] > 0 and riskM > 300 then
      offset = offset + math.sin(now * 38) * 0.006 * math.min(3, risk[i]) * math.min(1, my.speedKmh / 100)
      if not risk.told then risk.told = true; say(T('wobble'), 5, RED) end
      if risk[i] > 1 and cfg.WHEEL_LOSS ~= 0 and riskM > cfg.WHEEL_LOSS_M and my.speedKmh > 60 then
        risk[i], D.lost[i] = 0, true
        setPart(i, false)
        physics.blowTyres(0, i)
        physics.setGripDecrease(0, i, 0.85)
        say(T('lost'), 6, RED)
        dismissed = false
      end
    end
  end
  if offset ~= 0 or steering then
    physics.offsetUserSteering(offset, false)
    steering = offset ~= 0
  end
end

local function clearAll()
  stopRepair(false)
  for i = 0, 3 do
    if D.lost[i] then D.lost[i] = false; setPart(i, true); physics.setGripDecrease(0, i, 0) end
    risk[i], strip[i] = 0, 0
  end
  risk.told, riskM = nil, 0
  D = L.newDamage()
  knownCount, crashAt, dismissed = 0, nil, false
  graceUntil = now + 2
end

-------------------------------------------------------------------------------
-- 9. Panel z podpowiedzią (ekran i VR rysują to samo)
-------------------------------------------------------------------------------

local PW, PH = 760, 200

local function put(text, size, x, y, color, k, o)
  ui.dwriteDrawText(text, size * k, vec2(o.x + x * k, o.y + y * k), color)
  return ui.measureDWriteText(text, size * k).x / k
end

-- Tekst z nazwą klawisza w jasnej ramce
local function putKey(text, key, size, x, y, color, k, o)
  local a, b = L.split(text)
  if a ~= '' then x = x + put(a, size, x, y, color, k, o) end
  if b == nil then return x end
  local w = ui.measureDWriteText(key, size * k).x / k
  ui.drawRectFilled(vec2(o.x + (x + 2) * k, o.y + (y - 1) * k), vec2(o.x + (x + w + 18) * k, o.y + (y + size * 1.36) * k), YELLOW, 5 * k)
  put(key, size, x + 10, y, DARK, k, o)
  x = x + w + 22
  if b ~= '' then x = x + put(b, size, x, y, color, k, o) end
  return x
end

-- Zmniejsza litery, gdy tekst z nazwą klawisza nie mieści się w panelu
local function fit(text, key, size, k)
  local a, b = L.split(text)
  local w = ui.measureDWriteText(a .. (b or ''), size * k).x / k + (b and ui.measureDWriteText(key, size * k).x / k + 22 or 0)
  return w > PW - 48 and size * (PW - 48) / w * 0.98 or size
end

local function bar(x, y, w, h, color, k, o)
  ui.drawRectFilled(vec2(o.x + x * k, o.y + y * k), vec2(o.x + (x + w) * k, o.y + (y + h) * k), color, 3 * k)
end

local function currentPrompt()
  local t = R.targets[R.sel]
  local kind = t.tape and 'hold' or R.step.kind
  if R.needRelease and I.act and kind ~= 'pump' then return T('letGo'), WHITE end
  if kind == 'pump' and t.count == cfg.JACK_PUMPS then return T('jackUp') .. '...', GREEN end
  if kind == 'torque' and R.started and t.nm and t.nm >= L.NM_OK then
    return T('release'), t.nm <= L.NM_OVER and GREEN or RED
  end
  return T(kind), WHITE
end

local function drawPanel(o, k)
  ui.drawRectFilled(o, vec2(o.x + PW * k, o.y + PH * k), rgbm(0.06, 0.07, 0.08, 0.88), 8 * k)
  if not R then
    local head = T('prompt') .. ': ' .. (damageList(true))
    put(head, fit(head, '', 22, k), 24, 22, GREY, k, o)
    if crewBusy() then put(T('pitBusy'), 34, 24, 66, WHITE, k, o)
    else
      putKey(T('promptAct'), keyName('act'), fit(T('promptAct'), keyName('act'), 34, k), 24, 66, WHITE, k, o)
      bar(24, 150, PW - 48, 12, rgbm(1, 1, 1, 0.15), k, o)
      bar(24, 150, (PW - 48) * math.min(1, startHold / 0.6), 12, GREEN, k, o)
    end
    return
  end
  local st, t = R.step, R.targets[R.sel]
  local done, total = 0, 0
  for _, x in ipairs(R.targets) do if not x.tape then total = total + 1; if x.done then done = done + 1 end end end
  local where = st.at == 'engine' and '' or ' · ' .. T((st.at == 'wheel' and 'w' or 'z') .. st.idx)
  local head = (t.tape and T('tape') or T(st.id)) .. where .. (total > 1 and string.format('  %d/%d', done, total) or '')
  put(head, 24, 24, 16, WHITE, k, o)
  local clock = L.fmtTime(now - R.t0) .. '   ' .. R.i .. '/' .. #R.steps
  put(clock, 20, PW - 24 - ui.measureDWriteText(clock, 20 * k).x / k, 19, GREY, k, o)

  local text, color = currentPrompt()
  putKey(text, keyName('act'), fit(text, keyName('act'), 34, k), 24, 54, color, k, o)

  local w = PW - 48
  bar(24, 112, w, 14, rgbm(1, 1, 1, 0.15), k, o)
  if st.kind == 'torque' and not t.tape then
    bar(24 + w * L.NM_OK / L.NM_MAX, 112, w * (L.NM_OVER - L.NM_OK) / L.NM_MAX, 14, rgbm(0.35, 0.9, 0.5, 0.55), k, o)
    bar(24, 116, w * math.min(1, t.prog), 6, WHITE, k, o)
  else bar(24, 112, w * math.min(1, t.prog), 14, GREEN, k, o) end

  if note and now < note.till then put(note.text, 20, 24, 134, note.color, k, o)
  elseif st.tape then putKey(T('tapeHint'), dev == 'vr' and T('tape') or keyName('tape'), 18, 24, 136, GREY, k, o) end

  local x = 24
  if dev == 'vr' then x = put(T('moveVR'), 18, x, 166, GREY, k, o) + x
  elseif dev == 'mouse' then x = put(T('moveMouse'), 18, x, 166, GREY, k, o) + x
  elseif total > 1 or st.tape then x = putKey(T('move'), keyName('move'), 18, x, 166, GREY, k, o) end
  if dev ~= 'vr' then putKey(T('quit'), keyName('quit'), 18, x + 24, 166, GREY, k, o) end
end

local function wantPrompt()
  return not R and not dismissed and my.isInPit and my.speedKmh < 2 and not sim.isReplayActive
    and L.needs(D, cfg, blownNow(), risk).any
end

local canvas
local quad = {
  async = true, pos = vec3(), width = 0.95, height = 0.25, up = vec3(0, 1, 0),
  textures = { txPanel = false }, values = { gWhite = 1 },
  shader = [[float4 main(PS_IN pin) {
    float4 c = txPanel.Sample(samAnisotropic, pin.Tex);
    return float4(c.rgb * gWhite, c.a);
  }]],
}

local function withFont(fn, ...)
  ui.pushDWriteFont('Segoe UI;Weight=Bold')
  fn(...)
  ui.popDWriteFont()
end

local function updateVRPanel()
  if not sim.isVRConnected or not (R or wantPrompt()) then return end
  canvas = canvas or ui.ExtraCanvas(vec2(PW, PH) * 2, 4)
  canvas:clear(rgbm(0, 0, 0, 0))
  canvas:update(function() withFont(drawPanel, vec2(0, 0), 2) end)
  canvas:mipsUpdate()
end

-------------------------------------------------------------------------------
-- 10. Wywołania z gry
-------------------------------------------------------------------------------

function script.update(dt)
  now = now + dt
  if sim.isReplayActive or sim.isPaused then return end
  trackDamage()
  if my.speedKmh > 20 then dismissed = false end

  local prompt = wantPrompt()
  if R or prompt then poll() end
  if R then
    if my.speedKmh > 10 then
      stopRepair(false) -- ktoś wypchnął auto z boksu
    else updateRepair(dt) end
  elseif prompt then
    if I.act and not crewBusy() then
      startHold = startHold + dt
      if startHold > 0.6 then startHold = 0; startRepair() end
    else startHold = 0 end
  else startHold = 0 end

  if not R then driveEffects(dt) end
  updateCamera(dt)
  updateVRPanel()
end

function script.draw3D()
  if sim.isReplayActive then return end
  local eye = sim.isVRConnected and sim.headsetPosition or sim.cameraPosition
  if R then
    render.setBlendMode(render.BlendMode.AlphaBlend)
    render.setDepthMode(render.DepthMode.Off)
    render.setCullMode(render.CullMode.None)
    for i, t in ipairs(R.targets) do
      local p = world(t.p)
      local dir = (eye - p):normalize()
      local sel = i == R.sel
      local size = (R.step.n and R.step.n > 1 and not t.tape and 0.022 or 0.04) * (sel and 1.35 or 1)
      local ring = t.done and (t.bad and RED or GREEN) or sel and YELLOW or t.tape and rgbm(0.5, 0.75, 1, 0.9) or rgbm(1, 1, 1, 0.8)
      render.circle(p, dir, size, ring, nil, true)
      render.circle(p + dir * 0.001, dir, size * 0.74, rgbm(0.05, 0.05, 0.06, 0.95), nil, true)
      if t.prog > 0 then
        local c = GREEN
        if R.step.kind == 'torque' and not t.done then c = t.nm < L.NM_OK and WHITE or t.nm <= L.NM_OVER and GREEN or RED
        elseif t.bad then c = RED end
        render.circle(p + dir * 0.002, dir, size * 0.7 * math.sqrt(math.min(1, t.prog)), c, nil, true)
      end
    end
  end
  if canvas and sim.isVRConnected and (R or wantPrompt()) then
    if R then
      local t = world(R.targets[1].p)
      local d = vec3(eye.x - t.x, 0, eye.z - t.z):normalize()
      quad.pos = vec3(t.x + d.x * 0.15, t.y + 0.42, t.z + d.z * 0.15)
      quad.width = 0.95
    else
      quad.pos = eye + vec3(sim.headsetLook.x, 0, sim.headsetLook.z):normalize() * 1.4 + vec3(0, -0.15, 0)
      quad.width = 0.8
    end
    quad.height = quad.width * PH / PW
    quad.textures.txPanel = canvas
    quad.values.gWhite = sim.whiteReferencePoint
    render.setBlendMode(render.BlendMode.AlphaBlend)
    render.setDepthMode(render.DepthMode.Off)
    render.setCullMode(render.CullMode.None)
    render.shaderedQuad(quad)
  end
  render.setCullMode(render.CullMode.Back)
  render.setDepthMode(render.DepthMode.Normal)
  render.setBlendMode(render.BlendMode.Opaque)
end

function script.drawUI()
  if sim.isReplayActive or sim.isVRConnected then return end
  local scale = ac.getUI().uiScale or 1
  local w, h = sim.windowWidth / scale, sim.windowHeight / scale
  if R or wantPrompt() then
    local k = math.min(1, (w - 40) / PW)
    withFont(drawPanel, vec2(w / 2 - PW * k / 2, h - (PH + 60) * k), k)
  elseif note and now < note.till then
    withFont(function()
      local s = ui.measureDWriteText(note.text, 26)
      ui.drawRectFilled(vec2(w / 2 - s.x / 2 - 18, h * 0.16), vec2(w / 2 + s.x / 2 + 18, h * 0.16 + s.y + 16), rgbm(0.06, 0.07, 0.08, 0.85), 6)
      ui.dwriteDrawText(note.text, 26, vec2(w / 2 - s.x / 2, h * 0.16 + 8), note.color)
    end)
  end
end

ac.onOnlineWelcome(function(_, config)
  cfg = L.readConfig(function(k, d) return config:get('FR_PIT_REPAIR', k, d) end)
  lang = saved.lang ~= '' and saved.lang or cfg.LANGUAGE
  parts, cuts = {}, {}
  log('v' .. VERSION .. ' loaded, language ' .. lang .. ', VR ' .. tostring(sim.isVRConnected))
end)

ac.onSessionStart(function() clearAll() end)

ac.onCarJumped(0, function()
  if now < graceUntil then return end -- to nasz własny zapis naprawy
  stopRepair(false)
  if sim.raceSessionType ~= ac.SessionType.Race or cfg.KEEP_AFTER_TELEPORT == 0 then clearAll() end
end)

ac.onRelease(function()
  stopRepair(false)
  for id in pairs(hidden) do setPart(id, true) end
  if steering then physics.offsetUserSteering(0, false) end
  if cam then cam:dispose() end
end)

local function simulate(body, susp)
  if body then D.body[0] = 60 end
  if susp then D.susp[1] = 0.6 end
  writeBody()
  dismissed, graceUntil = false, now + 2
end

ui.registerOnlineExtra(ui.Icons.Repair, L.TEXT[lang].setTitle, function() return true end, function()
  if ui.button(T('setLang', lang)) then lang = lang == 'PL' and 'EN' or 'PL'; saved.lang = lang end
  ui.textWrapped(T('setInfo'))
  ui.separator()
  for _, b in ipairs({ { 'bAct', B.act }, { 'bPrev', B.prev }, { 'bNext', B.next }, { 'bQuit', B.quit } }) do
    ui.text(T(b[1]))
    b[2]:control(vec2(260, 0))
  end
  if cfg.TEST_MODE ~= 0 then
    ui.separator()
    ui.text(T('test'))
    if ui.button(T('testFront')) then simulate(true, false) end
    if ui.button(T('testWheel')) then simulate(false, true) end
    if ui.button(T('testAll')) then simulate(true, true) end
    if ui.button(T('testClear')) then clearAll(); writeBody() end
  end
  return false
end, nil, ui.OnlineExtraFlags.Tool, ui.WindowFlags.None, vec2(320, 460))

log('v' .. VERSION .. ' start')
