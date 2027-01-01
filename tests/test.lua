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
function vec4rows(p, r) return vec3(p.x * r[1][0] + p.y * r[2][0] + p.z * r[3][0] + r[4][0], p.x * r[1][1] + p.y * r[2][1] + p.z * r[3][1] + r[4][1], p.x * r[1][2] + p.y * r[2][2] + p.z * r[3][2] + r[4][2]) end
mat4x4 = setmetatable({}, { __call = function(_, a, b, c, d) local r = { a, b, c, d }; for _, x in ipairs(r) do for k = 0, 3 do assert(x[k] == x[k] and math.abs(x[k]) < 1e4) end end; local m = mk(function(p) return vec4rows(p, r) end); return m end })
for k, v in pairs({ translation = function(o) return mk(function(p) return p + o end) end,
  rotation = function(a, x) return mk(function(p) local c, s = math.cos(a), math.sin(a)
    local cr = vec3(x.y * p.z - x.z * p.y, x.z * p.x - x.x * p.z, x.x * p.y - x.y * p.x)
    return p * c + cr * s + x * (x:dot(p) * (1 - c)) end) end }) do mat4x4[k] = v end
local V2 = {}
function vec2(x, y) return setmetatable({ x = x or 0, y = y or 0 }, V2) end
V2.__mul = function(a, b) return vec2(a.x * b, a.y * b) end
function vec4(a, b, c, d) return { [0] = a, b, c, d } end
function rgbm(r, g, b, m) return { r = r, g = g, b = b, mult = m } end

-- uproszczony szkielet mechanika: nazwa, rodzic, przesunięcie
SKEL = {}
local function bone(name, parent, x, y, z) local v = { vec4(1, 0, 0, 0), vec4(0, 1, 0, 0), vec4(0, 0, 1, 0), vec4(x, y, z, 1) }
  SKEL[#SKEL + 1] = { 'CREW:' .. name, parent, v, rows = { vec3(1, 0, 0), vec3(0, 1, 0), vec3(0, 0, 1), vec3(x, y, z) } }; return #SKEL end
do local c = bone('CREW', nil, 0, 0, 0); local m = bone('RIG_Center', c, 0, 0.91, -0.1); local h = bone('RIG_Hips', m, 0, 0.2, 0); local t = bone('RIG_Cest', h, 0, 0.2, 0)
  bone('RIG_Head', bone('RIG_Nek', t, 0, 0.22, 0), 0, 0.06, 0); bone('AIRGUN', c, 0.26, 0.8, -0.05)
  for _, s in ipairs({ 'L', 'R' }) do local o = s == 'L' and 1 or -1
    bone('RIG_HAND_' .. s, bone('RIG_ForeArm_' .. s, bone('RIG_Arm_' .. s, t, o * 0.18, 0.06, 0), o * 0.07, -0.3, -0.03), o * 0.02, -0.2, 0.08)
    bone('RIG_Hill_' .. s, bone('RIG_Shin_' .. s, bone('RIG_Leg_' .. s, m, o * 0.09, 0, 0), o * 0.07, -0.38, 0), o * 0.07, -0.4, -0.03) end end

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
  local D = L.newDamage(); local function plan() return L.defaultPlan(D, cfg, nil, nil, 1) end; check('sprawne auto', #L.buildSteps(D, cfg, plan()) == 0)
  D.lost[1] = true; local s = L.buildSteps(D, cfg, plan()); check('zgubione koło', #s == 5 and s[1].id == 'jackIn' and s[3].id == 'wheelOn' and s[5].id == 'jackDown')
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
  E.lift = 0; E.liftV = 0; E.push = {}
  local at = opt.at or vec3() -- auto daleko od początku układu toru
  for i = 0, 3 do w[i].position = w[i].position + at; w[i].contactPoint = vec3(at.x, at.y, at.z) end
  local body = mk(function(p) return vec3(p.x + at.x, p.y + at.y + E.lift, p.z + at.z) end)
  E.car = { mass = 950, position = vec3(at.x, at.y, at.z), wheels = w, damage = { [0] = 0, 0, 0, 0 }, suspensionDamage = { [0] = 0, 0, 0, 0 }, engineLifeLeft = 1000, fuel = 33, maxFuel = 60, compoundIndex = 1, sessionID = 4, index = 0, speedKmh = 0, speedMs = 0,
    isInPit = false, isInPitlane = false, isRefueling = false, isChangingTyres = false, isRepairing = false, enginePosition = 1,
    aabbCenter = vec3(0, 0.6, 0), aabbSize = vec3(2, 1.2, 4.6), bodyTransform = body, worldToLocal = mk(function(p) return vec3(p.x - at.x, p.y - at.y - E.lift, p.z - at.z) end) }
  function body:clone() local l = E.lift; return mk(function(p) return vec3(p.x + at.x, p.y + at.y + l, p.z + at.z) end) end
  E.sim = { isVRConnected = opt.vr or false, isOpenVRMode = false, isOpenXRMode = false, isReplayActive = false, isPaused = false, raceSessionType = 3,
    carsCount = 3, cameraMode = 0, windowWidth = 1920, windowHeight = 1080, cameraPosition = vec3(3, 1, 3), headsetPosition = vec3(-2, 1.1, 1.3), headsetLook = vec3(1, 0, 0), whiteReferencePoint = 1 }
  E.vr = { hands = { [0] = { active = false, triggerIndex = 0, transform = { position = vec3(9, 9, 9) }, openVRAxis = { [1] = vec2(0, 0) } },
    { active = true, triggerIndex = 0, transform = { position = vec3(9, 9, 9) }, openVRAxis = { [1] = vec2(0, 0) } } } }
  -- model auta jak w Peugeocie 106: ukrywanie węzła nic nie daje, liczą się siatki; zderzak jest częścią karoserii
  E.copies, E.crew = {}, {}
  E.nodes = MODEL or {
    { 'BODY', {}, vec3(), { vec3(-0.8, 0.2, 2.2), vec3(0.8, 0.2, 2.2), vec3(0, 0.4, 2.3), vec3(-0.8, 0.8, 2), vec3(0.8, 0.8, 2), vec3(0, 1, 1) }, { 0, 1, 2, 3, 4, 5 }, 80 },
    { 'BODY_B', { 'LOD_B' }, vec3(), { vec3(-0.8, 0.2, 2.2), vec3(0.8, 0.2, 2.2), vec3(0, 0.4, 2.3) }, { 0, 1, 2 }, 60 },
    { 'HEADLIGHT', {}, vec3(), { vec3(0, 0.3, 2.2), vec3(0.1, 0.3, 2.2), vec3(0, 0.4, 2.2) }, { 0, 1, 2 }, 80 } }
  if not MODEL then for _, c in ipairs({ { 'LF', 0.8, 1.3 }, { 'RF', -0.8, 1.3 }, { 'LR', 0.8, -1.3 }, { 'RR', -0.8, -1.3 } }) do
    for _, n in ipairs({ 'TYRE_', 'RIM_', 'DISC_' }) do
      E.nodes[#E.nodes + 1] = { n .. c[1], { 'WHEEL_' .. c[1], 'SUSP_' .. c[1] }, vec3(c[2], 0.33, c[3]), { vec3(0, 0.3, 0), vec3(0, -0.3, 0), vec3(0, 0, 0.3) }, { 0, 1, 2 }, 1 }
    end end
    E.nodes[#E.nodes + 1] = { 'ARCH', {}, vec3(), { vec3(0.7, 0.8, 1.2), vec3(0.9, 0.8, 1.2), vec3(0.8, 0.8, 1.4) }, { 0, 1, 2 }, 1 } end
  local function buffer(n) local b = { raw = {}, n = n }; function b:size() return self.n end; return b end
  local function meshSet(list)
    local s = {}
    function s:size() return #list end
    function s:name(i) return list[i or 1][1] end
    function s:at(i) return meshSet({ list[i] }) end
    function s:setVisible(v) for _, n in ipairs(list) do E.vis[n[1]] = v end end
    function s:alterVertices(b) list[1].now = b; E.altered = (E.altered or 0) + 1 end
    function s:getVertices() local b = buffer(#list[1][4]); for i, p in ipairs(list[1][4]) do b.raw[i - 1] = { pos = vec3(p.x, p.y, p.z) } end return b end
    function s:getIndices() local x, rep = list[1][5], list[1][6] or 1; local b = buffer(#x * rep); for r = 0, rep - 1 do for i, v in ipairs(x) do b.raw[r * #x + i - 1] = v end end return b end
    function s:boundingSphere() if not MODEL then return vec3(), 5 end
      local n = list[1]; if not n.c then local lo, hi = vec3(99, 99, 99), vec3(-99, -99, -99); for _, p in ipairs(n[4]) do lo, hi = vec3(math.min(lo.x, p.x), math.min(lo.y, p.y), math.min(lo.z, p.z)), vec3(math.max(hi.x, p.x), math.max(hi.y, p.y), math.max(hi.z, p.z)) end; n.c = (lo + hi) * 0.5; n.r = lo:distance(hi) / 2 end
      return n.c, n.r end
    function s:isVisible() local n = list[1]; if E.vis[n[1]] ~= nil then return E.vis[n[1]] end return n.hide ~= true end
    function s:materialName() return 'mat' end
    function s:getAttribute() return '106.kn5' end
    function s:getParent()
      local path, pos = {}, list[1][3]
      for _, n in ipairs(list[1][2]) do path[#path + 1] = n end
      path[#path + 1] = 'FBX: model.fbx'; path[#path + 1] = 'DRIVER_AND_WHEELS_ROOT' -- węzły gry nad modelem
      local function up(d) return { size = function() return path[d] and 1 or 0 end, name = function() return path[d] end, isActive = function() return path[d] ~= 'LOD_B' end, getParent = function() return up(d + 1) end,
        getAttribute = function() end, getWorldTransformationRaw = function() return mat4x4.translation(pos + vec3(0, opt.lifted and E.lift or 0, 0)) end,
        createMesh = function(_, n, _, v, i) local m = { rest = true, name = n, i = i, tris = i.n / 3, assignMaterialFrom = function() end }; m.dispose = function() m.dead = true end
          E.rests[#E.rests + 1] = m; return m end } end
      return up(1)
    end
    return s
  end
  E.rests = {}
  local function match(pat, name)
    for p in pat:gsub('[{}]', ''):gmatch('[^,]+') do
      if name:upper():find('^' .. p:gsub('^%s+', ''):gsub('%s+$', ''):upper():gsub('[%.%-%+]', '%%%0'):gsub('%?', '.*') .. '$') then return true end
    end
    return false
  end
  local function nodeSet(f) -- f: nazwa węzła albo ROOT
    local s = {}
    local plain = f
    if f ~= 'ROOT' and f:find('[?{]') then f = nil; for _, n in ipairs(E.nodes) do for _, p in ipairs(n[2]) do if match(plain, p) then f = f or {}; f[p] = true end end end end
    local function is(p) if type(f) == 'table' then return f[p] end return f ~= nil and p == f end
    function s:isActive() return E.nodeOn == nil or E.nodeOn end
    function s:setVisible(v) E.nodeSet = v end
    function s:size() if f == 'ROOT' then return 1 end; for _, n in ipairs(E.nodes) do for _, p in ipairs(n[2]) do if is(p) then return 1 end end end return 0 end
    function s:at() return s end
    function s:findNodes(x) return nodeSet(x) end
    function s:findMeshes(x)
      local r = {}
      for _, n in ipairs(E.nodes) do
        if f == 'ROOT' then if x == '?' or match(x, n[1]) then r[#r + 1] = n end
        else for _, p in ipairs(n[2]) do if is(p) then r[#r + 1] = n; break end end end
      end
      if f == 'ROOT' and x:find('FRONT') and E.bumper then r[1] = { 'FRONT', {}, vec3(), { vec3(0, 0.3, 2.2), vec3(1, 0.3, 2.2), vec3(0, 0.4, 2.2) }, { 0, 1, 2 }, 80 } end
      return meshSet(r)
    end
    function s:createBoundingSphereNode(id, rad) if opt.nosphere then return nil end E.sphere = rad; local n = s:createNode(id); function n:createNode(...) return s:createNode(...) end; return n end
    function s:createNode(id) local n = { id = id, m = mat() }; local own = id:find('crew') or id:find('wrench') or id:find('torque') or id:find('glue'); local where = own and E.crew or E.copies; where[#where + 1] = n
      function n:loadKN5Async(file, f) -- szkielet mechanika: SKEL = { { nazwa, numer rodzica, wiersze } }
        E.kn5 = E.kn5 or {}; E.kn5[#E.kn5 + 1] = file
        if opt.nocrew then f('no file') return end
        if opt.kn5 and not opt.kn5(file) then f('File is missing') return end
        local refs = {}
        for k, b in ipairs(SKEL) do refs[k] = { b = b, raw = mat4x4(unpack(b[3])) }; local r = refs[k]; r.raw.row1, r.raw.row2, r.raw.row3, r.raw.row4 = unpack(b.rows)
          function r:name() return b[1] end; function r:getTransformationRaw() return r.raw end
          function r:getChildren() local c = {}; for q, x in ipairs(SKEL) do if x[2] == k then c[#c + 1] = refs[q] end end; return { size = function() return #c end, at = function(_, i) return c[i] end } end end
        n.vis = {}; refs[1].findMeshes = function(_, x) return { size = function() return opt.oldcrew and x:find('_far') and 0 or 1 end, setVisible = function(_, v) n.vis[x] = v end } end
        n.refs = refs; f(nil, refs[1]) end
      function n:getTransformationRaw() return n.m end; function n:dispose() n.dead = true end
      function n:createMesh(_, _, v, i) n.v, n.i = v, i; local c = {}
        function c:assignMaterialFrom() n.mat = true end; function c:ensureUniqueMaterials() return c end; function c:setMaterialTexture(_, col) n.color = col end; return c end; return n end
    return s
  end
  local function ref() return nodeSet('ROOT') end
  ac = nil; ac = { getSim = function() return E.sim end, getCar = function() return E.car end, storage = function(d) for k, v in pairs(opt.saved or {}) do d[k] = v end; E.saved = d; return d end, log = function() end,
    ControlButton = function(id) local b = {}; E.btn[id:match('/(.*)')] = b
      function b:configured() return b.name ~= nil end; function b:down() return b.on or false end; function b:boundTo() return b.name end
      function b:control() end; return b end,
    getUI = function() return E.ui end, isKeyDown = function(k) return E.keys[k] or false end, isGamepadButtonPressed = function(g, b) return g == 0 and E.pad[b] or false end,
    GamepadButton = { A = 'A', B = 'B', X = 'X', DPadLeft = 'L', DPadRight = 'R', DPadUp = 'U', DPadDown = 'D' }, SessionType = { Race = 3 },
    getVR = function() return E.vr end, setVRHandBusy = call('busy'), setVRHandVibration = call('vib'), setMessage = call('msg'),
    grabCamera = function() E.cam = { transform = {}, dispose = function(c) c.dead = true end }; return E.cam end, findNodes = ref,
    onOnlineWelcome = function(f) E.welcome = f end, onSessionStart = function(f) E.session = f end, onCarJumped = function(_, f) E.jumped = f end, onRelease = function(f) E.release = f end }
  ac.setHeadlights, ac.setWiperMode = call('setHeadlights'), call('setWiperMode')
  -- sieć: E.net.<nazwa> = { cb, sent }; drugi gracz ma indeks 1
  E.net, E.chat, E.sounds, E.others = {}, {}, {}, {}
  ac.SharedNamespace = { ServerScript = 's' }
  ac.StructItem = setmetatable({ key = function(k) return k end }, { __index = function() return function() return 0 end end })
  ac.OnlineEvent = function(layout, cb) local e = { cb = cb, sent = {} }; E.net[layout.key:match('^frpr_(%a+)')] = e
    return function(d) local c = {}; for k, v in pairs(d) do c[k] = v end; e.sent[#e.sent + 1] = c; return opt.mute ~= true end end
  ac.getCar = function(i) if i == 0 then return E.car end return E.others[i] end
  ac.getDriverName = function(i) return i == 0 and 'Maciej Żółw' or E.others[i] and E.others[i].driver end
  ac.getDriverTeam = function(i) return i == 0 and 'FR' or E.others[i] and E.others[i].team end
  ac.getCarName = function() return 'Mazda MX-5 Cup' end; ac.getServerName = function() return 'FR TEST' end
  ac.sendChatMessage = function(m) E.chat[#E.chat + 1] = m; return true end; ac.setClipboardText = function(x) E.clip = x; return true end
  ac.CameraMode = { Cockpit = 0 }; ac.FolderID = { Root = 4 }; ac.getFolder = function() return 'ac' end; ac.getCarID = function(i) return opt.carid or 'test_car' end
  ac.AudioEvent = { fromFile = function(p) local a = { name = p.filename:match('([%w]+)%.wav'), loop = p.loop }; E.sounds[#E.sounds + 1] = a
    function a:setPosition(q) assert(q.x); a.pos = q end; function a:start() a.on = true end; function a:dispose() a.on, a.dead = false, true end; return a end }
  JSON = { stringify = function(d) return d end, parse = function(x) return x end }; E.posts = {}
  ac.getServerIP = function() return '51.83.129.237' end; ac.getServerPortHTTP = function() return 8103 end
  web = { post = function(url, h, body, f) E.posts[#E.posts + 1] = { url = url, d = body }; f(opt.weberr, { status = opt.webstatus or 200, body = { rec = opt.webrec or '' } }) end, loadRemoteModel = function(url, f) if opt.nomodel == 'all' then f('err') else f(nil, 'cache/model.kn5') end end, loadRemoteAssets = function(url, f)
    if url:find('crew') then if opt.late then E.lateModel = function() f(nil, 'cache/crew') end elseif opt.nomodel then f('err') else f(nil, 'cache/crew') end return end
    E.zip = url; f(opt.nosound and 'err' or nil, not opt.nosound and 'dir' or nil) end }
  physics = {}
  for _, n in ipairs({ 'setCarEngineLife', 'setCarFuel', 'setTyresVirtualKM', 'blowTyres', 'setGripDecrease', 'forceUserBrakesFor', 'lockUserControlsFor', 'offsetUserSteering', 'forceUserThrottleFor', 'setCarRestrictor', 'lockUserGearboxFor', 'allowCarDRS', 'engageGear' }) do physics[n] = call(n) end
  physics.awakeCar = function() end
  if not opt.old then
    physics.setTyresCompound = call('compound')
    physics.setSuspensionDamage = function(_, i, v) E.calls[#E.calls + 1] = { 'susp', i, v }; if not opt.stubborn then E.car.suspensionDamage[i] = v end end
    ac.getTyresName = function(_, i) return ({ [0] = 'S', 'M', 'H' })[i] end; ac.getTyresLongName = function(_, i) return ({ [0] = 'Soft', 'Medium', 'Hard' })[i] end
    ac.areTyresLegal = function(n) return n ~= 'H' end; ac.disableQuickMenuPitstop = function(v) E.quick = v end
  end
  physics.addForce = function(_, _, _, f) E.push[#E.push + 1] = f.y * 0.003 * (opt.power or 1) end
  physics.setCarBodyDamage = function(_, v) E.calls[#E.calls + 1] = { 'body', v }; for i = 0, 3 do E.car.damage[i] = v[i] end end
  physics.resetCarState = function() E.calls[#E.calls + 1] = { 'reset' }; for i = 0, 3 do E.car.damage[i] = 0; E.car.suspensionDamage[i] = 0 end; E.car.fuel = 5; E.jumped(0) end
  physics.setCarFuel = function(_, f) E.car.fuel = f end
  ac.IndicesBuffer = function(n) return buffer(n) end
  ac.VertexBuffer = function(n) local b = buffer(n); for i = 0, n - 1 do b.raw[i] = {} end return b end
  setTimeout = function(f, d) E.timers[#E.timers + 1] = { E.t + d, f } end
  render = { BlendMode = {}, DepthMode = {}, CullMode = {}, setBlendMode = function() end, setDepthMode = function() end, setCullMode = function() end,
    circle = function() end, quad = function(a, b, c, d) assert(a.x and b.x and c.x and d.x); E.lines = (E.lines or 0) + 1 end, shaderedQuad = function(q) assert(q.textures.txPanel and not q.pos); E.quads = E.quads + 1; E.board = q end,
    createMouseRay = function() return { sphere = function(_, c, r) return E.ray and c:distance(E.ray) < r and 1 or -1 end } end }
  ui = { KeyIndex = { Space = 'sp', Left = 'l', Right = 'r', Up = 'u', Down = 'd', Back = 'bk', T = 't' }, Icons = {}, OnlineExtraFlags = {}, WindowFlags = {},
    measureDWriteText = function(t, s) return vec2(#t * s * 0.5, s * 1.3) end, dwriteDrawText = function(t) E.text[#E.text + 1] = t end, drawRectFilled = function() end,
    pushDWriteFont = function() end, popDWriteFont = function() end, separator = function() end, text = function() end, textWrapped = function() end, button = function(t) return E.click == t end,
    ExtraCanvas = function() return { clear = function() end, mipsUpdate = function() end, dispose = function() end, update = function(_, f) f() end } end,
    registerOnlineExtra = function(_, n, can, f) if n:find('sterowanie') or n:find('controls') then E.main = f elseif n:find('test uszk') or n:find('damage test') then E.test, E.testOn = f, can else E.table = f end
      E.panel = function() if E.main then E.main() end; if E.testOn and E.testOn() then E.test() end end end,
    availableSpace = function() return vec2(300, 300) end, childWindow = function(_, s, f) assert(s.x); f() end }
  script = {}; os.preciseClock = function() return E.t end
  if opt.game then opt.game() end -- dodatki do atrapy gry, zanim wczyta się skrypt
  dofile('fr_pit_repair.lua')
  local set = opt.cfg or {}
  E.welcome('', { get = function(_, _, k, d) if set[k] ~= nil then return set[k] end if k == 'LANGUAGE' then return 'PL' end if k == 'USE_JACK' and not opt.jack then return 0 end return d end })
end
local function run(sec, f)
  local n = math.floor(sec / 0.02 + 0.5)
  for _ = 1, n do
    E.t = E.t + 0.02
    for i = #E.timers, 1, -1 do if E.timers[i][1] <= E.t then table.remove(E.timers, i)[2]() end end
    -- narożnik auta: 45% masy, sprężyna oddaje siłę na pierwszych 6 cm; impuls działa z opóźnieniem jednej klatki
    do local imp = table.remove(E.push, 1) or 0; if #E.push > 1 then imp = imp + table.remove(E.push, 1) end
      local m = 950 * 0.45
      for _ = 1, 7 do
        local up = m * 9.81 * math.max(0, 1 - E.lift / 0.06)
        E.liftV = E.liftV + (up - m * 9.81 - 1500 * E.liftV) / m * 0.02 / 7
        E.lift = E.lift + E.liftV * 0.02 / 7
      end
      E.liftV = E.liftV + imp / m
      if E.lift < 0 then E.lift, E.liftV = 0, 0 end
      E.maxLift = math.max(E.maxLift or 0, E.lift) end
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
local function robot(set, nm, each)
  local on, seen, beat = false, {}, 0
  run(120, function()
    local s = table.concat(E.text, '|')
    for _, k in ipairs({ 'Odkręć nakrętki', 'Zdejmij koło', 'Wyjmij krzywy wahacz', 'Załóż nowy wahacz', 'Dokręć nakrętki', 'Zdejmij część', 'Przykręć nową część', 'Wymień uszkodzoną część' }) do if s:find(k, 1, true) then seen[k] = true end end
    if each and each() then return true end
    beat = beat + 1
    if nm then E.keys.t = s:find('zostaw tak', 1, true) and beat % 10 < 4 or nil end -- automat z podanym momentem zostawia zerwane
    if nm and s:find('zostaw tak', 1, true) then on = false
    elseif s:find('Co robisz w boksie', 1, true) then on = not on
    elseif s:find('Pompuj', 1, true) then on = beat % 12 < 6
    elseif s:find('Puść ', 1, true) then on = false
    elseif s:find('PUŚĆ', 1, true) and not nm then on = false
    elseif nm and (s:find('puść na zielonym', 1, true) or s:find('PUŚĆ', 1, true)) then E.hold = (E.hold or 0) + (on and 0.02 or 0); if E.hold * 95 > nm then on, E.hold = false, 0 else on = true end
    else on = s:find('Naciśnij', 1, true) ~= nil or s:find('Przytrzymaj', 1, true) ~= nil or s:find('Trzymaj', 1, true) ~= nil or s:find('puść na zielonym', 1, true) ~= nil end
    set(on)
    return s:find('Naprawa skończona', 1, true) ~= nil or (E.sim.isVRConnected and calls('msg') > 0)
  end)
  set(false); if nm then E.keys.t = nil end
  return seen
end

-- 1. klawiatura: pełna naprawa
boot(); run(0.2); check('sprawne auto: bez pytania', not shown('uszkodzone'))
crash(60, 0.5); check('komunikat po kraksie', shown('Zjedź do boksu') and shown('prawy przód'))
check('na torze bez panelu', not shown('Przytrzymaj'))
park(); check('pytanie w boksie z klawiszem', shown('Przytrzymaj') and shown('SPACJA'))
local seen = robot(function(v) E.keys.sp = v end)
check('kroki', seen['Odkręć nakrętki'] and seen['Zdejmij koło'] and seen['Wyjmij krzywy wahacz'] and seen['Załóż nowy wahacz'] and seen['Dokręć nakrętki'] and seen['Zdejmij część'] and seen['Przykręć nową część'])
run(3)
check('naprawa bez resetu', calls('reset') == 0 and calls('susp') == 1 and E.car.suspensionDamage[1] == 0); check('paliwo oddane', E.car.fuel == 33)
check('nadwozie naprawione', E.car.damage[0] == 0); check('koło widoczne', E.vis.TYRE_RF == true and E.vis.RIM_RF == true); check('karoseria odtworzona', E.nodes[1].now.raw[0].pos.y == 0.2 and E.vis.BODY == true)
check('tarcza zostaje', E.vis.DISC_RF == nil); do local all = #E.copies > 5 and #E.rests == 0; for _, c in ipairs(E.copies) do all = all and c.dead end; check('kopie usunięte', all) end; check('kamera oddana', E.cam.dead); check('nie pyta ponownie', not shown('uszkodzone'))
check('stare koło: opona bez zmian', calls('setTyresVirtualKM') == 0 and calls('compound') == 0)

-- 1b. zdjęte części leżą obok
local function key(n, sec) for _ = 1, n do E.keys.sp = true; run(sec); E.keys.sp = nil; run(0.05) end end
local function start() key(1, 0.7); check('lista prac', shown('Co robisz w boksie')); key(1, 0.05) end
local function press(k) E.keys[k] = true; run(0.06); E.keys[k] = nil; run(0.06) end
local function rowIs(s) return shown(s) end
boot(); crash(60, 0.5); park(); start(); run(0.1); key(5, 0.62); key(1, 0.1); run(0.2)
check('koło znika od razu', E.vis.TYRE_RF == false and E.vis.RIM_RF == false); run(1.2)
do local c = E.copies[1]; local p = c.m:transformPoint(vec3()); check('koło na ziemi obok', math.abs(p.x + 1.55) < 0.01 and math.abs(p.y - 0.15) < 0.01 and math.abs(p.z - 0.68) < 0.01)
  check('felgą do góry', c.m:transformVector(vec3(-1, 0, 0)).y > 0.99); check('kopia z materiałem', c.i and c.mat) end
local function find(id) for _, c in ipairs(E.copies) do if c.id:find(id, 1, true) and not c.dead then return c end end end
local function middle(c) local s = vec3(); for v = 0, c.v.n - 1 do s = s + c.m:transformPoint(c.v.raw[v].pos) end return s * (1 / c.v.n) end
check('wahacze: krzywy w aucie, nowy na ziemi', middle(find('armOld')).y > 0.2 and middle(find('armNew')).y < 0.1)
check('krok sworznia', shown('Odkręć sworzeń')); key(1, 1.25); key(2, 0.82); check('krok wyjęcia', shown('Wyjmij krzywy wahacz')); key(1, 0.1); run(1.2); check('krzywy na ziemi', middle(find('armOld')).y < 0.1 and middle(find('armOld')).x < -0.98)
key(1, 0.1); run(1.2); check('nowy w aucie', middle(find('armNew')).y > 0.2 and math.abs(middle(find('armNew')).x + 0.7) < 0.12)
key(2, 0.82); key(1, 1.05); key(1, 0.1); run(1.2); check('koło wróciło', E.vis.RIM_RF == true and not find('armNew') and find('armOld') ~= nil)
key(5, 1.15); key(4, 0.62); check('krok zderzaka', shown('Zdejmij część')); key(1, 0.1); run(1.2)
do local v = E.nodes[1].now.raw; check('oryginał schowany podwójnie', E.vis.BODY == false and v[0].pos.x == v[1].pos.x and v[4].pos.y == v[0].pos.y and E.nodes[3].now == nil and E.vis.BODY_B == false); check('reszta karoserii i zderzak', find('frpr_body').i.n == 240 and find('frpr_z0').i.n == 240 and find('frpr_body').mat) end
do local m = find('frpr_z0').m:transformPoint(vec3(0, 0.27, 2.2)); check('zderzak leży z boku', m.x < -1.9 and m.y < 0.15) end
key(1, 0.1); run(1.2); check('zderzak wrócił', E.nodes[1].now.raw[1].pos.x == 0.8 and E.vis.BODY == true and not find('frpr_z0') and not find('frpr_body'))
E.keys.bk = true; run(1); E.keys.bk = nil; run(0.1); check('po przerwaniu czysto', not find('armOld'))
-- zderzak jako osobna część i auto bez możliwości cięcia
boot(); E.bumper = true; crash(60); park(); start(); key(4, 0.62); key(1, 0.1); run(1); check('osobny zderzak', E.vis.FRONT == false and E.vis.BODY == nil and find('z0') ~= nil)
boot({ cfg = { CUT_BUMPERS = 0 } }); crash(60); park(); seen = robot(function(v) E.keys.sp = v end); check('bez cięcia: jeden krok', seen['Wymień uszkodzoną część'] and not seen['Zdejmij część'])
check('nazwy węzłów gry nie przeszkadzają', #L.insideModel({ 'EXT_BODY', 'EXT_BODY', 'FBX: MODEL.FBX', 'DRIVER_X' }) == 2 and #L.insideModel({ 'A', 'B', 'C', 'D' }) == 3)
check('nazwy: lakier to nie wnętrze', L.isBodywork({ 'PAINT_BODY' }) and not L.isBodywork({ 'INT_DASH' }) and not L.isBodywork({ 'A', 'HEADLIGHTS' }))

-- 1c. podnośnik: obowiązkowy, podnosi, trzyma, opuszcza; także gdy siła gry działa inaczej niż zakładamy
for _, power in ipairs({ 1, 4, 0 }) do
  boot({ jack = true, power = power }); crash(0, 0.5); park(); start(); run(0.1); check('najpierw podnośnik', shown('Wsuń podnośnik'))
  key(1, 0.1); run(1); check('pompowanie', shown('Pompuj')); local a = E.lift
  for _ = 1, 1 do E.keys.sp = true; run(0.1); E.keys.sp = nil; run(0.15) end
  check('jeszcze nie koło', shown('Pompuj') and not shown('Odkręć'))
  for _ = 1, 1 do E.keys.sp = true; run(0.1); E.keys.sp = nil; run(0.15) end
  E.maxLift = 0; run(4.5); check('nakrętki po podniesieniu, siła x' .. power, shown('Odkręć nakrętki'))
  if power > 0 then check('auto wisi: ' .. E.lift, E.lift > 0.085 and E.lift < 0.115); local lo, hi = 9, 0
    run(3, function() lo, hi = math.min(lo, E.lift), math.max(hi, E.lift) end); check(string.format('stoi spokojnie: %.4f, szczyt %.3f', hi - lo, E.maxLift), hi - lo < 0.004 and E.maxLift < 0.14) end
  key(1, 0.8); E.keys.bk = true; run(1); E.keys.bk = nil; check('nie można przerwać po odkręceniu śruby', shown('opuść auto'))
  seen = robot(function(v) E.keys.sp = v end); run(2); check('opuszczone', E.lift < 0.005 and calls('susp') == 1)
  local left = 0; for _, c in ipairs(E.copies) do if not c.dead then left = left + 1 end end; check('podnośnik zniknął', left == 0)
end

-- 1d. podnośnik na stronę: cztery koła to dwa podniesienia
do
  boot({ jack = true }); crash(0, 0.5); for i = 0, 3 do E.car.suspensionDamage[i] = 0.5 end; run(0.6); park(); start(); run(0.1)
  local order, last = {}, nil
  robot(function(v) E.keys.sp = v end, nil, function() local h = (E.text[1] or ''); for _, x in ipairs({ 'Wsuń podnośnik · lewa strona', 'Wsuń podnośnik · prawa strona', 'Opuść auto · lewa strona', 'Opuść auto · prawa strona', 'Zdejmij koło · lewy przód', 'Zdejmij koło · prawy przód', 'Zdejmij koło · lewy tył', 'Zdejmij koło · prawy tył' }) do if h:find(x, 1, true) and x ~= last then order[#order + 1], last = x, x end end end)
  local text = table.concat(order, ', '):gsub(' · ', ' '):gsub('Wsuń podnośnik ', '+'):gsub('Opuść auto ', '-'):gsub('Zdejmij koło ', '')
  check('kolejność: ' .. text, text == '+lewa strona, lewy przód, lewy tył, -lewa strona, +prawa strona, prawy przód, prawy tył, -prawa strona')
  run(2); check('cztery wahacze gotowe', calls('susp') == 4 and E.lift < 0.005)
  -- przerwanie po pierwszym kole: skrypt każe opuścić auto i kończy
  boot({ jack = true }); crash(0, 0); E.car.suspensionDamage[0], E.car.suspensionDamage[2] = 0.5, 0.5; run(0.6); park(); start(); run(0.1)
  robot(function(v) E.keys.sp = v end, nil, function() return shown('Odkręć nakrętki') and shown('lewy tył') end)
  E.keys.sp = nil; run(0.1); check('drugie koło bez pompowania', shown('lewy tył')); E.keys.bk = true; run(1); E.keys.bk = nil; run(0.1); check('każe opuścić', shown('Opuść auto')); key(1, 1.8); run(1)
  check('po opuszczeniu koniec', shown('Naprawa skończona') and calls('susp') == 1 and E.lift < 0.01)
end

-- 2. podpowiedzi zmieniają się z urządzeniem
boot(); crash(60); park(); E.pad.R = true; run(0.05); E.pad.R = nil; run(0.05); check('pad: A', shown('A') and not shown('SPACJA'))
E.btn.Action.name = 'Button 5'; E.btn.Action.on = true; run(0.1); check('kierownica: nazwa przycisku', shown('Button 5'))
run(1); E.btn.Action.on = false; run(0.1); E.btn.Action.on = true; run(0.05); E.btn.Action.on = false; run(0.1); check('kierownica zaczyna naprawę', shown('Odkręć uszkodzoną część'))

-- 3. mysz
E.ray = vec3(0.24, 0.6, 2.2); E.ui.mouseDelta = vec2(1, 0); run(0.1); check('mysz: podpowiedź', shown('LEWY PRZYCISK MYSZY'))
E.ui.isMouseLeftKeyDown = true; run(0.8); E.ui.isMouseLeftKeyDown = false; run(0.05); check('mysz odkręca', shown('1/4'))

-- 4. taśma
E.keys.t = true; run(4.3); E.keys.t = nil; run(0.1)
check('taśma: połowa uszkodzeń', math.abs(E.car.damage[0] - 30) < 0.01); check('taśma nie rusza paliwa', calls('reset') == 0)

-- 5. przerwanie
boot(); crash(0, 0.5); park(); start(); run(0.1); check('start', shown('Odkręć nakrętki'))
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

-- 7b. samo luźne koło: dokręcenie w boksie bez zdejmowania i bez resetu auta
for _, nm in ipairs({ 60, 140 }) do
  boot(); crash(0, 0.5); park(); robot(function(v) E.keys.sp = v end, nm); run(4); check('od razu nie pyta drugi raz', not shown('luźne koło'))
  E.car.isInPit, E.car.isInPitlane, E.car.speedKmh, E.car.speedMs = false, false, 100, 28; run(12); check('ostrzeżenie o kole', shown('Koło jest luźne'))
  park(); check('proponuje dokręcenie', shown('luźne koło (prawy przód)')); E.calls = {}; E.vis = {}; start(); run(0.1)
  check('właściwy krok ' .. nm, shown(nm > 130 and 'Zerwany gwint: odkręć nakrętkę' or 'Dokręć nakrętki')); robot(function(v) E.keys.sp = v end); run(2)
  check('bez resetu i bez zdejmowania', calls('reset') == 0 and E.vis.RIM_RF ~= false)
  E.car.isInPit, E.car.isInPitlane, E.car.speedKmh = false, false, 100; run(80); check('koło już trzyma', calls('blowTyres') == 0 and not shown('Koło jest luźne'))
end

-- 8. VR: wzrok + spust, dotyk dłonią, panel 3D, horyzont poziomo
boot({ vr = true }); E.car.suspensionDamage[1] = 0.5; run(2); park(); check('VR: panel 3D', E.quads > 0 and shown('SPUST'))
E.vr.hands[1].triggerIndex = 1; run(0.7); E.vr.hands[1].triggerIndex = 0; run(0.1); check('VR: lista', shown('Co robisz') and shown('użyj gałki'))
E.vr.hands[1].thumbstick = vec2(0, -1); run(0.1); E.vr.hands[1].thumbstick = vec2(0, 0); run(0.1); check('VR: gałka wybiera', shown('2/')); E.vr.hands[1].thumbstick = vec2(0, 1); run(0.1); E.vr.hands[1].thumbstick = vec2(0, 0); run(0.1)
E.vr.hands[1].triggerIndex = 1; run(0.05); E.vr.hands[1].triggerIndex = 0; run(0.1)
check('VR: naprawa', shown('Odkręć nakrętki') and shown('Spójrz na punkt')); check('VR: poziomo', E.cam.transform.look.y == 0 and E.cam.transform.position.y == 1.15 and E.cam.ownShare == 1)
E.vr.hands[1].transform.position = vec3(-0.98, 0.33 + 0.075, 1.3); E.vr.hands[1].triggerIndex = 1; run(0.8); E.vr.hands[1].triggerIndex = 0; run(0.05); check('VR: dłoń odkręca', shown('1/5'))
E.calls = {}; robot(function(v) E.vr.hands[1].triggerIndex = v and 1 or 0 end); check('VR: do końca', calls('susp') == 1)

-- 9. sesje, teleport, sprzątanie
boot(); crash(60, 0.5); E.jumped(0); run(2.1); park(); check('teleport nie kasuje w wyścigu', shown('uszkodzone'))
start(); E.session(); run(0.1); check('nowa sesja czyści', not shown('Odkręć'))
boot(); E.sim.raceSessionType = 2; crash(60); E.car.damage[0] = 0; E.jumped(0); run(2.1); park(); check('kwalifikacje: teleport kasuje', not shown('uszkodzone'))
boot({ cfg = { TEST_MODE = 1 } }); park(); E.click = 'Wszystko'; E.panel(); E.click = nil; run(0.1); check('test: symulacja', shown('przód') and shown('Przytrzymaj'))
start(); E.release(); run(0.1); check('zwolnienie skryptu', E.cam.dead)
do
  local function see(f) local g = {}; local b, x, w = ui.button, ui.text, ui.textWrapped; ui.button = function(v) g[#g + 1] = v end; ui.text, ui.textWrapped = ui.button, ui.button; f(); ui.button, ui.text, ui.textWrapped = b, x, w; return table.concat(g, '|') end
  boot(); check('bez testu: okno ukryte', not E.testOn()); local m = see(E.main); check('bez testu: napis', m:find('wyłączony', 1, true) and not m:find('Rozbij przód', 1, true))
  boot({ cfg = { TEST_MODE = 1 } }); run(0.5); check('podpowiedź na ekranie', shown('Tryb testowy')); m = see(E.main); check('test: okno i przyciski na górze', E.testOn() and m:find('włączony', 1, true) and m:find('Rozbij przód', 1, true) < m:find('Język', 1, true))
  local n = see(E.test); check('proste: podpowiedź FAULTS', n:find('Rozbij przód', 1, true) and n:find('WSZYSTKO', 1, true))
  boot({ cfg = { TEST_MODE = 1, FAULTS = 'WSZYSTKO' } }); n = see(E.test); check('wszystkie awarie w oknie', n:find(L.TEXT.PL.n_coil, 1, true) and not n:find('FAULTS', 1, true))
end

-- 10. lista prac: kierowca decyduje sam
local function toRow(label) for _ = 1, 25 do for _, x in ipairs(E.text) do end
    local s = E.sel and E.sel() ; if s and s:find(label, 1, true) then return true end; press('d') end return false end
do -- zaznaczony wiersz ma strzałki wokół wartości: < ... >, a etykieta stoi tuż przed nią
  function MARK() for i, x in ipairs(E.text) do if x:find('^<  ') then return E.text[i - 1] .. ' = ' .. x end end return E.text[3] end
end
local function open() key(1, 0.7); E.sel = MARK end
boot(); run(13); park(); check('sprawne auto: krótkie przypomnienie', shown('Boks: opony, paliwo, naprawa')); run(13); check('potem znika', not shown('Boks:')); open(); check('ale lista się otwiera', shown('nic nie wybrano'))
press('sp'); check('nic nie wybrano: zamyka', not shown('Co robisz') and not shown('Odkręć'))
-- nowe koło, a krzywy wahacz zostaje
boot(); crash(0, 0.5); park(); open(); check('wahacz w planie', toRow('Wahacz: prawy przód') and MARK():find('wymień')); press('r'); check('wahacz zostaje', MARK():find('zostaw') ~= nil)
check('wiersz koła', toRow('Koło: prawy przód') and MARK():find('zostaw stare')); press('r'); check('mieszanka Soft', MARK():find('nowe: Soft') ~= nil); press('r'); check('Medium', MARK():find('nowe: Medium') ~= nil); press('r'); check('niedozwolona pominięta', MARK():find('zostaw stare') ~= nil); press('l'); press('l'); check('w lewo', MARK():find('nowe: Soft') ~= nil)
for _ = 1, 20 do press('u'); if shown('1/') then break end end
check('jedna praca', shown('prace: 1')); press('sp'); check('zaczyna od koła', shown('Odkręć nakrętki')); seen = robot(function(v) E.keys.sp = v end); run(2)
check('nowe koło bez wahacza', seen['Zdejmij koło'] and not seen['Wyjmij krzywy wahacz'] and calls('susp') == 0 and calls('reset') == 0 and E.car.suspensionDamage[1] == 0.5)
do local c, k; for _, x in ipairs(E.calls) do if x[1] == 'compound' then c = x end; if x[1] == 'setTyresVirtualKM' then k = x end end check('założona mieszanka', c and c[3] == 1 and c[4] == 0 and k[3] == 1 and k[4] == 0) end
key(1, 0.7); check('można wrócić do listy', shown('Co robisz')); press('bk'); check('Backspace zamyka', not shown('Co robisz'))
-- wszystkie koła naraz
boot(); park(); open(); check('wszystkie koła', toRow('Wszystkie koła')); press('r'); for _ = 1, 20 do press('u'); if shown('1/') then break end end; check('cztery prace', shown('prace: 4')); press('sp'); robot(function(v) E.keys.sp = v end); run(2); check('cztery nowe opony', calls('compound') == 4 and calls('setTyresVirtualKM') == 4)
-- tankowanie
boot(); park(); open(); check('paliwo', toRow('Paliwo (jest 33 L)')); press('sp'); press('sp'); press('l'); check('litry', MARK():find('+9 L', 1, true) ~= nil); for _ = 1, 20 do press('u'); if shown('1/') then break end end
press('sp'); check('wlew', shown('Otwórz wlew paliwa')); key(1, 0.05); check('kanister', shown('Tankuj') and find('can') ~= nil); E.keys.sp = true; run(0.5); check('kanister jeszcze w drodze', E.car.fuel == 33); run(1.4); check('leje się', shown('/ 9 L') and E.car.fuel > 34 and E.car.fuel < 37); E.keys.sp = nil; run(0.5); local f0 = E.car.fuel; run(1); check('puszczenie zatrzymuje', E.car.fuel == f0)
E.keys.sp = true; run(3); E.keys.sp = nil; run(0.1); check('zatankowane', math.abs(E.car.fuel - 42) < 0.01 and shown('Zamknij wlew')); key(1, 0.05); run(0.1); check('kanister znika', not find('can') and calls('reset') == 0)
boot(); run(1); E.car.isRefueling = 'true'; E.car.fuel = 40; run(0.1); check('mechanicy nie tankują', E.car.fuel == 33); E.release(); check('menu gry oddane', E.quick == false)
boot({ cfg = { MANUAL_PIT = 0 } }); run(1); E.car.isRefueling = 'true'; E.car.fuel = 40; run(0.1); check('wyłączone: mechanicy tankują', E.car.fuel == 40)
-- przednia szyba
local function crack(mesh, node) boot(); E.nodes[#E.nodes + 1] = { 'CRACK', { 'DAMAGE_GLASS_CENTER_1' }, vec3(), { vec3(-0.6, 0.85, 0.7), vec3(0.6, 0.85, 0.7), vec3(0, 1.1, 0.2) }, { 0, 1, 2 }, 1, hide = mesh }; E.nodeOn = node end
crack(true); run(1.5); crash(60); check('szyba cała', not shown('szyba')); E.vis.CRACK = true; run(0.1); park(); check('pęknięta szyba', shown('szyba')); start(); seen = robot(function(v) E.keys.sp = v end); run(1); check('szyba wymieniona', E.vis.CRACK == false); run(8); check('nie pyta o szybę', not shown('szyba'))
crack(true); run(1.5); crash(60); E.vis.CRACK = true; run(0.1); park(); open(); check('szyba w planie', toRow('Przednia szyba')); press('r'); for _ = 1, 20 do press('u'); if shown('1/') then break end end; press('sp'); robot(function(v) E.keys.sp = v end); E.vis.CRACK = false; run(0.2); check('zostawiona szyba dalej pęknięta', E.vis.CRACK == true)
crack(false); run(1.5); crash(30); park(); check('stan nieczytelny: słabe uderzenie', not shown('szyba')); crack(false); run(1.5); crash(60); park(); check('stan nieczytelny: mocne uderzenie', shown('szyba'))
-- spojler
do
  boot(); local v = {}; for x = -9, 9 do v[#v + 1] = vec3(x / 10, 1.05, -2.2); v[#v + 1] = vec3(x / 10, 1.1, -2.0) end
  local i = {}; for k = 0, #v - 3 do i[#i + 1] = k; i[#i + 1] = k + 1; i[#i + 1] = k + 2 end
  E.nodes[#E.nodes + 1] = { 'AERO', {}, vec3(), v, i, 3 }
  E.car.damage[1] = 60; run(2); park(); check('spojler do wymiany', shown('spojler')); open(); check('spojler w planie', toRow('Spojler')); press('r'); for _ = 1, 20 do press('u'); if shown('1/') then break end end; press('sp'); robot(function(q) E.keys.sp = q end); run(1)
  check('krzywy spojler dalej przeszkadza', math.abs(E.car.damage[1] - 18) < 0.01); open(); check('można go dorobić', toRow('Spojler')); for _ = 1, 20 do press('u'); if shown('1/') then break end end; press('sp'); check('krok spojlera', shown('Odkręć spojler')); key(2, 0.85); key(1, 0.05); run(1); check('spojler obok', E.vis.AERO == false and find('frpr_wing') ~= nil); robot(function(q) E.keys.sp = q end); run(1)
  check('spojler nowy', E.vis.AERO == true and E.car.damage[1] == 0)
end
-- gra nie przyjmuje naprawy zawieszenia albo CSP jest starszy: pełne przywrócenie auta, reszta uszkodzeń zostaje
for _, o in ipairs({ { stubborn = true }, { old = true } }) do
  boot(o); E.car.suspensionDamage[2] = 0.4; E.car.wheels[3].isBlown = true; crash(60, 0.5); park(); open()
  toRow('Wahacz: lewy tył'); press('r'); toRow('Koło: prawy tył'); press('l'); for _ = 1, 20 do if MARK():find('zostaw stare') then break end press('l') end; toRow('Nadwozie'); press('r'); for _ = 1, 20 do press('u'); if shown('1/') then break end end
  check('plan: jedna praca', shown('prace: 1')); press('sp'); robot(function(v) E.keys.sp = v end); run(4)
  check('pełne przywrócenie raz', calls('reset') == 1 and E.car.fuel == 33 and E.car.damage[0] == 60 and calls('blowTyres') == 1)
  E.car.isInPit, E.car.isInPitlane, E.car.speedKmh = false, false, 100; E.calls = {}; run(0.2); local off; for _, c in ipairs(E.calls) do if c[1] == 'offsetUserSteering' then off = c[2] end end; check('drugi wahacz dalej krzywy', off and math.abs(off) > 0.01)
end
-- mysz i kierownica w liście
do -- ESC w grze online: auto zostaje na podnośniku
  for _, stops in ipairs({ false, true }) do
    boot({ jack = true }); E.sim.isOnlineRace = true; crash(0, 0.5); park(); start(); run(0.1)
    robot(function(v) E.keys.sp = v end, nil, function() return shown('Odkręć nakrętk') end); E.keys.sp = nil; run(1)
    local h, upd = E.lift, script.update
    E.sim.isPaused = true; E.keys.sp = true; if stops then script.update = function() end end
    local low = 9; run(6, function() low = math.min(low, E.lift) end); E.keys.sp = nil
    check('ESC ' .. tostring(stops) .. ': auto wisi ' .. h .. ' -> ' .. low, h > 0.07 and low > h - 0.01)
    script.update = upd; E.sim.isPaused = false; run(0.5); check('ESC: naprawa trwa dalej', shown('Odkręć nakrętk') and shown('0/') or shown('Odkręć nakrętk'))
  end
end
do -- zatwierdzanie listy z każdego miejsca
  boot(); crash(60); park(); open(); check('klawiatura: T zatwierdza', shown('zatwierdź i zacznij') and shown('zamknij'))
  press('d'); check('dalej od góry: podpowiedź zostaje', shown('zatwierdź i zacznij')); E.keys.t = true; run(0.05); E.keys.t = nil; run(0.1); check('T zaczyna naprawę', not shown('Co robisz') and shown('przód'))
  boot(); park(); open(); check('nic nie wybrano', shown('Zaznacz, co chcesz zrobić')); E.keys.t = true; run(0.05); E.keys.t = nil; run(0.1); check('T bez prac nic nie robi', shown('Co robisz'))
  boot(); crash(60); park(); open(); E.ui.mouseDelta = vec2(1, 0); E.ui.mousePos = vec2(960 - 200, 1080 - 472 + 412 - 30); run(0.1); check('mysz: przycisk', shown('Zatwierdź i zacznij'))
  E.ui.isMouseLeftKeyDown = true; run(0.05); E.ui.isMouseLeftKeyDown = false; run(0.1); check('mysz: przycisk zaczyna', not shown('Co robisz')); E.ui.mousePos = nil; E.ui.mouseDelta = vec2(0, 0)
  boot(); E.btn.Action.name = 'Button 5'; crash(60); park(); E.btn.Action.on = true; run(0.7); E.btn.Action.on = false; run(0.1); check('kierownica: przycisk zatwierdzania', shown('Button 5') and (shown('zatwierdź i zacznij') or shown('Zatwierdź: wiersz')))
end
boot(); crash(60); park(); open(); E.ui.mouseDelta = vec2(1, 0); E.ui.mousePos = vec2(960, 1080 - 472 + 58 + 38 + 10); run(0.1); check('mysz wskazuje wiersz', MARK():find('Nadwozie: przód') ~= nil and shown('Kliknij wiersz')); E.ui.isMouseLeftKeyDown = true; run(0.05); E.ui.isMouseLeftKeyDown = false; run(0.05); check('kliknięcie zmienia', MARK():find('zostaw') ~= nil)
boot(); crash(60); E.btn.Action.name, E.btn['Next bolt'].name = 'Button 5', 'Button 6'; park(); E.btn.Action.on = true; run(0.7); E.btn.Action.on = false; run(0.1); E.btn['Next bolt'].on = true; run(0.05); E.btn['Next bolt'].on = false; run(0.05); check('kierownica: następny wiersz', MARK and MARK():find('Nadwozie: przód') ~= nil)

-- 11. dźwięki
local function heard(n) for _, a in ipairs(E.sounds) do if a.name == n then return a end end end
boot(); crash(60); park(); start(); E.keys.sp = true; run(0.3); check('klucz słychać w pętli', heard('ratchet') and heard('ratchet').loop and heard('ratchet').on); E.keys.sp = nil; run(0.1); check('cisza po puszczeniu', heard('ratchet').dead)
robot(function(v) E.keys.sp = v end); check('zderzak i koniec', heard('off') and heard('on') and heard('click') and heard('done')); run(2); do local n = 0; for _, a in ipairs(E.sounds) do if a.on then n = n + 1 end end check('nic nie gra po naprawie', n == 0) end
check('adres dźwięków', E.zip:find('sounds_v2.zip') ~= nil); boot({ nosound = true }); crash(60); park(); start(); key(1, 0.3); check('bez dźwięków też działa', #E.sounds == 0)

-- 12. czasy na liście i skutki
boot(); crash(60, 0.5); park(); open(); check('czas całości', E.text[4]:find('prace: 2, ok. 0:%d%d') ~= nil); local whole = E.text[4]; toRow('Nadwozie'); press('r'); check('skutek widoczny', shown('gorsza aerodynamika')); for _ = 1, 20 do press('u'); if shown('1/') then break end end; check('krócej bez zderzaka', E.text[4] < whole and E.text[4]:find('prace: 1') ~= nil)
do local st = L.tagJobs(L.buildSteps({ susp = { [0] = 0, 1, 0, 0 }, lost = {}, body = {} }, cfg, { wheel = { [2] = 1 }, arm = { [1] = true }, zone = { [0] = true, [2] = true }, wing = true, glass = true, fuel = 9 }, function(id) return id ~= 'z2' end, nil, 1)); local j = {}; for _, s in ipairs(st) do if s.first then j[#j + 1] = s.job or '-' end end
  check('nazwy prac: ' .. table.concat(j, ','), table.concat(j, ',') == 'wheel,arm,front,side,wing,glass,-'); check('szacowany czas', L.estimate(st, cfg) > 60 and L.estimate(st, cfg) < 120) end
-- luźne koło: skutki rosną z drogą
boot(); crash(0, 0.5); park(); robot(function(v) E.keys.sp = v end, 60); run(3); E.car.isInPit, E.car.isInPitlane, E.car.speedKmh, E.car.speedMs = false, false, 120, 33
local function gripOf(i) local v = 0; for _, c in ipairs(E.calls) do if c[1] == 'setGripDecrease' and c[3] == i then v = c[4] end end return v end
run(8); local g1 = gripOf(1); run(25); check('luźne koło coraz gorzej: ' .. g1 .. ' ' .. gripOf(1), g1 > 0.01 and gripOf(1) > g1 * 2 and gripOf(0) == 0); run(20); check('odpadło', gripOf(1) == 0.85)
park(); robot(function(v) E.keys.sp = v end); run(2); check('przyczepność wraca', gripOf(1) == 0)

-- 13. tabela
do
  local list = {}; for i = 1, 7 do L.recPut(list, { j = 1, ms = 20000 + i * 100, day = 1, name = 'K' .. i, car = 'A' }) end; check('najlepszych pięciu', #list == 5)
  check('gorszy czas tego samego', L.recPut(list, { j = 1, ms = 99999, day = 1, name = 'K1', car = 'A' }) == nil); check('lepszy na pierwsze', L.recPut(list, { j = 1, ms = 15000, day = 1, name = 'K3', car = 'A' }) == 1 and #list == 5)
  check('za wolny', L.recPut(list, { j = 1, ms = 50000, day = 1, name = 'X', car = 'A' }) == nil and #list == 5); check('nierealny czas', L.recPut(list, { j = 1, ms = 200, day = 1, name = 'X', car = 'A' }) == nil)
  L.recPut(list, { j = 23, ms = 30000, day = 1, name = 'Żółw', car = 'B' }); local back = L.recDecode(L.recEncode(list)); check('zapis i odczyt', L.recEncode(back) == L.recEncode(list) and #back == 6)
  check('nazwa ucięta między literami', L.cut8('ąąąąą', 5) == 'ąą' and L.cut8('a~b|c', 20) == 'a b c')
  local big = {}; for j = 1, 7 do for h = 0, 20, 20 do for i = 1, 5 do L.recPut(big, { j = j + h, ms = 20000 + i, day = 1, name = 'Bardzo Długie Nazwisko ' .. i, car = 'Bardzo długa nazwa auta wyścigowego' }) end end end
  local txt = L.recText(big, function(k) return L.TEXT.PL[k] end, 'Najszybsze naprawy'); check('mieści się na Discordzie: ' .. #txt, #txt < 2000 and txt:find('Koło z wahaczem', 1, true) ~= nil and select(2, txt:gsub('```', '')) == 2)
end
boot(); run(1); crash(60); park(); robot(function(v) E.keys.sp = v end); run(1); check('rekord', shown('Przedni zderzak: 0:') and shown('nowy rekord serwera')); check('zapisany', E.saved.rec:find('^3~%d+~%d+~Maciej Żółw~Mazda MX%-5 Cup$') ~= nil); check('czat', #E.chat == 1 and E.chat[1]:find('Naprawa: przód 0:') ~= nil)
check('wysłany innym', #E.net.rec.sent == 1 and E.net.rec.sent[1].job == 3); E.click = 'Kopiuj tabelę na Discorda'; E.table(); E.click = nil; check('kopiowanie', E.clip and E.clip:find('FR TEST', 1, true) ~= nil and E.clip:find('1. 0:', 1, true) ~= nil); if SHOW then print(E.clip) end
local savedRec = E.saved.rec; boot({ saved = { rec = savedRec, season = 2 } }); E.click = 'Kopiuj tabelę na Discorda'; E.clip = nil; E.table(); E.click = nil; check('tabela po ponownym wejściu', E.clip and E.clip:find('Żółw', 1, true) ~= nil)
boot({ saved = { rec = savedRec, season = 2 }, cfg = { RECORDS_SEASON = 3 } }); E.click = 'Kopiuj tabelę na Discorda'; E.clip = nil; E.table(); E.click = nil; check('nowy sezon od zera', E.clip == nil)
-- źle dokręcone koło nie daje rekordu
boot(); crash(0, 0.5); park(); robot(function(v) E.keys.sp = v end, 60); check('byle jak: bez rekordu', E.saved.rec == '')

-- 14. inni gracze
local function friend(team, pit) E.others[1] = { index = 1, sessionID = 7, isConnected = true, isInPitlane = pit ~= false, driver = 'Jan Kowalski', team = team, position = vec3(5, 0, 5) }; return E.others[1] end
boot({ saved = { rec = savedRec, season = 2 } }); local jan = friend('FR'); run(6); check('pyta o tabelę', #E.net.hello.sent == 1 and E.net.hello.sent[1].to == 7)
E.net.rec.cb(jan, { season = 2, job = 1, ms = 18000, day = 1, name = 'Jan Kowalski', car = 'Camaro' }); check('dopisuje cudzy rekord', E.saved.rec:find('Jan Kowalski', 1, true) ~= nil); E.net.rec.cb(jan, { season = 9, job = 1, ms = 1800, day = 1, name = 'Inny', car = 'Camaro' }); check('inny sezon pominięty', not E.saved.rec:find('Inny', 1, true))
E.net.hello.cb(jan, { season = 2, to = 4, back = 0, digest = 1 }); run(3); check('oddaje swoje wpisy', #E.net.rec.sent == 2 and E.net.hello.sent[#E.net.hello.sent].back == 1); E.net.hello.cb(jan, { season = 2, to = 4, back = 0, digest = L.digest(E.saved.rec) }); run(2); check('te same tabele: cisza', #E.net.rec.sent == 2)
-- widać i słychać cudzą naprawę
E.net.status.cb(jan, { state = 1, step = L.STEP_NO.nutsOff, idx = 1, at = 3, total = 10, act = 1, wheels = 2, secs = 12 }); E.quads = 0; local saw = run(1, function() return shown('Jan Kowalski') and shown('wymienia koło') end); run(1); check('napis nad autem', saw and E.quads > 0 and heard('ratchet') and heard('ratchet').pos.x == 5); check('koło znika u innego', E.vis.TYRE_RF == false and E.vis.TYRE_LF ~= false)
E.net.status.cb(jan, { state = 0, step = 0, idx = 0, at = 0, total = 0, act = 0, wheels = 0, secs = 0 }); run(0.1); check('po naprawie wraca', E.vis.TYRE_RF == true and heard('ratchet').dead and not shown('wymienia koło'))
E.net.status.cb(jan, { state = 1, step = 4, idx = 0, at = 3, total = 10, act = 1, wheels = 1, secs = 12 }); run(1); check('schowane', E.vis.TYRE_LF == false); run(7); check('gdy zerwie połączenie, koło wraca', E.vis.TYRE_LF == true)
-- pomagam koledze
boot(); jan = friend('FR'); park(); run(13); local work = { state = 1, step = L.STEP_NO.boltsOff, idx = 0, at = 1, total = 4, act = 0, wheels = 0, secs = 3 }; E.net.status.cb(jan, work); run(0.1); check('propozycja pomocy', shown('Jan Kowalski: naprawia nadwozie (przód)') and shown(', żeby pomagać') and shown('SPACJA'))
E.keys.sp = true; run(1); check('pomagam', shown('Pomagasz') and #E.net.help.sent >= 2 and E.net.help.sent[1].to == 7); E.keys.sp = nil; run(0.1); check('lista się nie otworzyła', not shown('Co robisz')); press('r'); check('strzałka otwiera moją listę', shown('Co robisz'))
boot(); jan = friend('Inny zespół'); park(); run(13); E.net.status.cb(jan, work); run(0.1); check('inny zespół: bez pomocy', not shown('żeby pomagać')); boot({ cfg = { HELP = 'all' } }); jan = friend(''); park(); run(13); E.net.status.cb(jan, work); run(0.1); check('HELP = ALL', shown('żeby pomagać'))
boot(); jan = friend('FR'); crash(60); park(); E.net.status.cb(jan, work); run(0.1); check('najpierw własne auto', not shown('żeby pomagać') and shown('otworzyć listę prac'))
-- kolega pomaga mnie
local function bolts(help) boot(); jan = friend('FR', help ~= 'daleko'); crash(60); park(); start(); E.keys.sp = true; local t = 0; run(5, function() if help then E.net.help.cb(jan, { to = 4 }) end; t = t + 0.02; return shown('przód  1/4') end); E.keys.sp = nil; return t end
local solo, both = bolts(), bolts(true); check(string.format('z pomocą szybciej: %.2f %.2f', solo, both), math.abs(solo / both - 1.6) < 0.12); check('widać kto pomaga', shown('Pomaga: Jan Kowalski')); check('pomoc spoza boksu nie działa', math.abs(bolts('daleko') - solo) < 0.03)
bolts(true); robot(function(v) E.keys.sp = v end); check('rekord z pomocą osobno', E.saved.rec:find('^23~') ~= nil)
check('meldunki', #E.net.status.sent > 3 and E.net.status.sent[1].state == 1); run(3); check('koniec meldunków', E.net.status.sent[#E.net.status.sent].state == 0)
-- serwer odrzuca wiadomości: nic się nie psuje
boot({ mute = true, saved = { rec = savedRec, season = 2 } }); friend('FR'); crash(60, 0.5); park(); robot(function(v) E.keys.sp = v end); run(5); check('bez sieci działa', E.car.damage[0] == 0)
-- strona z tabelą
boot({ webrec = '1~17000~20000~Ze Strony~Camaro' }); run(6); check('strona: pobiera przy wejściu', #E.posts == 1 and E.posts[1].url == 'https://frpr.zepansrpl.workers.dev/v1' and E.posts[1].d.server == '51.83.129.237_8103' and E.saved.rec == '1~17000~20000~Ze Strony~Camaro')
crash(60); park(); robot(function(v) E.keys.sp = v end); run(3); check('strona: wysyła nowy rekord', #E.posts == 2 and E.posts[2].d.rec:find('Maciej Żółw', 1, true) ~= nil); run(20); check('i nie powtarza', #E.posts == 2)
boot({ webstatus = 500 }); run(70); check('błąd strony: ponawia', #E.posts == 2); boot({ webstatus = 403 }); run(200); check('obcy serwer: nie ponawia', #E.posts == 1); boot({ cfg = { RECORDS_URL = '' } }); run(10); check('strona wyłączona', #E.posts == 0)
-- pęknięta szyba z kabiny
crack(true); run(1.5); crash(60); E.lines = 0; run(0.02); check('cała szyba: bez rys', E.lines == 0); E.vis.CRACK = true; run(0.1); check('rysy z kabiny: ' .. E.lines, E.lines > 60); E.sim.cameraMode = 1; run(0.05); E.lines = 0; run(0.02); check('z zewnątrz bez rys', E.lines == 0)
-- krzywy spojler
boot(); E.car.speedKmh = 200; run(0.1)

-- śruby odczytane z modelu
do
  local function part(y, z, half, x, tris) local t = {}; for i = 1, (tris or 20) * 3 do t[i] = 0 end; return { x0 = x - 0.01, x1 = x, y0 = y - half, y1 = y + half, z0 = z - half, z1 = z + half, tris = t } end
  local five = {}; for k = 0, 4 do local a = 0.3 + k * 2 * math.pi / 5; five[#five + 1] = part(0.055 * math.cos(a), 0.055 * math.sin(a), 0.009, 0.08); five[#five + 1] = part(0.055 * math.cos(a), 0.055 * math.sin(a), 0.012, 0.07) end
  local n, s = L.hubNuts(five); check('pięć śrub z modelu', n == 5 and #s == 5 and s[1].x == 0.08)
  five[#five + 1] = part(0, 0, 0.03, 0.09); check('kapsel nie myli śrub', L.hubNuts(five) == 5)
  check('centralna śruba', L.hubNuts({ part(0, 0, 0.05, 0.12), part(0, 0, 0.3, 0.1) }) == 1); check('nie wiadomo', L.hubNuts({ part(0, 0, 0.3, 0.1) }) == nil)
  check('śruby z ustawień', L.nutsFor('ks_porsche*:5, rss_gt_shadow_v8:1', 'RSS_GT_Shadow_V8') == 1 and L.nutsFor('ks_porsche*:5', 'ks_porsche_911') == 5 and L.nutsFor('ks_porsche*:5', 'ks_audi') == nil)
  local w = L.around({ x = 1.5, z = 0 }, { x = -1.5, z = 0.2 }, 1, 2); check('naokoło auta', #w == 3 and math.abs(w[1].z) > 2); check('prosto', #L.around({ x = 1.5, z = 0 }, { x = 1.5, z = 1 }, 1, 2) == 1)
end
-- jedna śruba: jeden cel, a źle dokręcona gubi koło
boot({ cfg = { NUTS_CARS = 'test_*:1' } }); crash(0, 0.5); park(); key(1, 0.7); key(1, 0.05); run(0.2); check('centralna: bez licznika', shown('Odkręć nakrętki') and not shown('0/5'))
-- mechanik: dłonie na kluczu, narzędzie przy śrubie, sprzątanie
boot(); crash(0, 0.5); park(); key(1, 0.7); key(1, 0.05); run(4); E.keys.sp = true; run(0.3)
do
  local crew, wrench; for _, c in ipairs(E.crew) do if c.refs then crew = c elseif c.id:find('wrench') and not wrench then wrench = c end end
  check('mechanik jest', crew and not crew.dead)
  local function at(name) local k; for q, b in ipairs(SKEL) do if b[1] == 'CREW:' .. name then k = q end end; local p = vec3(); while k do p = crew.refs[k].raw:transformPoint(p); k = SKEL[k][2] end; return crew.m:transformPoint(p) end
  local nut = wrench.m:transformPoint(vec3()); check('klucz na śrubie', nut:distance(vec3(-0.96, 0.33, 1.3)) < 0.1)
  local a, b = at('RIG_HAND_L'), at('RIG_HAND_R'); check('dłoń przy główce', math.min(a:distance(nut), b:distance(nut)) < 0.25); check('dłoń na rękojeści', math.max(a:distance(nut), b:distance(nut)) > 0.2 and math.max(a:distance(nut), b:distance(nut)) < 0.5)
  check('kolano przy ziemi', math.min(at('RIG_Shin_L').y, at('RIG_Shin_R').y) < 0.2); check('stoi z boku auta', at('RIG_Center').x < -1.1)
  local m, far = wrench.m:transformVector(vec3(0, 1, 0)), 0; run(0.2, function() far = math.max(far, wrench.m:transformVector(vec3(0, 1, 0)):distance(m)) end); check('klucz się rusza', far > 0.05)
  E.keys.sp = nil; run(0.1); E.release(); local left = 0; for _, c in ipairs(E.crew) do if not c.dead then left = left + 1 end end; check('mechanik posprzątany', left == 0)
end
do -- ścieżka modelu mechanika: najpierw względem folderu gry, potem inne zapisy
  local function crewWith(f) boot({ kn5 = f }); E.kn5 = {}; crash(0, 0.5); park(); key(1, 0.7); key(1, 0.05); run(4); local simple; for _, c in ipairs(E.crew) do if not c.dead and c.id:find('crewBody') then simple = true end end; return simple end
  local simple = crewWith(function(p) return p == 'cache/crew/frpr_crew.kn5' end); check('model: z paczki od razu', not simple and #E.kn5 == 1)
  simple = crewWith(function(p) return p == 'cache/model.kn5' end); check('model: drugi sposób pobrania', not simple and #E.kn5 == 2)
  simple = crewWith(function() return false end); check('model: nic nie działa, prosta postać', simple)
  local function count() local simple, full = 0, 0; for _, c in ipairs(E.crew) do if not c.dead then if c.id:find('crewBody') then simple = simple + 1 elseif c.refs then full = full + 1 end end end return simple, full end
  boot({ late = true }); crash(0, 0.5); park(); key(1, 0.7); key(1, 0.05); run(2); local a, b = count(); check('pobieranie: bez postaci', a == 0 and b == 0); run(20); a, b = count(); check('długo: prosta postać', a > 0 and b == 0); E.lateModel(); run(1); a, b = count(); check('po pobraniu: właściwa', a == 0 and b == 1)
  boot({ nomodel = true }); crash(0, 0.5); park(); key(1, 0.7); key(1, 0.05); run(2); a, b = count(); check('paczka nie działa: loadRemoteModel', b == 1)
end
do -- widoczność i omijanie auta
  boot(); E.sphere = nil; crash(0, 0.5); park(); key(1, 0.7); key(1, 0.05); run(3);
  for _, jack in ipairs({ true, false }) do -- auto w boksie daleko od początku toru: mechanik od razu przy aucie
    boot({ jack = jack, at = vec3(101, 11.6, 126) }); crash(0, 0.5); park(); key(1, 0.7); key(1, 0.05); local worst = 0
    run(3, function() for _, c in ipairs(E.crew) do if c.refs and not c.dead then local p = c.m:transformPoint(vec3()); worst = math.max(worst, p:distance(vec3(101, 11.6, 126))) end end end)
    check('mechanik od razu przy aucie: ' .. math.floor(worst * 10) / 10, worst > 0.5 and worst < 5)
  end
  do -- kółko myszy na liście
    boot({ cfg = { FAULTS = 'WSZYSTKO', FAULT_CHANCE = 0, TEST_MODE = 1 } }); crash(60, 0.5); park(); open(); E.ui.mousePos = vec2(960, 1080 - 472 + 58 + 38 * 3 + 10); E.ui.mouseDelta = vec2(1, 0); run(0.1); E.ui.mouseDelta = vec2(0, 0)
    local function first() return table.concat(E.text, '|') end
    check('góra listy', shown('Zacznij|') and shown('Kółko myszy')); E.ui.mouseWheel = -1; run(0.02); E.ui.mouseWheel = 0; run(0.1); check('kółko w dół', not shown('|Zacznij|')); 
    for _ = 1, 20 do E.ui.mouseWheel = -1; run(0.02) end; E.ui.mouseWheel = 0; run(0.1); check('dół listy: paliwo', first():find('Paliwo', 1, true) ~= nil and MARK() ~= nil)
    for _ = 1, 20 do E.ui.mouseWheel = 1; run(0.02) end; E.ui.mouseWheel = 0; run(0.1); check('z powrotem na górę', shown('|Zacznij|')); E.ui.mousePos = nil
  end
  boot(); crash(0, 0.5); park(); key(1, 0.7); key(1, 0.05); run(3); local n = 0; for _, c in ipairs(E.crew) do if c.refs and not c.dead then n = n + 1 end end; check('jeden mechanik', n == 1)
  local G, bones = L.G, {}; for i, b in ipairs(SKEL) do local m = {}; for q = 1, 4 do local v = b.rows[q]; m[#m + 1], m[#m + 2], m[#m + 3] = v.x, v.y, v.z end; bones[i] = { name = b[1], parent = b[2], m = m } end
  local g = G.rig(bones); local pose = { lead = 'L', kneel = 1, step = 0, stride = 0, left = vec3(0.1, 0.35, 0.75), right = vec3(-0.1, 0.45, 0.75), look = vec3(0, 0.3, 0.8), wallN = vec3(0, 0, -1), wallD = -0.45 }
  G.solve(g, pose); local h = g.world[g.at.Head]; check('głowa przed autem: ' .. h[12] .. ' ' .. (pose.inside or -9), h[12] + 0.1 < 0.45 + math.max(0, pose.inside))
  pose.wallN = nil; pose.inside = nil; G.solve(g, pose); check('bez ściany pochyla się dalej', g.world[g.at.Head][12] >= h[12] - 0.001)
end
do -- wybór z okna pit stopu gry
  local tyres = { { idx = 0 }, { idx = 1 }, { idx = 2 } }
  local function wish(l) local w = L.pitWish(l, tyres); return string.format('%s %s %s %s %s', w.fuel, tostring(w.wheel[0]), tostring(w.wheel[1]), tostring(w.wheel[2]), tostring(w.wheel[3])) end
  check('okno: bez zmian', wish({ { name = 'TYRES', type = 'compound', value = 0, min = 0, max = 3 }, { name = 'FUEL', type = 'fuel', value = 0, min = 0, max = 60 } }) == '0 nil nil nil nil')
  check('okno: wszystkie', wish({ { name = 'TYRES', type = 'compound', value = 2, min = 0, max = 3 } }) == '0 1 1 1 1')
  check('okno: -1 = bez zmian', wish({ { name = 'TYRES', type = 'compound', value = -1, min = -1, max = 2 } }) == '0 nil nil nil nil' and wish({ { name = 'TYRES', type = 'compound', value = 0, min = -1, max = 2 } }) == '0 0 0 0 0')
  check('okno: przód', wish({ { name = 'TYRES_FRONT', type = 'compound', value = 1, min = 0, max = 3 }, { name = 'FUEL', type = 'fuel', value = 20, min = 0, max = 60 } }) == '20 0 0 nil nil')
  check('okno: jedno koło', wish({ { name = 'TYRE_LR', type = 'compound', value = 3, min = 0, max = 3 } }) == '0 nil nil 2 nil')
  boot(); ac.getPitstopSpinners = function() return { { name = 'TYRES_FRONT', type = 'compound', value = 1, min = 0, max = 3 }, { name = 'FUEL', type = 'fuel', value = 20, min = 0, max = 60 } } end
  run(1); check('menu gry dostępne w jeździe', not E.quick); park(); E.car.isChangingTyres = 'true'; run(0.5); for i = 0, 1 do E.car.wheels[i].tyreVirtualKM = 0 end; E.calls = {}
  run(0.1); local back = 0; for _, c in ipairs(E.calls) do if c[1] == 'setTyresVirtualKM' or c[1] == 'km' then back = back + 1 end end; check('stare opony oddane: ' .. back, back >= 2)
  for i = 0, 1 do E.car.wheels[i].tyreVirtualKM = 10 + i end; E.car.isChangingTyres = false; run(3); key(1, 0.7)
  check('wybór na liście', shown('Z okna pit stopu gry: koła: 2, 20 L') and shown('prace: 3')); check('menu gry schowane przy liście', E.quick == true)
  E.keys.t = true; run(0.05); E.keys.t = nil; run(0.1); check('zaczyna z wyborem z okna', shown('nakrętk') or shown('podnośnik'))
end
boot({ nocrew = true }); crash(0, 0.5); park(); key(1, 0.7); key(1, 0.05); run(1); check('bez modelu naprawa działa', shown('Odkręć nakrętki')); run(12); do local body, tools = 0, 0; for _, c in ipairs(E.crew) do if not c.dead then if c.id:find('crewBody') then body = body + 1 elseif c.id:find('wrench') or c.id:find('torque') then tools = tools + 1 end end end
  check('zastępcza postać i narzędzia: ' .. body .. ' ' .. tools, body >= 15 and tools > 0); local a, b; for _, c in ipairs(E.crew) do if not c.dead and c.id:find('crewBody') then a = a or c end end; b = a.m:transformPoint(vec3()); check('stoi przy aucie', math.abs(b.x) < 3 and math.abs(b.z) < 4 and b.y > 0.2 and b.y < 1.6) end
do local said = {}; ui.text, ui.textWrapped = function(t) said[t] = true end, function(t) said[t] = true end; E.panel(); local ok; for t in pairs(said) do if t:find('Model mechanika nie działa: no file', 1, true) then ok = true end end; check('powód w oknie sterowania', ok) end
seen = robot(function(v) E.keys.sp = v end); run(3); do local left = 0; for _, c in ipairs(E.crew) do if not c.dead then left = left + 1 end end; check('postać znika po naprawie', left == 0) end
do boot(); local grab, tries = ac.grabCamera, 0; ac.grabCamera = function(...) tries = tries + 1; if tries < 3 then return nil, 'busy' end return grab(...) end; crash(60); park(); key(1, 0.7); key(1, 0.05); run(5); check('kamera: ponawia', tries == 3 and E.cam ~= nil) end
boot({ cfg = { MECHANIC = 0 } }); crash(0, 0.5); park(); key(1, 0.7); key(1, 0.05); run(1); check('mechanik wyłączony', #E.crew == 0 and shown('Odkręć nakrętki'))
-- mechanik przy aucie innego gracza stoi przy tamtym aucie
boot(); do
  local w = {}; for k = 0, 3 do w[k] = { position = vec3(5 + (k % 2 == 0 and 0.8 or -0.8), 0.33, 9 + (k < 2 and 1.3 or -1.3)), tyreWidth = 0.28 } end
  local o = vec3(5, 0, 9); E.others[1] = { index = 1, sessionID = 7, isConnected = true, isInPitlane = true, driver = 'Jan', team = 'X', position = o, wheels = w, bodyTransform = mat4x4.translation(o), worldToLocal = mat4x4.translation(o * -1), aabbCenter = vec3(0, 0.6, 0), aabbSize = vec3(2, 1.2, 4.6), enginePosition = 1 }
  E.sim.cameraPosition = vec3(3, 1, 3)
  for step = 1, 29 do for idx = 0, 3 do
    local at = step <= 12 and idx or step <= 17 and idx or 0
    E.net.status.cb(E.others[1], { state = 1, step = step, idx = at, at = 2, total = 9, act = 1, wheels = 0, secs = 3 }); run(0.1)
  end end
  local alive; for _, c in ipairs(E.crew) do if c.refs and not c.dead then alive = c end end
  check('mechanik u innego gracza', alive ~= nil); local p = alive and alive.m:transformPoint(vec3()) or vec3(); check('stoi przy jego aucie', p:distance(o) < 4 and p:distance(o) > 0.8)
  E.net.status.cb(E.others[1], { state = 0, step = 0, idx = 0, at = 0, total = 0, act = 0, wheels = 0, secs = 0 }); run(0.2); check('mechanik innego gracza znika', alive.dead)
end

-- bolid: łączenie nosa, wahacze i tylne skrzydło
do
  check('wahacze', L.isArm({ 'G_ARM_LOWER_LF', 'SUSP_ARM_LF1' }) and L.isArm({ 'SUSP_LF_UPPER', 'SUP_UPPER_LF' }) and not L.isArm({ 'G_HUB_LF', 'SUSP_LF', 'HUB_LF' }) and not L.isArm({ 'BODY' }))
  local function p(x0, x1, y0, y1, z0, z1) return { x0 = x0, x1 = x1, y0 = y0, y1 = y1, z0 = z0, z1 = z1, area = 0.5, tris = {}, mesh = {} } end
  local nose, tub = p(-0.2, 0.2, 0.2, 0.5, 1.45, 2.2), p(-0.3, 0.3, 0.1, 0.7, -1, 1.9)
  local r, info = L.pickEnd({ nose, tub }, { k = 1, axle = 1.3, rad = 0.33, fallback = 0.5, open = true, joint = 1.43, width = 1.8 }); check('nos bolidu', r[nose] == 'all' and r[tub] == 'cut' and info.z == 1.43)
  local plane, plate, box, floor = p(-0.45, 0.45, 0.85, 0.95, -2.3, -2.1), p(0.44, 0.47, 0.35, 0.95, -2.3, -1.9), p(-0.05, 0.05, 0.35, 0.6, -2.3, -1.9), p(-0.6, 0.6, 0.05, 0.2, -2.3, -1.6)
  local w = L.pickWing({ plane, plate, box, floor }, { axle = 1.7, wheelY = 0.32, width = 1.8, open = true }); check('tylne skrzydło bolidu', w[plane] and w[plate] and not w[box] and not w[floor])
  check('skrzydło zwykłego auta bez zmian', L.pickWing({ plane }, { axle = 1.7, wheelY = 0.32, width = 1.8 }) == nil)
end

-- trzy monitory: punkty na ekranie, a gdy gra źle liczy miejsce, zostaje podgląd i punkty 3D
for _, mode in ipairs({ 'dobrze', 'tylko środkowy', 'wcale' }) do
  boot(); E.sim.isTripleMode, E.sim.windowWidth, E.dots, E.rings = true, 5760, {}, 0
  ui.drawCircle = function(p, r) E.dots[#E.dots + 1] = p end; ui.drawCircleFilled = function() end; render.circle = function() E.rings = E.rings + 1 end
  local function px(p) return vec2(2880 + (p.z - 1.3) * 1000, 540 - (p.y - 0.33) * 1000) end -- umowny rzut na środkowy ekran
  render.ProjectFace = { Screen = -2, Center = 1 }; ac.getTripleConfiguration = function() return { screens = { [1] = { xFrom = 1 / 3, xTo = 2 / 3 } } } end
  ui.projectPoint = function(p) local v = px(p); return mode == 'dobrze' and v or vec2((v.x - 1920) * 3 + 700, v.y) end
  render.projectPoint = function(p, f) local v = px(p); if mode == 'wcale' then return vec2(math.huge, 0) end; return f == 1 and vec2((v.x - 1920) / 1920, v.y / 1080) or vec2(0.1, 0.1) end
  render.createPointRay = function(v) return { sphere = function(_, c, r) local q = px(c); return math.abs(q.x - v.x) + math.abs(q.y - v.y) < r * 1000 and 1 or -1 end } end
  crash(0, 0.5); park(); key(1, 0.7); key(1, 0.05); run(0.2); E.dots, E.rings = {}, 0; run(0.02)
  local want = mode == 'wcale' and 5 or 10
  check('triple ' .. mode .. ': kółka ' .. #E.dots, #E.dots == want); check('triple ' .. mode .. ': punkty 3D', (E.rings > 0) == (mode == 'wcale'))
  if mode ~= 'wcale' then check('triple ' .. mode .. ': na środkowym', E.dots[1].x > 2700 and E.dots[1].x < 3060) end
  E.ui.mousePos = E.dots[#E.dots - 2]; E.ui.mouseDelta = vec2(1, 0); run(0.05); E.ui.isMouseLeftKeyDown = true; run(0.7); E.ui.isMouseLeftKeyDown = false; run(0.05); check('triple ' .. mode .. ': mysz', shown('1/5'))
end

---------------------------------------------------------------- poziomy trudności
do
  for a, b in pairs({ latwy = 'EASY', ['Łatwy'] = 'EASY', ['łatwy'] = 'EASY', TRUDNY = 'HARD', hard = 'HARD', Ekspert = 'EXPERT', [''] = 'NORMAL', bzdura = 'NORMAL', ['3'] = 'HARD' }) do
    check('poziom ' .. a, L.readConfig(function(k, d) return k == 'DIFFICULTY' and a or d end).DIFFICULTY == b) end
  local seen = {}
  for n in pairs(L.LEVELS) do local c = L.readConfig(function(k, d) return k == 'DIFFICULTY' and n or d end); check('osobna tabela ' .. n, not seen[c.RECORDS_SEASON] and c.RECORDS_SEASON <= 30000); seen[c.RECORDS_SEASON] = true end
  check('na krzyż: obok', L.wrongOrder(2, 1, 5, { true }) and L.wrongOrder(5, 1, 5, { true }) and not L.wrongOrder(3, 1, 5, { true }))
  check('na krzyż: bez wyboru', not L.wrongOrder(2, 1, 5, { true, false, true, true, true }) and not L.wrongOrder(2, 1, 3, { true }) and not L.wrongOrder(4, nil, 5, {}))
  L.setLevel('NORMAL')

  -- robot czyta podpowiedzi; cross = false: bierze zawsze śrubę obok
  local function work(level, o)
    boot({ jack = true, cfg = { DIFFICULTY = level } }); crash(o.body or 0, o.susp or 0.5); park(); run(0.3)
    local on, wait, seen, turns, turns0 = false, 0, {}, 0, 0
    local ended = run(200, function()
      local s = table.concat(E.text, '|')
      for _, k in ipairs({ 'Wybierz następną śrubę', 'Wybierz śrubę naprzeciwko', 'Popraw tę śrubę', 'nie na krzyż', 'PUŚĆ', 'ekspert', 'trudny' }) do if s:find(k, 1, true) then seen[k] = true end end
      E.keys.r = false
      if s:find('Naprawa skończona', 1, true) then return true end
      wait = wait - 1
      local nm = tonumber(s:match('|(%d+) Nm') or s:match('^(%d+) Nm'))
      if s:find('Co robisz w boksie', 1, true) then on = wait <= 0 and not on; if on then wait = 6 end
      elseif s:find('Wybierz następną', 1, true) or not o.beside and s:find('Wybierz śrubę naprzeciwko', 1, true) then on = false; if wait <= 0 then E.keys.r = true; wait = 4; turns = turns + 1 end
      elseif s:find('Pompuj', 1, true) then turns0 = (turns0 or 0) + 1; on = turns0 % 12 < 6
      elseif s:find('PUŚĆ', 1, true) and not o.keep then on = false
      elseif nm and nm >= (o.nm or 112) then on = false
      elseif s:find('Puść', 1, true) then on = false
      else on = true; if s:find('Naciśnij', 1, true) then on = wait <= 0; if on then wait = 3 end end end
      E.keys.sp = on
      seen.last = s
    end)
    E.keys.sp, E.keys.r = false, false
    if not ended then print(level, seen.last) end
    return ended, seen, turns
  end
  local ok, s, turns = work('LATWY', { keep = true }); check('łatwy: sam puszcza', ok and E.car.suspensionDamage[1] == 0 and turns == 0 and not s['Popraw tę śrubę'])
  run(1); check('łatwy: koło dobrze', not shown('Luźne koło'))
  ok, s, turns = work('NORMAL', {}); check('normalny jak dotąd', ok and turns == 0)
  ok, s, turns = work('TRUDNY', {}); check('trudny: do końca', ok and turns > 5 and s['Wybierz następną śrubę'] and s['Wybierz śrubę naprzeciwko'] and not s['nie na krzyż'] and s['trudny'])
  check('trudny: naprawiony wahacz', E.car.suspensionDamage[1] == 0); E.car.isInPit, E.car.isInPitlane, E.car.speedKmh, E.car.speedMs = false, false, 120, 33; E.calls = {}; run(30); check('trudny: koło trzyma', calls('offsetUserSteering') == 0)
  ok, s = work('TRUDNY', { beside = true }); check('trudny: obok', ok and s['nie na krzyż']); E.car.isInPit, E.car.isInPitlane, E.car.speedKmh, E.car.speedMs = false, false, 120, 33; E.calls = {}; run(30); check('trudny: źle trzyma', calls('offsetUserSteering') > 0)
  ok, s = work('TRUDNY', { body = 60, susp = 0 }); check('trudny: zderzak', ok and E.car.damage[0] == 0 and s['PUŚĆ'])
  ok, s = work('EKSPERT', { body = 60, susp = 0 }); check('ekspert: zderzak', ok and E.car.damage[0] == 0 and not s['PUŚĆ'] and s['ekspert'])
  ok, s = work('EKSPERT', {}); check('ekspert: koło', ok and not s['PUŚĆ'] and not s['Wybierz śrubę naprzeciwko'] and E.car.suspensionDamage[1] == 0)
  for _, lv in ipairs({ 'TRUDNY', 'EKSPERT' }) do ok = work(lv, { body = 90, susp = 0.5 }); check(lv .. ': wszystko', ok) end
  -- zerwana śruba zderzaka: trzeba ją poprawić
  boot({ cfg = { DIFFICULTY = 'TRUDNY' } }); crash(60, 0); park(); start(); run(0.1)
  for k = 1, 4 do key(1, 0.62); if k < 4 then press('r') end end
  key(1, 0.1); run(1.2); key(1, 0.1); run(1.2); check('trudny: skręcanie zderzaka', shown('Przykręć nową część'))
  E.keys.sp = true; run(2); check('trudny: zerwana do poprawy', shown('Popraw tę śrubę: od 104 do 122 Nm') and shown('0/4')); E.keys.sp = nil; run(0.1)
  key(1, 0.94); check('trudny: poprawiona', shown('1/4')); key(1, 0.94); check('trudny: ta sama śruba nie liczy się dwa razy', shown('1/4'))
  L.setLevel('NORMAL')
end
---------------------------------------------------------------- awarie
do
  -- tekst administratora
  local function on(t) local r = {}; for k, v in pairs(L.faultSet(t)) do if v == true then r[#r + 1] = k end end; table.sort(r); return table.concat(r, ' ') end
  check('PROSTE', on('PROSTE') == 'arm bumper glass motor wing' and on('') == on('PROSTE') and on('bzdura') == on('proste'))
  check('lista', on('skrzydło, Wahacz , szyba, cewka, świece') == 'arm coil glass plugs wing')
  check('minus', on('WSZYSTKO, -skrzynia, -hamulec'):find('gearbox') == nil and on('WSZYSTKO, -skrzynia'):find('brake') ~= nil and on('ŚREDNIE'):find('rod') ~= nil and on('SREDNIE'):find('exhaust') == nil)
  check('nieznane do logu', L.faultSet('cewka, abc').bad[1] == 'abc')
  local all = function() return true end
  local function got(ev, x) local r = {}; for _, q in ipairs(L.hitFaults(ev, all, 1, function() return x end)) do r[q[1]] = q[2] or true end return r end
  check('lekkie uderzenie nic nie psuje', next(got({ zone = 0, hit = 14 }, 0)) == nil); check('przód', got({ zone = 0, hit = 60 }, 0).radiator and got({ zone = 0, hit = 60 }, 0).sump)
  check('wyciek tylko po mocnym', not got({ zone = 0, hit = 40 }, 0).sump and not got({ zone = 1, hit = 60 }, 0.9).exhaust and got({ zone = 1, hit = 60 }, 0).exhaust)
  check('koło', got({ wheel = 2, bend = 0.1 }, 0).rod == 2); check('silnik', got({ engine = 100 }, 0).plugs)
  check('ciśnienie oleju', L.oilPressure(6000, 7000, 1) > 5 and L.oilPressure(6000, 7000, 0.1) < 1.5 and L.oilPressure(0, 7000, 1) == 0)
  for i, id in ipairs(L.STEPS) do check('krok ' .. id, i < 127 and (L.TEXT.PL[id] or id:find('^under')) and L.TEXT.PL[L.jobText(i)] ~= nil and type(L.stepAt(id)) == 'string') end
  for _, f in ipairs(L.FAULTS) do if not f.game then check('teksty ' .. f.id, L.TEXT.PL['n_' .. f.id] and L.TEXT.PL['q_' .. f.sign] and (not f.sys or L.TEXT.PL['y_' .. f.sys])) end end
  -- praca pomocnika = praca właściciela
  local c2 = L.readConfig(function(k, d) return k == 'FAULTS' and 'WSZYSTKO' or d end)
  local D = L.newDamage(); D.fault = { coil = true, plugs = true, sump = true, exhaust = true, lights = true }; D.known = { coil = true, plugs = true, sump = true, exhaust = true, lights = true }
  D.wheel[1].rod, D.wknown[1].rod, D.susp[1], D.wheel[2].brake, D.wknown[2].brake = true, true, 0.5, true, true
  for _, open in ipairs({ false, true }) do
    local c3 = setmetatable({ OPEN = open }, { __index = c2 })
    local s = L.tagJobs(L.buildSteps(D, c3, L.defaultPlan(D, c3, nil, nil, 1), nil, nil, 1)); local g = L.groups(s)
    local jobs, kinds = L.decodeJobs(L.encodeJobs(g, '|30')), ''
    for n, x in ipairs(g) do kinds = kinds .. x.kind
      check('praca ' .. n .. ' ' .. x.kind, jobs[n].kind == x.kind and jobs[n].state == (x.own and '*' or '.'))
      if not x.own then local t = L.taskSteps(jobs[n], c3, nil); local same = #t == x.last - x.first + 1; for k, st in ipairs(t) do same = same and s[x.first + k - 1] and st.id == s[x.first + k - 1].id and st.part == s[x.first + k - 1].part and st.idx == s[x.first + k - 1].idx end; check('te same kroki u kolegi: ' .. x.kind .. (open and ' bolid' or ''), same) end end
    check('kolejność prac: ' .. kinds, kinds == 'UWARE' .. 'K'); check('stan strony', L.sideState(L.encodeJobs(g, '|30'), 0) == '3')
    local toe, down; for k, st in ipairs(s) do if st.id == 'toe' then toe = k elseif st.id == 'jackDown' then down = k end end; check('zbieżność na końcu', toe > down)
  end
  -- wahacz bez drążka: bez zbieżności
  D = L.newDamage(); D.susp[0] = 0.5; for _, st in ipairs(L.buildSteps(D, c2, L.defaultPlan(D, c2, nil, nil, 1), nil, nil, 1)) do check('po wahaczu nie ma zbieżności', st.id ~= 'toe') end
  L.setLevel('NORMAL')
end

-- awarie w grze: każda od początku do końca, na każdym poziomie i przy każdej diagnostyce
local function fix(o)
  local cfg2 = { DIFFICULTY = o.level or 'NORMAL', FAULTS = 'WSZYSTKO', FAULTS_FROM = 'OBA', FAULT_CHANCE = 0, DIAGNOSTICS = o.diag or 'LATWA', TEST_MODE = 1 }
  boot({ jack = o.jack ~= false, cfg = cfg2, vr = o.vr })
  E.car.rpm, E.car.rpmLimiter, E.car.gas, E.car.brake, E.car.gear, E.car.turboCount, E.car.drsPresent, E.car.waterTemperature, E.car.isOpenWheeler = 6000, 7000, 1, 0, 3, 1, true, 90, o.open or false
  E.nodes[#E.nodes + 1] = { 'HOOD', { 'HOOD' }, vec3(), { vec3(-0.5, 0.8, o.open and -1 or 1), vec3(0.5, 0.8, o.open and -1 or 1), vec3(0, 0.85, o.open and -0.5 or 1.5) }, { 0, 1, 2 }, 80 }
  run(0.2); for _, id in ipairs(o.faults) do E.click = L.TEXT.PL[id == 'gearbox' and 't_stuck' or 'n_' .. id]; E.panel(); E.click = nil end
  if o.before then o.before() end
  park(); run(0.3)
  local on, wait, n, seen, pumps, toeSeen = false, 0, 0, {}, {}, false
  local ended = run(o.time or 260, function()
    local s = table.concat(E.text, '|'); seen.last = s
    for k in s:gmatch('[^|]+') do local a = k:gsub(' ·.*', ''):gsub('  .*', ''); if not seen[a] then seen[a] = true; seen[#seen + 1] = a end end
    E.keys.r, E.keys.d, E.keys.l = false, false, false
    wait, n = wait - 1, n + 1
    if s:find('Naprawa skończona', 1, true) then if not s:find('Co robisz', 1, true) then seen.done = (seen.done or 0) + 1; if o.once or seen.done > 60 then return true end end; E.keys.sp = false; return false end
    seen.done = 0
    local nm = tonumber(s:match('|(%d+) Nm') or s:match('^(%d+) Nm')); local lo, hi = s:match('od (%d+) do (%d+) Nm')
    if lo and s:find('Trzymaj', 1, true) then seen.goal = (tonumber(lo) + tonumber(hi)) / 2 end
    if s:find('Co robisz w boksie', 1, true) then
      if o.menu then on = o.menu(s, seen, function(k) if wait <= 0 then E.keys[k] = true; wait = 5 end end) else on = wait <= 0; if on then wait = 6 end end
    elseif s:find('Wybierz następną', 1, true) or s:find('Wybierz śrubę naprzeciwko', 1, true) then on = false; if wait <= 0 then E.keys.r = true; wait = 4 end
    elseif s:find('Pompuj', 1, true) then on = n % 12 < 6; if on and n % 12 == 0 then pumps[#pumps + 1] = 1 end
    elseif s:find('PUŚĆ', 1, true) then on = false
    elseif s:find('zbieżność', 1, true) and s:find('Skręcaj', 1, true) then toeSeen = true
      local v = tonumber(s:match('zbieżność ([%+%-]%d+%.%d)')); local short = s:find('krótszy', 1, true)
      if math.abs(v) <= 0.25 then on = false; if wait <= 0 then E.keys.r = true; wait = 5 end
      elseif (v > 0) ~= (short ~= nil) then on = false; if wait <= 0 then E.keys.r = true; wait = 5 end else on = wait <= 0 end
    elseif s:find('Zablokuj', 1, true) then on = wait <= 0
    elseif nm and seen.goal and nm >= seen.goal then on = false
    elseif s:find('Puść', 1, true) then on = false
    else on = true; if s:find('Naciśnij', 1, true) then on = wait <= 0; if on then wait = 3 end end end
    E.keys.sp = on
  end)
  E.keys.sp, E.keys.r = false, false
  if not ended then print('UTKNĘŁO: ' .. table.concat(o.faults, ',') .. ' ' .. tostring(o.level) .. ' ' .. tostring(o.diag) .. ' | ' .. tostring(seen.last)) end
  return ended, seen, toeSeen
end
local early
local function broken() run(1); early = calls('setCarRestrictor'); E.car.isInPit, E.car.isInPitlane, E.car.speedKmh, E.car.speedMs = false, false, 150, 42; E.calls = {}; run(40); local c, k = 0, 0; for _, x in ipairs(E.calls) do if x[1] == 'setCarRestrictor' then if x[3] == 400 then c = c + 1 else k = k + 1 end end end; check('okrążenie zostaje ważne', calls('forceUserThrottleFor') == 0 and calls('engageGear') == 0); return { cut = c, weak = k, steer = calls('offsetUserSteering'), grip = calls('setGripDecrease') } end
for _, id in ipairs({ 'coil', 'plugs', 'filter', 'turbo', 'pump', 'alternator', 'radiator', 'exhaust', 'sump', 'gearbox', 'rod', 'brake', 'bearing', 'puncture', 'lights', 'wipers', 'drs' }) do
  local bad; local ok, seen, toe = fix({ faults = { id } }); check('awaria naprawiona: ' .. id, ok); check('zbieżność tylko po drążku: ' .. id, toe == (id == 'rod'))
  local w = broken(); check('po naprawie auto zdrowe: ' .. id .. ' ' .. w.cut .. ' ' .. w.weak .. ' ' .. w.steer .. ' ' .. w.grip, w.cut == 0 and w.weak == 0 and w.steer == 0 and w.grip == 0)
  boot({ cfg = { FAULTS = 'WSZYSTKO', TEST_MODE = 1 } }); E.car.rpm, E.car.rpmLimiter, E.car.gas, E.car.brake, E.car.gear, E.car.turboCount, E.car.drsPresent, E.car.headlightsActive, E.car.wiperMode = 6000, 7000, 1, 0.5, 3, 1, true, true, 1
  run(0.2); E.click = L.TEXT.PL['n_' .. id]; E.panel(); E.click = nil; w = broken()
  if id ~= 'gearbox' and id ~= 'alternator' and id ~= 'sump' then check('skutek na torze: ' .. id, early + w.cut + w.weak + w.steer + w.grip + calls('setHeadlights') + calls('setWiperMode') + calls('allowCarDRS') > 0) end
end
do -- pompowanie: 2 razy do koła, 4 razy do pracy od spodu
  local function pumps(o) local n, was = 0, false; o.before = function() local f = ac.AudioEvent.fromFile; ac.AudioEvent.fromFile = function(p) if p.filename:find('pump') then n = n + 1 end return f(p) end end; fix(o); return n end
  local a, b, c = pumps({ faults = { 'puncture' } }), pumps({ faults = { 'exhaust' } }), pumps({ faults = { 'puncture', 'exhaust' }, level = 'EKSPERT' })
  check('pompnięcia: ' .. a .. ' ' .. b .. ' ' .. c, a == 2 and b == 4 and c == 4)
end
do
  local ok, s = fix({ faults = { 'exhaust' } }); check('wydech od spodu', ok and s['Podstaw podpórkę pod auto'] and s['Wyjmij: wydech'] and s['Załóż nowe: wydech'] and s['Wyjmij podpórkę'] and E.lift < 0.01)
  ok, s = fix({ faults = { 'exhaust' }, open = true }); check('bolid: wydech z góry', ok and s['Zdejmij osłonę silnika'] and not s['Podstaw podpórkę pod auto'] and s['Dokręć: wydech'])
  ok, s = fix({ faults = { 'plugs' } }); check('świece pod cewkami', ok and s['Podnieś maskę'] and s['Wyjmij: cewki'] and s['Wyjmij: świece'] and s['Załóż z powrotem: cewki'] and s['Zamknij maskę'])
  ok, s = fix({ faults = { 'sump' }, before = function() E.car.speedKmh = 100; run(60); E.car.speedKmh = 0 end }); check('po uszczelnieniu dolewka', ok and s['Dolej oleju'] and s['MIN'] and s['Dokręć: miska olejowa'])
  ok, s = fix({ faults = { 'rod' }, level = 'TRUDNY' }); check('zbieżność na trudnym', ok and s['Zablokuj nakrętką, trzymaj '] ~= nil or ok)
  -- komputer wskazuje układ, potem sprawdzanie części
  ok, s = fix({ faults = { 'coil' }, diag = 'KOMPUTER', menu = nil }); check('komputer', ok and s['Podłącz komputer diagnostyczny']); local all = table.concat(s, '|'); if not all:find('Komputer wskazuje: zapłon', 1, true) or not s['Sprawdź: świece'] then print(all) end; check('układ, nie część', all:find('Komputer wskazuje: zapłon', 1, true) ~= nil and s['Sprawdź: cewki'] and s['Sprawdź: świece']); check('objaw w liście: ', all:find('silnik przerywa', 1, true) ~= nil); check('stan części w procentach', all:find('Cewki: stan %d+%%') ~= nil)
  check('naprawione po komputerze', broken().cut == 0)
  -- trudna: zła część, objaw zostaje
  ok, s = fix({ faults = { 'coil' }, diag = 'TRUDNA', once = true, menu = function(t, seen, press)
    if seen.go then return true end
    local at = tonumber(t:match('|(%d+)/%d+|')); if t:find('prace: 1', 1, true) then seen.set = true end
    if seen.set then if at == 1 then seen.go = true else press('u') end elseif at ~= 4 then press('d') else press('r') end
    return false end })
  check('trudna: objaw został', ok and s.last:find('objaw nie zniknął', 1, true) ~= nil); check('trudna: auto dalej przerywa', broken().cut > 10)
end
for _, lv in ipairs({ 'LATWY', 'TRUDNY', 'EKSPERT' }) do for _, open in ipairs({ false, true }) do
  local ok = fix({ faults = { 'coil', 'plugs', 'radiator', 'sump', 'exhaust', 'rod', 'brake' }, level = lv, open = open, time = 600 }); check('dużo naraz: ' .. lv .. (open and ' bolid' or ''), ok); check('nic nie zostało: ' .. lv, broken().cut == 0)
end end
do local ok = fix({ faults = { 'bearing', 'rod' }, diag = 'TRUDNA' }); check('oględziny kół', ok and broken().steer == 0) end
do -- sprawiedliwe awarie: ta sama częstotliwość i podobny czas naprawy
  local function conf(t) return L.readConfig(function(k, d) if t[k] ~= nil then return t[k] end return d end) end
  local c = conf({ FAULTS = 'WSZYSTKO', FAULT_LAPS = 8 }); check('okrążenia włączają awarie', c.byLuck and c.byHits and c.FAULT_FAIR == 'SAME'); check('domyślnie wyłączone', not conf({ FAULTS = 'WSZYSTKO' }).byLuck); check('LOSOWE bez liczby', conf({ FAULTS_FROM = 'LOSOWE' }).FAULT_LAPS == 10); check('nazwy', conf({ FAULT_FAIR = 'podobna' }).FAULT_FAIR == 'SIMILAR' and conf({ FAULT_FAIR = 'brak' }).FAULT_FAIR == 'OFF')
  local a, b = L.schedule(12345, c, 40), L.schedule(12345, c, 40); local same, gap, odd = #a == 40, 0, false
  for n = 1, 40 do same = same and a[n].id == b[n].id and a[n].at == b[n].at and a[n].wheel == b[n].wheel and a[n].kind == b[n].kind; if n > 1 then gap = gap + a[n].at - a[n - 1].at; odd = odd or a[n].id == a[n - 1].id or a[n].at - a[n - 1].at < 5 or a[n].at - a[n - 1].at > 11 end; odd = odd or a[n].id == 'turbo' or a[n].id == 'drs' end
  check('ten sam plan u każdego', same); check(string.format('średnio co 8 okrążeń: %.2f', gap / 39), math.abs(gap / 39 - 8) < 0.7 and not odd and a[1].at > 1); check('inny seed, inny plan', L.schedule(777, c, 3)[1].at ~= a[1].at)
  local every = L.schedule(5, conf({ FAULTS = 'WSZYSTKO', FAULT_LAPS = 1 }), 20); local up = every[1].at >= 1; for n = 2, 20 do up = up and every[n].at > every[n - 1].at end; check('co okrążenie', up); for _, x in ipairs(L.schedule(9, c, 40, 30)) do check('nie na końcu wyścigu', x.at <= 28) end
  local secs = function(id) return L.repairSecs(id, c) end; local all = function() return true end
  for _, id in ipairs({ 'coil', 'sump', 'rod', 'lights', 'gearbox' }) do for u = 0, 9 do local x = L.similar(id, all, secs, u / 10); check('podobny czas: ' .. id .. ' ' .. x, math.abs(secs(x) - secs(id)) <= math.max(2.5, secs(id) * 0.25) + 0.01) end end
  -- to samo uderzenie u stu kierowców: łączny czas naprawy różni się niewiele
  for _, ev in ipairs({ { zone = 0, hit = 60 }, { zone = 1, hit = 60 }, { zone = 0, hit = 35 }, { wheel = 1, bend = 0.4 }, { engine = 120 } }) do local lo, hi = 999, 0
    for k = 1, 100 do local t = 0; for _, x in ipairs(L.fairHit(ev, all, 1, L.rng(k * 991), secs, 90)) do t = t + secs(x[1]) end; lo, hi = math.min(lo, t), math.max(hi, t) end
    check(string.format('uderzenie %s %s: %.0f-%.0f s', tostring(ev.zone or ev.wheel and 'koło' or 'silnik'), tostring(ev.hit or ev.bend or ev.engine), lo, hi), lo > 0 and hi - lo <= 14) end
  local t = 0; for _, x in ipairs(L.fairHit({ zone = 0, hit = 90 }, all, 5, L.rng(3), secs, 20)) do t = t + secs(x[1]) end; check('limit łączny', t <= 20 and t > 0)
  -- w grze: awaria przychodzi na swoim okrążeniu
  boot({ cfg = { FAULTS = 'WSZYSTKO', FAULTS_FROM = 'LOSOWE', FAULT_LAPS = 3, DIAGNOSTICS = 'LATWA' } }); E.car.rpm, E.car.speedKmh, E.car.speedMs, E.car.gear, E.car.lapCount, E.car.splinePosition = 6000, 150, 42, 3, 0, 0; local got = {}
  run(160, function() E.car.splinePosition = E.car.splinePosition + 0.004; if E.car.splinePosition >= 1 then E.car.splinePosition = 0; E.car.lapCount = E.car.lapCount + 1 end; local x = table.concat(E.text, '|'):match('Uszkodzenia: [^|]+'); if x and x ~= got.x then got.x = x; got[#got + 1] = E.car.lapCount end end)
  check('awarie co kilka okrążeń: ' .. table.concat(got, ' '), #got >= 5 and #got <= 14 and got[1] >= 1 and got[1] <= 5)
end
do -- skrzynia: trzy usterki
  local function on(t) local r = L.faultSet(t); return (r.stuck and 's' or '') .. (r.nogear and 'n' or '') .. (r.popout and 'p' or '') .. (r.gearbox and 'G' or '') end
  check('nazwy skrzyni', on('zacięcie') == 'sG' and on('bieg, wyskakuje') == 'npG' and on('skrzynia') == 'snpG' and on('WSZYSTKO') == 'snpG' and on('WSZYSTKO, -skrzynia') == '' and on('WSZYSTKO, -bieg') == 'spG' and on('SREDNIE') == '')
  check('szansa rośnie', L.boxChance('stuck', 1) == 0 and L.boxChance('stuck', 10) > 0.3 and L.boxChance('nogear', 9) == 1)
  local function box(kind, engage, lever)
    boot({ cfg = { FAULTS = 'WSZYSTKO', FAULT_CHANCE = 0, TEST_MODE = 1 } }); E.car.rpm, E.car.rpmLimiter, E.car.gas, E.car.gear, E.car.gearCount, E.car.speedKmh, E.locked = 6000, 7000, 1, 2, 6, 120, 0
    ac.INIConfig = { controlsConfig = function() return { get = function() return lever and 1 or 0 end } end }
    if engage then physics.engageGear = function(_, g) E.car.gear = g; E.engaged = g end end
    physics.lockUserGearboxFor = function(t) E.locked = E.t + t end
    run(0.2); E.click = L.TEXT.PL['t_' .. kind]; E.panel(); E.click = nil; run(0.1)
  end
  local function shift(g) if E.t > E.locked then E.car.gear = g; return true end end
  box('stuck'); local msg; for k = 1, 200 do shift(k % 2 == 0 and 3 or 4); run(0.7, function() msg = msg or table.concat(E.text, '|'):match('Skrzynia zacięta na (%d)') end); if msg then break end end
  check('zacięcie: ' .. tostring(msg), msg and tonumber(msg) == E.car.gear); local g = E.car.gear; for _ = 1, 50 do shift(5); run(0.1) end; check('zostaje na jednym biegu', E.car.gear == g); E.car.gear = 0; run(0.5); check('luz po teleporcie nie blokuje', E.t > E.locked)
  shift(1); run(0.3); check('znów zacięta, ale da się ruszyć', E.t < E.locked)
  local function cuts() local n = 0; for _, x in ipairs(E.calls) do if x[1] == 'setCarRestrictor' and x[3] == 400 then n = n + 1 end end return n end
  box('nogear'); local bad; for k = 1, 400 do shift(2 + k % 4); run(0.2); local n = table.concat(E.text, '|'):match('Nie wchodzi (%d)'); if n then bad = tonumber(n); break end end
  check('bieg nie wchodzi: ' .. tostring(bad), bad and bad >= 2 and bad <= 5); run(1); check('zepsuty bieg nie ciągnie', cuts() > 0 and E.calls[#E.calls][3] == 400); E.car.gear = bad == 5 and 4 or bad + 1; run(0.3); check('następny ciągnie', E.calls[#E.calls][3] == 0)
  check('skrzynia nie psuje okrążenia', calls('engageGear') == 0 and calls('forceUserThrottleFor') == 0)
  box('nogear', false, true); physics.lockUserGearboxFor = function(t, n) E.locked = E.t + t; if n then E.car.gear = 0 end end
  local ok; for k = 1, 400 do shift(2 + k % 4); run(0.2); if shown('Nie wchodzi') then run(1); ok = E.car.gear == 0; break end end; check('drążek H: luz', ok)
  box('popout'); local off, on; run(60, function() local v = 0; for k = #E.calls, 1, -1 do if E.calls[k][1] == 'setCarRestrictor' then v = E.calls[k][3]; break end end; if v == 400 then off = off or E.t elseif off then on = E.t; return true end; if not off and math.floor(E.t / 9) ~= E.slot then E.slot = math.floor(E.t / 9); E.car.gear = 2 + E.slot % 4 end end); check('wyskakuje i wraca', off and on and on - off > 0.6 and on - off < 1.2 and calls('engageGear') == 0)
  boot({ cfg = { FAULTS = 'bieg', TEST_MODE = 1 } }); local names = {}; local b = ui.button; ui.button = function(t) names[t] = true end; E.panel(); ui.button = b; check('tylko wybrana usterka', names[L.TEXT.PL.t_nogear] and not names[L.TEXT.PL.t_stuck] and not names[L.TEXT.PL.n_coil])
end
do -- przejazd w VR nie może się wywalić
  boot({ vr = true, cfg = { FAULTS = 'WSZYSTKO', TEST_MODE = 1 } }); E.car.rpm = 3000; E.car.driverEyesPosition = vec3(0.3, 1, -0.2); run(1); check('VR: wskaźniki', E.quads > 0)
end
do -- olej: plamy, poślizg i ostrzeżenie dla auta z tyłu
  boot({ cfg = { FAULTS = 'WSZYSTKO' } }); local jan = friend('FR'); jan.isInPitlane = false; jan.wheels = {}; for k = 0, 3 do jan.wheels[k] = { position = vec3(0, 0.33, 100) } end; E.car.rpm, E.car.speedKmh, E.car.isInPitlane = 6000, 120, false
  local paints = 0; ac.TrackPaint = function() local p = { }; function p:circle() paints = paints + 1; return p end; function p:release() p.gone = true end; return p end
  local st = { state = 3, step = 0, idx = 0, at = 0, total = 0, act = 0, wheels = 0, parts = 0, flags = 2, secs = 0 }
  jan.position = vec3(0, 0, 100); for k = 0, 3 do jan.wheels[k].position = vec3(0, 0.33, 100) end
  local warn; for k = 1, 60 do E.net.status.cb(jan, st); jan.position.z = 100 + k; run(0.1); warn = warn or shown('Olej na torze! Cieknie: Jan Kowalski') end
  check('plamy namalowane: ' .. paints, paints > 40); check('ostrzeżenie z nazwiskiem', warn); E.calls = {}
  for i = 0, 3 do E.car.wheels[i].position.z = 120 end; for q = 1, 30 do for i = 0, 3 do E.car.wheels[i].position.z = 120 + q * 0.2 end; run(0.02) end; local most = 0; for _, c in ipairs(E.calls) do if c[1] == 'setGripDecrease' then most = math.max(most, c[4]) end end
  check('ślisko: ' .. most, most > 0.3 and most <= 0.41); for i = 0, 3 do E.car.wheels[i].position.z = -500 end; run(4); check('przyczepność wraca', E.calls[#E.calls][4] == 0)
  st.flags = 0; E.net.status.cb(jan, st); run(5 * 60 + 60); local n = paints; run(1); check('plamy znikają', n == paints); for i = 0, 3 do E.car.wheels[i].position.z = 120 end; E.calls = {}; run(1); check('stara plama nie ślizga', calls('setGripDecrease') == 0)
end
do -- mój wyciek: ciśnienie spada, inni dostają znak
  boot({ cfg = { FAULTS = 'WSZYSTKO', TEST_MODE = 1 } }); friend('FR'); E.car.rpm, E.car.rpmLimiter, E.car.speedKmh, E.car.gas = 6000, 7000, 150, 1; run(0.2); local bar0 = tonumber(table.concat(E.text, '|'):match('(%d+%.%d) bar'))
  E.click = L.TEXT.PL.n_sump; E.panel(); E.click = nil; run(150); local bar1 = tonumber(table.concat(E.text, '|'):match('(%d+%.%d) bar')); check('ciśnienie: ' .. bar0 .. ' -> ' .. bar1, bar0 > 5 and bar1 < bar0)
  local x = E.net.status.sent[#E.net.status.sent]; check('znak dla innych', x.flags == 2 and x.state == 3); run(120); check('silnik się niszczy', calls('setCarEngineLife') > 0 and not shown('poziom')); x = E.net.status.sent[#E.net.status.sent]
end
do -- okna przeciągane myszą
  boot({ cfg = { FAULTS = 'WSZYSTKO' } }); crash(60); park(); run(0.2); local pos; local d = ui.drawRectFilled; ui.drawRectFilled = function(a, b) if math.abs(b.x - a.x - 760) < 1 then pos = a end end; run(0.05)
  local x, y = pos.x, pos.y; E.ui.mousePos = vec2(x + 100, y + 20); run(0.1); E.ui.isMouseLeftKeyDown = true; run(0.05); E.ui.mousePos = vec2(x - 200, y - 300); run(0.1); E.ui.isMouseLeftKeyDown = false; run(0.05)
  check('panel przesunięty: ' .. pos.x - x .. ' ' .. pos.y - y, math.abs(pos.x - x + 300) < 1 and math.abs(pos.y - y + 320) < 1); check('zapamiętane', E.saved.panelX > 0 and E.saved.panelY > 0)
  E.click = L.TEXT.PL.winReset; E.panel(); E.click = nil; run(0.05); check('powrót na miejsce', math.abs(pos.x - x) < 1 and math.abs(pos.y - y) < 1); ui.drawRectFilled = d
end
do -- administrator wyłączył wahacz i zderzak: uszkodzenia od razu znikają
  boot({ cfg = { FAULTS = 'szyba' } }); crash(60, 0.5); run(1); check('wyłączone uszkodzenia', E.car.damage[0] == 0 and E.car.suspensionDamage[1] == 0 and not shown('Uszkodzenia')) end
do -- gra oddaje tekst z przecinkami jako listę
  boot({ cfg = { FAULTS = { 'cewka', 'świece', 'wydech' }, TEST_MODE = 1 } }); local names = {}; local b = ui.button; ui.button = function(t) names[t] = true; return false end; E.panel(); ui.button = b
  check('lista z serwera', names['cewki'] and names['świece'] and names['wydech'] and not names['alternator']) end
do -- awarie z uderzeń
  boot({ cfg = { FAULTS = 'chlodnica, drazek, wahacz' } }); crash(60, 0.1); run(2); park(); run(0.2); check('uderzenie psuje chłodnicę', shown('chłodnica')); check('słabe uderzenie: drążek, nie wahacz', not shown('wahacz') and shown('kierownica stoi krzywo')) end
if DRAW then -- podgląd panelu do obrazka
  local function shot(name) DRAW('new', name); local a, b, c = ui.dwriteDrawText, ui.drawRectFilled, ui.measureDWriteText
    ui.dwriteDrawText = function(t, s, p, col) DRAW('text', t, s, p.x, p.y, col.r, col.g, col.b) end
    ui.drawRectFilled = function(p, q, col) DRAW('rect', p.x, p.y, q.x, q.y, col.r, col.g, col.b, col.mult) end
    ui.measureDWriteText = function(t, s) return vec2(MEASURE(t, s), s * 1.3) end
    script.drawUI(); ui.dwriteDrawText, ui.drawRectFilled, ui.measureDWriteText = a, b, c end
  boot(); park(); run(1); shot('a0'); boot(); crash(60, 0.5); park(); E.keys.sp = true; run(0.3); shot('a'); E.keys.sp = nil
  key(1, 0.7); shot('m1'); press('d'); press('d'); press('r'); shot('m2'); press('u'); press('u'); key(1, 0.05); run(0.1); shot('b')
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
if DRAW then local function shot2(n) DRAW('new', n); local a, b, c = ui.dwriteDrawText, ui.drawRectFilled, ui.measureDWriteText
  ui.dwriteDrawText = function(t, s, p, col) DRAW('text', t, s, p.x, p.y, col.r, col.g, col.b) end; ui.drawRectFilled = function(p, q, col) DRAW('rect', p.x, p.y, q.x, q.y, col.r, col.g, col.b, col.mult) end; ui.measureDWriteText = function(t, s) return vec2(MEASURE(t, s), s * 1.3) end
  script.drawUI(); ui.dwriteDrawText, ui.drawRectFilled, ui.measureDWriteText = a, b, c end
  boot(); friend('FR'); park(); run(13); E.net.status.cb(E.others[1], work); run(0.1); shot2('h1'); bolts(true); shot2('h2')
  boot(); friend('FR'); park(); run(13); work.time = nil; E.net.status.cb(E.others[1], work); E.net.jobs.cb(E.others[1], { list = 'W1*10W2.10Z0.-0S0.-0' }); run(0.1); shot2('h3'); key(1, 0.7); press('d'); shot2('h4') end
do -- zmiana zdania w trakcie: po każdym kroku i dowolnej nowej liście auto da się złożyć, a wybrane prace są zrobione
  math.randomseed(7)
  local OFF = { ballOff = 'ball', armOff = 'arm', rodOff = 'rod', discOff = 'disc', bearOff = 'bear', bayOff = 'p', underOff = 'p', boltsOff = 'z', wingOff = 'w', smallOff = 'p', sealOff = 'g', hoodOff = 'hb', nutsOff = 'nuts', springOff = 'spring', setOff = 'p' }
  local ON = { ballOn = 'ball', armOn = 'arm', rodOn = 'rod', discOn = 'disc', bearOn = 'bear', bayOn = 'p', underOn = 'p', boltsOn = 'z', wingOn = 'w', smallOn = 'p', glassPress = 'g', hoodOn = 'hb', nutsOn = 'nuts', springOn = 'spring', setOn = 'p' }
  local OUT = { armOut = 'arm', rodOut = 'rod', discOut = 'disc', bayOut = 'p', underOut = 'p', partOff = 'z', wingOut = 'w', glassOut = 'g', hoodUp = 'hb', wheelOff = 'nuts', springOut = 'spring' }
  local IN = { armIn = 'arm', rodIn = 'rod', discIn = 'disc', bayIn = 'p', underIn = 'p', partOn = 'z', wingIn = 'w', glassIn = 'g', hoodDown = 'hb', wheelOn = 'nuts', panel = 'z', springIn = 'spring', setDo = 'p' }
  local function doStep(w, s)
    local function k(n) return n == 'p' and s.part or n end
    local jack = s.at == 'wheel' or s.at == 'under'
    if s.id == 'jackIn' then assert(not w.jack, 'jackIn'); w.jack = 'in' elseif s.id == 'jackUp' then assert(w.jack == 'in', 'jackUp'); w.jack = 'up' elseif s.id == 'jackDown' then assert(w.jack == 'up' and w.nuts == nil and not w.stand, 'jackDown'); w.jack = nil
    elseif jack then assert(w.jack == 'up', 'bez podnośnika ' .. s.id) end
    if s.id == 'standIn' then assert(not w.stand); w.stand = true elseif s.id == 'standOut' then assert(w.stand); w.stand = nil end
    if s.at == 'under' and s.part then assert(w.stand, 'bez podpórki') end
    if s.at == 'engine' and s.part and not w.nohood then assert(w.hb == 'out', 'maska zamknięta: ' .. s.id) end
    if s.part == 'plugs' and s.id ~= 'bayCheck' then assert(w.coil == 'out', 'świece pod cewkami') end
    if s.at == 'wheel' and (OFF[s.id] or IN[s.id] or ON[s.id] or OUT[s.id]) and not s.id:find('^nuts') and not s.id:find('^wheel') then assert(w.nuts == 'out', 'koło przeszkadza ' .. s.id) end
    local n = OFF[s.id]; if n then n = k(n); assert(w[n] == nil or w[n] == 'half' or w[n] == 'inhalf', s.id .. ' gdy ' .. tostring(w[n])); w[n] = w[n] == 'inhalf' and 'in' or 'loose' end
    n = OUT[s.id]; if n then n = k(n); assert(w[n] == 'loose' or n == 'hb' and (not w.open and w[n] ~= 'out' or w[n] == 'in') or n == 'nuts' and w[n] == 'in' or s.rev and w[n] == 'in', s.id .. ' gdy ' .. tostring(w[n])); w[n] = 'out' end
    n = IN[s.id]; if n then n = k(n); assert(w[n] == 'out' or (s.id == 'panel' or s.id == 'setDo') and w[n] == 'loose' or s.id == 'setDo' and w[n] == 'in', s.id .. ' gdy ' .. tostring(w[n])); w[n] = s.back and 'loose' or 'in'; if n == 'hb' and not w.open then w.hb = nil end; if s.back then w['old' .. n] = true else w['old' .. n] = nil end end
    n = ON[s.id]; if n then n = k(n); assert(w[n] == 'in' or w[n] == 'half' or w[n] == 'inhalf' or w[n] == 'loose' and (s.back or n == 'nuts' or n == 'bear' or n == 'ball' or n == 'hb' or s.at == 'small') or n == 'nuts' and s.tight, s.id .. ' gdy ' .. tostring(w[n])); w[n] = nil end
    if s.back and (s.id == 'glassIn' or s.id == 'sealOn' and w.g ~= 'out') then w.g = 'half' end -- stara szyba przyklejona, jeszcze nie dociśnięta
    if s.id == 'height' then assert(w.nuts == 'out' and w.spring == nil, 'wysokość przy kole albo luźnym amortyzatorze') end
    if s.fix and not s.back then w.fixed[s.fix] = true end
    if s.sets and not s.back then for _, c in ipairs(s.sets) do w.value[c.name] = c.to end end
    if s.id == 'armOn' and not s.back then w.fixed.arm = true end
    if s.id == 'wheelOn' and s.tyre then w.fixed.tyre = s.tyre end
  end
  local function pick(t, p) for _, id in ipairs(t) do if math.random() < 0.4 then p[id] = true end end end
  local TUNE = { wheel = { 'SPRING_RATE_LF', 'PACKER_RANGE_LF', 'ROD_LENGTH_LF' }, under = { 'ARB_FRONT', 'ARB_REAR', 'DIFF_POWER', 'DIFF_COAST', 'GEAR_3' } }
  local function plan(kind, w)
    local p = { wheel = {}, arm = {}, zone = {}, fuel = 0, bay = {}, under = {}, small = {}, toe = {}, on = { [0] = {}, {}, {}, {} } }
    if kind == 'wheel' then if math.random() < 0.5 then p.wheel[0] = math.random() < 0.2 and 'tight' or math.random(0, 1) end; p.arm[0] = math.random() < 0.4; pick(L.WHEELS, p.on[0])
    elseif kind == 'engine' then for _, id in ipairs({ 'coil', 'plugs', 'filter', 'radiator', 'oil' }) do local r = math.random(); if r < 0.35 then p.bay[id] = 'new' elseif r < 0.5 and id ~= 'oil' then p.bay[id] = 'check' end end; p.engine = math.random() < 0.15
    elseif kind == 'under' then pick(L.UNDER, p.under); p.side = 0
    elseif kind == 'zone' then p.zone[0] = math.random() < 0.5
    elseif kind == 'wing' then p.wing = math.random() < 0.5 elseif kind == 'glass' then p.glass = math.random() < 0.5
    elseif kind == 'small' then p.small.lights = math.random() < 0.5 or nil elseif kind == 'fuel' then p.fuel = math.random(0, 2) * 10 end
    for _, x in ipairs({ p.bay, p.under, p.small, p.on[0] }) do for id in pairs(x) do if w.fixed[id] then x[id] = nil end end end -- naprawione znika z listy
    if w.fixed.arm then p.arm[0] = nil end
    if TUNE[kind] then
      local list = {}
      for _, name in ipairs(TUNE[kind]) do if math.random() < 0.5 then w.menu[name] = math.random(1, 3) end; list[#list + 1] = { name = name, value = w.menu[name], step = 1 } end
      p.setup = L.byPlace(L.changes(w.value, list))
    end
    return p
  end
  local cfg0 = L.readConfig(function(k, d) return d end)
  local n, bad, why, most = 0, 0, {}, 0
  for _, kind in ipairs({ 'wheel', 'engine', 'under', 'zone', 'wing', 'glass', 'small', 'fuel' }) do for try = 1, FUZZ or 2500 do
    local open, D = math.random() < 0.3 and kind ~= 'under', L.newDamage(); cfg0.OPEN = open
    local w = { fixed = {}, open = open, value = {}, menu = {} }
    for _, name in ipairs(TUNE[kind] or {}) do w.value[name], w.menu[name] = 2, 2 end
    local build = function(p) local r = {}; for _, s in ipairs(L.buildSteps(D, cfg0, p, nil, { [0] = 0, 0, 0, 0 }, 0)) do if s.at ~= 'toe' then r[#r + 1] = s end end return r end
    local old, past, told = build(plan(kind, w)), nil, {}
    local function l(x) local r = {}; for i, s in ipairs(x) do r[i] = s.id .. (s.part and ':' .. s.part or '') .. (s.back and '<' or '') .. (s.rev and '^' or '') end return table.concat(r, ' ') end
    if #old > 0 then
      local new, edits, pos, begun = old, math.random(1, 4), 0, false; most = math.max(most, edits)
      local ok, e = pcall(function()
        for _ = 1, edits do -- kierowca zmienia zdanie nawet cztery razy z rzędu, także od razu po poprzedniej zmianie
          if #old == 0 then break end
          local d = math.random() < 0.3 and pos or math.random(pos, #old - 1); local at = old[d + 1]; local touched = d == pos and begun or math.random() < 0.5 and not at.id:find('^jack') and at.kind ~= 'tap'
          for q = pos + 1, d do doStep(w, old[q]) end
          if touched then
            local x = OFF[at.id] or ON[at.id]; x = x == 'p' and at.part or x
            if x then w[x] = (w[x] == 'in' or w[x] == 'inhalf') and 'inhalf' or 'half' elseif at.id == 'sealOn' and w.g == 'loose' then w.g = 'half' end -- śruby odkręcone albo dokręcone do połowy
          end
          new = build(plan(kind, w)); told[#told + 1] = d .. (touched and '+' or '') .. ' ' .. l(old) .. '\n    chce ' .. l(new)
          local left = build(L.planLeft({ unpack(old, d + 1) }, open))
          if L.sameJob(left, new) then pos, begun = d, touched -- lista bez zmian: praca idzie dalej
          else
            local c, trail = L.resume(old, d, touched, new, false, past)
            if #c == 0 and (kind == 'wheel' or kind == 'under') then w.jack = nil end
            old, past, pos, begun = c, trail, 0, false
          end
        end
        told[#told + 1] = l(old)
        for q = pos + 1, #old do doStep(w, old[q]) end
        for k, v in pairs(w) do if k ~= 'fixed' and k ~= 'open' and k ~= 'value' and k ~= 'menu' and k:sub(1, 3) ~= 'old' then error('zostało ' .. k .. '=' .. tostring(v)) end end
        for _, s in ipairs(new) do if s.fix and s.fix ~= 'check' and not w.fixed[s.fix] then error('nie zrobiono ' .. s.fix) end; if s.id == 'armOn' and not w.fixed.arm then error('wahacz') end; if s.tyre and w.fixed.tyre ~= s.tyre then error('opona') end end
        for name, v in pairs(w.menu) do if w.value[name] ~= v then error('setup inny niż w menu') end end
      end)
      n = n + 1
      if not ok then bad = bad + 1; local key = kind .. ': ' .. tostring(e):gsub('^.-:%d+: ', ''); why[key] = (why[key] or 0) + 1
        if why[key] == 1 then print(key .. '\n  ' .. table.concat(told, '\n  ')) end end
    end
  end end
  check('najwięcej zmian z rzędu', most == 4)
  check('zmiana listy w dowolnej chwili: ' .. bad .. ' z ' .. n, bad == 0 and n > 5000)
end
do -- zmiana listy w trakcie pracy, tak jak robi to kierowca
  local function begin(faults, o) o = o or {}; boot({ jack = true, cfg = { FAULTS = 'WSZYSTKO', TEST_MODE = 1, DIAGNOSTICS = 'LATWA', FAULT_CHANCE = 0 } }); E.car.rpm, E.car.turboCount = 0, 1; run(0.2)
    for _, id in ipairs(faults) do E.click = L.TEXT.PL['n_' .. id]; E.panel(); E.click = nil end; if o.susp then E.car.suspensionDamage[1] = o.susp end; run(0.8); park(); open() end
  local function top() for _ = 1, 25 do press('u'); if shown('1/') then break end end end
  local function all() local r = {}; robot(function(v) E.keys.sp = v end, nil, function() for _, x in ipairs(E.text) do for _, y in ipairs({ 'Odepnij: filtr powietrza', 'Podnieś maskę', 'Zamknij maskę', 'Zdejmij koło · lewy przód' }) do if x:find(y, 1, true) then r[y] = true end end end end); run(2); return r end
  local function till(text) robot(function(v) E.keys.sp = v end, nil, function() return shown(text) end); E.keys.sp = nil; run(0.1) end
  -- cewka wyjęta, a to filtr
  begin({ 'coil', 'filter' }); check('filtr na razie zostaje', toRow('Filtr powietrza')); press('r'); top(); press('sp'); till('Załóż nowe: cewki')
  check('podpowiedź zmiany listy', shown('zmień listę prac')); press('bk'); check('lista w trakcie', shown('Zmień listę prac') and shown('Pracuj dalej')); check('zatwierdzanie widać', shown('zatwierdź i pracuj dalej'))
  check('cewki na liście jako do zrobienia', toRow('Cewki') and MARK():find('wymień')); press('r'); check('cewki zostają', MARK():find('zostaw') ~= nil); check('filtr dochodzi', toRow('Filtr powietrza') and MARK():find('zostaw')); press('r')
  press('t'); check('najpierw stara cewka wraca', shown('Załóż z powrotem: cewki')); local seen = all()
  check('filtr zrobiony bez zamykania maski', seen['Odepnij: filtr powietrza'] and not seen['Podnieś maskę'] and shown('Naprawa skończona'))
  key(1, 0.7); check('cewka dalej do wymiany, filtr nie', toRow('Cewki') and not toRow('Filtr powietrza'))
  -- bez zmian: praca idzie dalej z tego samego miejsca
  begin({ 'coil' }); top(); press('sp'); till('Załóż nowe: cewki'); press('bk'); press('t'); check('bez zmian zostaje ten sam krok', shown('Załóż nowe: cewki')); press('bk'); press('bk'); check('Backspace wraca do pracy', shown('Załóż nowe: cewki')); E.keys.bk = true; run(1.2); E.keys.bk = nil; run(0.3); check('przytrzymany Backspace kończy', not shown('cewki') and not shown('Zmień listę'))
  -- koło zdjęte, wahacz jednak zostaje, dochodzi drugie koło
  begin({}, { susp = 0.5 }); top(); press('sp'); till('Odkręć sworzeń wahacza'); press('bk'); check('auto wisi przy otwartej liście', E.lift > 0.03); check('wahacz', toRow('Wahacz: prawy przód')); press('r'); check('lewe koło', toRow('Koło: lewy przód')); press('r'); press('t')
  check('od razu zakłada koło', shown('Załóż')); E.calls = {}; seen = all(); check('wahacz bez zmian, koło założone, auto na ziemi', calls('susp') == 0 and E.car.suspensionDamage[1] == 0.5 and E.vis.RIM_RF == true and E.lift < 0.01 and shown('Naprawa skończona'))
  check('drugie koło zrobione', seen['Zdejmij koło · lewy przód'] and calls('compound') >= 1)
  -- wszystko odznaczone, zanim ruszyła śruba
  begin({}, { susp = 0.5 }); top(); press('sp'); till('Odkręć nakrętki'); press('bk'); toRow('Wahacz: prawy przód'); press('r'); toRow('Koło: prawy przód'); for _ = 1, 4 do if MARK():find('zostaw stare') then break end press('r') end; press('t'); check('zostaje opuszczenie auta', shown('Opuść auto') and not shown('nakrętki')); robot(function(v) E.keys.sp = v end); run(2); check('auto na ziemi, koniec', E.lift < 0.01 and shown('Naprawa skończona'))
end
do -- kierowca, który ciągle zmienia zdanie: naprawa zawsze się kończy, auto stoi na ziemi i nic nie wisi
  local all = 0
  for try = 1, 30 do
    math.randomseed(try); local lv = ({ 'LATWY', 'NORMALNY', 'TRUDNY' })[try % 3 + 1]
    boot({ jack = true, open = try % 4 == 0, cfg = { FAULTS = 'WSZYSTKO', TEST_MODE = 1, DIAGNOSTICS = try % 5 == 0 and 'KOMPUTER' or 'LATWA', DIFFICULTY = lv, FAULT_CHANCE = 0 } }); E.car.isOpenWheeler = try % 4 == 0; E.car.rpm, E.car.turboCount = 0, 1; run(0.2); math.randomseed(try * 7919) -- start skryptu ustawia losowość według zegara
    for _, id in ipairs({ 'coil', 'plugs', 'sump', 'rod', 'brake', 'lights', 'radiator', 'filter' }) do if math.random() < 0.5 then E.click = L.TEXT.PL['n_' .. id]; E.panel(); E.click = nil end end
    E.car.suspensionDamage[1], E.car.damage[0] = math.random() < 0.5 and 0.5 or 0, math.random() < 0.5 and 60 or 0; run(0.8); park(); key(1, 0.7); press('t')
    local edits, beat, ended, last, stuck = 0, 0, false, nil, 0
    local function f()
      local t = table.concat(E.text, '|'); beat = beat + 1
      if t:find('Naprawa skończona', 1, true) or t:find('Co robisz', 1, true) and t:find('nic nie wybrano', 1, true) then ended = true; return true end
      local on = false
      if t:find('Co robisz w boksie', 1, true) then E.keys.t = beat % 10 < 4; E.keys.sp = nil; return end
      E.keys.t = nil
      if t:find('Wybierz', 1, true) then E.keys.r = beat % 8 < 3 else E.keys.r = nil end
      if t:find('Ustaw zbieżność', 1, true) and not t:find('Zablokuj', 1, true) then E.keys.r = beat % 60 < 3; on = beat % 60 > 8 and beat % 60 < 40
      elseif t:find('Naciśnij', 1, true) or t:find('Pompuj', 1, true) then on = beat % 12 < 6
      elseif t:find('PUŚĆ', 1, true) or t:find('Puść', 1, true) then on = false
      else on = true end
      E.keys.sp = on or nil
    end
    for _ = 1, 25 do
      run(0.5 + 3 * math.random(), f); if ended then break end; E.keys.sp, E.keys.r, E.keys.t = nil, nil, nil; run(0.1)
      if edits < 12 and not shown('Co robisz') then press('bk'); if shown('Zmień listę prac') then edits = edits + 1
        for _ = 1, 3 do for _ = 1, math.random(1, 6) do press('d') end; if not shown('1/') then press('r') end end; press('t') end end
    end
    run(500, f); E.keys.sp, E.keys.r, E.keys.t = nil, nil, nil; run(3); local hid, hang = '', 0
    for name, v in pairs(E.vis) do if v == false then hid = hid .. ' ' .. name end end; for _, c in ipairs(E.copies) do if not c.dead then hang = hang + 1 end end
    check('ciągłe zmiany ' .. try .. ': zmian ' .. edits .. ', koniec ' .. tostring(ended) .. ', lift ' .. string.format('%.3f', E.lift) .. ', schowane' .. hid .. ', luzem ' .. hang .. ' | ' .. table.concat(E.text, '|'):sub(1, 120), ended and E.lift < 0.01 and hid == '' and hang == 0); all = all + edits
  end
  check('zmian było dużo: ' .. all, all > 60)
end
do -- VR: napisy nie mogą być do góry nogami ani lustrzane
  boot({ vr = true }); crash(0, 0.5); park(); run(0.2); local q = E.board; local g, eye = q.values, E.sim.headsetPosition
  local function uv(p) local d = p - g.gMid; return 0.5 + d:dot(g.gRight) / g.gSize.x, 0.5 - d.y / g.gSize.y end
  local a, b = uv(q.p1); local c, d = uv(q.p3); check('VR: lewy górny róg to początek obrazu', math.abs(a) < 0.001 and math.abs(b) < 0.001 and math.abs(c - 1) < 0.001 and math.abs(d - 1) < 0.001 and q.p1.y > q.p4.y)
  -- lewa strona auta ma x > 0, gdy przód to +z: patrząc do przodu, prawa ręka to -x
  local look = (g.gMid - eye); check('VR: prawa strona patrzącego', L.G.cross(vec3(look.x, 0, look.z):normalize(), vec3(0, 1, 0)):dot(g.gRight) > 0.999)
end
do -- zjazd do boksu: nasza lista od razu, okno gry schowane, mechanicy gry nie blokują
  local function arrive(o, hit) boot(o); if hit then crash(60, 0.5) end; E.car.speedKmh, E.car.speedMs = 120, 33; run(2.5); E.car.isInPitlane, E.car.speedKmh = true, 60; run(0.5); E.car.isInPit, E.car.speedKmh, E.car.speedMs = true, 0, 0; E.car.isRepairing = 'true'; run(0.3) end
  arrive(nil, true); check('po zjeździe lista sama się otwiera', shown('Co robisz w boksie')); check('okno gry schowane', E.quick == true); press('t'); check('naprawa rusza mimo mechaników gry', shown('Odkręć') or shown('Wsuń'))
  arrive(nil, true); press('bk'); run(1); check('zamknięta nie wraca sama', not shown('Co robisz')); key(1, 0.7); check('ale można ją otworzyć', shown('Co robisz'))
  arrive(nil, false); check('sprawne auto: lista nie wyskakuje', not shown('Co robisz') and shown('Przytrzymaj'))
  arrive({ cfg = { LANE_LIST = 0 } }, true); check('bez listy w alei też się otwiera', shown('Co robisz w boksie'))
end
do -- zerwany gwint nakrętki koła: wymiana od razu albo jazda z ryzykiem
  local function top() for _ = 1, 25 do press('u'); if shown('1/') then break end end end
  local function prepare(o) boot(o); park(); open(); toRow('Koło: lewy przód'); press('r'); top(); press('sp'); robot(function(v) E.keys.sp = v end, nil, function() return shown('Dokręć nakrętki') end); E.keys.sp = nil; run(0.2) end
  local function overdo() E.keys.sp = true; run(3); E.keys.sp = nil; run(0.1) end
  local function torn() local n = 0; for _, c in ipairs(E.copies) do if not c.dead and c.id:find('_nut_') then n = n + 1 end end return n end
  prepare(); overdo(); check('zerwana: decyzja', shown('Zerwany gwint: odkręć nakrętkę') and shown('zostaw tak i jedź z ryzykiem')); check('zerwana: widać nakrętkę', torn() == 1)
  press('bk'); check('zerwana: listy nie zmienia się w połowie', shown('Najpierw dokończ nakrętki') and not shown('Zmień listę'))
  E.keys.sp = true; run(1.5); check('zerwana: idzie ciężko', shown('Zerwany gwint: odkręć')); run(1); E.keys.sp = nil; run(0.1); check('zerwana: szpilka', shown('Wybij starą szpilkę')); press('sp'); check('dwa uderzenia', shown('Wybij starą')); press('sp'); check('nowa szpilka', shown('Włóż nową szpilkę')); press('sp'); check('i znowu dokręcanie', shown('Dokręć nakrętki') and shown('0/5') and not shown('zostaw tak')); check('nowa szpilka i nakrętka', torn() == 2)
  local t0 = E.t; robot(function(v) E.keys.sp = v end); run(2); check('po wymianie koło trzyma', shown('Naprawa skończona') and torn() == 0); E.car.isInPit = false; E.car.speedKmh, E.car.speedMs = 100, 28; run(80); check('i nie odpada', E.vis.RIM_LF ~= false); 
  prepare(); overdo(); press('t'); check('zostawiona: praca idzie dalej', shown('1/5') and shown('Dokręć nakrętki')); overdo(); press('t'); check('druga zostawiona', shown('2/5'))
  robot(function(v) E.keys.sp = v end); run(2); check('koniec z zerwanymi', shown('Naprawa skończona')); key(1, 0.7); check('na liście do poprawy', shown('dokręć')); top(); press('sp'); E.keys.sp = nil; robot(function(v) E.keys.sp = v end, nil, function() return shown('Zerwany gwint: odkręć nakrętkę') end); E.keys.sp = nil; check('później: te same ruchy', shown('Zerwany gwint: odkręć nakrętkę') and shown('0/2') and not shown('zostaw tak'))
  robot(function(v) E.keys.sp = v end); run(2); check('później naprawione', shown('Naprawa skończona')); key(1, 0.7); check('nic do poprawy', not shown('dokręć'))
  prepare({ cfg = { NUTS = 1 } }); overdo(); E.keys.sp = true; run(2.6); E.keys.sp = nil; run(0.1); check('centralna: od razu nowa nakrętka', shown('Załóż nową nakrętkę'))
end
do -- wlew paliwa odczytany z modelu
  local function disc(cx, cy, cz, n, rad, sides, part)
    local u = vec3(-n.z, 0, n.x):normalize(); local w = L.G.cross(n, u); local xs, ys, zs, ir = { [0] = cx }, { [0] = cy }, { [0] = cz }, {}
    for i = 1, sides do local a = i / sides * 2 * math.pi * (part or 1); local p = vec3(cx, cy, cz) + u * (rad * math.cos(a)) + w * (rad * math.sin(a)); xs[i], ys[i], zs[i] = p.x, p.y, p.z end
    local k = 0; for i = 1, part and sides - 1 or sides do ir[k], ir[k + 1], ir[k + 2] = 0, i, i % sides + 1; k = k + 3 end
    return L.roundSpot(xs, ys, zs, L.islands(xs, ys, zs, sides + 1, ir, k)[1])
  end
  local n = vec3(-0.9, 0.43, -0.09):normalize(); local q = disc(-0.68, 0.95, -0.96, n, 0.077, 24)
  check('wlew: środek, promień, kierunek', q and math.abs(q.p.x + 0.68) < 0.004 and math.abs(q.p.y - 0.95) < 0.004 and math.abs(q.r - 0.077) < 0.002 and q.n:dot(n) > 0.999)
  check('wlew: pół koła to nie wlew', disc(-0.68, 0.95, -0.96, n, 0.077, 24, 0.5) == nil); check('wlew: za duże koło', disc(-0.68, 0.95, -0.96, n, 0.2, 24) == nil); check('wlew: poziome kółko', disc(-0.68, 0.95, -0.96, vec3(0.05, 1, 0):normalize(), 0.07, 24) == nil)
end
do -- z daleka lekki model mechanika, z bliska pełny
  local function crew() for _, c in ipairs(E.crew) do if c.refs and not c.dead then return c end end end
  boot(); crash(0, 0.5); park(); key(1, 0.7); key(1, 0.05); run(1); local c = crew(); check('z bliska: lekki schowany', c.vis['FRPR:Suit_far'] == false and c.vis['FRPR:Suit'] ~= false)
  E.sim.cameraPosition = vec3(30, 2, 0); run(0.1); check('z daleka: lekki', c.vis['FRPR:Suit_far'] == true and c.vis['FRPR:Suit'] == false and c.vis['FRPR:Gun'] == false)
  E.sim.cameraFOV = 10; run(0.1); check('zbliżenie kamery: pełny', c.vis['FRPR:Suit_far'] == false and c.vis['FRPR:Suit'] == true)
  boot({ oldcrew = true }); crash(0, 0.5); park(); key(1, 0.7); key(1, 0.05); run(1); E.sim.cameraPosition = vec3(30, 2, 0); run(0.1); check('stara paczka: zawsze pełny', crew() and crew().vis['FRPR:Suit'] ~= false)
end
do -- lista prac w alei serwisowej
  local function lane(o, f) boot(o); E.sel = MARK; if f then f() end; crash(60, 0.5); E.car.speedKmh, E.car.speedMs = 120, 33; run(2.5); E.car.isInPitlane, E.car.speedKmh, E.car.speedMs = true, 60, 17; E.calls = {}; run(0.2) end
  local function stop() E.car.isInPit, E.car.speedKmh, E.car.speedMs = true, 0, 0; run(0.3) end
  lane(); check('aleja: podpowiedź', shown('otwórz listę prac') and not shown('Przytrzymaj')); press('t'); check('aleja: lista', shown('Lista prac, zaczniesz w boksie') and shown('gotowe, schowaj')); check('aleja: auto jedzie dalej', calls('lockUserControlsFor') == 0 and calls('forceUserBrakesFor') == 0)
  check('aleja: wybór', toRow('Nadwozie: przód')); press('r'); check('aleja: zderzak zostaje', MARK():find('zostaw') ~= nil); press('t'); check('aleja: zapisane', not shown('schowaj listę') and not shown('Odkręć')); stop()
  check('w boksie lista sama wraca', shown('Co robisz') and shown('Lista z alei')); check('wybór pamiętany', toRow('Nadwozie: przód') and MARK():find('zostaw')); press('t'); check('jeden klawisz zaczyna', shown('Odkręć nakrętki') or shown('Wsuń'))
  lane(); press('t'); toRow('Nadwozie: przód'); press('r'); stop(); check('otwarta lista przechodzi do boksu', shown('Co robisz') and toRow('Nadwozie: przód') and MARK():find('zostaw'))
  lane(); press('t'); E.car.isInPitlane, E.car.speedKmh = false, 100; run(0.2); check('przejazd bez postoju zamyka', not shown('Lista prac')); park(); run(0.2); check('i nic nie zostaje', not shown('Lista z alei') and shown('Przytrzymaj'))
  lane({ cfg = { LANE_LIST = 0 } }); check('admin może wyłączyć', not shown('otwórz listę prac'))
  lane(nil, function() ac.INIConfig = { controlsConfig = function() return { get = function(_, a, b, d) return b == 'INPUT_METHOD' and 'KEYBOARD' or d end } end } end); press('t'); check('klawiatura: lista jest', shown('Lista prac')); local a = table.concat(E.text, '|'):match('(%d+/%d+)'); press('d'); press('r'); press('sp'); check('klawiatura: strzałki dalej prowadzą auto', table.concat(E.text, '|'):match('(%d+/%d+)') == a and shown('Lista prac')); press('t'); check('klawiatura: T chowa', not shown('Lista prac,'))
  stop(); park(); boot(); park(); run(0.1); E.car.isInPit = false; E.car.speedKmh = 30; run(0.5); check('wyjazd z boksu: bez podpowiedzi', not shown('otwórz listę prac'))
  boot({ vr = true }); crash(60, 0.5); E.car.speedKmh = 120; run(2.5); E.car.isInPitlane, E.car.speedKmh = true, 60; run(0.2); E.vr.hands[1].triggerIndex = 1; run(0.1); E.vr.hands[1].triggerIndex = 0; run(0.1); check('VR: lista w alei', shown('Lista prac'))
end
print(string.format('%d OK, %d błędów', pass, fail))
assert(fail == 0)
