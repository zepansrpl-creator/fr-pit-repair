-- FR Pit Repair
-- Ręczna naprawa auta w boksie po kraksie dla serwerów Assetto Corsa (skrypt online CSP).
-- Hands-on car repair in the pit box after a crash (CSP online script).
--
-- (c) 2026 Maciej Szczepaniak. All rights reserved.
-- Konfiguracja: sekcja [FR_PIT_REPAIR] w CSP Extra Options serwera, opis w README.md.

local VERSION = '0.2.0'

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
  c.TAPE_KEEPS = math.max(0, math.min(1, c.TAPE_KEEPS))
  return c
end

-- {K} = nazwa klawisza lub przycisku urządzenia, którego kierowca właśnie używa
L.TEXT = {
  PL = {
    title = 'Naprawa auta', prompt = 'Auto jest uszkodzone', promptAct = 'Przytrzymaj {K}, żeby zacząć naprawę',
    nutsOff = 'Odkręć nakrętki', wheelOff = 'Zdejmij koło', armOff = 'Odkręć wahacz', armSwap = 'Wymień wahacz',
    armOn = 'Dokręć wahacz', wheelOn = 'Załóż koło', nutsOn = 'Dokręć nakrętki',
    boltsOff = 'Odkręć uszkodzoną część', partOff = 'Zdejmij część', partOn = 'Załóż nową część', panel = 'Wymień uszkodzoną część', boltsOn = 'Przykręć nową część',
    engine = 'Napraw silnik', tape = 'Oklej taśmą', tapeHint = '{K}: oklej taśmą (szybciej, ale mniejszy docisk)',
    tap = 'Naciśnij {K}', hold = 'Przytrzymaj {K}', torque = 'Trzymaj {K} i puść na zielonym', release = 'PUŚĆ {K}!', letGo = 'Puść {K}',
    move = '{K}: inna śruba', moveVR = 'Spójrz na punkt albo dotknij go dłonią', moveMouse = 'Najedź kursorem na punkt',
    quit = '{K}: przerwij', quitNo = 'Najpierw załóż koło',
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
    nutsOff = 'Undo the wheel nuts', wheelOff = 'Take the wheel off', armOff = 'Undo the suspension arm', armSwap = 'Replace the arm',
    armOn = 'Tighten the arm', wheelOn = 'Fit the wheel', nutsOn = 'Tighten the wheel nuts',
    boltsOff = 'Undo the damaged part', partOff = 'Take the part off', partOn = 'Fit the new part', panel = 'Replace the damaged part', boltsOn = 'Bolt the new part on',
    engine = 'Repair the engine', tape = 'Tape it up', tapeHint = '{K}: tape it up (faster, but less downforce)',
    tap = 'Press {K}', hold = 'Hold {K}', torque = 'Hold {K}, let go in the green', release = 'LET GO {K}!', letGo = 'Let go of {K}',
    move = '{K}: another bolt', moveVR = 'Look at a point or touch it with your hand', moveMouse = 'Point at a bolt',
    quit = '{K}: stop', quitNo = 'Fit the wheel first',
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
function L.needs(D, cfg, blown)
  local n = { wheels = {}, zones = {}, engine = D.engine < cfg.ENGINE_MIN }
  for i = 0, 3 do
    if D.susp[i] >= cfg.SUSP_MIN or D.lost[i] or (blown and blown[i]) then n.wheels[#n.wheels + 1] = i end
    if D.body[i] >= cfg.BODY_MIN then n.zones[#n.zones + 1] = i end
  end
  n.any = n.engine or #n.wheels > 0 or #n.zones > 0
  return n
end

-- Lista kroków. kind: tap = naciśnięcie, hold = przytrzymanie, torque = dokręcanie z momentem
-- hasPart(strefa): czy część da się zdjąć z modelu auta; jeśli nie, jest jeden krok wymiany
function L.buildSteps(D, cfg, blown, hasPart)
  local n, s = L.needs(D, cfg, blown), {}
  local function add(id, at, idx, kind, count, secs) s[#s + 1] = { id = id, at = at, idx = idx, kind = kind, n = count, secs = secs } end
  for _, i in ipairs(n.wheels) do
    if not D.lost[i] then
      add('nutsOff', 'wheel', i, 'hold', cfg.NUTS, 0.6)
      add('wheelOff', 'wheel', i, 'tap', 1)
    end
    if D.susp[i] >= cfg.SUSP_MIN then
      add('armOff', 'wheel', i, 'hold', 2, 0.8)
      add('armSwap', 'wheel', i, 'hold', 1, 2)
      add('armOn', 'wheel', i, 'hold', 2, 0.8)
    end
    add('wheelOn', 'wheel', i, 'tap', 1)
    add('nutsOn', 'wheel', i, 'torque', cfg.NUTS)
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
local riskM = 0                   -- metry od wyjazdu z boksu
local graceUntil = 0              -- do tej chwili nie czytamy uszkodzeń z gry (trwa ich zapis)
local dismissed = false           -- kierowca skończył lub przerwał, nie pytaj do wyjazdu z boksu
local steering = false            -- skrypt przesuwa kierownicę
local now = 0
local R = nil                     -- trwająca naprawa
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
local loose = {}  -- zdjęte koła: kopie leżące obok auta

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
    if st.id == 'nutsOff' or st.id == 'nutsOn' then
      local r = st.n > 1 and 0.075 or 0
      for k = 0, st.n - 1 do
        local a = k * 2 * math.pi / st.n
        add(p + vec3(out, math.cos(a) * r, math.sin(a) * r))
      end
    elseif st.id == 'armOff' or st.id == 'armOn' then
      add(p + vec3(s * 0.02, -0.1, 0.16)); add(p + vec3(s * 0.02, -0.1, -0.16))
    elseif st.id == 'armSwap' then add(p + vec3(s * 0.02, -0.08, 0))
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
    return p + vec3(s * 1.3, 0.5, 0.3), p
  elseif st.at == 'zone' and st.idx < 2 then
    local k = st.idx == 0 and 1 or -1
    local z = c.z + k * d.z / 2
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
  local y = my.wheels[0].contactPoint.y
  for i = 1, 3 do y = math.min(y, my.wheels[i].contactPoint.y) end
  return y
end

-- Kopia zdjętego koła: zjeżdża z piasty i kładzie się na ziemi za kołem, a przy zakładaniu wraca
local function dropLoose(i)
  local w = loose[i]
  loose[i] = nil
  if w then for _, n in ipairs(w.nodes) do n.node:dispose() end end
end

local function wheelMatrix(w, t)
  local function ease(x) x = math.max(0, math.min(1, x)); return x * x * (3 - 2 * x) end
  local a, b = ease(t / 0.35), ease((t - 0.3) / 0.7)
  local pos = w.hub + w.out * (0.4 * a) + (w.rest - w.hub - w.out * 0.4) * b
  pos.y = pos.y + math.sin(b * math.pi) * 0.12
  return mat4x4.translation(w.hub * -1):mul(mat4x4.rotation(w.angle * b, w.axis)):mul(mat4x4.translation(pos))
end

local function moveLoose(w)
  local m = wheelMatrix(w, w.t)
  for _, n in ipairs(w.nodes) do n.node:getTransformationRaw():set(n.base:mul(m)) end
end

local function takeWheelOff(i)
  dropLoose(i)
  local ok, err = pcall(function()
    local _, s, width = wheelLocal(i)
    local out = my.bodyTransform:transformVector(vec3(s, 0, 0)):normalize()
    local fwd = my.bodyTransform:transformVector(vec3(0, 0, 1)):normalize()
    local hub = my.wheels[i].position:clone()
    local rest = hub + out * 0.75 - fwd * 0.85
    rest.y = my.wheels[i].contactPoint.y + width / 2 + 0.01
    local w = { nodes = {}, hub = hub, out = out, rest = rest, axis = fwd, angle = math.pi / 2, t = 0, dir = 1 }
    if mat4x4.rotation(w.angle, w.axis):transformVector(out).y < 0 then w.angle = -w.angle end -- felgą do góry
    loose[i] = w
    local root = ac.findNodes('dynamicRoot:yes')
    for k, ref in ipairs(getPart(i).main) do
      local verts, inds = ref:getVertices(), ref:getIndices()
      if verts and inds then
        local node = root:createNode('frpr_wheel_' .. i .. '_' .. k, false)
        w.nodes[#w.nodes + 1] = { node = node, base = ref:getParent():getWorldTransformationRaw():clone() }
        local copy = node:createMesh('frpr_mesh_' .. i .. '_' .. k, ref:materialName(), verts, inds, false, false)
        if copy then copy:assignMaterialFrom(ref) end
      end
    end
    moveLoose(w)
  end)
  if not ok then log('wheel copy failed: ' .. tostring(err)); dropLoose(i) end
  setPart(i, false)
end

local function putWheelOn(i)
  local w = loose[i]
  if w and #w.nodes > 0 then w.dir = -1 else dropLoose(i); setPart(i, true) end
end

local function updateLoose(dt)
  for i = 0, 3 do
    local w = loose[i]
    if w and (w.dir > 0 and w.t < 1 or w.dir < 0) then
      w.t = math.max(0, math.min(1, w.t + w.dir * dt / 0.9))
      moveLoose(w)
      if w.dir < 0 and w.t <= 0 then dropLoose(i); setPart(i, true) end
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
  R.targets = makeTargets(R.step)
  R.sel, R.needRelease, R.started = 1, true, false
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
  for i = 0, 3 do dropLoose(i) end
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
  local steps = L.buildSteps(D, cfg, blownNow(), function(z) return #getPart('z' .. z).all > 0 end)
  if #steps == 0 then return end
  R = { steps = steps, t0 = now, fix = { newTyre = {} }, quit = 0 }
  note = nil
  enterStep(1)
end

local function finishStep()
  local st = R.step
  if st.id == 'wheelOff' then takeWheelOff(st.idx)
  elseif st.id == 'wheelOn' then D.lost[st.idx] = false; putWheelOn(st.idx); R.fix.newTyre[st.idx] = true
  elseif st.id == 'nutsOn' then
    local bad = 0
    for _, t in ipairs(R.targets) do if t.bad then bad = bad + 1 end end
    risk[st.idx], D.susp[st.idx], R.fix.full = bad, 0, true
    physics.setGripDecrease(0, st.idx, 0)
  elseif st.id == 'partOff' then setPart('z' .. st.idx, false)
  elseif st.id == 'partOn' then setPart('z' .. st.idx, true)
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
      if R.step.at == 'wheel' and R.step.id ~= 'nutsOff' then say(T('quitNo'), 2, YELLOW); return end
      stopRepair(true)
      return
    end
  else R.quit = 0 end

  if R.needRelease then
    if not act then R.needRelease = false end
    return
  end
  local t = R.targets[R.sel]
  local kind = t.tape and 'hold' or R.step.kind
  if kind == 'tap' then
    if act then completeTarget(t) end
  elseif kind == 'hold' then
    R.started = act
    if act then
      t.prog = t.prog + dt / (t.tape and cfg.TAPE_SECS or R.step.secs)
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

local function damageList()
  local n, t = L.needs(D, cfg, nil), {}
  for _, i in ipairs(n.wheels) do t[#t + 1] = T('w' .. i) end
  for _, z in ipairs(n.zones) do t[#t + 1] = T('z' .. z) end
  if n.engine then t[#t + 1] = T('zengine') end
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
    risk[i] = 0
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
  if R.needRelease and I.act then return T('letGo'), WHITE end
  if kind == 'torque' and R.started and t.nm and t.nm >= L.NM_OK then
    return T('release'), t.nm <= L.NM_OVER and GREEN or RED
  end
  return T(kind), WHITE
end

local function drawPanel(o, k)
  ui.drawRectFilled(o, vec2(o.x + PW * k, o.y + PH * k), rgbm(0.06, 0.07, 0.08, 0.88), 8 * k)
  if not R then
    local head = T('prompt') .. ': ' .. (damageList())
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
    and L.needs(D, cfg, blownNow()).any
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
  parts = {}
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
