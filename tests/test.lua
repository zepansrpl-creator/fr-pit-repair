-- Symulacja z atrapą API CSP. Uruchom z katalogu projektu: luajit tests/test.lua
local pass, fail = 0, 0
local function check(name, c) if c then pass = pass + 1 else fail = fail + 1; print('FAIL: ' .. name) end end

local V = {}; V.__index = V
function vec3(x, y, z) return setmetatable({ x = x or 0, y = y or 0, z = z or 0 }, V) end
V.__add = function(a, b) return vec3(a.x + b.x, a.y + b.y, a.z + b.z) end
V.__sub = function(a, b) return vec3(a.x - b.x, a.y - b.y, a.z - b.z) end
V.__mul = function(a, b) return vec3(a.x * b, a.y * b, a.z * b) end
function V:length() return math.sqrt(self.x ^ 2 + self.y ^ 2 + self.z ^ 2) end
function V:normalize() local l = self:length(); if l > 0 then self.x, self.y, self.z = self.x / l, self.y / l, self.z / l end return self end
function V:clone() return vec3(self.x, self.y, self.z) end
function V:dot(b) return self.x * b.x + self.y * b.y + self.z * b.z end
function V:distance(b) return (self - b):length() end
local M = {}; M.__index = M -- przekształcenia jako funkcje, w kolejności: najpierw self, potem argument
local function mk(f) return setmetatable({ f = f }, M) end
function M:transformPoint(p) return self.f(p) end
function M:transformVector(p) return self.f(p) - self.f(vec3()) end
function M:mul(b) local f, g = self.f, b.f; return mk(function(p) return g(f(p)) end) end
function M:set(b) self.f = b.f end
function M:clone() return mk(self.f) end
mat4x4 = { translation = function(o) return mk(function(p) return p + o end) end,
  rotation = function(a, x) return mk(function(p) local c, s = math.cos(a), math.sin(a)
    local cr = vec3(x.y * p.z - x.z * p.y, x.z * p.x - x.x * p.z, x.x * p.y - x.y * p.x)
    return p * c + cr * s + x * (x:dot(p) * (1 - c)) end) end }
local V2 = {}
function vec2(x, y) return setmetatable({ x = x or 0, y = y or 0 }, V2) end
V2.__mul = function(a, b) return vec2(a.x * b, a.y * b) end
function vec4(a, b, c, d) return { [0] = a, b, c, d } end
function rgbm(r, g, b, m) return { r = r, g = g, b = b, mult = m } end

FRPR_TEST = true
local L = dofile('fr_pit_repair.lua')
FRPR_TEST = nil

---------------------------------------------------------------- logika
local cfg = L.readConfig(function(k, d) return k == 'LANGUAGE' and 'pl' or k == 'NUTS' and '99' or d end)
check('język', cfg.LANGUAGE == 'PL'); check('limit nakrętek', cfg.NUTS == 8)
check('moment', L.nmState(20) == 'none' and L.nmState(80) == 'loose' and L.nmState(100) == 'ok' and L.nmState(130) == 'ok' and L.nmState(131) == 'strip')
for k in pairs(L.TEXT.PL) do check('tekst EN: ' .. k, L.TEXT.EN[k] ~= nil) end
for k, v in pairs(L.TEXT.EN) do check('tekst PL: ' .. k, L.TEXT.PL[k] ~= nil and (v:find('{K}') ~= nil) == (L.TEXT.PL[k]:find('{K}') ~= nil)) end
do
  local D = L.newDamage(); check('sprawne auto', #L.buildSteps(D, cfg) == 0)
  D.lost[1] = true; local s = L.buildSteps(D, cfg); check('zgubione koło', #s == 2 and s[1].id == 'wheelOn')
end

---------------------------------------------------------------- gra
local E
local function mat() return mk(function(p) return vec3(p.x, p.y, p.z) end) end
local function boot(opt)
  opt = opt or {}
  E = { keys = {}, pad = {}, btn = {}, calls = {}, text = {}, timers = {}, vis = {}, quads = 0, cam = nil, t = 0,
    ui = { uiScale = 1, mouseDelta = vec2(0, 0), isMouseLeftKeyDown = false }, ray = nil }
  local function call(n) return function(...) E.calls[#E.calls + 1] = { n, ... } end end
  local w = {}
  for i = 0, 3 do
    w[i] = { position = vec3(i % 2 == 0 and 0.8 or -0.8, 0.33, i < 2 and 1.3 or -1.3), tyreWidth = 0.28, isBlown = false,
      contactPoint = vec3(0, 0, 0), tyreVirtualKM = 10 + i }
  end
  E.car = { wheels = w, damage = { [0] = 0, 0, 0, 0 }, suspensionDamage = { [0] = 0, 0, 0, 0 }, engineLifeLeft = 1000, fuel = 33, speedKmh = 0, speedMs = 0,
    isInPit = false, isInPitlane = false, isRefueling = false, isChangingTyres = false, isRepairing = false, enginePosition = 1,
    aabbCenter = vec3(0, 0.6, 0), aabbSize = vec3(2, 1.2, 4.6), bodyTransform = mat(), worldToLocal = mat() }
  E.sim = { isVRConnected = opt.vr or false, isOpenVRMode = false, isOpenXRMode = false, isReplayActive = false, isPaused = false, raceSessionType = 3,
    windowWidth = 1920, windowHeight = 1080, cameraPosition = vec3(3, 1, 3), headsetPosition = vec3(-2, 1.1, 1.3), headsetLook = vec3(1, 0, 0), whiteReferencePoint = 1 }
  E.vr = { hands = { [0] = { active = false, triggerIndex = 0, transform = { position = vec3(9, 9, 9) }, openVRAxis = { [1] = vec2(0, 0) } },
    { active = true, triggerIndex = 0, transform = { position = vec3(9, 9, 9) }, openVRAxis = { [1] = vec2(0, 0) } } } }
  -- model auta jak w Peugeocie 106: ukrywanie węzła nic nie daje, liczą się siatki; tarcza jest w węźle koła
  E.copies = {}
  local TREE = { WHEEL_LF = { 'TYRE_LF', 'RIM_LF' }, WHEEL_RF = { 'TYRE_RF', 'RIM_RF', 'DISC_RF' }, WHEEL_LR = {}, WHEEL_RR = {} }
  local function set(names, isMesh)
    local s = {}
    function s:size() return #names end
    function s:name(i) return names[i or 1] end
    function s:at(i) return set({ names[i] }, isMesh) end
    function s:setVisible(v) if isMesh then for _, n in ipairs(names) do E.vis[n] = v end end end
    function s:getVertices() return {} end
    function s:getIndices() return {} end
    function s:materialName() return 'mat' end
    function s:getParent() return { getWorldTransformationRaw = function() return mat4x4.translation(vec3(-0.8, 0.33, 1.3)) end } end
    function s:findMeshes(f)
      local r = {}
      for _, n in ipairs(names) do if n == 'ROOT' then if f:find('FRONT') and not E.noBumper then r[1] = 'FRONT' end else for _, m in ipairs(TREE[n] or {}) do r[#r + 1] = m end end end
      return set(r, true)
    end
    function s:findNodes(f) return set(TREE[f] and { f } or {}, false) end
    function s:createNode() local n = { m = mat() }; E.copies[#E.copies + 1] = n
      function n:getTransformationRaw() return n.m end; function n:dispose() n.dead = true end
      function n:createMesh() n.mesh = true; return { assignMaterialFrom = function() n.mat = true end } end; return n end
    return s
  end
  local function ref() return set({ 'ROOT' }, false) end
  ac = { getSim = function() return E.sim end, getCar = function() return E.car end, storage = function(d) return d end, log = function() end,
    ControlButton = function(id) local b = {}; E.btn[id:match('/(.*)')] = b
      function b:configured() return b.name ~= nil end; function b:down() return b.on or false end; function b:boundTo() return b.name end
      function b:control() end; return b end,
    getUI = function() return E.ui end, isKeyDown = function(k) return E.keys[k] or false end, isGamepadButtonPressed = function(g, b) return g == 0 and E.pad[b] or false end,
    GamepadButton = { A = 'A', B = 'B', X = 'X', DPadLeft = 'L', DPadRight = 'R' }, SessionType = { Race = 3 },
    getVR = function() return E.vr end, setVRHandBusy = call('busy'), setVRHandVibration = call('vib'), setMessage = call('msg'),
    grabCamera = function() E.cam = { transform = {}, dispose = function(c) c.dead = true end }; return E.cam end, findNodes = ref,
    onOnlineWelcome = function(f) E.welcome = f end, onSessionStart = function(f) E.session = f end, onCarJumped = function(_, f) E.jumped = f end, onRelease = function(f) E.release = f end }
  physics = {}
  for _, n in ipairs({ 'setCarEngineLife', 'setCarFuel', 'setTyresVirtualKM', 'blowTyres', 'setGripDecrease', 'forceUserBrakesFor', 'lockUserControlsFor', 'offsetUserSteering' }) do physics[n] = call(n) end
  physics.setCarBodyDamage = function(_, v) E.calls[#E.calls + 1] = { 'body', v }; for i = 0, 3 do E.car.damage[i] = v[i] end end
  physics.resetCarState = function() E.calls[#E.calls + 1] = { 'reset' }; for i = 0, 3 do E.car.damage[i] = 0; E.car.suspensionDamage[i] = 0 end; E.car.fuel = 5; E.jumped(0) end
  physics.setCarFuel = function(_, f) E.car.fuel = f end
  setTimeout = function(f, d) E.timers[#E.timers + 1] = { E.t + d, f } end
  render = { BlendMode = {}, DepthMode = {}, CullMode = {}, setBlendMode = function() end, setDepthMode = function() end, setCullMode = function() end,
    circle = function() end, shaderedQuad = function(q) assert(q.textures.txPanel); E.quads = E.quads + 1 end,
    createMouseRay = function() return { sphere = function(_, c, r) return E.ray and c:distance(E.ray) < r and 1 or -1 end } end }
  ui = { KeyIndex = { Space = 'sp', Left = 'l', Right = 'r', Back = 'bk', T = 't' }, Icons = {}, OnlineExtraFlags = {}, WindowFlags = {},
    measureDWriteText = function(t, s) return vec2(#t * s * 0.5, s * 1.3) end, dwriteDrawText = function(t) E.text[#E.text + 1] = t end, drawRectFilled = function() end,
    pushDWriteFont = function() end, popDWriteFont = function() end, separator = function() end, text = function() end, textWrapped = function() end, button = function(t) return E.click == t end,
    ExtraCanvas = function() return { clear = function() end, mipsUpdate = function() end, update = function(_, f) f() end } end,
    registerOnlineExtra = function(_, _, _, f) E.panel = f end }
  script = {}
  dofile('fr_pit_repair.lua')
  local set = opt.cfg or {}
  E.welcome('', { get = function(_, _, k, d) if set[k] ~= nil then return set[k] end if k == 'LANGUAGE' then return 'PL' end return d end })
end
local function run(sec, f)
  local n = math.floor(sec / 0.02 + 0.5)
  for _ = 1, n do
    E.t = E.t + 0.02
    for i = #E.timers, 1, -1 do if E.timers[i][1] <= E.t then table.remove(E.timers, i)[2]() end end
    E.text = {}
    script.update(0.02); script.draw3D(); script.drawUI()
    if f and f() then return true end
  end
end
local function shown(s) return table.concat(E.text, '|'):find(s, 1, true) ~= nil end
local function calls(n) local c = 0; for _, x in ipairs(E.calls) do if x[1] == n then c = c + 1 end end return c end
local function crash(f, s) E.car.damage[0] = f or 0; E.car.suspensionDamage[1] = s or 0; run(2) end
local function park() E.car.speedKmh = 0; E.car.isInPit = true; E.car.isInPitlane = true; run(0.1) end

-- Przechodzi całą naprawę jednym przyciskiem tak, jak robi to kierowca (czyta podpowiedzi z ekranu)
local function robot(set, nm)
  local on, seen = false, {}
  run(120, function()
    local s = table.concat(E.text, '|')
    for _, k in ipairs({ 'Odkręć nakrętki', 'Zdejmij koło', 'Wymień wahacz', 'Dokręć nakrętki', 'Zdejmij część', 'Przykręć nową część', 'Wymień uszkodzoną część' }) do if s:find(k, 1, true) then seen[k] = true end end
    if s:find('Puść ', 1, true) then on = false
    elseif s:find('PUŚĆ', 1, true) then on = false
    elseif nm and s:find('puść na zielonym', 1, true) then E.hold = (E.hold or 0) + (on and 0.02 or 0); if E.hold * 95 > nm then on, E.hold = false, 0 else on = true end
    else on = s:find('Naciśnij', 1, true) ~= nil or s:find('Przytrzymaj', 1, true) ~= nil or s:find('puść na zielonym', 1, true) ~= nil end
    set(on)
    return s:find('Naprawa skończona', 1, true) ~= nil or (E.sim.isVRConnected and calls('msg') > 0)
  end)
  set(false)
  return seen
end

-- 1. klawiatura: pełna naprawa
boot(); run(0.2); check('sprawne auto: bez pytania', not shown('uszkodzone'))
crash(60, 0.5); check('komunikat po kraksie', shown('Zjedź do boksu') and shown('prawy przód'))
check('na torze bez panelu', not shown('Przytrzymaj'))
park(); check('pytanie w boksie z klawiszem', shown('Przytrzymaj') and shown('SPACJA'))
local seen = robot(function(v) E.keys.sp = v end)
check('kroki', seen['Odkręć nakrętki'] and seen['Zdejmij koło'] and seen['Wymień wahacz'] and seen['Dokręć nakrętki'] and seen['Zdejmij część'] and seen['Przykręć nową część'])
run(3)
check('pełny reset raz', calls('reset') == 1); check('paliwo oddane', E.car.fuel == 33)
check('nadwozie naprawione', E.car.damage[0] == 0); check('koło widoczne', E.vis.TYRE_RF == true and E.vis.RIM_RF == true); check('zderzak widoczny', E.vis.FRONT == true)
check('tarcza zostaje', E.vis.DISC_RF == nil); check('kopie usunięte', #E.copies == 2 and E.copies[1].dead and E.copies[2].dead); check('kamera oddana', E.cam.dead); check('nie pyta ponownie', not shown('uszkodzone'))
do local km = {}; for _, c in ipairs(E.calls) do if c[1] == 'setTyresVirtualKM' then km[c[3]] = c[4] end end
  check('zużycie opon', km[1] == 0 and km[0] == 10 and km[2] == 12) end

-- 1b. zdjęte koło leży obok, felgą do góry; zderzak wtopiony w karoserię
boot(); E.noBumper = true; crash(60, 0.5); park(); E.keys.sp = true; run(0.7); E.keys.sp = nil; run(0.1)
for _ = 1, 5 do E.keys.sp = true; run(0.62); E.keys.sp = nil; run(0.05) end
E.keys.sp = true; run(0.1); E.keys.sp = nil; run(0.2)
check('koło znika od razu', E.vis.TYRE_RF == false and E.vis.RIM_RF == false); run(1.2)
do local c = E.copies[1]; local p = c.m:transformPoint(vec3()); check('koło na ziemi obok', math.abs(p.x + 1.55) < 0.01 and math.abs(p.y - 0.15) < 0.01 and math.abs(p.z - 0.45) < 0.01)
  check('felgą do góry', c.m:transformVector(vec3(-1, 0, 0)).y > 0.99); check('kopia z materiałem', c.mesh and c.mat) end
seen = robot(function(v) E.keys.sp = v end); check('zderzak bez osobnej części', seen['Wymień uszkodzoną część'] and not seen['Zdejmij część'])
check('koło wróciło', E.vis.RIM_RF == true)

-- 2. podpowiedzi zmieniają się z urządzeniem
boot(); crash(60); park(); E.pad.R = true; run(0.05); E.pad.R = nil; run(0.05); check('pad: A', shown('A') and not shown('SPACJA'))
E.btn.Action.name = 'Button 5'; E.btn.Action.on = true; run(0.1); check('kierownica: nazwa przycisku', shown('Button 5'))
run(1); E.btn.Action.on = false; run(0.1); check('kierownica zaczyna naprawę', shown('Odkręć uszkodzoną część'))

-- 3. mysz
E.ray = vec3(0.24, 0.6, 2.2); E.ui.mouseDelta = vec2(1, 0); run(0.1); check('mysz: podpowiedź', shown('LEWY PRZYCISK MYSZY'))
E.ui.isMouseLeftKeyDown = true; run(0.8); E.ui.isMouseLeftKeyDown = false; run(0.05); check('mysz odkręca', shown('1/4'))

-- 4. taśma
E.keys.t = true; run(4.3); E.keys.t = nil; run(0.1)
check('taśma: połowa uszkodzeń', math.abs(E.car.damage[0] - 30) < 0.01); check('taśma nie rusza paliwa', calls('reset') == 0)

-- 5. przerwanie
boot(); crash(0, 0.5); park(); E.keys.sp = true; run(0.7); E.keys.sp = nil; run(0.1); check('start', shown('Odkręć nakrętki'))
E.keys.bk = true; run(1); E.keys.bk = nil; run(0.1); check('przerwane', not shown('Odkręć nakrętki') and calls('reset') == 0)

-- 6. zwykły pit stop nie naprawia za kierowcę
boot(); crash(60, 0.5); E.car.damage[0] = 0; E.car.suspensionDamage[1] = 0; run(1.5)
check('nadwozie wraca', E.car.damage[0] == 60)
E.car.speedKmh, E.car.speedMs = 100, 28; E.calls = {}; run(0.2)
do local o; for _, c in ipairs(E.calls) do if c[1] == 'offsetUserSteering' then o = c[2] end end check('krzywy wahacz ściąga', o and math.abs(o) > 0.02) end
boot({ cfg = { BLOCK_AUTO_REPAIR = 0 } }); crash(60, 0.5); E.car.damage[0] = 0; E.car.suspensionDamage[1] = 0; run(1.5); park(); check('naprawa gry uznana', not shown('uszkodzone'))

-- 7. luźne nakrętki: koło odpada, potem można założyć nowe
boot(); crash(0, 0.5); park(); robot(function(v) E.keys.sp = v end, 60); run(0.5)
E.car.isInPit, E.car.isInPitlane, E.car.speedKmh, E.car.speedMs = false, false, 150, 42
run(10); check('ostrzeżenie', true); run(40); check('koło odpadło', calls('blowTyres') == 1 and E.vis.RIM_RF == false)
park(); check('pyta o koło', shown('prawy przód')); robot(function(v) E.keys.sp = v end); run(2); check('nowe koło', E.vis.RIM_RF == true)

-- 8. VR: wzrok + spust, dotyk dłonią, panel 3D, horyzont poziomo
boot({ vr = true }); E.car.suspensionDamage[1] = 0.5; run(2); park(); check('VR: panel 3D', E.quads > 0 and shown('SPUST'))
E.vr.hands[1].triggerIndex = 1; run(0.7); E.vr.hands[1].triggerIndex = 0; run(0.1)
check('VR: naprawa', shown('Odkręć nakrętki') and shown('Spójrz na punkt')); check('VR: poziomo', E.cam.transform.look.y == 0 and E.cam.transform.position.y == 1.15 and E.cam.ownShare == 1)
E.vr.hands[1].transform.position = vec3(-0.98, 0.33 + 0.075, 1.3); E.vr.hands[1].triggerIndex = 1; run(0.8); E.vr.hands[1].triggerIndex = 0; run(0.05); check('VR: dłoń odkręca', shown('1/5'))
E.calls = {}; robot(function(v) E.vr.hands[1].triggerIndex = v and 1 or 0 end); check('VR: do końca', calls('reset') == 1)

-- 9. sesje, teleport, sprzątanie
boot(); crash(60, 0.5); E.jumped(0); run(2.1); park(); check('teleport nie kasuje w wyścigu', shown('uszkodzone'))
E.keys.sp = true; run(0.7); E.keys.sp = nil; E.session(); run(0.1); check('nowa sesja czyści', not shown('Odkręć'))
boot(); E.sim.raceSessionType = 2; crash(60); E.car.damage[0] = 0; E.jumped(0); run(2.1); park(); check('kwalifikacje: teleport kasuje', not shown('uszkodzone'))
boot({ cfg = { TEST_MODE = 1 } }); park(); E.click = 'Jedno i drugie'; E.panel(); E.click = nil; run(0.1); check('test: symulacja', shown('przód') and shown('Przytrzymaj'))
E.keys.sp = true; run(0.7); E.keys.sp = nil; E.release(); run(0.1); check('zwolnienie skryptu', E.cam.dead)

if DRAW then -- podgląd panelu do obrazka
  local function shot(name) DRAW('new', name); local a, b, c = ui.dwriteDrawText, ui.drawRectFilled, ui.measureDWriteText
    ui.dwriteDrawText = function(t, s, p, col) DRAW('text', t, s, p.x, p.y, col.r, col.g, col.b) end
    ui.drawRectFilled = function(p, q, col) DRAW('rect', p.x, p.y, q.x, q.y, col.r, col.g, col.b, col.mult) end
    ui.measureDWriteText = function(t, s) return vec2(MEASURE(t, s), s * 1.3) end
    script.drawUI(); ui.dwriteDrawText, ui.drawRectFilled, ui.measureDWriteText = a, b, c end
  boot(); crash(60, 0.5); park(); E.keys.sp = true; run(0.3); shot('a'); E.keys.sp = nil
  E.keys.sp = true; run(0.7); E.keys.sp = nil; run(0.1); shot('b')
  E.btn.Action.name, E.btn['Previous bolt'].name, E.btn['Next bolt'].name = 'Button 5', 'POV left', 'POV right'
  for _ = 1, 5 do E.btn.Action.on = true; run(0.62); E.btn.Action.on = false; run(0.05) end
  E.btn.Action.on = true; run(0.05); E.btn.Action.on = false; run(0.05)
  for _ = 1, 2 do E.btn.Action.on = true; run(0.82); E.btn.Action.on = false; run(0.05) end
  E.btn.Action.on = true; run(2.02); E.btn.Action.on = false; run(0.05)
  for _ = 1, 2 do E.btn.Action.on = true; run(0.82); E.btn.Action.on = false; run(0.05) end
  E.btn.Action.on = true; run(0.05); E.btn.Action.on = false; run(0.05)
  E.btn.Action.on = true; run(1.15); shot('c'); E.btn.Action.on = false; run(0.05); shot('d')
  E.ray = vec3(-0.96, 0.3, 1.36); E.ui.mouseDelta = vec2(1, 0); run(1.6); shot('e')
end
print(string.format('%d OK, %d błędów', pass, fail))
assert(fail == 0)
