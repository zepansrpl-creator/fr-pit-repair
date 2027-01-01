-- FR Pit Repair
-- Ręczna naprawa auta w boksie po kraksie dla serwerów Assetto Corsa (skrypt online CSP).
-- Hands-on car repair in the pit box after a crash (CSP online script).
--
-- (c) 2026 Maciej Szczepaniak. All rights reserved.
-- Konfiguracja: sekcja [FR_PIT_REPAIR] w CSP Extra Options serwera, opis w README.md.

local VERSION = '0.19.0'

-------------------------------------------------------------------------------
-- 1. Czysta logika (bez API gry), testowana w tests/test.lua
-------------------------------------------------------------------------------

local L = { VERSION = VERSION }

L.DEFAULTS = {
  LANGUAGE = 'EN',         -- EN albo PL (kierowca może przełączyć u siebie)
  FAULTS = 'PROSTE',       -- jakie awarie mogą wystąpić: PROSTE, SREDNIE, WSZYSTKO albo lista nazw po przecinku; minus wyłącza, np. 'WSZYSTKO, -skrzynia'
  FAULTS_FROM = 'BLEDY',   -- skąd się biorą: BLEDY = z uderzeń i przekręcania silnika, LOSOWE = same z siebie, OBA
  FAULT_CHANCE = 1,        -- mnożnik szansy na awarię po uderzeniu (0.5 = o połowę rzadziej)
  FAULT_LAPS = 0,          -- awaria sama z siebie średnio co tyle okrążeń (0 = tylko gdy FAULTS_FROM na to pozwala, wtedy co 10)
  FAULT_MINUTES = 0,       -- to samo w minutach jazdy; gdy większe od 0, liczą się minuty zamiast okrążeń
  FAULT_FAIR = 'TA_SAMA',  -- TA_SAMA = wszyscy dostają tę samą awarię na tym samym okrążeniu, PODOBNA = różne, ale o podobnym czasie naprawy, BRAK = każdy losuje sam
  FAULT_MAX_SECS = 90,     -- uderzenia nie dołożą awarii ponad tyle sekund łącznej naprawy
  DIAGNOSTICS = 'KOMPUTER', -- LATWA = od razu wiadomo co, KOMPUTER = wskazuje układ, TRUDNA = same objawy
  GAUGES = 1,              -- 1 = okno z ciśnieniem oleju, temperaturą wody i paliwem
  OIL_SLIP = 40,           -- ile procent przyczepności zabiera plama oleju (0 = nie jest ślisko)
  OIL_MINUTES = 5,         -- po ilu minutach plama znika
  OIL_EMPTY_MIN = 4,       -- po ilu minutach jazdy z wyciekiem kończy się olej
  OIL_WARNING = 1,         -- 1 = ostrzeżenie przed plamą i nazwisko kierowcy, z którego auta cieknie
  HOOD_PART = '?HOOD?, ?BONNET?, ?COFANO?, ?CAPOT?, ?ENGINE_COVER?, ?ENGINECOVER?', -- nazwy maski w modelu auta
  DIFFICULTY = 'NORMAL',   -- poziom trudności: EASY, NORMAL, HARD, EXPERT (albo LATWY, NORMALNY, TRUDNY, EKSPERT)
  NUTS = 5,                -- nakrętki na koło, gdy nie da się ich odczytać z modelu auta (1 = centralna)
  NUTS_CARS = '',          -- liczba śrub dla wybranych aut, np. 'ks_porsche*:5, rss_gt*:1'
  MECHANIC = 1,            -- 1 = przy aucie widać mechanika z narzędziami
  MECHANIC_URL = 'https://raw.githubusercontent.com/zepansrpl-creator/fr-pit-repair/main/crew_v2.zip', -- model mechanika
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
  JACK_PUMPS = 2,          -- ile razy trzeba pompnąć do wymiany kół
  JACK_PUMPS_HIGH = 4,     -- ile razy, gdy auto musi być wyżej (praca od spodu)
  JACK_LIFT_M = 0.1,       -- na ile metrów unosi się auto do wymiany kół
  JACK_HIGH_M = 0.2,       -- na ile metrów do pracy od spodu
  CUT_BUMPERS = 1,         -- 1 = gdy zderzak jest wtopiony w karoserię, skrypt wycina go z modelu
  FRONT_CUT_M = 0,         -- wysokość cięcia przedniego zderzaka (metry od ziemi), 0 = dobierz do auta
  REAR_CUT_M = 0,          -- to samo dla tylnego
  WING_PART = '?REAR_WING?, ?SPOILER?, ?WING_REAR?, ?ALERON?, EXT_WING?',
  WING_MIN = 40,           -- od jakiego uszkodzenia tyłu (km/h) do wymiany jest też spojler
  GLASS_MIN = 40,          -- to samo dla szyby, gdy gra nie mówi, czy pękła (uszkodzenie przodu)
  LANE_LIST = 1,           -- 1 = listę prac można wybrać już w alei serwisowej
  MANUAL_PIT = 1,          -- 1 = mechanicy gry nie tankują i nie zmieniają opon; wybór z okna pit stopu gry trafia na listę prac
  MANUAL_SETUP = 0,        -- 1 = setup można wczytać raz, potem każdą zmianę kierowca robi ręcznie przy aucie
  SETUP_FREE = '',         -- pozycje setupu, które dalej wolno zmieniać w menu gry, np. 'PRESSURE_*, FRONT_BIAS'
  FUEL_LPS = 3,            -- litry na sekundę przy ręcznym tankowaniu
  FUEL_SIDE = 'R',         -- strona wlewu: L albo R
  EFFECTS = 1,             -- 1 = to, czego kierowca nie naprawi, przeszkadza w jeździe
  HELP = 'TEAM',           -- kto może pomagać: TEAM = ta sama nazwa zespołu, ALL = każdy, OFF = nikt
  HELP_SPEED = 0.6,        -- o ile szybciej idzie praca z pomocnikiem (0.6 = o 60%)
  SHOW_OTHERS = 1,         -- 1 = inni widzą i słyszą naprawę
  CHAT = 1,                -- 1 = podsumowanie naprawy na czacie
  RECORDS = 1,             -- 1 = tabela najszybszych napraw
  RECORDS_SEASON = 2,      -- zmień numer, żeby zacząć tabelę od zera
  RECORDS_URL = 'https://frpr.zepansrpl.workers.dev', -- strona z tabelą, puste = tabela tylko w grze
  SOUNDS = 1,              -- 1 = dźwięki
  SOUNDS_URL = 'https://raw.githubusercontent.com/zepansrpl-creator/fr-pit-repair/main/sounds_v2.zip',
  TEST_MODE = 0,           -- 1 = przyciski symulacji kraksy w panelu
}

-- Poziomy trudności. ok, over = zielone pole momentu (Nm), speed = jak szybko rośnie,
-- stop = klucz sam puszcza w dobrym momencie, pick = następną śrubę kierowca wybiera sam, cross = koło dokręca się na krzyż,
-- bolts = śruby zderzaka, spojlera, wahacza i szyby też dokręca się z momentem, blind = bez zielonego pola i podpowiedzi, sama liczba Nm
L.LEVELS = {
  EASY = { ok = 90, over = 135, speed = 80, stop = true },
  NORMAL = { ok = 100, over = 130, speed = 95 },
  HARD = { ok = 104, over = 122, speed = 120, pick = true, cross = true, bolts = true },
  EXPERT = { ok = 105, over = 121, speed = 110, pick = true, cross = true, bolts = true, blind = true },
}
L.LEVEL_NAMES = { LATWY = 'EASY', ['ŁATWY'] = 'EASY', NORMALNY = 'NORMAL', TRUDNY = 'HARD', EKSPERT = 'EXPERT', ['1'] = 'EASY', ['2'] = 'NORMAL', ['3'] = 'HARD', ['4'] = 'EXPERT' }

function L.setLevel(name)
  name = tostring(name):upper():gsub('ł', 'Ł'):match('^%s*(.-)%s*$')
  name = L.LEVELS[name] and name or L.LEVEL_NAMES[name] or 'NORMAL'
  local v = L.LEVELS[name]
  L.level, L.NM_OK, L.NM_OVER, L.NM_PER_S = v, v.ok, v.over, v.speed
  return name
end

-- Dokręcanie na krzyż: czy śruba i leży obok ostatnio dokręconej, chociaż była wolna inna. done[i] = już dokręcona
function L.wrongOrder(i, last, n, done)
  local function beside(a) local d = math.abs(a - last) return d == 1 or d == n - 1 end
  if not last or n < 4 or not beside(i) then return false end
  for k = 1, n do if not done[k] and k ~= last and not beside(k) then return true end end
  return false
end

-- Awarie. at: gdzie się je naprawia (engine = pod maską, under = od spodu, wheel = przy kole, small = drobne), sys: układ, który wskaże
-- komputer, open: awaria jest oczywista bez diagnostyki, sign: objaw. game: uszkodzenia, które liczy sama gra.
-- n, off, on: ile śrub i ile sekund na każdą, nm: jaka część zwykłego momentu (świeca 0.22 = ok. 25 Nm)
L.FAULTS = {
  { id = 'bumper', pl = 'zderzak', level = 1, game = true }, { id = 'arm', pl = 'wahacz', level = 1, game = true }, { id = 'motor', pl = 'silnik', level = 1, game = true },
  { id = 'wing', pl = 'skrzydlo', level = 1, game = true }, { id = 'glass', pl = 'szyba', level = 1, game = true },
  { id = 'coil', pl = 'cewka', level = 2, at = 'engine', sys = 'ign', sign = 'misfire', n = 4, off = 0.35, on = 0.35, nm = 0.09 },
  { id = 'plugs', pl = 'swiece', level = 2, at = 'engine', sys = 'ign', sign = 'misfire', n = 4, off = 0.8, on = 0.8, nm = 0.22 },
  { id = 'filter', pl = 'filtr', level = 2, at = 'engine', sys = 'air', sign = 'weak', n = 2, off = 0.4, on = 0.4, clips = true },
  { id = 'turbo', pl = 'turbo', level = 3, at = 'engine', sys = 'air', sign = 'weak', n = 3, off = 0.9, on = 0.9, nm = 0.3 },
  { id = 'pump', pl = 'pompa', level = 3, at = 'engine', sys = 'feed', sign = 'cutout', n = 2, off = 0.7, on = 0.7, nm = 0.2 },
  { id = 'alternator', pl = 'alternator', level = 3, at = 'engine', sys = 'power', sign = 'volts', open = true, n = 2, off = 0.8, on = 0.8, nm = 0.4 },
  { id = 'radiator', pl = 'chlodnica', level = 2, at = 'engine', sys = 'cool', sign = 'hot', open = true, n = 4, off = 0.6, on = 0.6, nm = 0.2 },
  { id = 'exhaust', pl = 'wydech', level = 3, at = 'under', sign = 'loud', open = true, n = 3, off = 0.9, on = 0.9, nm = 0.45 },
  { id = 'sump', pl = 'wyciek', level = 3, at = 'under', sign = 'leak', open = true, n = 4, off = 0.6, on = 0.6, nm = 0.22 },
  { id = 'gearbox', pl = 'skrzynia', level = 3, at = 'under', sign = 'gears', open = true, n = 4, off = 1, on = 1, nm = 0.6 },
  { id = 'rod', pl = 'drazek', level = 2, at = 'wheel', sign = 'crooked' },
  { id = 'brake', pl = 'hamulec', level = 3, at = 'wheel', sign = 'brakes' },
  { id = 'bearing', pl = 'lozysko', level = 3, at = 'wheel', sign = 'hum' },
  { id = 'puncture', pl = 'kapec', level = 2, at = 'wheel', sign = 'slowflat', open = true },
  { id = 'lights', pl = 'swiatla', level = 3, at = 'small', sign = 'dark', open = true }, { id = 'wipers', pl = 'wycieraczki', level = 3, at = 'small', sign = 'wiper', open = true },
  { id = 'drs', pl = 'drs', level = 3, at = 'small', sign = 'drsOff', open = true },
}
L.FAULT = {}
for _, f in ipairs(L.FAULTS) do L.FAULT[f.id] = f end
-- Części w jednej pracy; kolejność = numer w wiadomościach do kolegów
L.BAY = { 'coil', 'plugs', 'filter', 'turbo', 'pump', 'alternator', 'radiator', 'motor', 'oil', 'exhaust' }
L.UNDER = { 'sump', 'exhaust', 'gearbox' }
L.WHEELS = { 'rod', 'brake', 'bearing' }
L.SMALL = { 'lights', 'wipers', 'drs' }
L.PART_NO = {}
for i, id in ipairs({ 'coil', 'plugs', 'filter', 'turbo', 'pump', 'alternator', 'radiator', 'motor', 'oil', 'exhaust', 'sump', 'gearbox', 'lights', 'wipers', 'drs', 'arbF', 'arbR', 'diff', 'gears' }) do L.PART_NO[id] = i; L.PART_NO[i] = id end

L.BIG = { ['ą'] = 'Ą', ['ć'] = 'Ć', ['ę'] = 'Ę', ['ł'] = 'Ł', ['ń'] = 'Ń', ['ó'] = 'Ó', ['ś'] = 'Ś', ['ź'] = 'Ź', ['ż'] = 'Ż' }
function L.big(c) return L.BIG[c] or c:upper() end -- pierwsza litera na wielką, także polską
function L.plain(v) -- wielkie litery bez polskich znaków
  v = tostring(v):gsub('[\196\197\195].', { ['ą'] = 'a', ['ć'] = 'c', ['ę'] = 'e', ['ł'] = 'l', ['ń'] = 'n', ['ó'] = 'o', ['ś'] = 's', ['ź'] = 'z', ['ż'] = 'z',
    ['Ą'] = 'A', ['Ć'] = 'C', ['Ę'] = 'E', ['Ł'] = 'L', ['Ń'] = 'N', ['Ó'] = 'O', ['Ś'] = 'S', ['Ź'] = 'Z', ['Ż'] = 'Z' })
  return (v:upper():match('^%s*(.-)%s*$'))
end

-- Tekst administratora -> { id = true }. Nieznane nazwy trafiają do logu
-- Usterki skrzyni: zacięcie na jednym biegu, bieg, który nie wchodzi, i bieg, który wyskakuje. 'skrzynia' = wszystkie
L.BOX = { { 'stuck', 'ZACIECIE' }, { 'nogear', 'BIEG' }, { 'popout', 'WYSKAKUJE' } }

function L.faultSet(text)
  local on, any, bad = {}, false, {}
  for word in L.plain(text):gmatch('[^,;]+') do
    word = word:match('^%s*(.-)%s*$')
    local off = word:match('^%-%s*(.+)$')
    local w = off or word
    local top = ({ PROSTE = 1, SIMPLE = 1, SREDNIE = 2, MEDIUM = 2, WSZYSTKO = 3, WSZYSTKIE = 3, ALL = 3 })[w]
    local hit = top ~= nil or w == 'BRAK' or w == 'OFF' or w == 'NONE'
    for _, f in ipairs(L.FAULTS) do
      if top and f.level <= top or w == f.id:upper() or w == f.pl:upper() or w == 'SPOJLER' and f.id == 'wing' then on[f.id], hit = not off or nil, true end
    end
    for _, b in ipairs(L.BOX) do if w == b[2] or w == b[1]:upper() or top == 3 or w == 'SKRZYNIA' or w == 'GEARBOX' then on[b[1]], hit = not off or nil, true end end
    if hit then any = true elseif w ~= '' then bad[#bad + 1] = w:lower() end
  end
  if not any then for _, f in ipairs(L.FAULTS) do if f.level == 1 then on[f.id] = true end end end
  on.gearbox = on.stuck or on.nogear or on.popout
  on.bad = bad
  return on
end

-- Setup ręczny: jaka praca przy aucie odpowiada zmianie w menu gry ------------------------------------------

function L.words(text) -- 'PRESSURE_*, FRONT_BIAS' -> lista
  local r = {}
  for w in L.plain(text or ''):gmatch('[^,;]+') do
    w = w:match('^%s*(.-)%s*$')
    if w ~= '' then r[#r + 1] = w end
  end
  return r
end

function L.among(name, list) -- gwiazdka na końcu: wszystkie, które tak się zaczynają
  name = tostring(name):upper()
  for _, w in ipairs(list or {}) do
    if w == name or w:sub(-1) == '*' and name:sub(1, #w - 1) == w:sub(1, -2) then return true end
  end
  return false
end

-- Pozycja setupu -> { place, id, what, part }
-- place: 0-3 = koło, 'under' = od spodu, 'front', 'rear', 'cabin', 'laptop'; id: jaka czynność; what: jak ją nazwać
function L.tuneOf(name, label)
  name = tostring(name):upper()
  local head, side = name:match('^(.+)_([LR][FR])$')
  if head then
    local i = ({ LF = 0, RF = 1, LR = 2, RR = 3 })[side]
    for _, x in ipairs({ { '^PRESSURE', 'air', 'PRESSURE' }, { '^CAMBER', 'camber', 'CAMBER' }, { '^TOE', 'toeSet', 'TOE' }, { '^ROD', 'height', 'HEIGHT' }, { 'HEIGHT', 'height', 'HEIGHT' },
      { '^SPRING', 'spring', 'SPRING' }, { '^PACKER', 'spring', 'PACKER' }, { '^BUMP_?STOP', 'spring', 'BUMPSTOP' } }) do
      if head:find(x[1]) then return { place = i, id = x[2], what = x[3] } end
    end
    return { place = i, id = 'damp', what = head:find('^DAMP') and (head:find('FAST') and 'FAST' or '') .. (head:find('REB') and 'REBOUND' or 'BUMP') or nil }
  end
  local third = name:match('_H([FR])$') -- trzeci element zawieszenia w bolidach
  if third then
    return { place = third == 'F' and 'front' or 'rear', id = 'trim', third = true, what = name:find('^SPRING') and 'SPRING' or name:find('^ROD') and 'HEIGHT' or name:find('^DAMP') and (name:find('FAST') and 'FAST' or '') .. (name:find('REB') and 'REBOUND' or 'BUMP') or nil }
  end
  if name:find('^ARB') or name:find('_ARB') then
    local rear = name:find('REAR') or name:find('_R$')
    return { place = 'under', id = 'set', part = rear and 'arbR' or 'arbF', what = rear and 'ARBR' or 'ARBF' }
  end
  if name:find('DIFF') or name:find('^AWD') then
    return { place = 'under', id = 'set', part = 'diff', what = name:find('POWER') and 'DIFFPOWER' or name:find('COAST') and 'DIFFCOAST' or name:find('PRELOAD') and 'DIFFPRE' or nil }
  end
  if name:find('GEAR') or name:find('^FINAL') then
    local n = tonumber(name:match('(%d+)$'))
    if n and name:find('INTERNAL') then n = n - 1 end -- gra liczy wsteczny jako pierwszy
    return { place = 'under', id = 'set', part = 'gears', what = name:find('^FINAL') and 'FINAL' or n and 'GEAR' or nil, gear = n }
  end
  local wing = name:match('^WING_(%d+)$')
  if wing then
    local text, front = tostring(label or ''):upper(), wing == '1'
    if text:find('REAR') then front = false elseif text:find('FRONT') or text:find('SPLIT') then front = true end
    return { place = front and 'front' or 'rear', id = 'trim', what = front and 'WINGF' or 'WINGR' }
  end
  if name:find('BIAS') or name:find('^BRAKE_POWER') then return { place = 'cabin', id = 'knob', what = name:find('BIAS') and 'BIAS' or 'BRAKE' } end
  return { place = 'laptop', id = 'flash', what = name:find('LIMITER') and 'LIMITER' or name:find('^ABS') and 'ABS' or name:find('TRACTION') and 'TC' or name:find('^TURBO') and 'TURBO' or nil }
end

-- Zmiany względem tego, co jest naprawdę ustawione w aucie. Paliwo i opony mają na liście własne prace
L.NOT_SETUP = { 'FUEL', 'COMPOUND', 'TYRES', 'ABOUT' }
function L.changes(ref, list, free)
  local r = {}
  for _, sp in ipairs(list or {}) do
    local was, v = ref[sp.name], tonumber(sp.value)
    if was and v and was ~= v and sp.readOnly ~= true and sp.visible ~= false and not L.among(sp.name, L.NOT_SETUP) and not L.among(sp.name, free) then
      local c, step, d = L.tuneOf(sp.name, sp.label), tonumber(sp.step) or 1, math.abs(v - was)
      c.name, c.from, c.to, c.sp, c.dir = sp.name, was, v, sp, v > was and 1 or -1
      c.n = math.max(1, math.floor(d / (step > 0 and d >= step and step or 1) + 0.5)) -- ile klików
      r[#r + 1] = c
    end
  end
  return r
end

L.PLACES = { 0, 1, 2, 3, 'under', 'front', 'rear', 'cabin', 'laptop' }
L.SET_UNDER = { 'arbF', 'arbR', 'diff', 'gears' }
function L.byPlace(list) -- { [miejsce] = zmiany } albo nil
  local r = {}
  for _, c in ipairs(list or {}) do r[c.place] = r[c.place] or {}; table.insert(r[c.place], c) end
  return next(r) and r or nil
end

function L.sameSets(a, b)
  if not a or not b then return a == b end
  if #a ~= #b then return false end
  for i, c in ipairs(a) do if c.name ~= b[i].name or c.to ~= b[i].to or c.from ~= b[i].from then return false end end
  return true
end

function L.samePlan(a, b) -- te same zmiany w tych samych miejscach
  a, b = a or {}, b or {}
  for _, p in ipairs(L.PLACES) do
    local x, y, seen = a[p] or {}, b[p] or {}, {}
    if #x ~= #y then return false end
    for _, c in ipairs(x) do seen[c.name] = c.to end
    for _, c in ipairs(y) do if seen[c.name] ~= c.to then return false end end
  end
  return true
end

-- Wartość tak, jak pokazuje ją menu gry
function L.tuneValue(sp, v, plain)
  if sp.items and #sp.items > 0 then
    local x = sp.items[v - (tonumber(sp.min) or 0) + 1]
    if x then return tostring(x) end
  end
  local text = string.format('%.2f', v * (tonumber(sp.displayMultiplier) or 1)):gsub('%.?0+$', '')
  if text == '-0' then text = '0' end
  local unit = tostring(sp.units or ''):match('^%s*(.-)%s*$')
  if plain or unit == '' then return text end
  return text .. ((unit == '%' or unit:byte() > 127) and '' or ' ') .. unit
end
function L.inClicks(sp) return (tonumber(sp.showClicksMode) or 0) ~= 0 and not (sp.items and #sp.items > 0) end

-- Kręcenie: ile sekund zajmuje n klików, jak szybko idzie i ile wolno się pomylić (w klikach)
function L.dialSecs(n) return math.min(6, 1 + 0.5 * n) end
function L.dialOf(n)
  local rate = n / L.dialSecs(n)
  return rate, math.max(0.3, rate * (L.level.stop and 0.45 or L.level.blind and 0.16 or L.level.pick and 0.2 or 0.3))
end

-- Zapamiętany setup: 'auto|numer sesji|początek sesji|wolne wczytanie|NAZWA=wartość;...'
function L.tuneSave(car, index, start, free, ref)
  local t = {}
  for name, v in pairs(ref) do t[#t + 1] = name .. '=' .. v end
  table.sort(t)
  return table.concat({ (tostring(car):gsub('|', '')), index, start, free and 1 or 0, table.concat(t, ';') }, '|')
end
function L.tuneLoad(text, car, index, start) -- tylko to samo auto i ta sama sesja
  local c, i, s, free, rest = tostring(text or ''):match('^([^|]*)|(%-?%d+)|(%-?%d+)|(%d)|(.*)$')
  if not c or c ~= (tostring(car):gsub('|', '')) or tonumber(i) ~= index or math.abs(tonumber(s) - start) > 120 then return nil end
  local ref = {}
  for name, v in rest:gmatch('([^=;]+)=([^;]+)') do ref[name] = tonumber(v) end
  if not next(ref) then return nil end
  return ref, free == '1'
end

-- Sprawiedliwe awarie ---------------------------------------------------------------------------------------

function L.rng(seed) -- te same liczby u wszystkich graczy
  seed = math.floor(math.abs(seed)) % 2147483646 + 1
  return function() seed = (seed * 16807) % 2147483647; return (seed - 1) / 2147483646 end
end

-- Ile sekund zajmuje naprawa jednej awarii w zwykłym aucie (bez diagnostyki i pomyłek)
function L.repairSecs(id, cfg)
  local D = L.newDamage()
  if L.FAULT[id].at == 'wheel' then D.wheel[1][id], D.wknown[1][id] = true, true else D.fault[id], D.known[id] = true, true end
  if id == 'sump' then D.oil = 0.5 end
  local plain = setmetatable({ NUTS = 5, OPEN = false }, { __index = cfg })
  return L.estimate(L.buildSteps(D, plain, L.defaultPlan(D, plain, nil, nil, 0), nil, nil, 0), plain)
end

-- Wspólny plan awarii: { at = okrążenie z częścią (albo minuta), id, wheel, kind, r }. Ten sam seed = ten sam plan u każdego.
-- Bez części, których mogą nie mieć wszystkie auta. last: numer ostatniego okrążenia wyścigu albo nil
function L.schedule(seed, cfg, count, last)
  local rnd, pool, kinds, r = L.rng(seed), {}, {}, {}
  for _, f in ipairs(L.FAULTS) do if not f.game and cfg.on[f.id] and f.id ~= 'turbo' and f.id ~= 'drs' and f.id ~= 'wipers' then pool[#pool + 1] = f.id end end
  for _, b in ipairs(L.BOX) do if cfg.on[b[1]] then kinds[#kinds + 1] = b[1] end end
  if #pool == 0 then return r end
  for _ = 1, 5 do rnd() end
  local laps = cfg.FAULT_MINUTES <= 0
  local every, at, before = laps and cfg.FAULT_LAPS or cfg.FAULT_MINUTES, 0, {}
  for n = 1, count do
    at = at + every * (0.75 + 0.5 * rnd())
    local spot = 0.12 + 0.76 * rnd()
    local when = laps and math.max(n, math.floor(at + 0.5)) + spot or at -- na pierwszym okrążeniu nic się nie psuje
    if r[n - 1] and when <= r[n - 1].at then when = math.floor(r[n - 1].at) + 1 + spot end
    local id
    for _ = 1, 12 do -- nie dwa razy z rzędu to samo
      id = pool[math.min(#pool, 1 + math.floor(rnd() * #pool))]
      if not before[id] or n - before[id] > math.min(3, #pool - 1) then break end
    end
    before[id] = n
    local x = { at = when, id = id, wheel = L.FAULT[id].at == 'wheel' and math.min(3, math.floor(rnd() * 4)) or nil, r = rnd(), kind = kinds[math.min(#kinds, 1 + math.floor(rnd() * #kinds))] }
    if last and laps and when > last - 2 then break end -- na dwóch ostatnich okrążeniach nie byłoby już kiedy naprawić
    r[n] = x
  end
  return r
end

-- Awaria o podobnym czasie naprawy (do 25% różnicy) z tych, które to auto może mieć
function L.similar(id, can, secs, u)
  local goal, list = secs(id), {}
  for _, f in ipairs(L.FAULTS) do if not f.game and can(f.id) and math.abs(secs(f.id) - goal) <= math.max(2.5, goal * 0.25) then list[#list + 1] = f.id end end
  return list[math.min(#list, 1 + math.floor(u * #list))] or id
end

-- Uderzenie bez szczęścia i pecha: ta sama siła daje tyle samo sekund naprawy, losowe jest tylko to, co się zepsuło
-- room: ile sekund napraw jeszcze się mieści
function L.fairHit(ev, can, chance, rnd, secs, room)
  local r, list, budget = {}, nil, 0
  if chance <= 0 then return r end
  if ev.zone then
    if ev.hit < 20 then return r end
    budget = math.min(1, (ev.hit - 10) / 50) * 32 * chance
    list = ({ [0] = { 'radiator', 'lights', 'coil', 'alternator', 'turbo', 'wipers', 'sump' }, { 'exhaust', 'drs', 'pump', 'gearbox', 'sump' }, { 'exhaust', 'sump' }, { 'exhaust', 'sump' } })[ev.zone]
  elseif ev.wheel then
    budget = math.min(1, 0.35 + ev.bend) * 48 * chance
    list = { 'bearing', 'brake', 'puncture' }
    if can('rod', ev.wheel) and secs('rod') <= room then r[1] = { 'rod', ev.wheel }; budget, room = budget - secs('rod'), room - secs('rod') end
  elseif ev.engine then
    if ev.engine < 100 then return r end
    budget, list = 14 * math.min(2, chance), { 'plugs', 'coil', 'filter', 'pump', 'turbo', 'gearbox' }
  end
  budget = math.min(budget, room)
  while budget > 3 do
    local best = {}
    for _, id in ipairs(list) do
      local used = false
      for _, x in ipairs(r) do if x[1] == id then used = true end end
      if not used and can(id, ev.wheel) and secs(id) <= budget * 1.2 and secs(id) <= room and (id ~= 'sump' or ev.hit > 45) then best[#best + 1] = id end
    end
    if #best == 0 then break end
    table.sort(best, function(a, b) return secs(a) > secs(b) end)
    -- z trzech najlepiej pasujących do reszty czasu
    local id = best[1 + math.floor(rnd() * math.min(3, #best) * 0.999)]
    r[#r + 1] = { id, ev.wheel }
    budget, room = budget - secs(id), room - secs(id)
    if ev.engine then break end
  end
  return r
end

-- Co psuje uderzenie. ev: { zone = 0-3, hit = km/h } albo { wheel = 0-3, bend = 0-1 } albo { engine = ubyło życia }; rnd() = 0-1
-- can(id): czy to auto ma taką część i czy administrator pozwala. Zwraca { { id, koło albo nil }, ... }
function L.hitFaults(ev, can, chance, rnd)
  local r = {}
  local function try(id, p, wheel) if can(id) and rnd() < p * chance then r[#r + 1] = { id, wheel } end end
  if ev.zone then
    local k = math.max(0, math.min(1, (ev.hit - 15) / 45)) -- od 15 km/h, pełna szansa od 60
    if ev.zone == 0 then
      try('radiator', 0.55 * k); try('lights', 0.45 * k)
      if ev.hit > 35 then try('coil', 0.2 * k); try('alternator', 0.15 * k); try('turbo', 0.15 * k); try('wipers', 0.1 * k) end
    elseif ev.zone == 1 then
      try('exhaust', 0.5 * k); try('drs', 0.45 * k)
      if ev.hit > 35 then try('gearbox', 0.35 * k); try('pump', 0.2 * k) end
    else try('exhaust', 0.15 * k) end
    if ev.hit > 45 then try('sump', ev.zone < 2 and 0.4 or 0.25) end -- wyciek tylko po mocnym uderzeniu
  elseif ev.wheel then
    local k = math.max(0, math.min(1, ev.bend / 0.35))
    try('rod', 0.25 + 0.5 * k, ev.wheel); try('puncture', 0.35 * k, ev.wheel); try('brake', 0.2 * k, ev.wheel); try('bearing', 0.3 * k, ev.wheel)
  elseif ev.engine then
    local list = {}
    for _, id in ipairs({ 'plugs', 'coil', 'filter', 'pump', 'turbo', 'gearbox' }) do if can(id) then list[#list + 1] = id end end
    if #list > 0 and rnd() < math.min(1, ev.engine / 100) * 0.9 * chance then r[1] = { list[math.min(#list, 1 + math.floor(rnd() * #list))] } end
  end
  return r
end

-- Usterka skrzyni narasta. shifts: ile zmian biegu od początku; zwraca szansę, że zmiana się nie uda
function L.boxChance(kind, shifts)
  if kind == 'stuck' then return shifts < 3 and 0 or math.min(0.6, 0.12 + 0.03 * shifts) end
  return math.min(1, 0.35 + 0.08 * shifts)
end

-- Wskaźniki: ile zostaje z ciśnienia oleju przy danym poziomie (0-1)
function L.oilPressure(rpm, limit, level)
  local full = 1.2 + 4.3 * math.min(1, rpm / math.max(1000, limit * 0.75))
  if rpm < 300 then full = 0 end
  return full * math.max(0, math.min(1, level / 0.45))
end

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
  c.DIFFICULTY = L.setLevel(c.DIFFICULTY)
  c.JACK_PUMPS = math.max(1, math.min(20, math.floor(c.JACK_PUMPS)))
  c.JACK_PUMPS_HIGH = math.max(1, math.min(20, math.floor(c.JACK_PUMPS_HIGH)))
  c.JACK_HIGH_M = math.max(0.05, math.min(0.25, c.JACK_HIGH_M))
  c.on = L.faultSet(c.FAULTS)
  c.setupFree = L.words(c.SETUP_FREE)
  c.FAULTS_FROM = L.plain(c.FAULTS_FROM)
  c.byHits, c.byLuck = c.FAULTS_FROM ~= 'LOSOWE' and c.FAULTS_FROM ~= 'RANDOM', c.FAULTS_FROM == 'LOSOWE' or c.FAULTS_FROM == 'RANDOM' or c.FAULTS_FROM == 'OBA' or c.FAULTS_FROM == 'BOTH'
  c.FAULT_FAIR = ({ BRAK = 'OFF', OFF = 'OFF', NONE = 'OFF', PODOBNA = 'SIMILAR', PODOBNE = 'SIMILAR', SIMILAR = 'SIMILAR' })[L.plain(c.FAULT_FAIR)] or 'SAME'
  c.FAULT_LAPS, c.FAULT_MINUTES = math.max(0, c.FAULT_LAPS), math.max(0, c.FAULT_MINUTES)
  if c.FAULT_LAPS > 0 or c.FAULT_MINUTES > 0 then c.byLuck = true elseif c.byLuck then c.FAULT_LAPS = 10 end
  c.DIAGNOSTICS = ({ LATWA = 'EASY', EASY = 'EASY', TRUDNA = 'HARD', HARD = 'HARD' })[L.plain(c.DIAGNOSTICS)] or 'TOOL'
  c.JACK_LIFT_M = math.max(0.02, math.min(0.2, c.JACK_LIFT_M))
  c.HELP = tostring(c.HELP):upper()
  c.HELP_SPEED = math.max(0, math.min(3, c.HELP_SPEED))
  -- każdy poziom trudności ma osobną tabelę czasów
  c.RECORDS_SEASON = math.max(0, math.min(7499, math.floor(c.RECORDS_SEASON))) + ({ NORMAL = 0, HARD = 7500, EXPERT = 15000, EASY = 22500 })[c.DIFFICULTY]
  c.TAPE_KEEPS = math.max(0, math.min(1, c.TAPE_KEEPS))
  return c
end

-- {K} = nazwa klawisza lub przycisku urządzenia, którego kierowca właśnie używa
L.TEXT = {
  PL = {
    title = 'Naprawa auta', prompt = 'Auto jest uszkodzone',
    jackIn = 'Wsuń podnośnik', jackUp = 'Podnieś auto', jackDown = 'Opuść auto', pump = 'Pompuj: naciskaj {K}',
    nutsOff = 'Odkręć nakrętki', wheelOff = 'Zdejmij koło', armOff = 'Odkręć wahacz', armOut = 'Wyjmij krzywy wahacz', armIn = 'Załóż nowy wahacz',
    armOn = 'Dokręć wahacz', wheelOn = 'Załóż koło', nutsOn = 'Dokręć nakrętki',
    boltsOff = 'Odkręć uszkodzoną część', partOff = 'Zdejmij część', partOn = 'Załóż nową część', panel = 'Wymień uszkodzoną część', boltsOn = 'Przykręć nową część',
    engine = 'Napraw silnik', tape = 'Oklej taśmą', tapeHint = '{K}: oklej taśmą (szybciej, ale mniejszy docisk)',
    tap = 'Naciśnij {K}', hold = 'Przytrzymaj {K}', torque = 'Trzymaj {K} i puść na zielonym', release = 'PUŚĆ {K}!', letGo = 'Puść {K}',
    move = '{K}: inna śruba', moveToe = '{K}: kierunek albo nakrętka', moveVR = 'Spójrz na punkt albo dotknij go dłonią', moveMouse = 'Najedź kursorem na punkt',
    nutSwap = 'Wymień zerwane nakrętki', looseWheel = 'luźne koło', quit = '{K}: przerwij', quitNo = 'Najpierw załóż koło i opuść auto', edit = '{K}: zmień listę prac, przytrzymaj: przerwij', editVR = 'Gałka w dół: zmień listę prac', editTitle = 'Zmień listę prac', editStart = 'Pracuj dalej', editGo = '{K}: zatwierdź i pracuj dalej', editBtn = 'Zatwierdź i pracuj dalej', editQuit = '{K}: bez zmian', editHint = 'Rozkręconą część, której nie wymieniasz, złożysz z powrotem', editDone = 'Lista prac zmieniona', editGood = 'część jest dobra, możesz zmienić listę prac', mateRow = 'robi %s', partBack = 'stara część', boltsBack = 'Przykręć część',
    laneAsk = 'Aleja serwisowa: wybierz prace już teraz', laneOpen = '{K}: otwórz listę prac', laneTitle = 'Lista prac, zaczniesz w boksie', laneStart = 'Gotowe, schowaj listę', laneGo = '{K}: gotowe, schowaj listę', laneBtn = 'Gotowe, schowaj listę', laneKept = 'Lista zapisana, zatwierdzisz ją w boksie', laneReady = 'Lista z alei serwisowej, wystarczy zatwierdzić', kDown = 'krzyżak w dół',
    w0 = 'lewy przód', w1 = 'prawy przód', w2 = 'lewy tył', w3 = 'prawy tył', s0 = 'lewa strona', s1 = 'prawa strona',
    z0 = 'przód', z1 = 'tył', z2 = 'lewy bok', z3 = 'prawy bok', zengine = 'silnik',
    ok = 'Dobrze: %d Nm', loose = 'Za luźno: %d Nm', cross = 'Dobry moment, ale nie na krzyż: koło trzyma słabiej', again = 'Popraw tę śrubę: od %d do %d Nm', pickNext = 'Wybierz następną śrubę', besideNut = 'Wybierz śrubę naprzeciwko', torqueBlind = 'Trzymaj {K}: od %d do %d Nm', lEASY = 'łatwy', lNORMAL = 'normalny', lHARD = 'trudny', lEXPERT = 'ekspert', strip = 'Zerwany gwint!', tornOff = 'Zerwany gwint: odkręć nakrętkę', tornStud = 'Wybij starą szpilkę', tornNew = 'Włóż nową szpilkę', tornCentre = 'Załóż nową nakrętkę', tornLeave = 'Zostaw zerwaną nakrętkę', leaveHint = '{K}: zostaw tak i jedź z ryzykiem', tornLeft = 'Zostawione: koło trzyma słabiej', nutFirst = 'Najpierw dokończ nakrętki', done = 'Naprawa skończona: %s',
    crash = 'Uszkodzenia: %s. Zjedź do boksu.', wobble = 'Koło jest luźne, zjedź do boksu!', lost = 'Koło odpadło!',
        service = 'Boks: opony, paliwo, naprawa', serviceAct = 'Przytrzymaj {K}, żeby otworzyć listę prac', menu = 'Co robisz w boksie?',
    start = 'Zacznij', jobs = 'prace: %d', nothing = 'nic nie wybrano', fixIt = 'wymień', leave = 'zostaw', tight = 'dokręć', newT = 'nowe: %s', oldT = 'zostaw stare', noWheel = 'brak koła',
    allWheels = 'Wszystkie koła', mWheel = 'Koło: %s', mArm = 'Wahacz: %s', mZone = 'Nadwozie: %s', mFuel = 'Paliwo (jest %d L)', mWing = 'Spojler', mGlass = 'Przednia szyba', mEngine = 'Silnik', full = 'do pełna',
    menuGo = '{K}: zatwierdź i zacznij', menuGoTop = 'Zatwierdź: wiersz „Zacznij” na górze, {K}', menuGoBtn = 'Zatwierdź i zacznij', menuNone = 'Zaznacz, co chcesz zrobić', menuQuit = '{K}: zamknij',
    menuKeys = 'Góra/dół: wybierz    Lewo/prawo: zmień    {K}: zmień', menuWheel = '{K}: zmień', menuVR = 'Spójrz na wiersz albo użyj gałki. {K}: zmień', menuMouse = 'Kliknij wiersz, żeby zmienić', menuRoll = 'Kliknij wiersz, żeby zmienić. Kółko myszy: przewijaj',
    wheelOnNew = 'Załóż nowe koło: %s', wheelOnOld = 'Załóż stare koło',
    wingOff = 'Odkręć spojler', wingOut = 'Zdejmij spojler', wingIn = 'Załóż nowy spojler', wingOn = 'Przykręć spojler',
    sealOff = 'Przetnij klej szyby', glassOut = 'Wyjmij pękniętą szybę', glassIn = 'Włóż nową szybę', sealOn = 'Nałóż klej na ramę',
    capOff = 'Otwórz wlew paliwa', fuel = 'Tankuj', capOn = 'Zamknij wlew paliwa', fuelHold = 'Trzymaj {K}: tankowanie', about = 'ok. %s',
    effZone = 'Jak zostawisz: gorsza aerodynamika', effArm = 'Jak zostawisz: auto ściąga na bok', effWing = 'Jak zostawisz: mniej przyczepności z tyłu przy dużej prędkości',
    effGlass = 'Jak zostawisz: gorsza widoczność', effEngine = 'Jak zostawisz: słabszy silnik', effLoose = 'Jak zostawisz: ściąga, dłużej hamuje, koło może odpaść', effFlat = 'Jak zostawisz: jedziesz na przebitej oponie',
    pull = 'Luźne koło: auto ściąga i dłużej hamuje', helpHead = '%s: %s', helpAct = 'Przytrzymaj {K}, żeby pomagać', helpWork = 'Pomagasz, trzymaj {K}', helpMenu = '{K}: lista prac twojego auta', helpPick = 'Przytrzymaj {K}, żeby wybrać pracę', helpTitle = 'Co robisz przy aucie: %s', takeIt = 'weź', menuTake = 'Góra/dół: wybierz    {K}: weź tę pracę', menuTakeVR = 'Spójrz na wiersz. {K}: weź tę pracę',
    waiting = 'Czekasz na kolegę', wait = '%s: %s', taken = 'Tę pracę wziął już ktoś inny', mateGone = 'Kolega przerwał naprawę', mateDone = 'Gotowe, dzięki za pomoc!', quitMate = 'Kolega jeszcze pracuje przy aucie', t_wheel = 'koło', t_arm = 'koło z wahaczem', t_tight = 'dokręcenie koła', askWait = 'Pytam kolegę...', helped = 'Pomaga: %s',
    job1 = 'wymienia koło', job2 = 'wymienia wahacz', job3 = 'naprawia nadwozie', job4 = 'wymienia spojler', job5 = 'wymienia szybę', job6 = 'naprawia silnik', job7 = 'tankuje',
    recTitle = 'Najszybsze naprawy', recCopy = 'Kopiuj tabelę na Discorda', recCopied = 'Tabela skopiowana, wklej ją na Discordzie', recNone = 'Jeszcze nikt nic nie wymienił.', recHelp = 'z pomocą kolegi',
    recNew = '%s: %s, nowy rekord serwera!', recTime = '%s: %s', recPlace = '%s: %s, %d. miejsce w tabeli',
    r_wheel = 'Koło', r_arm = 'Koło z wahaczem', r_front = 'Przedni zderzak', r_rear = 'Tylny zderzak', r_side = 'Bok auta', r_wing = 'Spojler', r_glass = 'Przednia szyba',
    chat = 'Naprawa: %s. Razem %s', volume = 'Głośność', crew = 'Pokazuj mechanika', crewWhy = 'Model mechanika nie działa: %s', crewLoad = 'Model mechanika: pobieranie...', pitWish = 'Z okna pit stopu gry: %s', pitWheels = 'koła: %d', pitUndo = 'Opony i paliwo zakładasz sam: wybór z okna gry jest na liście prac', camWhy = 'Gra nie oddała kamery: %s', wing = 'spojler', glass = 'szyba', arm = 'wahacz', wheel = 'koło',
    kSpace = 'SPACJA', kBack = 'BACKSPACE', kArrows = '← →', kMouse = 'LEWY PRZYCISK MYSZY', kTrigger = 'SPUST',
    ballOff = 'Odkręć sworzeń wahacza', ballOn = 'Dokręć sworzeń wahacza', rodOff = 'Odkręć drążek kierowniczy', rodOut = 'Wyjmij krzywy drążek', rodIn = 'Załóż nowy drążek', rodOn = 'Dokręć drążek',
    discOff = 'Odkręć zacisk hamulca', discOut = 'Zdejmij starą tarczę i klocki', discIn = 'Załóż nową tarczę i klocki', discOn = 'Dokręć zacisk hamulca', bearOff = 'Ściągnij stare łożysko', bearOn = 'Wciśnij nowe łożysko',
    toe = 'Ustaw zbieżność', toe1 = 'Skręcaj drążek: krótszy', toe2 = 'Skręcaj drążek: dłuższy', toe3 = 'Zablokuj nakrętką', toeHold = '%s, trzymaj {K}', toeNow = 'zbieżność %+.1f mm', toeOk = 'Zbieżność ustawiona: %+.1f mm', toeBad = 'Zbieżność krzywo: %+.1f mm, auto będzie ściągać',
    glassPress = 'Dociśnij szybę', glue = 'Trzymaj {K} i puść na końcu krawędzi', glueLet = 'KONIEC KRAWĘDZI, PUŚĆ {K}!', glueBad = 'Przerwa w kleju albo nadmiar, popraw tę krawędź', glueOk = 'Równa warstwa kleju',
    hoodOff = 'Odkręć osłonę silnika', hoodUp = 'Podnieś maskę', hoodDown = 'Zamknij maskę', hoodOn = 'Przykręć osłonę silnika', hoodUpO = 'Zdejmij osłonę silnika', hoodDownO = 'Załóż osłonę silnika',
    bayCheck = 'Sprawdź: %s', bayOff = 'Odkręć: %s', bayOut = 'Wyjmij: %s', bayIn = 'Załóż nowe: %s', bayOn = 'Dokręć: %s', bayFill = 'Dolej płynu chłodzącego', bayInOld = 'Załóż z powrotem: %s', bayClip = 'Odepnij: %s', bayClipOn = 'Zapnij: %s',
    oil = 'Dolej oleju', oilHold = 'Trzymaj {K} i patrz na bagnet', oilMin = 'MIN', oilMax = 'MAX', standIn = 'Podstaw podpórkę pod auto', standOut = 'Wyjmij podpórkę', under = 'pod autem',
    scan = 'Podłącz komputer diagnostyczny', look = 'Obejrzyj koło', smallOff = 'Odkręć: %s', smallOn = 'Załóż i dokręć: %s',
    n_coil = 'cewki', n_plugs = 'świece', n_filter = 'filtr powietrza', n_turbo = 'turbosprężarka', n_pump = 'pompa paliwa', n_alternator = 'alternator', n_radiator = 'chłodnica', n_motor = 'silnik', n_oil = 'olej',
    n_exhaust = 'wydech', n_sump = 'miska olejowa', n_gearbox = 'skrzynia biegów', n_rod = 'drążek kierowniczy', n_brake = 'hamulec', n_bearing = 'łożysko koła', n_puncture = 'przebita opona', n_lights = 'światła', n_wipers = 'wycieraczki', n_drs = 'DRS',
    q_misfire = 'silnik przerywa', q_weak = 'silnik słabnie', q_cutout = 'silnik gaśnie na pełnym gazie', q_volts = 'spada napięcie', q_hot = 'silnik się grzeje', q_loud = 'głośny wydech', q_leak = 'wyciek oleju', q_gears = 'biegi się blokują',
    b_stuck = 'skrzynia zacina się', b_stuck2 = 'skrzynia zacięta na %d. biegu', b_nogear = 'nie wchodzi %d. bieg', b_popout = 'wyskakuje %d. bieg', boxGrind = 'Skrzynia zgrzyta, zjedź do boksu, zanim się zatnie', boxStuck = 'Skrzynia zacięta na %d. biegu!', boxNo = 'Nie wchodzi %d. bieg, omiń go', boxPop = 'Wyskoczył %d. bieg!', t_stuck = 'skrzynia: zacięcie', t_nogear = 'skrzynia: bieg nie wchodzi', t_popout = 'skrzynia: bieg wyskakuje',
    q_crooked = 'kierownica stoi krzywo', q_brakes = 'ściąga przy hamowaniu', q_hum = 'huczy koło', q_slowflat = 'schodzi powietrze', q_dark = 'nie działają światła', q_wiper = 'nie działają wycieraczki', q_drsOff = 'nie działa DRS',
    y_ign = 'zapłon', y_air = 'dolot powietrza', y_feed = 'zasilanie paliwem', y_power = 'ładowanie', y_cool = 'chłodzenie',
    signs = 'Objaw: %s', scanDone = 'Komputer wskazuje: %s', scanNone = 'Komputer nie widzi błędów silnika', cond = '%s: stan %d%%', lookOk = '%s: koło w porządku', lookBad = '%s: %s', still = 'Usterka została: %s', stillShort = 'objaw nie zniknął',
    mScan = 'Komputer diagnostyczny', mLook = 'Obejrzyj wszystkie koła', mOil = 'Dolej oleju', mToe = 'Zbieżność: %s', check = 'sprawdź', doIt = 'podłącz', lookIt = 'obejrzyj', pour = 'dolej', set = 'ustaw', mPart = '%s (stan %d%%)', oilAsk = 'Poziom zobaczysz na bagnecie',
    effMotorPart = 'Jak zostawisz: objaw zostanie', effSump = 'Jak zostawisz: skończy się olej, a za tobą będzie ślisko', effExhaust = 'Jak zostawisz: głośno i trochę słabszy silnik', effGearbox = 'Jak zostawisz: będzie coraz gorzej, aż do zacięcia', effRadiator = 'Jak zostawisz: silnik się przegrzeje', effWheelPart = 'Jak zostawisz: gorsze prowadzenie', effSmall = 'Jak zostawisz: dalej nie będzie działać',
    job8 = 'wymienia drążek', job9 = 'naprawia hamulec', job10 = 'wymienia łożysko', job11 = 'pracuje pod autem', job12 = 'ustawia zbieżność', job13 = 'wymienia', job14 = 'szuka usterki',
    gOil = 'Ciśnienie oleju', gWater = 'Woda', gFuel = 'Paliwo', gVolt = 'Napięcie', oilAhead = 'Olej na torze! Cieknie: %s', oilSlip = 'Jedziesz po oleju!', oilOut = 'Skończył się olej, silnik się niszczy!', hotNow = 'Silnik się przegrzewa!',
    air = 'Ciśnienie w oponie', air1 = 'Spuszczaj powietrze', air2 = 'Pompuj koło',
    camber = 'Pochylenie koła', camber1 = 'Obracaj śrubę mimośrodową: w minus', camber2 = 'Obracaj śrubę mimośrodową: w plus',
    toeSet = 'Zbieżność', toeSet1 = 'Skręcaj drążek: zbieżnie', toeSet2 = 'Skręcaj drążek: rozbieżnie',
    height = 'Wysokość zawieszenia', height1 = 'Kręć nakrętką amortyzatora: niżej', height2 = 'Kręć nakrętką amortyzatora: wyżej',
    trim = 'Regulacja', trim1 = 'Kręć śrubą: mniej', trim2 = 'Kręć śrubą: więcej', knob = 'Pokrętło w kabinie', knob1 = 'Kręć pokrętłem: mniej', knob2 = 'Kręć pokrętłem: więcej',
    damp = 'Pokrętło amortyzatora', clickNow = 'Naciskaj {K}: klik %d z %d', dialVal = 'jest %s, ma być %s', dialClick = 'kliki: jest %s, ma być %+d', dialGood = 'Dobrze, teraz zablokuj nakrętką', dialMore = 'Za mało, kręć dalej', dialLess = 'Za dużo, cofnij', dialFirst = 'Najpierw ustaw właściwą wartość',
    springOff = 'Odkręć amortyzator', springOut = 'Wyjmij amortyzator ze sprężyną', springIn = 'Załóż amortyzator: %s', springOn = 'Przykręć amortyzator',
    setOff = 'Odkręć: %s', setArb = 'Przełóż łącznik: %s', setDo = 'Zmień: %s', setBack = 'Ustaw jak było: %s', setOn = 'Dokręć: %s', flash = 'Wgraj z laptopa: %s', n_arbF = 'przedni stabilizator', n_arbR = 'tylny stabilizator', n_diff = 'dyferencjał', n_gears = 'przełożenia skrzyni',
    v_PRESSURE = 'ciśnienie', v_CAMBER = 'pochylenie', v_TOE = 'zbieżność', v_HEIGHT = 'wysokość', v_SPRING = 'sprężyna', v_PACKER = 'odbój', v_BUMPSTOP = 'twardość odboju', v_BUMP = 'dobicie', v_REBOUND = 'odbicie', v_FASTBUMP = 'szybkie dobicie', v_FASTREBOUND = 'szybkie odbicie',
    v_ARBF = 'przedni stabilizator', v_ARBR = 'tylny stabilizator', v_DIFFPOWER = 'dyferencjał na gazie', v_DIFFCOAST = 'dyferencjał bez gazu', v_DIFFPRE = 'napięcie dyferencjału', v_GEAR = '%d. bieg', v_FINAL = 'przełożenie główne', v_WINGF = 'przednie skrzydło', v_WINGR = 'tylne skrzydło',
    v_BIAS = 'balans hamulców', v_BRAKE = 'siła hamowania', v_LIMITER = 'ogranicznik obrotów', v_ABS = 'ABS', v_TC = 'kontrola trakcji', v_TURBO = 'turbo',
    setup = 'setup', job15 = 'zmienia setup', tuneRow = 'Setup: %s', tuneN = 'zmiany: %d', tuneCabin = 'kabina', tuneLaptop = 'laptop', tuneMust = 'Tę zmianę możesz tylko cofnąć w menu setupu gry', tuneMenu = 'Zmień setup (menu gry)', tuneOpen = 'otwórz', tuneNoMenu = 'Otwórz menu gry klawiszem ESC i wejdź w setup',
    tuneHead = 'Setup zmieniony w menu gry, zmiany do zrobienia przy aucie: %d', tuneUndo = 'Albo cofnij te zmiany w menu setupu, wtedy pojedziesz od razu', tuneEdit = 'Setup w menu się zmienił, zatwierdź nową listę', tuneNew = 'Lista zmieniona według setupu w menu gry',
    tuneFree = 'Setup wczytaj i ustaw teraz. Po wyjeździe z boksu każdą zmianę zrobisz ręcznie przy aucie', tuneShut = 'Setup zamknięty: następne zmiany zrobisz ręcznie w boksie', tuneShutFree = 'Setup zamknięty, ale raz możesz jeszcze wczytać gotowy plik', tuneOnce = 'Raz możesz jeszcze wczytać gotowy setup. Pojedyncze zmiany zrobisz ręcznie przy aucie',
    tuneUsed = 'Setup wczytany, to było jedyne wczytanie. Następne zmiany zrobisz ręcznie', tuneBack = 'Wracasz do tej samej sesji: ustaw w menu setup, który był w aucie, albo zrób zmiany ręcznie', tuneGrid = 'Setup zmieniony w menu gry: cofnij zmiany albo wystartujesz z boksu', tunePit = 'Setup zmieniony bez pracy przy aucie: start z boksu',
    tuneCalm = 'Każdą zmianę w tym menu zrobisz potem ręcznie przy aucie. Paliwo i opony: jak dotąd', tuneCost = 'Do zrobienia ręcznie przy aucie: %d, ok. %s', tuneState = 'Setup ręczny: %s', tuneStOpen = 'otwarty do pierwszego wyjazdu z boksu', tuneStOnce = 'zamknięty, jedno wczytanie wolne', tuneStShut = 'zamknięty, zmiany tylko przy aucie', testSetup = 'Setup: pozwól wczytać od nowa',
    winReset = 'Okna na domyślne miejsca', winEdit = 'Ustaw okna (przeciągnij myszą)', winSize = 'Rozmiar okien', winGauge = 'Pokazuj wskaźniki', vrFar = 'VR: odległość okien', vrUp = 'VR: wysokość okien', winHere = 'Przeciągnij mnie myszą',
    testFault = 'Wywołaj awarię:', testTitle = 'FR Pit Repair: test uszkodzeń', testOn = 'Tryb testowy: włączony. Awarie: ikona „test uszkodzeń” obok.', testOff = 'Tryb testowy: wyłączony (TEST_MODE = 0)', testNone = 'Awarii nie ma na liście, bo admin ich nie włączył. Wpisz FAULTS = WSZYSTKO.', testHint = 'Tryb testowy: uszkodzenia wywołasz z ikony żarówki w czacie, „test uszkodzeń”',
    setTitle = 'FR Pit Repair: sterowanie', setLang = 'Język: %s (zmień)', setInfo = 'Klawiatura: spacja, strzałki, T, Backspace.\nPad: A, krzyżak, X, B. Kierownica: przypisz niżej.',
    bAct = 'Akcja', bPrev = 'Poprzednia śruba', bNext = 'Następna śruba', bQuit = 'Przerwij',
    test = 'Test (stań w swoim boksie):', testFront = 'Rozbij przód i szybę', testRear = 'Rozbij tył', testWheel = 'Skrzyw prawe przednie koło', testAll = 'Wszystko', testClear = 'Wyczyść uszkodzenia',
  },
  EN = {
    title = 'Car repair', prompt = 'Your car is damaged',
    jackIn = 'Slide the jack in', jackUp = 'Raise the car', jackDown = 'Lower the car', pump = 'Pump: keep pressing {K}',
    nutsOff = 'Undo the wheel nuts', wheelOff = 'Take the wheel off', armOff = 'Undo the suspension arm', armOut = 'Take the bent arm out', armIn = 'Fit the new arm',
    armOn = 'Tighten the arm', wheelOn = 'Fit the wheel', nutsOn = 'Tighten the wheel nuts',
    boltsOff = 'Undo the damaged part', partOff = 'Take the part off', partOn = 'Fit the new part', panel = 'Replace the damaged part', boltsOn = 'Bolt the new part on',
    engine = 'Repair the engine', tape = 'Tape it up', tapeHint = '{K}: tape it up (faster, but less downforce)',
    tap = 'Press {K}', hold = 'Hold {K}', torque = 'Hold {K}, let go in the green', release = 'LET GO {K}!', letGo = 'Let go of {K}',
    move = '{K}: another bolt', moveToe = '{K}: direction or nut', moveVR = 'Look at a point or touch it with your hand', moveMouse = 'Point at a bolt',
    nutSwap = 'Replace the stripped nuts', looseWheel = 'loose wheel', quit = '{K}: stop', quitNo = 'Fit the wheel and lower the car first', edit = '{K}: change the job list, hold: stop', editVR = 'Stick down: change the job list', editTitle = 'Change the job list', editStart = 'Carry on', editGo = '{K}: confirm and carry on', editBtn = 'Confirm and carry on', editQuit = '{K}: no changes', editHint = 'A part you undid but do not replace goes back on', editDone = 'Job list changed', editGood = 'this part is fine, you can change the job list', mateRow = 'done by %s', partBack = 'the old part', boltsBack = 'Bolt the part on',
    laneAsk = 'Pit lane: choose your jobs now', laneOpen = '{K}: open the job list', laneTitle = 'Job list, you start in the box', laneStart = 'Done, hide the list', laneGo = '{K}: done, hide the list', laneBtn = 'Done, hide the list', laneKept = 'List saved, confirm it in the box', laneReady = 'List from the pit lane, just confirm it', kDown = 'D-pad down',
    w0 = 'front left', w1 = 'front right', w2 = 'rear left', w3 = 'rear right', s0 = 'left side', s1 = 'right side',
    z0 = 'front', z1 = 'rear', z2 = 'left side', z3 = 'right side', zengine = 'engine',
    ok = 'Good: %d Nm', loose = 'Too loose: %d Nm', cross = 'Right torque, wrong order: the wheel holds less', again = 'Redo this bolt: %d to %d Nm', pickNext = 'Pick the next bolt', besideNut = 'Pick the opposite nut', torqueBlind = 'Hold {K}: %d to %d Nm', lEASY = 'easy', lNORMAL = 'normal', lHARD = 'hard', lEXPERT = 'expert', strip = 'Stripped thread!', tornOff = 'Stripped thread: undo the nut', tornStud = 'Knock the old stud out', tornNew = 'Fit a new stud', tornCentre = 'Fit a new nut', tornLeave = 'Leave the stripped nut', leaveHint = '{K}: leave it and take the risk', tornLeft = 'Left as it is: the wheel holds less', nutFirst = 'Finish the nuts first', done = 'Repair finished: %s',
    crash = 'Damage: %s. Head for the pits.', wobble = 'Loose wheel, come to the pits!', lost = 'You lost a wheel!',
    service = 'Pit box: tyres, fuel, repairs', serviceAct = 'Hold {K} to open the job list', menu = 'What are you doing in the pits?',
    start = 'Start', jobs = 'jobs: %d', nothing = 'nothing selected', fixIt = 'replace', leave = 'leave it', tight = 'tighten', newT = 'new: %s', oldT = 'keep the old one', noWheel = 'no wheel',
    allWheels = 'All wheels', mWheel = 'Wheel: %s', mArm = 'Suspension arm: %s', mZone = 'Bodywork: %s', mFuel = 'Fuel (%d L now)', mWing = 'Rear wing', mGlass = 'Windscreen', mEngine = 'Engine', full = 'fill up',
    menuGo = '{K}: confirm and start', menuGoTop = 'Confirm: the "Start" row at the top, {K}', menuGoBtn = 'Confirm and start', menuNone = 'Choose what you want to do', menuQuit = '{K}: close',
    menuKeys = 'Up/down: select    Left/right: change    {K}: change', menuWheel = '{K}: change', menuVR = 'Look at a row or use the stick. {K}: change', menuMouse = 'Click a row to change it', menuRoll = 'Click a row to change it. Mouse wheel: scroll',
    wheelOnNew = 'Fit the new wheel: %s', wheelOnOld = 'Refit the old wheel',
    wingOff = 'Undo the rear wing', wingOut = 'Take the wing off', wingIn = 'Fit the new wing', wingOn = 'Bolt the wing on',
    sealOff = 'Cut the windscreen seal', glassOut = 'Take the cracked glass out', glassIn = 'Fit the new windscreen', sealOn = 'Glue the windscreen frame',
    capOff = 'Open the fuel cap', fuel = 'Refuel', capOn = 'Close the fuel cap', fuelHold = 'Hold {K}: refuelling', about = 'about %s',
    effZone = 'If you leave it: worse aerodynamics', effArm = 'If you leave it: the car pulls to one side', effWing = 'If you leave it: less rear grip at high speed',
    effGlass = 'If you leave it: poor visibility', effEngine = 'If you leave it: less power', effLoose = 'If you leave it: pulls, brakes later, the wheel may come off', effFlat = 'If you leave it: you drive on a flat tyre',
    pull = 'Loose wheel: the car pulls and brakes later', helpHead = '%s: %s', helpAct = 'Hold {K} to help', helpWork = 'You are helping, hold {K}', helpMenu = '{K}: job list for your own car', helpPick = 'Hold {K} to pick a job', helpTitle = 'Your job on the car of: %s', takeIt = 'take it', menuTake = 'Up/down: select    {K}: take this job', menuTakeVR = 'Look at a row. {K}: take this job',
    waiting = 'Waiting for your team-mate', wait = '%s: %s', taken = 'Somebody else took this job', mateGone = 'Your team-mate stopped the repair', mateDone = 'Done, thanks for helping!', quitMate = 'Your team-mate is still working on the car', t_wheel = 'wheel', t_arm = 'wheel with arm', t_tight = 'tightening the wheel', askWait = 'Asking your team-mate...', helped = 'Helping: %s',
    job1 = 'changing a wheel', job2 = 'replacing a suspension arm', job3 = 'repairing bodywork', job4 = 'replacing the rear wing', job5 = 'replacing the windscreen', job6 = 'repairing the engine', job7 = 'refuelling',
    recTitle = 'Fastest repairs', recCopy = 'Copy the table for Discord', recCopied = 'Table copied, paste it on Discord', recNone = 'Nobody has replaced anything yet.', recHelp = 'with a team-mate',
    recNew = '%s: %s, new server record!', recTime = '%s: %s', recPlace = '%s: %s, no. %d in the table',
    r_wheel = 'Wheel', r_arm = 'Wheel with arm', r_front = 'Front bumper', r_rear = 'Rear bumper', r_side = 'Side panel', r_wing = 'Rear wing', r_glass = 'Windscreen',
    chat = 'Repair: %s. Total %s', volume = 'Volume', crew = 'Show the mechanic', crewWhy = 'The mechanic model does not work: %s', crewLoad = 'Mechanic model: downloading...', pitWish = 'From the game\'s pit window: %s', pitWheels = 'wheels: %d', pitUndo = 'You fit tyres and fuel yourself: your choice from the game window is on the job list', camWhy = 'The game did not give the camera: %s', wing = 'rear wing', glass = 'windscreen', arm = 'suspension arm', wheel = 'wheel',
    kSpace = 'SPACE', kBack = 'BACKSPACE', kArrows = '← →', kMouse = 'LEFT MOUSE BUTTON', kTrigger = 'TRIGGER',
    ballOff = 'Undo the ball joint', ballOn = 'Tighten the ball joint', rodOff = 'Undo the tie rod', rodOut = 'Take the bent tie rod out', rodIn = 'Fit the new tie rod', rodOn = 'Tighten the tie rod',
    discOff = 'Undo the brake caliper', discOut = 'Take the old disc and pads off', discIn = 'Fit the new disc and pads', discOn = 'Tighten the brake caliper', bearOff = 'Pull the old bearing', bearOn = 'Press the new bearing in',
    toe = 'Set the toe', toe1 = 'Turn the tie rod: shorter', toe2 = 'Turn the tie rod: longer', toe3 = 'Lock it with the nut', toeHold = '%s, hold {K}', toeNow = 'toe %+.1f mm', toeOk = 'Toe set: %+.1f mm', toeBad = 'Toe is off: %+.1f mm, the car will pull',
    glassPress = 'Press the windscreen down', glue = 'Hold {K}, let go at the end of the edge', glueLet = 'END OF THE EDGE, LET GO {K}!', glueBad = 'Gap or too much glue, redo this edge', glueOk = 'Even bead of glue',
    hoodOff = 'Undo the engine cover', hoodUp = 'Open the bonnet', hoodDown = 'Close the bonnet', hoodOn = 'Bolt the engine cover on', hoodUpO = 'Take the engine cover off', hoodDownO = 'Fit the engine cover',
    bayCheck = 'Check: %s', bayOff = 'Undo: %s', bayOut = 'Take out: %s', bayIn = 'Fit new: %s', bayOn = 'Tighten: %s', bayFill = 'Top up the coolant', bayInOld = 'Refit: %s', bayClip = 'Unclip: %s', bayClipOn = 'Clip on: %s',
    oil = 'Top up the oil', oilHold = 'Hold {K} and watch the dipstick', oilMin = 'MIN', oilMax = 'MAX', standIn = 'Put the stand under the car', standOut = 'Take the stand out', under = 'under the car',
    scan = 'Plug in the diagnostic computer', look = 'Inspect the wheel', smallOff = 'Undo: %s', smallOn = 'Fit and tighten: %s',
    n_coil = 'ignition coils', n_plugs = 'spark plugs', n_filter = 'air filter', n_turbo = 'turbocharger', n_pump = 'fuel pump', n_alternator = 'alternator', n_radiator = 'radiator', n_motor = 'engine', n_oil = 'oil',
    n_exhaust = 'exhaust', n_sump = 'oil sump', n_gearbox = 'gearbox', n_rod = 'tie rod', n_brake = 'brake', n_bearing = 'wheel bearing', n_puncture = 'punctured tyre', n_lights = 'lights', n_wipers = 'wipers', n_drs = 'DRS',
    q_misfire = 'engine misfires', q_weak = 'engine lacks power', q_cutout = 'engine cuts out at full throttle', q_volts = 'voltage is dropping', q_hot = 'engine runs hot', q_loud = 'loud exhaust', q_leak = 'oil leak', q_gears = 'gears get stuck',
    b_stuck = 'gearbox is jamming', b_stuck2 = 'gearbox stuck in gear %d', b_nogear = 'gear %d does not engage', b_popout = 'gear %d pops out', boxGrind = 'The gearbox is grinding, pit before it jams', boxStuck = 'Gearbox stuck in gear %d!', boxNo = 'Gear %d does not engage, skip it', boxPop = 'Gear %d popped out!', t_stuck = 'gearbox: jam', t_nogear = 'gearbox: dead gear', t_popout = 'gearbox: gear pops out',
    q_crooked = 'steering wheel off centre', q_brakes = 'pulls under braking', q_hum = 'a wheel is humming', q_slowflat = 'slow puncture', q_dark = 'lights are out', q_wiper = 'wipers are out', q_drsOff = 'DRS is out',
    y_ign = 'ignition', y_air = 'air intake', y_feed = 'fuel supply', y_power = 'charging', y_cool = 'cooling',
    signs = 'Symptom: %s', scanDone = 'The computer points to: %s', scanNone = 'The computer finds no engine faults', cond = '%s: condition %d%%', lookOk = '%s: wheel is fine', lookBad = '%s: %s', still = 'Fault still there: %s', stillShort = 'the symptom is still there',
    mScan = 'Diagnostic computer', mLook = 'Inspect all wheels', mOil = 'Top up the oil', mToe = 'Toe: %s', check = 'check', doIt = 'plug in', lookIt = 'inspect', pour = 'top up', set = 'set', mPart = '%s (condition %d%%)', oilAsk = 'The dipstick shows the level',
    effMotorPart = 'If you leave it: the symptom stays', effSump = 'If you leave it: you run out of oil and leave a slick', effExhaust = 'If you leave it: loud and slightly less power', effGearbox = 'If you leave it: it keeps getting worse', effRadiator = 'If you leave it: the engine overheats', effWheelPart = 'If you leave it: worse handling', effSmall = 'If you leave it: it stays broken',
    job8 = 'replacing a tie rod', job9 = 'repairing a brake', job10 = 'replacing a wheel bearing', job11 = 'working under the car', job12 = 'setting the toe', job13 = 'replacing', job14 = 'looking for the fault',
    gOil = 'Oil pressure', gWater = 'Water', gFuel = 'Fuel', gVolt = 'Voltage', oilAhead = 'Oil on track! Leaking: %s', oilSlip = 'You are driving on oil!', oilOut = 'No oil left, the engine is wearing out!', hotNow = 'The engine is overheating!',
    air = 'Tyre pressure', air1 = 'Let air out', air2 = 'Inflate the tyre',
    camber = 'Wheel camber', camber1 = 'Turn the eccentric bolt: more negative', camber2 = 'Turn the eccentric bolt: less negative',
    toeSet = 'Toe', toeSet1 = 'Turn the tie rod: toe in', toeSet2 = 'Turn the tie rod: toe out',
    height = 'Suspension height', height1 = 'Turn the damper collar: lower', height2 = 'Turn the damper collar: higher',
    trim = 'Adjustment', trim1 = 'Turn the bolt: less', trim2 = 'Turn the bolt: more', knob = 'Knob in the cabin', knob1 = 'Turn the knob: less', knob2 = 'Turn the knob: more',
    damp = 'Damper knob', clickNow = 'Keep pressing {K}: click %d of %d', dialVal = 'now %s, target %s', dialClick = 'clicks: now %s, target %+d', dialGood = 'Good, now lock it with the nut', dialMore = 'Not enough, keep turning', dialLess = 'Too much, turn it back', dialFirst = 'Set the right value first',
    springOff = 'Undo the damper', springOut = 'Take the damper and spring out', springIn = 'Fit the damper: %s', springOn = 'Bolt the damper on',
    setOff = 'Undo: %s', setArb = 'Move the drop link: %s', setDo = 'Change: %s', setBack = 'Set it back: %s', setOn = 'Tighten: %s', flash = 'Upload from the laptop: %s', n_arbF = 'front anti-roll bar', n_arbR = 'rear anti-roll bar', n_diff = 'differential', n_gears = 'gear ratios',
    v_PRESSURE = 'pressure', v_CAMBER = 'camber', v_TOE = 'toe', v_HEIGHT = 'height', v_SPRING = 'spring', v_PACKER = 'bump stop gap', v_BUMPSTOP = 'bump stop rate', v_BUMP = 'bump', v_REBOUND = 'rebound', v_FASTBUMP = 'fast bump', v_FASTREBOUND = 'fast rebound',
    v_ARBF = 'front anti-roll bar', v_ARBR = 'rear anti-roll bar', v_DIFFPOWER = 'diff power', v_DIFFCOAST = 'diff coast', v_DIFFPRE = 'diff preload', v_GEAR = 'gear %d', v_FINAL = 'final drive', v_WINGF = 'front wing', v_WINGR = 'rear wing',
    v_BIAS = 'brake bias', v_BRAKE = 'brake power', v_LIMITER = 'engine limiter', v_ABS = 'ABS', v_TC = 'traction control', v_TURBO = 'turbo',
    setup = 'setup', job15 = 'changing the setup', tuneRow = 'Setup: %s', tuneN = 'changes: %d', tuneCabin = 'cabin', tuneLaptop = 'laptop', tuneMust = 'You can only undo this change in the game\'s setup menu', tuneMenu = 'Change the setup (game menu)', tuneOpen = 'open', tuneNoMenu = 'Open the game menu with ESC and go to the setup',
    tuneHead = 'Setup changed in the game menu, changes to make on the car: %d', tuneUndo = 'Or undo them in the setup menu, then you can go at once', tuneEdit = 'The setup in the menu has changed, confirm the new list', tuneNew = 'List updated to the setup in the game menu',
    tuneFree = 'Load and adjust your setup now. After you leave the box, every change is made by hand on the car', tuneShut = 'Setup closed: make further changes by hand in the box', tuneShutFree = 'Setup closed, but you can still load one setup file', tuneOnce = 'You can still load one setup file. Single changes are made by hand on the car',
    tuneUsed = 'Setup loaded, that was the only load. Make further changes by hand', tuneBack = 'Back in the same session: set the setup your car had in the menu, or make the changes by hand', tuneGrid = 'Setup changed in the game menu: undo it or you start from the pits', tunePit = 'Setup changed without working on the car: pit lane start',
    tuneCalm = 'Every change in this menu has to be made by hand on the car. Fuel and tyres: as before', tuneCost = 'To do by hand on the car: %d, about %s', tuneState = 'Manual setup: %s', tuneStOpen = 'open until you first leave the box', tuneStOnce = 'closed, one load left', tuneStShut = 'closed, changes only on the car', testSetup = 'Setup: allow loading again',
    winReset = 'Windows back to default places', winEdit = 'Arrange windows (drag with the mouse)', winSize = 'Window size', winGauge = 'Show the gauges', vrFar = 'VR: window distance', vrUp = 'VR: window height', winHere = 'Drag me with the mouse',
    testFault = 'Trigger a fault:', testTitle = 'FR Pit Repair: damage test', testOn = 'Test mode: on. Faults: see the "damage test" entry.', testOff = 'Test mode: off (TEST_MODE = 0)', testNone = 'No faults here because the admin has not enabled any. Set FAULTS = WSZYSTKO.', testHint = 'Test mode: cause damage from the light bulb icon in chat, "damage test"',
    setTitle = 'FR Pit Repair: controls', setLang = 'Language: %s (change)', setInfo = 'Keyboard: space, arrows, T, Backspace.\nGamepad: A, D-pad, X, B. Wheel: assign below.',
    bAct = 'Action', bPrev = 'Previous bolt', bNext = 'Next bolt', bQuit = 'Stop',
    test = 'Test (park in your own box):', testFront = 'Smash the front and windscreen', testRear = 'Smash the rear', testWheel = 'Bend the front right wheel', testAll = 'Everything', testClear = 'Clear damage',
  },
}

function L.newDamage()
  return { body = { [0] = 0, 0, 0, 0 }, susp = { [0] = 0, 0, 0, 0 }, lost = { [0] = false, false, false, false }, engine = 1000,
    wing = false, wingKeeps = 0, glass = false,
    -- awarie skryptu: fault[id], wheel[koło][id]; known = kierowca wie, co to; seen[id] = sprawdzony stan w %; sys = układy wskazane przez komputer
    fault = {}, wheel = { [0] = {}, {}, {}, {} }, known = {}, wknown = { [0] = {}, {}, {}, {} }, seen = {}, sys = {}, cond = {}, straight = {}, toe = { [0] = 0, 0, 0, 0 }, oil = 1, heat = 0, volts = 1, flat = {} }
end

function L.faultCount(D)
  local n = 0
  for _ in pairs(D.fault) do n = n + 1 end
  for i = 0, 3 do for _ in pairs(D.wheel[i]) do n = n + 1 end end
  return n
end

-- Krzywy wahacz czy tylko drążek? straight[i] = zawieszenie całe, skrzywił się sam drążek
function L.badArm(D, cfg, i) return D.susp[i] >= cfg.SUSP_MIN and not D.straight[i] end

-- Co wymaga naprawy. blown: przebite opony odczytane z gry na żywo.
-- risk / strip: źle dokręcone nakrętki i zerwane gwinty na każdym kole.
function L.needs(D, cfg, blown, risk)
  local n = { wheels = {}, zones = {}, engine = D.engine < cfg.ENGINE_MIN and cfg.on.motor or false }
  for i = 0, 3 do
    if L.badArm(D, cfg, i) or next(D.wheel[i]) or D.lost[i] or (blown and blown[i]) or (risk and risk[i] > 0) then n.wheels[#n.wheels + 1] = i end
    if D.body[i] >= cfg.BODY_MIN then n.zones[#n.zones + 1] = i end
  end
  n.faults = L.faultCount(D)
  n.any = n.engine or n.faults > 0 or #n.wheels > 0 or #n.zones > 0 or D.wing or D.glass
  return n
end

-- Plan pracy: co kierowca chce zrobić.
-- wheel[i]: nil = zostaw, 'tight' = tylko dokręć, liczba = nowe koło z mieszanką o tym numerze
-- arm[i], zone[z], wing, glass, engine: tak/nie; fuel: ile litrów dolać
function L.defaultPlan(D, cfg, blown, risk, compound)
  local n = L.needs(D, cfg, blown, risk)
  local p = { wheel = {}, arm = {}, zone = {}, wing = D.wing, glass = D.glass, engine = n.engine, fuel = 0, bay = {}, under = {}, small = {}, on = { [0] = {}, {}, {}, {} } }
  for i = 0, 3 do
    p.arm[i] = L.badArm(D, cfg, i)
    for _, id in ipairs(L.WHEELS) do if D.wheel[i][id] and D.wknown[i][id] then p.on[i][id] = true end end
    if D.lost[i] or (blown and blown[i]) or D.wheel[i].puncture then p.wheel[i] = compound or 0
    elseif risk and risk[i] > 0 and not p.arm[i] then p.wheel[i] = 'tight' end
  end
  for _, z in ipairs(n.zones) do p.zone[z] = true end
  local blind -- jest objaw, ale nie wiadomo, co go daje
  for id in pairs(D.fault) do
    local f = L.FAULT[id]
    if not D.known[id] then blind = true
    elseif f.at == 'engine' then p.bay[id] = 'new'
    elseif f.at == 'under' then p.under[id] = true
    else p.small[id] = true end
  end
  if D.fault.sump and D.oil < 0.98 then p.bay.oil = 'new' end
  if cfg.DIAGNOSTICS == 'TOOL' then
    for _, id in ipairs(L.BAY) do local f = L.FAULT[id]; if f and f.sys and D.sys[f.sys] and not D.known[id] and not D.seen[id] and cfg.on[id] then p.bay[id] = 'check'; blind = false end end
    p.scan = blind or false
  end
  for i = 0, 3 do for id in pairs(D.wheel[i]) do if not D.wknown[i][id] then p.look = true end end end
  return p
end

-- Lista kroków. kind: tap = naciśnięcie, pump = kolejne naciśnięcia, hold = przytrzymanie, torque = dokręcanie z momentem, fuel = tankowanie
-- hasPart(id): czy część da się zdjąć z modelu auta; jeśli nie, jest jeden krok wymiany
function L.buildSteps(D, cfg, plan, hasPart, strip, compound)
  local s = {}
  local firm = { armOn = true, ballOn = true, boltsOn = true, wingOn = true, rodOn = true, discOn = true, bayOn = true, underOn = true, hoodOn = true, springOn = true, setOn = true }
  local function add(id, at, idx, kind, count, secs, part)
    local f = part and L.FAULT[part]
    if L.level.bolts and firm[id] and not (f and f.clips) then kind = 'torque' end
    if L.level.bolts and id == 'sealOn' then kind = 'torque' end
    local st = { id = id, at = at, idx = idx, kind = kind, n = count, secs = secs, part = part, scale = f and f.nm or nil }
    if id == 'nutsOn' and count == 1 then st.scale = 4.6 end -- centralna nakrętka: ok. 500 Nm z pistoletu
    s[#s + 1] = st
    return st
  end
  -- setup zmieniony w menu gry. tune: co pokazać na ekranie, sets: co jest zrobione po tym kroku
  local set = plan.setup or {}
  local function dial(id, at, idx, c, lock)
    local st = add(id, at, idx, id == 'damp' and 'clicks' or 'dial', id == 'damp' and 1 or lock and 3 or 2)
    st.tune, st.sets, st.clicks, st.key = { c }, { c }, c.n, c.name
  end
  -- diagnostyka na początku, bo od niej zależy reszta
  if plan.scan then add('scan', 'scan', 0, 'hold', 1, 4) end
  if plan.look then add('look', 'look', 0, 'hold', 4, 1.2).fix = 'look' end
  -- praca od spodu: jedna strona wysoko w górę, podstawka i na leżankę
  local under
  for _, id in ipairs(L.UNDER) do if plan.under and plan.under[id] and not (id == 'exhaust' and cfg.OPEN) then under = under or plan.side or L.underSide(plan) end end
  if set.under then under = under or plan.side or L.underSide(plan) end
  if under then
    if cfg.USE_JACK ~= 0 then
      add('jackIn', 'under', under, 'tap', 1).high = true
      add('jackUp', 'under', under, 'pump', 1).high = true
    end
    add('standIn', 'under', under, 'tap', 1)
    for _, id in ipairs(L.UNDER) do
      if plan.under[id] and not (id == 'exhaust' and cfg.OPEN) then
        local f = L.FAULT[id]
        add('underOff', 'under', under, 'hold', f.n, f.off, id)
        add('underOut', 'under', under, 'tap', 1, nil, id)
        add('underIn', 'under', under, 'tap', 1, nil, id)
        add('underOn', 'under', under, 'hold', f.n, f.on, id).fix = id
      end
    end
    for _, id in ipairs(L.SET_UNDER) do
      local list, arb = {}, id:find('^arb') ~= nil
      for _, c in ipairs(set.under or {}) do if c.part == id then list[#list + 1] = c end end
      if #list > 0 then
        add('setOff', 'under', under, 'hold', arb and 2 or 4, 0.6, id)
        add('setDo', 'under', under, arb and 'tap' or 'hold', arb and 1 or #list, 2, id).tune = list
        local st = add('setOn', 'under', under, 'hold', arb and 2 or 4, 0.7, id)
        st.sets, st.scale = list, 0.45
      end
    end
    add('standOut', 'under', under, 'tap', 1)
    if cfg.USE_JACK ~= 0 then add('jackDown', 'under', under, 'hold', 1, 1.5) end
  end
  for _, i in ipairs({ 0, 2, 1, 3 }) do -- podnośnik unosi całą stronę, więc najpierw oba lewe koła, potem prawe
    local want, arm, spring, height = plan.wheel[i], plan.arm[i], nil, nil
    for _, c in ipairs(set[i] or {}) do
      if c.id == 'spring' then spring = spring or {}; spring[#spring + 1] = c elseif c.id == 'height' then height = c end
    end
    if D.lost[i] and (arm or spring or height) and type(want) ~= 'number' then want = compound or 0 end -- bez koła nie da się wyjechać
    local on = plan.on and plan.on[i] or {}
    local off = arm or type(want) == 'number' or on.rod or on.brake or on.bearing or spring or height
    if off or want == 'tight' then
      if cfg.USE_JACK ~= 0 then
        add('jackIn', 'wheel', i, 'tap', 1)
        add('jackUp', 'wheel', i, 'pump', 1)
      end
      if not off and strip and strip[i] > 0 then add('nutSwap', 'wheel', i, 'hold', math.min(cfg.NUTS, strip[i]), 3.8) end
      if off and not D.lost[i] then
        add('nutsOff', 'wheel', i, 'hold', cfg.NUTS, cfg.NUTS == 1 and 1.2 or 0.6)
        add('wheelOff', 'wheel', i, 'tap', 1)
      end
      if arm then
        add('ballOff', 'wheel', i, 'hold', 1, 1.2)
        add('armOff', 'wheel', i, 'hold', 2, 0.8)
        add('armOut', 'wheel', i, 'tap', 1)
        add('armIn', 'wheel', i, 'tap', 1)
        add('armOn', 'wheel', i, 'hold', 2, 0.8)
        add('ballOn', 'wheel', i, 'hold', 1, 1)
      end
      if on.rod then
        add('rodOff', 'wheel', i, 'hold', 2, 0.8)
        add('rodOut', 'wheel', i, 'tap', 1)
        add('rodIn', 'wheel', i, 'tap', 1)
        local st = add('rodOn', 'wheel', i, 'hold', 2, 0.8); st.fix, st.scale = 'rod', 0.5
      end
      if on.brake then
        add('discOff', 'wheel', i, 'hold', 2, 0.8)
        add('discOut', 'wheel', i, 'tap', 1)
        add('discIn', 'wheel', i, 'tap', 1)
        add('discOn', 'wheel', i, 'hold', 2, 0.8).fix = 'brake'
      end
      if on.bearing then
        add('bearOff', 'wheel', i, 'hold', 1, 2.5)
        add('bearOn', 'wheel', i, 'hold', 1, 2.5).fix = 'bearing'
      end
      if spring then
        add('springOff', 'wheel', i, 'hold', 2, 0.8)
        add('springOut', 'wheel', i, 'tap', 1)
        add('springIn', 'wheel', i, 'tap', 1).tune = spring
        local st = add('springOn', 'wheel', i, 'hold', 2, 0.8)
        st.sets, st.scale = spring, 0.6
      end
      if height then dial('height', 'wheel', i, height, true) end
      if off then
        add('wheelOn', 'wheel', i, 'tap', 1)
        s[#s].tyre = type(want) == 'number' and want or nil
      end
      add('nutsOn', 'wheel', i, 'torque', cfg.NUTS).tight = not off or nil
      if cfg.USE_JACK ~= 0 then add('jackDown', 'wheel', i, 'hold', 1, 1.5) end
    end
  end
  -- zbieżność ustawia się po wymianie drążka, gdy auto stoi już na kołach
  for i = 0, 3 do if plan.on and plan.on[i].rod or plan.toe and plan.toe[i] then add('toe', 'toe', i, 'toe', 3) end end
  for z = 0, 3 do
    if plan.zone[z] then
      add('boltsOff', 'zone', z, 'hold', 4, 0.6)
      s[#s].tape = true
      if not hasPart or hasPart('z' .. z) then
        add('partOff', 'zone', z, 'tap', 1)
        add('partOn', 'zone', z, 'tap', 1)
      else add('panel', 'zone', z, 'hold', 1, 3) end
      add('boltsOn', 'zone', z, 'hold', 4, 0.8)
    end
  end
  if plan.wing then
    add('wingOff', 'wing', 0, 'hold', 2, 0.8)
    add('wingOut', 'wing', 0, 'tap', 1)
    add('wingIn', 'wing', 0, 'tap', 1)
    add('wingOn', 'wing', 0, 'hold', 2, 0.8)
  end
  if plan.glass then
    add('sealOff', 'glass', 0, 'hold', 4, 0.7)
    add('glassOut', 'glass', 0, 'tap', 1)
    add('sealOn', 'glass', 0, 'hold', 4, 1).glue = true -- klej na ramę, potem szyba i docisk
    add('glassIn', 'glass', 0, 'tap', 1)
    add('glassPress', 'glass', 0, 'hold', 4, 0.5)
  end
  local bay = {}
  for k, v in pairs(plan.bay or {}) do bay[k] = v or nil end
  if plan.engine then bay.motor = 'new' end
  if cfg.OPEN and plan.under and plan.under.exhaust then bay.exhaust = 'new' end -- w bolidzie wydech jest pod osłoną silnika
  if next(bay) then
    local hood = not hasPart or hasPart('hood')
    if hood then
      if cfg.OPEN then add('hoodOff', 'engine', 0, 'hold', 4, 0.4) end
      add('hoodUp', 'engine', 0, 'tap', 1)
    end
    for _, id in ipairs(L.BAY) do if bay[id] == 'check' then local st = add('bayCheck', 'engine', 0, 'hold', 1, 2, id); st.fix, st.own = 'check', true end end
    for _, id in ipairs(L.BAY) do
      local f = L.FAULT[id]
      if bay[id] ~= 'new' then
      elseif id == 'motor' then add('engine', 'engine', 0, 'hold', 1, cfg.ENGINE_SECS)
      elseif id == 'oil' then
        add('oil', 'engine', 0, 'oil', 1, nil, 'oil').fix = 'oil'
      elseif id == 'coil' and bay.plugs == 'new' then -- cewki i tak schodzą przy świecach
      else
        if id == 'plugs' then -- świece siedzą pod cewkami
          local c = L.FAULT.coil
          add('bayOff', 'engine', 0, 'hold', c.n, c.off, 'coil')
          add('bayOut', 'engine', 0, 'tap', 1, nil, 'coil')
        end
        add('bayOff', 'engine', 0, 'hold', f.n, f.off, id)
        add('bayOut', 'engine', 0, 'tap', 1, nil, id)
        add('bayIn', 'engine', 0, 'tap', 1, nil, id)
        add('bayOn', 'engine', 0, 'hold', f.n, f.on, id).fix = id
        if id == 'radiator' then add('bayFill', 'engine', 0, 'hold', 1, 3, id) end
        if id == 'plugs' then
          local c, new = L.FAULT.coil, bay.coil == 'new'
          add('bayIn', 'engine', 0, 'tap', 1, nil, 'coil').old = not new
          add('bayOn', 'engine', 0, 'hold', c.n, c.on, 'coil').fix = new and 'coil' or nil
        end
      end
    end
    if hood then
      add('hoodDown', 'engine', 0, 'tap', 1)
      if cfg.OPEN then add('hoodOn', 'engine', 0, 'hold', 4, 0.4).scale = 0.2 end
    end
  end
  for k, id in ipairs(L.SMALL) do
    if plan.small and plan.small[id] then
      add('smallOff', 'small', k, 'hold', 2, 0.6, id)
      add('smallOn', 'small', k, 'hold', 2, 0.6, id).fix = id
    end
  end
  if (plan.fuel or 0) > 0 then
    add('capOff', 'fuel', 0, 'tap', 1)
    add('fuel', 'fuel', 0, 'fuel', 1)
    s[#s].litres = plan.fuel
    add('capOn', 'fuel', 0, 'tap', 1)
  end
  -- regulacje na końcu, gdy auto stoi już na kołach: koła dookoła auta, potem reszta
  for _, i in ipairs({ 0, 1, 3, 2 }) do
    for _, id in ipairs({ 'damp', 'camber', 'toeSet', 'air' }) do
      for _, c in ipairs(set[i] or {}) do if c.id == id then dial(id, 'adj', i, c, id ~= 'air') end end
    end
  end
  for _, c in ipairs(set.front or {}) do dial('trim', 'trim', 0, c, true) end
  for _, c in ipairs(set.rear or {}) do dial('trim', 'trim', 1, c, true) end
  for _, c in ipairs(set.cabin or {}) do dial('knob', 'cabin', 0, c, false) end
  if set.laptop then
    local st = add('flash', 'laptop', 0, 'hold', 1, 2.5 + #set.laptop * 0.5)
    st.tune, st.sets, st.key = set.laptop, set.laptop, 'flash'
  end
  return s
end

function L.underSide(plan) -- z której strony wejść pod auto: tam, gdzie i tak robi się koła
  local n = { [0] = 0, 0 }
  for i = 0, 3 do if plan.arm[i] or plan.wheel[i] then n[i % 2] = n[i % 2] + 1 end end
  return n[0] > n[1] and 0 or 1
end

-- Zaznacza, które kroki tworzą jedną pracę: s.first, s.last, s.job (nazwa w tabeli rekordów albo nil)
function L.tagJobs(steps)
  local i, n = 1, 0
  while steps[i] do
    local j, has = i, {}
    while steps[j] and steps[j].at == steps[i].at and steps[j].idx == steps[i].idx do has[steps[j].id] = true; j = j + 1 end
    local job
    if has.wheelOff then job = not (has.rodOff or has.discOff or has.bearOff or has.springOff or has.height) and (has.armOff and 'arm' or 'wheel') or nil
    elseif has.partOff then job = steps[i].idx == 0 and 'front' or steps[i].idx == 1 and 'rear' or nil
    elseif has.panel and steps[i].idx > 1 then job = 'side'
    elseif has.wingOut then job = 'wing'
    elseif has.glassOut then job = 'glass' end
    steps[i].first, steps[j - 1].last = true, true
    n = n + 1
    for q = i, j - 1 do steps[q].job, steps[q].g = job, n end
    i = j
  end
  return steps
end

-- Prace, którymi mogą się podzielić kierowcy: { first, last, at, idx, kind, tyre, flag, by, done }
-- kind: W koło, A koło z wahaczem, T dokręcenie, Z nadwozie, S spojler, G szyba, E silnik, F paliwo, U od spodu, R zbieżność, K drobne, D komputer, L oględziny, C setup
function L.groups(steps)
  local r = {}
  for i, s in ipairs(steps) do
    local g = r[s.g]
    if not g then
      g = { first = i, at = s.at, idx = s.idx, tyre = '-', flag = '0', kind = ({ wheel = 'T', zone = 'Z', wing = 'S', glass = 'G', engine = 'E', fuel = 'F', under = 'U', toe = 'R', small = 'K', scan = 'D', look = 'L' })[s.at] or 'C', mask = 0 }
      r[s.g] = g
      if s.at == 'wheel' then g.gone = 8 end -- koła nie ma, dopóki nie znajdziemy kroku jego zdjęcia
    end
    g.last = i
    if s.id == 'armOff' then g.kind = 'A'
    elseif s.id == 'wheelOn' then
      if g.kind ~= 'A' then g.kind = 'W' end
      if s.tyre then g.tyre = string.char(48 + math.min(15, s.tyre)) end
    elseif s.id == 'wheelOff' then g.gone = 0
    elseif s.id == 'nutSwap' then g.swap = s.n
    elseif s.id == 'engine' then g.mask = L.setBit(g.mask, 8) end
    if s.fix and s.at == 'wheel' then for n, id in ipairs(L.WHEELS) do if s.fix == id then g.mask = L.setBit(g.mask, n) end end end
    if s.fix and (s.at == 'engine' or s.at == 'under') then for n, id in ipairs(s.at == 'engine' and L.BAY or L.UNDER) do if s.fix == id then g.mask = L.setBit(g.mask, n) end end end
    if s.own or s.sets then g.own = true end -- setup ustawia właściciel auta
  end
  for _, g in ipairs(r) do
    if g.kind == 'W' or g.kind == 'A' then g.flag = string.char(48 + g.mask + (g.gone or 0))
    elseif g.kind == 'E' or g.kind == 'U' then g.tyre, g.flag = string.char(48 + g.mask % 64), string.char(48 + math.floor(g.mask / 64)) end
    if g.kind == 'F' or g.kind == 'R' or g.kind == 'D' or g.kind == 'L' then g.own = true end -- to robi tylko właściciel auta
  end
  for _, g in ipairs(r) do if g.kind == 'T' then g.flag = tostring(g.swap or 0) end end
  return r
end

function L.setBit(m, n) return L.bit(m, n) and m or m + 2 ^ (n - 1) end
function L.bit(m, n) return math.floor(m / 2 ^ (n - 1)) % 2 == 1 end

-- Lista prac w wiadomości: 5 znaków na pracę. Stan: . wolna, * robi właściciel auta, ! gotowa, @+numer = robi ten gracz
function L.encodeJobs(groups, jacks) -- jacks: '|' i stan lewej, prawej strony: 0 = na ziemi, 1 = w górze, 2 = ktoś ją podnosi
  local t = {}
  for i, g in ipairs(groups) do
    if i > 15 then break end
    t[i] = g.kind .. g.idx .. (g.done and '!' or g.by == 0 and '*' or g.by and string.char(64 + (g.byId or 0) % 60) or g.own and '*' or '.') .. g.tyre .. g.flag
  end
  return table.concat(t) .. (jacks or '')
end

function L.sideState(text, side) return tostring(text or ''):match(side == 0 and '|(%d)%d$' or '|%d(%d)$') or '0' end

function L.decodeJobs(text)
  local r = {}
  for kind, idx, state, tyre, flag in tostring(text or ''):gmatch('([WATZSGEFURKDLC])(%d)(.)(.)(.)') do
    local job = { kind = kind, idx = tonumber(idx), state = state, tyre = tyre ~= '-' and tyre:byte() - 48 or nil, flag = flag, mask = 0 }
    if kind == 'W' or kind == 'A' then job.mask = (flag:byte() - 48) % 8; job.lost = flag:byte() - 48 >= 8
    elseif kind == 'E' or kind == 'U' then job.mask = tyre:byte() - 48 + (flag:byte() - 48) * 64; job.tyre = nil end
    r[#r + 1] = job
  end
  return r
end

-- Kroki jednej pracy u pomocnika: takie same jak u właściciela auta
function L.taskSteps(job, cfg, hasPart)
  local D, strip = L.newDamage(), { [0] = 0, 0, 0, 0 }
  local p = { wheel = {}, arm = {}, zone = {}, fuel = 0, on = { [0] = {}, {}, {}, {} }, bay = {}, under = {}, small = {} }
  if job.kind == 'W' or job.kind == 'A' then
    p.wheel[job.idx], p.arm[job.idx], D.lost[job.idx] = job.tyre, job.kind == 'A', job.lost
    for n, id in ipairs(L.WHEELS) do if L.bit(job.mask, n) then p.on[job.idx][id] = true end end
  elseif job.kind == 'T' then p.wheel[job.idx], strip[job.idx] = 'tight', tonumber(job.flag) or 0
  elseif job.kind == 'Z' then p.zone[job.idx] = true
  elseif job.kind == 'E' then for n, id in ipairs(L.BAY) do if L.bit(job.mask, n) then p.bay[id] = 'new' end end
  elseif job.kind == 'U' then p.side = job.idx; for n, id in ipairs(L.UNDER) do if L.bit(job.mask, n) then p.under[id] = true end end
  elseif job.kind == 'K' then p.small[L.SMALL[job.idx]] = true
  else p.wing, p.glass = job.kind == 'S', job.kind == 'G' end
  local steps = L.tagJobs(L.buildSteps(D, cfg, p, hasPart, strip, 0))
  for i = #steps, 1, -1 do -- zbieżność po drążku ustawia właściciel auta
    if steps[i].at == 'toe' then table.remove(steps, i) else steps[i].tape = nil end
  end
  return steps
end

-- Kroki podnośnika, które wypadają, gdy oba koła jednej strony robi się po kolei: { [numer kroku] = true }
function L.jackSkips(steps)
  local r, up, down = {}, {}, {}
  for i, s in ipairs(steps) do
    local side = s.idx % 2
    if s.gone then r[i] = true -- wypadło po zmianie listy
    elseif s.id == 'jackIn' or s.id == 'jackUp' then
      if up[side] then r[i] = true elseif s.id == 'jackUp' then up[side] = true end
    elseif s.id == 'jackDown' then
      if down[side] then r[down[side]] = true end
      down[side] = i
    end
  end
  return r
end

-- Zmiana zdania w trakcie pracy --------------------------------------------------------------------

L.BACK = { ballOff = 'ballOn', armOff = 'armOn', armOut = 'armIn', rodOff = 'rodOn', rodOut = 'rodIn', discOff = 'discOn', discOut = 'discIn', bearOff = 'bearOn', underOff = 'underOn', underOut = 'underIn',
  bayOff = 'bayOn', bayOut = 'bayIn', boltsOff = 'boltsOn', partOff = 'partOn', wingOff = 'wingOn', wingOut = 'wingIn', smallOff = 'smallOn', sealOff = 'sealOn', glassOut = 'glassIn', springOff = 'springOn', springOut = 'springIn', setOff = 'setOn' }
L.FITTED = { armIn = true, rodIn = true, discIn = true, underIn = true, bayIn = true, partOn = true, panel = true, wingIn = true, glassIn = true, springIn = true, setDo = true }
L.FRAME = { jackIn = true, jackUp = true, nutsOff = true, nutSwap = true, wheelOff = true, wheelOn = true, nutsOn = true, jackDown = true, standIn = true, standOut = true, hoodOff = true, hoodUp = true, hoodDown = true, hoodOn = true }

function L.key(s) return s.at .. (s.at == 'under' and '' or s.idx) end

-- Kroki pogrupowane w prace: { [klucz] = kroki }, kolejność kluczy
function L.byKey(steps)
  local r, order = {}, {}
  for _, s in ipairs(steps) do
    local k = L.key(s)
    if not r[k] then r[k] = {}; order[#order + 1] = k end
    table.insert(r[k], s)
  end
  return r, order
end

function L.sameJob(a, b)
  if not a or not b or #a ~= #b then return a == b end
  for i, s in ipairs(a) do
    local q = b[i]
    if s.id ~= q.id or s.part ~= q.part or s.tyre ~= q.tyre or s.litres ~= q.litres or s.fix ~= q.fix or s.idx ~= q.idx or not L.sameSets(s.sets, q.sets) then return false end
  end
  return true
end

-- Plan z tego, czego jeszcze nie zrobiono. left: lista { krok, dolane litry }
function L.planLeft(left, open)
  local p = { wheel = {}, arm = {}, zone = {}, fuel = 0, bay = {}, under = {}, small = {}, toe = {}, on = { [0] = {}, {}, {}, {} }, wing = false, glass = false, engine = false, scan = false, look = false }
  for _, s in ipairs(left) do
    local id, i = s.id, s.idx
    if s.sets and not s.back then
      p.setup = p.setup or {}
      for _, c in ipairs(s.sets) do p.setup[c.place] = p.setup[c.place] or {}; table.insert(p.setup[c.place], c) end
    end
    if s.back then -- odkładana część niczego nie zmienia
    elseif id == 'scan' or id == 'look' then p[id] = true
    elseif s.at == 'under' then p.side = i; if s.fix then p.under[s.fix] = true end
    elseif id == 'wheelOn' then if s.tyre then p.wheel[i] = s.tyre end
    elseif id == 'nutsOn' then if s.tight then p.wheel[i] = 'tight' end
    elseif id == 'armOn' then p.arm[i] = true
    elseif s.at == 'wheel' and s.fix then p.on[i][s.fix] = true
    elseif id == 'toe' then p.toe[i] = true
    elseif id == 'boltsOn' then p.zone[i] = true
    elseif id == 'wingOn' then p.wing = true
    elseif id == 'glassPress' then p.glass = true
    elseif id == 'engine' then p.engine = true
    elseif id == 'bayCheck' then p.bay[s.part] = 'check'
    elseif s.at == 'engine' and s.fix then if s.fix == 'exhaust' and open then p.under.exhaust = true else p.bay[s.fix] = 'new' end
    elseif s.at == 'small' and s.fix then p.small[s.fix] = true
    elseif id == 'fuel' then p.fuel = math.ceil(s.litres - (s.added or 0)) end
  end
  for i = 0, 3 do if p.on[i].rod then p.toe[i] = nil end end -- przyjdzie sama po drążku
  return p
end

function L.item(s) -- część, której dotyczy krok; nil = podnośnik, koło, podpórka albo maska
  if L.FRAME[s.id] then return nil end
  if s.key then return s.key end
  if s.at == 'wheel' then return s.id:match('^ball') and 'arm' or s.id:match('^%l+') end
  return s.part and s.part .. (s.id == 'bayCheck' and '?' or '') or s.at
end

-- Co jest teraz naprawdę rozkręcone: zrobione kroki bez tych, które kierowca już odwrócił albo skończył.
-- past: to samo sprzed poprzedniej zmiany listy, touched: następny krok jest zaczęty. half: { [część] = krok zrobiony do połowy }
L.UNDO = { wheelOn = { 'wheelOff' }, wheelOff = { 'wheelOn' }, nutsOn = { 'nutsOff', 'nutSwap', 'wheelOn', 'wheelOff' }, standOut = { 'standIn' }, hoodDown = { 'hoodUp' }, hoodOn = { 'hoodOff' }, jackDown = { 'jackIn', 'jackUp' } }
function L.trail(past, old, d, touched)
  local t, half = {}, {}
  local function find(list, id, part) for _, x in ipairs(list) do if x.id == id and (not part or x.part == part) then return x end end end
  local function drop(f) for k = #t, 1, -1 do if f(t[k]) then table.remove(t, k) end end end
  local function name(s) return L.item(s) or s.id:find('^nut') and 'nuts' or s.id:find('^hood') and 'hood' or nil end
  for _, s in ipairs(past or {}) do t[#t + 1] = s end
  for k, s in pairs(past and past.half or {}) do half[k] = s end
  for q = 1, d do
    local s, it = old[q], L.item(old[q])
    if name(s) then half[name(s)] = nil end
    if not it then
      for _, id in ipairs(L.UNDO[s.id] or {}) do drop(function(x) return x.id == id end) end
      if not L.UNDO[s.id] or s.id:find('^wheel') then drop(function(x) return x.id == s.id end); t[#t + 1] = s end
    elseif s.rev then drop(function(x) return L.item(x) == it and x.id == 'springIn' end) -- nowa sprężyna znów wyjęta
    elseif not (s.id == 'springOff' and find(t, 'springIn') or s.id == 'setOff' and find(t, 'setDo', s.part)) then
      drop(function(x) return L.item(x) == it and (x.id == s.id or s.back and (L.BACK[x.id] == s.id or s.id == 'glassIn')) end)
      if not s.back then t[#t + 1] = s
      elseif s.id == 'glassIn' or s.id == 'sealOn' and not find(t, 'glassOut') then half[it] = find(old, 'glassPress') end -- stara szyba przyklejona, ale niedociśnięta
    end
  end
  local left = {}
  for q = d + 1, #old do left[L.item(old[q]) or ''] = true end
  drop(function(x) local it = L.item(x); return it and not left[it] end)
  local s = touched and old[d + 1]
  if s and (L.item(s) == nil or L.BACK[s.id] or s.id:find('On$') or s.id == 'glassPress') and name(s) then half[name(s)] = s end
  t.half = half
  return t
end

-- Dokończenie zaczętej pracy po zmianie listy. old: jej kroki, d: ile już zrobiono, touched: następny jest zaczęty,
-- want: kroki tej pracy według nowej listy (mogą być puste), lost: koło odpadło na torze, past: L.trail z poprzedniej zmiany.
-- Rozkręcone części wracają na miejsce, zdjęte koło i maska też; nic nie zostaje w powietrzu. Zwraca kroki i nowe L.trail.
function L.resume(old, d, touched, want, lost, past)
  local c, did, at = {}, {}, old[1].at
  local trail = L.trail(past, old, d, touched)
  local half = past and past.half and L.trail(past, old, d).half or {} -- zaczęte przy poprzednich zmianach
  do
    local all = { unpack(trail) }
    for q = d + 1, #old do all[#all + 1] = old[q] end
    old, d = all, #trail
  end
  for q = 1, d do did[old[q].id] = true end
  local cur = touched and old[d + 1] and old[d + 1].id
  local function begun(id) return cur == id or half.nuts and half.nuts.id == id or half.hood and half.hood.id == id end
  local function find(list, id, part) for _, s in ipairs(list) do if s.id == id and (not part or s.part == part) then return s end end end
  local function add(s, back)
    if not s then return end
    local n = {}
    for k, v in pairs(s) do n[k] = v end
    n.first, n.last, n.g, n.job, n.gone, n.tapeNow, n.nose = nil, nil, nil, nil, nil, nil, nil
    if back then n.back, n.old, n.fix, n.tape, n.sets, n.tune = true, true, nil, nil, nil, nil end
    c[#c + 1] = n
    return n
  end
  local item = L.item
  local function of(list, it) local r = {}; for _, s in ipairs(list) do if item(s) == it then r[#r + 1] = s end end return r end
  if d == 0 and not touched and not next(half) then for _, s in ipairs(want) do add(s) end return c, trail end

  if at == 'fuel' then
    add(find(want, 'fuel'))
    add(find(old, 'capOn'))
    return c, trail
  end

  -- co jest w rękach: części zaczęte, a nieskończone
  local hand, seen = {}, {}
  for q = 1, #old do
    local it = item(old[q])
    if it and not seen[it] and (q <= d or touched and q == d + 1 or half[it]) then
      seen[it] = true
      local mine, n = of(old, it), 0
      for k = 1, d do if item(old[k]) == it then n = n + 1 end end
      if n < #mine and (n > 0 or L.BACK[mine[1].id] or half[it]) then
        local h = { it = it, steps = mine, n = n, cur = touched and item(old[d + 1]) == it and old[d + 1].id or half[it] and half[it].id }
        for k = 1, n do if L.FITTED[mine[k].id] then h.fitted = true end; if mine[k].id:find('Out$') or mine[k].id == 'partOff' then h.out = true end end
        hand[#hand + 1] = h
      end
    end
  end
  local handled = {}
  local function finish(h, stop) -- stop: tylko do wyjęcia części
    handled[h.it] = true
    local new = of(want, h.it)
    if h.fitted and (h.it == 'spring' or find(h.steps, 'setDo')) then -- setup: liczy się, jaka wartość jest już założona
      local first, last = h.it == 'spring' and 'springIn' or 'setDo', h.it == 'spring' and 'springOn' or 'setOn'
      local is, new1 = nil, find(new, last)
      for k = 1, h.n do if h.steps[k].id == first then is = h.steps[k].tune end end
      if not new1 or h.cur == first or not L.sameSets(is, new1.sets) then
        if h.cur and h.cur ~= first then add(find(h.steps, first == 'springIn' and 'springOff' or 'setOff')) end
        if first == 'springIn' then add(find(h.steps, 'springOut')).rev = true end
        if new1 then add(find(new, first)) else add(find(h.steps, first), true); add(find(h.steps, last), true) end
      end
      add(new1)
      return
    end
    if h.fitted then
      for k = h.n + 1, #h.steps do add(h.steps[k]) end
      return
    elseif #new > 0 then -- od miejsca, do którego część jest rozkręcona
      local from = 0
      for k, s in ipairs(new) do for q = 1, h.n do if h.steps[q].id == s.id then from = k end end end
      for k = #new, 1, -1 do if h.cur and (new[k].id == h.cur or not h.out and L.BACK[new[k].id] == h.cur) then from = math.min(from, k - 1) end end -- śruby zrobione do połowy
      for k = from + 1, #new do
        if stop and not (new[k].id == 'bayOff' or new[k].id == 'bayOut') then return end
        add(new[k])
      end
      return
    end
    local undo = {}
    for k = 1, h.n do local b = L.BACK[h.steps[k].id]; if b then undo[b] = true end end
    if h.cur then undo[L.BACK[h.cur] or h.cur] = true end
    if undo.sealOn or undo.glassIn then undo.glassPress = true end
    for k, s in ipairs(h.steps) do if k > h.n and (undo[s.id] or s.back) then add(s, true) end end
  end
  local function rest(skipCoil) -- prace z nowej listy, których jeszcze nie ruszono
    for _, s in ipairs(want) do
      local it = item(s)
      if it and not handled[it] then
        local n = add(s)
        if skipCoil and it == 'coil' then n.fix = nil; if n.id == 'bayIn' then n.old = true end end -- cewki są już nowe
      end
    end
  end

  if at == 'wheel' then
    if #want == 0 and not did.jackUp and not (did.nutSwap or begun('nutSwap') or did.nutsOff or begun('nutsOff') or begun('nutsOn') or seen.arm) and find(old, 'jackUp') then return c, trail end
    local ready = did.nutsOn
    if ready then did.nutsOff, did.wheelOff, did.wheelOn, did.nutSwap = nil, nil, nil, nil end
    local gone, off = lost or did.wheelOff and not did.wheelOn, find(want, 'wheelOn')
    if #want > 0 then
      if not did.jackUp then
        if not did.jackIn then add(find(want, 'jackIn')) end
        add(find(want, 'jackUp'))
      end
      if not did.nutSwap and not gone then add(find(want, 'nutSwap')) end
      if off and not gone then
        if not did.nutsOff and not did.wheelOn or begun('nutsOn') or begun('nutsOff') then add(find(want, 'nutsOff')) end
        add(find(want, 'wheelOff'))
      end
    end
    for _, h in ipairs(hand) do finish(h) end
    rest()
    if off or gone and not lost then
      local n = add(off or find(old, 'wheelOn'))
      if n and not off then n.tyre = nil end
      add(find(old, 'nutsOn') or find(want, 'nutsOn')).tight = nil
    elseif not lost and (find(want, 'nutsOn') or not ready and (did.nutsOff or did.wheelOn or did.nutSwap or begun('nutsOff') or begun('nutSwap') or begun('nutsOn'))) then
      add(find(want, 'nutsOn') or find(old, 'nutsOn')).tight = find(want, 'nutsOn') and true or nil
    end
    add(find(old, 'jackDown') or find(want, 'jackDown'))
  elseif at == 'under' then
    if #want == 0 and not did.jackUp and find(old, 'jackUp') then return c, trail end
    if did.standOut then did.standIn = nil end
    if #want > 0 then
      if not did.jackUp then
        if not did.jackIn then add(find(want, 'jackIn')) end
        add(find(want, 'jackUp'))
      end
      if not did.standIn then add(find(want, 'standIn')) end
    end
    for _, h in ipairs(hand) do finish(h) end
    rest()
    if did.standIn or #want > 0 then add(find(old, 'standOut') or find(want, 'standOut')) end
    add(find(old, 'jackDown') or find(want, 'jackDown'))
  elseif at == 'engine' then
    local shut = did.hoodDown
    if shut then did.hoodUp = nil end
    if #want > 0 and not did.hoodUp then
      if not did.hoodOff or begun('hoodOn') or begun('hoodOff') then add(find(want, 'hoodOff')) end
      add(find(want, 'hoodUp'))
    end
    local coil, again
    for _, h in ipairs(hand) do if h.it == 'coil' then coil = h else finish(h) end end
    if coil then
      if not coil.fitted and find(want, 'bayOut', 'plugs') and not handled.plugs then -- cewki i tak są już ruszone, więc od razu świece
        finish(coil, true)
        for _, s in ipairs(of(want, 'plugs')) do add(s) end
        handled.plugs = true
        add(find(want, 'bayIn', 'coil'))
        add(find(want, 'bayOn', 'coil'))
      else
        local worn = coil.fitted and find(coil.steps, 'bayIn').old -- założone z powrotem stare
        again = coil.fitted and find(want, 'bayOut', 'plugs') ~= nil and not handled.plugs
        finish(coil)
        if again or worn and find(want, 'bayOut', 'coil') and not handled.plugs then handled.coil = nil end
        if worn then again = false end
      end
    end
    rest(again)
    if did.hoodUp or #want > 0 then add(find(old, 'hoodDown') or find(want, 'hoodDown')); add(find(old, 'hoodOn') or find(want, 'hoodOn'))
    elseif shut or did.hoodOff or begun('hoodOff') or begun('hoodOn') then add(find(old, 'hoodOn')) end
  else
    for _, h in ipairs(hand) do finish(h) end
    rest()
  end
  if #want == 0 and #c > 0 then
    local real
    for _, s in ipairs(c) do if L.FITTED[s.id] and not s.back or s.tyre or s.fix or s.sets then real = true end end
    if not real then c[#c].mute = true end -- samo złożenie z powrotem: bez wpisu na czacie
  end
  return c, trail
end

-- Ile mniej więcej potrwa praca (sekundy)
function L.estimate(steps, cfg)
  local t, skip = 0, L.jackSkips(steps)
  for i, s in ipairs(steps) do
    if skip[i] then
    elseif s.kind == 'tap' then t = t + 1
    elseif s.kind == 'pump' then t = t + (s.high and cfg.JACK_PUMPS_HIGH or cfg.JACK_PUMPS) * 0.5 + 1
    elseif s.kind == 'oil' then t = t + 5
    elseif s.kind == 'toe' then t = t + 7
    elseif s.kind == 'dial' then t = t + L.dialSecs(s.clicks) + (s.n > 2 and 1.6 or 0.8)
    elseif s.kind == 'clicks' then t = t + 0.8 + s.clicks * 0.3
    elseif s.kind == 'hold' then t = t + s.n * (s.secs + 0.25)
    elseif s.kind == 'torque' then t = t + s.n * 1.6
    elseif s.kind == 'fuel' then t = t + s.litres / cfg.FUEL_LPS + 0.5 end
  end
  return t
end

-- Tabela najszybszych napraw ----------------------------------------------------------------------
-- Wpis: { j = numer pracy (z pomocą kolegi + 20), ms, day, name, car }. Każda gra ma kopię i uzupełnia ją od innych.

L.JOBS = { 'wheel', 'arm', 'front', 'rear', 'side', 'wing', 'glass' }
L.TOP = 5

function L.cut8(text, n) -- skraca do n bajtów, nie rozcinając polskich liter
  text = tostring(text or ''):gsub('[%c~|]', ' ')
  if #text <= n then return text end
  while n > 0 and text:byte(n + 1) >= 128 and text:byte(n + 1) < 192 do n = n - 1 end
  return text:sub(1, n)
end

-- Dokłada wpis; zwraca miejsce w tabeli albo nil, gdy nic się nie zmieniło
function L.recPut(list, e)
  if not L.JOBS[e.j % 20] or e.ms < 1500 or e.ms > 3600000 or e.name == '' then return nil end
  for i, x in ipairs(list) do
    if x.j == e.j and x.name == e.name then
      if x.ms <= e.ms then return nil end
      table.remove(list, i)
      break
    end
  end
  list[#list + 1] = e
  table.sort(list, function(a, b) if a.j ~= b.j then return a.j < b.j end if a.ms ~= b.ms then return a.ms < b.ms end return a.name < b.name end)
  local place, n = nil, 0
  for i = 1, #list do
    local x = list[i]
    if x and x.j == e.j then
      n = n + 1
      if x == e then place = n end
    end
  end
  if n > L.TOP then
    for i = #list, 1, -1 do if list[i].j == e.j then table.remove(list, i); break end end
    if place > L.TOP then return nil end
  end
  return place
end

function L.recEncode(list)
  local t = {}
  for i, x in ipairs(list) do t[i] = table.concat({ x.j, x.ms, x.day, x.name, x.car }, '~') end
  return table.concat(t, '|')
end

function L.recDecode(text)
  local list = {}
  for part in tostring(text or ''):gmatch('[^|]+') do
    local j, ms, day, name, car = part:match('^(%d+)~(%d+)~(%d+)~([^~]*)~([^~]*)$')
    if j then L.recPut(list, { j = tonumber(j), ms = tonumber(ms), day = tonumber(day), name = name, car = car }) end
  end
  return list
end

function L.digest(text)
  local h = 7
  for i = 1, #text do h = (h * 31 + text:byte(i)) % 2147483647 end
  return h
end

function L.fmtMs(ms) return string.format('%d:%04.1f', math.floor(ms / 60000), math.floor(ms % 60000 / 100) / 10) end

-- Tekst do wklejenia na Discordzie (limit wiadomości to 2000 znaków)
function L.recText(list, tr, title)
  local function pad(x, n)
    local len = select(2, x:gsub('[^\128-\191]', ''))
    return x .. (' '):rep(math.max(0, n - len))
  end
  local text
  for top = 3, 1, -1 do
    local t, last, n = { '**' .. title .. '**', '```' }, nil, 0
    for _, x in ipairs(list) do
      if x.j ~= last then
        if last then t[#t + 1] = '' end
        t[#t + 1] = tr('r_' .. L.JOBS[x.j % 20]) .. (x.j > 20 and ' (' .. tr('recHelp') .. ')' or '')
        last, n = x.j, 0
      end
      n = n + 1
      if n <= top then t[#t + 1] = string.format('%d. %s  %s  %s', n, L.fmtMs(x.ms), pad(x.name, 20), x.car) end
    end
    t[#t + 1] = '```'
    text = table.concat(t, '\n')
    if #text < 1950 then break end
  end
  return text
end

-- Kroki w wiadomościach do innych graczy idą jako numery z tej listy (kolejność musi zostać)
L.STEPS = { 'jackIn', 'jackUp', 'nutSwap', 'nutsOff', 'wheelOff', 'armOff', 'armOut', 'armIn', 'armOn', 'wheelOn', 'nutsOn', 'jackDown',
  'boltsOff', 'partOff', 'partOn', 'panel', 'boltsOn', 'wingOff', 'wingOut', 'wingIn', 'wingOn', 'sealOff', 'glassOut', 'glassIn', 'sealOn', 'engine', 'capOff', 'fuel', 'capOn',
  'ballOff', 'ballOn', 'rodOff', 'rodOut', 'rodIn', 'rodOn', 'discOff', 'discOut', 'discIn', 'discOn', 'bearOff', 'bearOn', 'toe', 'glassPress',
  'hoodOff', 'hoodUp', 'hoodDown', 'hoodOn', 'bayCheck', 'bayOff', 'bayOut', 'bayIn', 'bayOn', 'bayFill', 'oil',
  'standIn', 'standOut', 'underOff', 'underOut', 'underIn', 'underOn', 'scan', 'look', 'smallOff', 'smallOn',
  'air', 'camber', 'toeSet', 'damp', 'springOff', 'springOut', 'springIn', 'springOn', 'height', 'setOff', 'setDo', 'setOn', 'trim', 'knob', 'flash' }
L.STEP_NO = {}
for i, id in ipairs(L.STEPS) do L.STEP_NO[id] = i end
function L.stepAt(id) -- przy której części auta jest ten krok
  if id == 'panel' or id:find('^bolts') or id:find('^part') then return 'zone' end
  if id:find('^wing') then return 'wing' end
  if id:find('^seal') or id:find('^glass') then return 'glass' end
  if id == 'engine' or id == 'oil' or id:find('^hood') or id:find('^bay') then return 'engine' end
  if id == 'fuel' or id:find('^cap') then return 'fuel' end
  if id:find('^stand') or id:find('^under') then return 'under' end
  if id:find('^small') then return 'small' end
  if id == 'scan' or id == 'look' or id == 'toe' or id == 'trim' then return id end
  if id == 'air' or id == 'camber' or id == 'toeSet' or id == 'damp' then return 'adj' end
  if id:find('^set') then return 'under' end
  if id == 'knob' then return 'cabin' elseif id == 'flash' then return 'laptop' end
  return 'wheel'
end
function L.jobText(no) -- która fraza opisuje krok
  local id = L.STEPS[no] or ''
  if (L.STEP_NO[id] or 0) >= L.STEP_NO.air then return 'job15' end
  if id:find('^arm') or id:find('^ball') then return 'job2' end
  if id:find('^rod') then return 'job8' elseif id:find('^disc') then return 'job9' elseif id:find('^bear') then return 'job10' end
  return ({ zone = 'job3', wing = 'job4', glass = 'job5', engine = 'job6', fuel = 'job7', under = 'job11', toe = 'job12', small = 'job13', scan = 'job14', look = 'job14' })[L.stepAt(id)] or 'job1'
end

-- Dźwięk ciągły dla kroku
function L.loopSound(id, tape)
  if tape then return 'tape' end
  if id == 'nutsOn' then return 'torque' end
  if id == 'fuel' then return 'fuel' end
  if id == 'jackDown' then return 'hiss' end
  if id == 'sealOff' then return 'cut' end
  if id == 'sealOn' then return 'glue' end
  if id == 'oil' or id == 'bayFill' then return 'fuel' end
  if id == 'scan' or id == 'look' or id == 'bayCheck' or id == 'glassPress' or id == 'knob' or id == 'flash' then return 'rub' end
  if id == 'air' then return 'hiss' elseif id == 'damp' then return nil end
  return 'ratchet'
end

-- Jak mocno czuć luźne koło: 0 zaraz po wyjeździe, 1 po ok. 1,5 km przy trzech złych nakrętkach
function L.looseness(bad, metres) return math.max(0, math.min(1, (metres - 100) / 1400)) * math.min(1, bad / 3) end

-- Rysy pękniętej szyby: odcinki { x1, y1, x2, y2 } na kwadracie 0-1
function L.cracks()
  local seed, r = 11, {}
  local function rnd() seed = (seed * 16807) % 2147483647; return seed / 2147483647 end
  for _, c in ipairs({ { 0.36, 0.42, 11, 0.5 }, { 0.74, 0.62, 8, 0.33 } }) do
    local ends = {}
    for k = 1, c[3] do
      local a, x, y = (k + rnd() * 0.6) / c[3] * 2 * math.pi, c[1], c[2]
      ends[k] = {}
      for q = 1, 5 do
        a = a + (rnd() - 0.5) * 0.7
        local d = c[4] / 5 * (0.6 + rnd() * 0.8)
        local x2, y2 = x + math.cos(a) * d * 0.7, y + math.sin(a) * d
        if x2 < 0.02 or x2 > 0.98 or y2 < 0.02 or y2 > 0.98 then break end
        r[#r + 1] = { x, y, x2, y2 }
        x, y = x2, y2
        ends[k][q] = { x, y }
      end
    end
    for q = 1, 2 do -- pierścienie wokół uderzenia
      for k = 1, c[3] do
        local p, n = ends[k][q], ends[k % c[3] + 1][q]
        if p and n and rnd() > 0.25 then r[#r + 1] = { p[1], p[2], n[1], n[2] } end
      end
    end
  end
  return r
end

-- Moment dokręcania
L.NM_LOOSE, L.NM_MAX = 40, 160
L.setLevel('NORMAL')
L.scale = 1 -- ile razy inny moment niż przy zwykłej nakrętce koła
function L.nm(v) return math.floor(v * L.scale + 0.5) end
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
  local k = math.max(0, math.min(1, (target - y - 0.015) / 0.02)) -- 1 = daleko pod celem: szybko w górę; 0 = blisko: łagodnie
  local want = math.max(-0.12, math.min(0.12 + 0.08 * k, (target - y) * 4))
  local e = want - j.v
  local g = mass * 9.81
  j.ff = math.max(0, math.min(g * 0.8, (j.ff or g * 0.3) + e * mass * (20 + 15 * k) * dt))
  if j.v > 0.7 then j.ff = j.ff * 0.5; return 0 end
  return math.max(0, math.min(g, j.ff + e * mass * (3 + 3 * k)))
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

-- Dzieli siatkę na osobne panele: trójkąty połączone wspólnymi wierzchołkami (z dokładnością do 1 mm)
function L.islands(xs, ys, zs, n, ir, count)
  local floor, seen, weld, up, m = math.floor, {}, {}, {}, 0
  for v = 0, n - 1 do
    local key = (floor((xs[v] + 8) * 1000 + 0.5) * 16384 + floor((ys[v] + 8) * 1000 + 0.5)) * 16384 + floor((zs[v] + 8) * 1000 + 0.5)
    local id = seen[key]
    if not id then m = m + 1; id = m; seen[key] = m; up[m] = m end
    weld[v] = id
  end
  local function find(a)
    while up[a] ~= a do up[a] = up[up[a]]; a = up[a] end
    return a
  end
  for t = 0, count - 3, 3 do
    local a, b, c = find(weld[ir[t]]), find(weld[ir[t + 1]]), find(weld[ir[t + 2]])
    up[b] = a
    c = find(c)
    if c ~= a then up[c] = a end
  end
  local list, byRoot = {}, {}
  for t = 0, count - 3, 3 do
    local root = find(weld[ir[t]])
    local s = byRoot[root]
    if not s then
      s = { tris = {}, area = 0, x0 = 99, y0 = 99, z0 = 99, x1 = -99, y1 = -99, z1 = -99 }
      byRoot[root] = s
      list[#list + 1] = s
    end
    local k = #s.tris
    for q = 0, 2 do
      local v = ir[t + q]
      s.tris[k + q + 1] = v
      local x, y, z = xs[v], ys[v], zs[v]
      if x < s.x0 then s.x0 = x end; if x > s.x1 then s.x1 = x end
      if y < s.y0 then s.y0 = y end; if y > s.y1 then s.y1 = y end
      if z < s.z0 then s.z0 = z end; if z > s.z1 then s.z1 = z end
    end
    s.area = s.area + L.triArea(xs, ys, zs, ir[t], ir[t + 1], ir[t + 2])
  end
  return list
end

function L.triArea(xs, ys, zs, a, b, c)
  local ux, uy, uz, vx, vy, vz = xs[b] - xs[a], ys[b] - ys[a], zs[b] - zs[a], xs[c] - xs[a], ys[c] - ys[a], zs[c] - zs[a]
  local p, q, r = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
  return math.sqrt(p * p + q * q + r * r) / 2
end

-- Spojler: szeroki, płaski i wąski panel wysoko za tylną osią, a do niego płetwy, wsporniki i naklejki
-- g = { axle, rad, wheelY, width }; axle i z liczone tak, że tył jest dodatni
function L.pickWing(list, g)
  local best
  for _, s in ipairs(list) do
    local mid = -(s.z0 + s.z1) / 2
    if not s.light and mid > g.axle + 0.1 and s.x1 - s.x0 > g.width * (g.open and 0.36 or 0.62) and s.y1 - s.y0 < 0.35 and s.z1 - s.z0 < 0.5
      and s.y0 > g.wheelY + 0.3 and s.area > 0.15 and (not best or s.y1 > best.y1) then best = s end
  end
  if not best then return nil end
  local r = {}
  if g.open then -- bolid: całe skrzydło z płytami bocznymi i wspornikami, bez skrzyni i zderzaka w środku
    local x0, x1, z0, z1 = best.x0 - 0.06, best.x1 + 0.06, best.z0 - 0.35, math.min(best.z1 + 0.46, -g.axle + 0.1)
    for _, s in ipairs(list) do
      local core = math.max(s.x1, -s.x0) < 0.16 and s.y1 < best.y0 - 0.12
      if s.x0 > x0 and s.x1 < x1 and s.z0 > z0 and s.z1 < z1 and s.y1 < best.y1 + 0.2 and s.y0 > g.wheelY - 0.12 and s.y1 > g.wheelY + 0.12 and not core and not s.light then r[s] = 'all' end
    end
    return r
  end
  for _, s in ipairs(list) do
    if s.x0 > best.x0 - 0.08 and s.x1 < best.x1 + 0.08 and s.z0 > best.z0 - 0.15 and s.z1 < best.z1 + 0.15
      and s.y0 > best.y0 - 0.5 and s.y1 > best.y0 - 0.02 and s.y1 < best.y1 + 0.15 then r[s] = 'all' end
  end
  return r
end

-- Zderzak: osobne panele przed osią schodzą w całości, a z reszty karoserii wycinamy dolny fragment
-- g = { k = 1 przód / -1 tył, axle, rad, y = wysokość z ustawień albo nil, fallback, open = auto z odkrytymi kołami, width }
function L.pickEnd(list, g, taken)
  local zone, y = g.joint or g.axle + g.rad + 0.03, g.y
  local function ends(s) if g.k > 0 then return s.z0, s.z1 end return -s.z1, -s.z0 end
  if g.open then y = 99
  elseif not y then
    for _, s in ipairs(list) do -- tuż pod światłami
      local a = ends(s)
      if s.light and a > g.axle and s.y0 > 0.38 and s.y1 < 1 then y = math.min(y or 9, s.y0 - 0.01) end
    end
    y = y and math.min(0.7, y) or g.fallback
  end
  local r, low, high = {}, 99, -99
  for _, s in ipairs(list) do
    local a, b = ends(s)
    if b > zone and not s.light and not (taken and taken[s]) then
      if a > g.axle - 0.1 then
        if (a + b) / 2 > zone - 0.12 and (s.y0 + s.y1) / 2 < y then
          r[s] = 'all'
          if s.x1 - s.x0 > g.width * 0.7 then low, high = math.min(low, s.y0), math.max(high, s.y1) end
        end
      else r[s] = 'cut' end
    end
  end
  -- panel z otworami na lampy: lampy schodzą razem z nim
  for _, s in ipairs(list) do
    local a, b = ends(s)
    if s.light and (g.open or high > y + 0.17) and (a + b) / 2 > g.axle + 0.2 and s.y1 < high + 0.02 and s.y0 > low then r[s] = 'all' end
  end
  return r, { z = zone, y = y }
end

-- Maska silnika w karoserii bez osobnej części. Szukamy górnych, prawie poziomych ścian nad silnikiem.
-- g = { k = 1 silnik z przodu / -1 z tyłu, axle, wheelY, rad, width, open }. Zwraca { [panel] = 'all' | 'cut' } i warunek dla trójkątów
function L.pickHood(list, g, taken)
  local z0, z1 = g.axle - 0.62, g.axle + 0.42
  if g.k < 0 then z0, z1 = g.axle - 0.95, g.axle + 0.25 end
  local half = g.open and 0.36 or math.min(0.72, g.width * 0.36)
  if g.open then z0, z1 = g.axle - 1.05, g.axle + 0.1 end
  local top = -99 -- najwyższy punkt poszycia nad osią
  local function each(s, f)
    local m = s.mesh
    for t = 1, #s.tris, 3 do
      local a, b, c = s.tris[t], s.tris[t + 1], s.tris[t + 2]
      f(m, a, b, c, (m.xs[a] + m.xs[b] + m.xs[c]) / 3, (m.ys[a] + m.ys[b] + m.ys[c]) / 3, (m.zs[a] + m.zs[b] + m.zs[c]) / 3 * g.k)
    end
  end
  local mid = g.k > 0 and g.axle - 0.05 or g.axle - 0.3
  for _, s in ipairs(list) do
    if not s.light and not (taken and taken[s]) and s.y1 > g.wheelY then each(s, function(_, _, _, _, x, y, z) if math.abs(x) < 0.3 and math.abs(z - mid) < 0.14 and y > top then top = y end end) end
  end
  if top < g.wheelY then return nil end
  local low, high = top - (g.open and 0.42 or 0.24), top + (g.k > 0 and 0.13 or 0.3)
  local function fits(m, a, b, c)
    local x, y, z = (m.xs[a] + m.xs[b] + m.xs[c]) / 3, (m.ys[a] + m.ys[b] + m.ys[c]) / 3, (m.zs[a] + m.zs[b] + m.zs[c]) / 3 * g.k
    if math.abs(x) > half or z < z0 or z > z1 or y < low or y > high or y < g.wheelY + (g.open and 0.12 or 0.18) then return false end
    if g.open then return true end
    local ux, uy, uz, vx, vy, vz = m.xs[b] - m.xs[a], m.ys[b] - m.ys[a], m.zs[b] - m.zs[a], m.xs[c] - m.xs[a], m.ys[c] - m.ys[a], m.zs[c] - m.zs[a]
    local p, q, r = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
    return q * q > 0.3 * (p * p + q * q + r * r)
  end
  local r, panel
  for pass = 1, 2 do
    r, panel = {}, nil
    for _, s in ipairs(list) do
      if not s.light and not (taken and taken[s]) then
        local inside, whole = 0, 0
        each(s, function(m, a, b, c)
          local w = L.triArea(m.xs, m.ys, m.zs, a, b, c)
          whole = whole + w
          if fits(m, a, b, c) then inside = inside + w end
        end)
        if inside > (g.named and g.named(s.mesh) and s.x0 < 0.2 and s.x1 > -0.2 and 0.5 or 0.8) * whole then
          r[s] = 'all'
          if whole > 0.4 and s.x1 - s.x0 > 0.7 and (not panel or whole > panel.area) then panel = { s = s, area = whole } end
        elseif inside > 0.02 then r[s] = 'cut' end
      end
    end
    if pass == 2 or not panel or g.open then break end
    -- maska jest osobnym panelem: resztę otwieramy tylko dokładnie pod nią
    local s = panel.s
    half, z0, z1 = math.max(s.x1, -s.x0) + 0.01, (g.k > 0 and s.z0 or -s.z1) - 0.01, (g.k > 0 and s.z1 or -s.z0) + 0.01
    low, high = math.min(low, s.y0 - 0.15), math.max(high, s.y1 + 0.02)
  end
  return next(r) and r or nil, { fits = fits }
end

-- Czy siatka o takiej ścieżce nazw to nadwozie (a nie wnętrze, szyby, lampy ani koła)
function L.isBodywork(path)
  for _, n in ipairs(path) do
    if n:find('^INT_') then return false end
    for _, w in ipairs({ 'WHEEL', 'SUSP', 'STEER', 'COCKPIT', 'DRIVER', 'INTERIOR', 'SEAT', 'LIGHT', 'BULB', 'BLINK', 'WINDOW', 'ENGINE', 'CHASSIS', 'RADIATOR',
      'REFLECT', 'GLASS', 'CRYST', 'WIPER', 'MIRROR', 'LENS', 'WINDSC', 'FRPR_' }) do
      if n:find(w, 1, true) then return false end
    end
  end
  return true
end

-- Wahacze i drążki, czyli to, co łączy przednie zawieszenie z kadłubem
function L.isArm(path)
  local arm = false
  for _, n in ipairs(path) do
    for _, w in ipairs({ 'WHEEL', 'HUB', 'DISC', 'RIM', 'TYRE', 'CALIP', 'COCKPIT', 'DRIVER', 'STEER_HR', 'STEER_LR' }) do if n:find(w, 1, true) then return false end end
    if n:find('SUSP') or n:find('^ARM') or n:find('^SUP_') then arm = true end
  end
  return arm
end

-- Lampy i ich szyby (pomagają ustalić wysokość cięcia)
function L.isLamp(path)
  for _, n in ipairs(path) do
    for _, w in ipairs({ 'WHEEL', 'SUSP', 'STEER', 'COCKPIT', 'DRIVER', 'INTERIOR', 'SEAT', 'MIRROR', 'FRPR_', 'DAMAGE_GLASS', 'WINDSC' }) do
      if n:find(w, 1, true) then return false end
    end
  end
  for _, w in ipairs({ 'LIGHT', 'BULB', 'BLINK', 'REFLECT', 'GLASS', 'CRYST', 'LAMP', 'LENS' }) do
    if path[1]:find(w, 1, true) or path[2] and path[2]:find(w, 1, true) then return true end
  end
  return false
end

function L.tubes(paths, radius) -- rurki o 8 bokach wzdłuż łamanych; zwraca wierzchołki i indeksy
  local verts, inds, sides = {}, {}, 8
  for _, path in ipairs(paths) do
    for i, p in ipairs(path) do
      local a, b = path[math.max(1, i - 1)], path[math.min(#path, i + 1)]
      local dir = (b - a):normalize()
      local side = math.abs(dir.y) > 0.999 and vec3(1, 0, 0) or vec3(-dir.z, 0, dir.x):normalize()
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

-- Wlew paliwa: okrągły element na boku auta, za kabiną ----------------------------------------------
-- s: kawałek siatki z L.islands. Zwraca { p = środek, n = kierunek na zewnątrz, r = promień } albo nil
function L.roundSpot(xs, ys, zs, s)
  local seen, vs, cx, cy, cz = {}, {}, (s.x0 + s.x1) / 2, (s.y0 + s.y1) / 2, (s.z0 + s.z1) / 2
  for _, v in ipairs(s.tris) do if not seen[v] then seen[v] = true; vs[#vs + 1] = v end end
  if #vs < 12 then return nil end
  -- oś: kierunek, w którym punkty są najmniej rozrzucone
  local a, b, c, d, e, f = 0, 0, 0, 0, 0, 0
  for _, v in ipairs(vs) do
    local x, y, z = xs[v] - cx, ys[v] - cy, zs[v] - cz
    a, b, c, d, e, f = a + x * x, b + y * y, c + z * z, d + x * y, e + x * z, f + y * z
  end
  local t = a + b + c
  local n = vec3(1, 0.4, 0.1)
  for _ = 1, 60 do n = vec3((t - a) * n.x - d * n.y - e * n.z, (t - b) * n.y - d * n.x - f * n.z, (t - c) * n.z - e * n.x - f * n.y):normalize() end
  if n.x * cx < 0 then n = n * -1 end
  if math.abs(n.x) < 0.6 then return nil end
  local u = vec3(-n.z, 0, n.x):normalize()
  local w = vec3(n.y * u.z - n.z * u.y, n.z * u.x - n.x * u.z, n.x * u.y - n.y * u.x)
  local far, top, pts = 0, -1, {}
  for k, v in ipairs(vs) do
    local q = vec3(xs[v] - cx, ys[v] - cy, zs[v] - cz)
    local h, i = q:dot(u), q:dot(w)
    pts[k] = { math.sqrt(h * h + i * i), math.atan2(i, h) }
    far, top = math.max(far, pts[k][1]), math.max(top, q:dot(n))
  end
  if far < 0.035 or far > 0.12 then return nil end
  local slots, full = {}, 0 -- obwód musi być pełny
  for _, q in ipairs(pts) do if q[1] > far * 0.93 then slots[math.floor((q[2] + math.pi) / (2 * math.pi) * 8) % 8] = true end end
  for k = 0, 7 do if slots[k] then full = full + 1 end end
  if full < 8 then return nil end
  return { p = vec3(cx, cy, cz) + n * top, n = n, r = far }
end

-- Gdy model nie ma wlewu: punkt na karoserii, w którym promień z boku trafia w bok auta
-- hits: { [wysokość] = { x, nx, ny, nz } } od góry; wybiera najwyższe miejsce, w którym blacha jest w miarę pionowa
function L.flatSpot(hits)
  for _, h in ipairs(hits) do if h.x and math.abs(h.n.x) > 0.75 then return h end end
  for _, h in ipairs(hits) do if h.x and math.abs(h.n.x) > 0.5 then return h end end
end

-- Bryła obrotowa: axis od a w kierunku dir, profile = { { odległość, promień }, ... }
function L.lathe(a, dir, profile, sides)
  sides = sides or 20
  local verts, inds = {}, {}
  local u = math.abs(dir.y) > 0.99 and vec3(1, 0, 0) or vec3(-dir.z, 0, dir.x):normalize()
  local w = vec3(u.y * dir.z - u.z * dir.y, u.z * dir.x - u.x * dir.z, u.x * dir.y - u.y * dir.x)
  for i = 2, #profile do
    local p, q = profile[i - 1], profile[i]
    local len = math.sqrt((q[1] - p[1]) ^ 2 + (q[2] - p[2]) ^ 2)
    local out, along = (q[1] - p[1]) / len, (p[2] - q[2]) / len
    local first = #verts
    for k = 0, sides do
      local g = k / sides * 2 * math.pi
      local side = u * math.cos(g) + w * math.sin(g)
      local n = side * out + dir * along
      verts[#verts + 1] = { p = a + dir * p[1] + side * p[2], n = n }
      verts[#verts + 1] = { p = a + dir * q[1] + side * q[2], n = n }
    end
    for k = 0, sides - 1 do
      local v = first + k * 2
      for _, x in ipairs({ v, v + 1, v + 2, v + 1, v + 3, v + 2, v, v + 2, v + 1, v + 1, v + 2, v + 3 }) do inds[#inds + 1] = x end
    end
  end
  return verts, inds
end

-- Śruby koła odczytane z modelu auta --------------------------------------------------------------
-- list: osobne kawałki siatek koła (ramki względem piasty, x rośnie na zewnątrz auta, tris = lista wierzchołków)
-- Zwraca liczbę śrub i ich położenia { y, z, x }: 3-10 śrub na okręgu, 1 = centralna, nil = nie wiadomo
function L.hubNuts(list)
  local spots, centre = {}, nil
  for _, s in ipairs(list) do
    local y, z, half = (s.y0 + s.y1) / 2, (s.z0 + s.z1) / 2, math.max(s.y1 - s.y0, s.z1 - s.z0) / 2
    local r, tris = math.sqrt(y * y + z * z), #s.tris / 3
    if r > 0.033 and r < 0.086 and half > 0.0038 and half < 0.021 and tris >= 6 then
      local a, near = math.atan2(z, y), nil
      for _, p in ipairs(spots) do
        local d = math.abs(a - p.a) % (2 * math.pi)
        if math.min(d, 2 * math.pi - d) < 0.2 and math.abs(r - p.r) < 0.008 then near = p end
      end
      if not near then spots[#spots + 1] = { y = y, z = z, x = s.x1, a = a, r = r }
      elseif s.x1 > near.x then near.x, near.y, near.z = s.x1, y, z end
    elseif r < 0.012 and half > 0.014 and half < 0.068 and tris >= 12 and (not centre or s.x1 > centre.x) then centre = { y = 0, z = 0, x = s.x1 } end
  end
  table.sort(spots, function(a, b) return a.a < b.a end)
  local n = #spots
  if n >= 3 and n <= 10 then
    local even = true
    for i, p in ipairs(spots) do
      local gap = (spots[i % n + 1].a - p.a) % (2 * math.pi)
      if math.abs(gap - 2 * math.pi / n) > 0.25 or math.abs(p.r - spots[1].r) > 0.008 then even = false end
    end
    if even then return n, spots end
  end
  if centre then return 1, { centre } end
  return nil
end

-- „mazda_mx5_cup:4, rss_gt*:1” -> liczba śrub dla auta o tej nazwie albo nil
function L.nutsFor(list, id)
  for name, n in tostring(list or ''):gmatch('([%w_%-%*%.]+)%s*:%s*(%d+)') do
    local pattern = '^' .. name:lower():gsub('[%-%.]', '%%%0'):gsub('%*', '.*') .. '$'
    if tostring(id):lower():find(pattern) then return math.max(1, math.min(8, tonumber(n))) end
  end
end

-- Mechanik: szkielet ustawiany co klatkę tak, żeby dłonie trafiały w śrubę --------------------------
-- Przekształcenie to 12 liczb: trzy wiersze obrotu i przesunięcie, punkt mnożymy z lewej (jak w grze).
local G = {}
L.G = G

function G.mul(a, b)
  local r = {}
  for i = 0, 3 do
    local x, y, z = a[i * 3 + 1], a[i * 3 + 2], a[i * 3 + 3]
    for k = 1, 3 do r[i * 3 + k] = x * b[k] + y * b[3 + k] + z * b[6 + k] + (i == 3 and b[9 + k] or 0) end
  end
  return r
end
function G.inv(a) -- obrót bez skalowania
  local r = { a[1], a[4], a[7], a[2], a[5], a[8], a[3], a[6], a[9] }
  for k = 1, 3 do r[9 + k] = -(a[10] * r[k] + a[11] * r[3 + k] + a[12] * r[6 + k]) end
  return r
end
function G.point(m, p) return vec3(p.x * m[1] + p.y * m[4] + p.z * m[7] + m[10], p.x * m[2] + p.y * m[5] + p.z * m[8] + m[11], p.x * m[3] + p.y * m[6] + p.z * m[9] + m[12]) end
function G.dir(m, p) return vec3(p.x * m[1] + p.y * m[4] + p.z * m[7], p.x * m[2] + p.y * m[5] + p.z * m[8], p.x * m[3] + p.y * m[6] + p.z * m[9]) end
function G.cross(a, b) return vec3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x) end
function G.rows(x, y, z, p) return { x.x, x.y, x.z, y.x, y.y, y.z, z.x, z.y, z.z, p and p.x or 0, p and p.y or 0, p and p.z or 0 } end
-- układ: z wzdłuż d, y możliwie blisko p
function G.frame(d, p, pos)
  local z = d:clone():normalize()
  local x = G.cross(p, z)
  if x:length() < 0.001 then x = G.cross(math.abs(z.x) < 0.9 and vec3(1, 0, 0) or vec3(0, 1, 0), z) end
  x = x:normalize()
  return G.rows(x, G.cross(z, x), z, pos)
end
function G.turn(d, p, d2, p2) return G.mul(G.inv(G.frame(d, p)), G.frame(d2, p2)) end -- obrót: d, p -> d2, p2
function G.arc(a, b) -- najkrótszy obrót a -> b, bez skręcania wokół własnej osi
  a, b = a:clone():normalize(), b:clone():normalize()
  local v, c = G.cross(a, b), a:dot(b)
  if c < -0.999 then return G.turn(a, vec3(0, 0, 1), b, vec3(0, 0, 1)) end
  local k = 1 / (1 + c)
  return { v.x * v.x * k + c, v.x * v.y * k + v.z, v.x * v.z * k - v.y, v.x * v.y * k - v.z, v.y * v.y * k + c, v.y * v.z * k + v.x, v.x * v.z * k + v.y, v.y * v.z * k - v.x, v.z * v.z * k + c, 0, 0, 0 }
end
function G.pitch(a, yaw) -- pochylenie w przód (oś x), potem skręt w bok (oś y)
  local c, s, u, w = math.cos(a), math.sin(a), math.cos(yaw or 0), math.sin(yaw or 0)
  return G.mul({ 1, 0, 0, 0, c, s, 0, -s, c, 0, 0, 0 }, { u, 0, -w, 0, 1, 0, w, 0, u, 0, 0, 0 })
end

G.NEED = { 'Center', 'Hips', 'Cest', 'Nek', 'Head', 'Arm_L', 'ForeArm_L', 'HAND_L', 'Arm_R', 'ForeArm_R', 'HAND_R', 'Leg_L', 'Shin_L', 'Hill_L', 'Leg_R', 'Shin_R', 'Hill_R' }

-- bones: lista { name, parent = numer, m = lokalne przekształcenie } od korzenia w dół
function G.rig(bones)
  local g = { bones = bones, at = {}, bind = {} }
  for i, b in ipairs(bones) do
    g.bind[i] = b.parent and G.mul(b.m, g.bind[b.parent]) or b.m
    local short = b.name:match('RIG_(.+)$') or b.name:match('AIRGUN$') and 'AIRGUN'
    if short then g.at[short] = i end
  end
  for _, n in ipairs(G.NEED) do if not g.at[n] then return nil, n end end
  return g
end

-- pose: { kneel 0-1, lead = która stopa z przodu, step = faza kroku, stride 0-1, left, right = cele nadgarstków (układ postaci, przodem do +z), look }
-- Zwraca lokalne przekształcenia kości, które trzeba wpisać do modelu: { [numer] = m }
function G.solve(g, pose)
  local at, bind, world = g.at, g.bind, {}
  local function joint(n) local b = bind[at[n]]; return vec3(b[10], b[11], b[12]) end
  local function put(n, rot, p) -- kość obrócona względem pozycji wyjściowej i przeniesiona w p
    local b = bind[at[n]]
    local m = G.mul({ b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8], b[9], 0, 0, 0 }, rot)
    m[10], m[11], m[12] = p.x, p.y, p.z
    world[at[n]] = m
  end
  local function follow(child, parent, rot, p) return p + G.dir(rot, joint(child) - joint(parent)) end
  local function mix(a, b, k) return a + (b - a) * k end
  local k = pose.kneel
  local reach = (joint('ForeArm_L') - joint('Arm_L')):length() + (joint('HAND_L') - joint('ForeArm_L')):length() - 0.01
  local mid = (pose.left + pose.right) * 0.5
  local yaw = math.max(-0.8, math.min(0.8, math.atan2(mid.x, math.max(0.15, mid.z)) * 0.8))

  -- pochylamy się tylko tyle, ile trzeba, żeby obie dłonie dosięgły celu
  local pelvis, hipRot, back, chest, hips
  local lean, shift, low = pose.kneel * 0.35, 0, 0
  local before
  for try = 0, 14 do
    pelvis = vec3(0, mix(joint('Center').y, 0.37, k) - low, mix(joint('Center').z, 0.02, k) + shift)
    hipRot = G.pitch(lean * 0.35, yaw * 0.3)
    hips = follow('Hips', 'Center', hipRot, pelvis)
    local spine = G.pitch(lean * 0.75, yaw * 0.6)
    chest = follow('Cest', 'Hips', spine, hips)
    back = G.pitch(lean, yaw)
    local far = 0
    for _, s in ipairs({ 'L', 'R' }) do
      local d = (s == 'L' and pose.left or pose.right) - follow('Arm_' .. s, 'Cest', back, chest)
      far = math.max(far, d:length() - reach)
    end
    pose.short = far
    if pose.wallN then -- nie pochyla się dalej, niż pozwala bok auta
      local top = chest + G.dir(back, vec3(0, joint('Head').y - joint('Cest').y + 0.05, 0.04))
      local inside = pose.wallD + 0.19 - pose.wallN:dot(top)
      inside = math.max(inside, pose.wallD + 0.16 - pose.wallN:dot(chest))
      if before and inside > 0 and inside > before.inside then
        pelvis, hipRot, hips, spine, chest, back, lean, pose.short, pose.inside = unpack(before)
        put('Center', hipRot, pelvis); put('Hips', spine, hips); put('Cest', back, chest)
        break
      end
      pose.inside = inside
      before = { pelvis, hipRot, hips, spine, chest, back, lean, far, inside, inside = inside }
    end
    put('Center', hipRot, pelvis); put('Hips', spine, hips); put('Cest', back, chest)
    if far <= 0 then break end
    lean = math.min(1.25, lean + 0.07)
    shift = math.min(0.14, shift + 0.012)
    if k < 0.5 then low = math.min(0.18, low + 0.014) end
  end

  local function limb(a, b, c, from, to, base, pole) -- dwie kości i zgięcie w stronę pole
    local l1, l2 = (joint(b) - joint(a)):length(), (joint(c) - joint(b)):length()
    local d = to - from
    local len = math.max(math.abs(l1 - l2) + 0.02, math.min(l1 + l2 - 0.004, d:length()))
    local dir = d:length() > 0.001 and d:clone():normalize() or vec3(0, -1, 0)
    local side = pole - dir * pole:dot(dir)
    if side:length() < 0.01 then side = vec3(0, 0, 1) - dir * dir.z end
    side = side:normalize()
    local x = (l1 * l1 - l2 * l2 + len * len) / (2 * len)
    local elbow = from + dir * x + side * math.sqrt(math.max(0, l1 * l1 - x * x))
    local tip = from + dir * len
    local r1 = G.mul(base, G.arc(G.dir(base, joint(b) - joint(a)), elbow - from))
    local r2 = G.mul(r1, G.arc(G.dir(r1, joint(c) - joint(b)), tip - elbow))
    put(a, r1, from); put(b, r2, elbow); put(c, r2, tip)
    return r2, tip
  end

  local neck = follow('Nek', 'Cest', back, chest)
  local gaze = (pose.look or mid) - neck
  local nod = math.max(-0.5, math.min(1.1, math.atan2(-gaze.y, math.max(0.1, math.sqrt(gaze.x * gaze.x + gaze.z * gaze.z))) * 0.8))
  local turnTo = math.max(-1, math.min(1, math.atan2(gaze.x, math.max(0.1, gaze.z))))
  local neckRot = G.pitch((lean + nod) / 2, (yaw + turnTo) / 2)
  put('Nek', neckRot, neck)
  put('Head', G.pitch(nod, turnTo), follow('Head', 'Nek', neckRot, neck))

  for _, s in ipairs({ 'L', 'R' }) do
    local o = s == 'L' and 1 or -1
    limb('Arm_' .. s, 'ForeArm_' .. s, 'HAND_' .. s, follow('Arm_' .. s, 'Cest', back, chest), s == 'L' and pose.left or pose.right, back, vec3(o * 0.8, -0.7, -0.35))
    local down = (s == 'L') ~= (pose.lead == 'L') -- to kolano na ziemi, druga stopa z przodu; w marszu stopy na zmianę
    local swing = math.sin(pose.step + (s == 'L' and 0 or math.pi))
    local rise = math.max(0, math.cos(pose.step + (s == 'L' and 0 or math.pi)))
    local stand = vec3(o * 0.13, 0.12 + rise * 0.12 * pose.stride, -0.11 + swing * 0.32 * pose.stride)
    local kneel = down and vec3(o * 0.19, 0.17, -0.3) or vec3(o * 0.2, 0.12, 0.38)
    local foot = stand + (kneel - stand) * k
    foot.y = foot.y + math.sin(k * math.pi) * 0.05
    local pole = down and vec3(o * 0.25, -1 * k, 1 - 0.75 * k) or vec3(o * 0.25, 0.4 * k, 1)
    local _, tip = limb('Leg_' .. s, 'Shin_' .. s, 'Hill_' .. s, follow('Leg_' .. s, 'Center', hipRot, pelvis), foot, hipRot, pole)
    put('Hill_' .. s, G.pitch(down and 1.25 * k or 0, 0), tip)
  end

  local out = {}
  for i, b in ipairs(g.bones) do
    local parent = b.parent and world[b.parent]
    if world[i] then out[i] = parent and G.mul(world[i], G.inv(parent)) or world[i]
    else world[i] = parent and G.mul(b.m, parent) or b.m end
  end
  g.world = world
  return out
end

-- Droga wokół auta: kolejne punkty { x, z } z a do b omijające prostokąt o połowach hx, hz
function L.around(a, b, hx, hz)
  local function blocked(p, q) -- odcinek przecina prostokąt
    local t0, t1 = 0, 1
    for _, ax in ipairs({ { p.x, q.x - p.x, hx }, { p.z, q.z - p.z, hz } }) do
      if math.abs(ax[2]) < 1e-6 then if math.abs(ax[1]) >= ax[3] then return false end
      else
        local u, v = (-ax[3] - ax[1]) / ax[2], (ax[3] - ax[1]) / ax[2]
        t0, t1 = math.max(t0, math.min(u, v)), math.min(t1, math.max(u, v))
      end
    end
    return t0 < t1 - 1e-6
  end
  if not blocked(a, b) then return { b } end
  local c = {}
  for i, k in ipairs({ { 1, 1 }, { 1, -1 }, { -1, -1 }, { -1, 1 } }) do c[i] = { x = k[1] * (hx + 0.3), z = k[2] * (hz + 0.3) } end
  local function len(p, q) return math.sqrt((p.x - q.x) ^ 2 + (p.z - q.z) ^ 2) end
  local best, bestL
  for i = 1, 4 do
    if not blocked(a, c[i]) then
      for _, d in ipairs({ 0, 1, -1, 2, -2 }) do
        local path, l, from = { c[i] }, len(a, c[i]), i
        for _ = 1, math.abs(d) do local to = (from - 1 + (d > 0 and 1 or -1)) % 4 + 1; l = l + len(c[from], c[to]); path[#path + 1] = c[to]; from = to end
        l = l + len(c[from], b) + (blocked(c[from], b) and 100 or 0)
        if not bestL or l < bestL then best, bestL = path, l end
      end
    end
  end
  best = best or {}
  best[#best + 1] = b
  return best
end

-- Wybór z okna pit stopu gry: { fuel = litry, wheel = { [koło] = mieszanka } }. Gra daje go tylko do odczytu.
function L.pitWish(list, tyres)
  local w = { fuel = 0, wheel = {} }
  for _, x in ipairs(list or {}) do
    local v = tonumber(x.value) or 0
    if x.type == 'fuel' then w.fuel = math.max(w.fuel, v)
    elseif x.type == 'compound' then
      local lo, hi = tonumber(x.min) or 0, tonumber(x.max) or 0
      -- pierwsza pozycja znaczy „bez zmiany”, gdy pozycji jest więcej niż mieszanek
      local n = lo < 0 and v or hi - lo + 1 > #tyres and v - lo - 1 or v - lo
      local t = n >= 0 and tyres[n + 1]
      if t then
        local name = tostring(x.name):upper()
        local row = name:find('FRONT') and 0 or name:find('REAR') and 1
        local side = name:find('LEFT') and 0 or name:find('RIGHT') and 1
        local which, any = { [0] = 'LF', 'RF', 'LR', 'RR' }, nil
        for i = 0, 3 do
          local hit
          if row or side then hit = (not row or row == math.floor(i / 2)) and (not side or side == i % 2)
          else hit = name:find('%f[%a]' .. which[i] .. '%f[%A]') or name:find('%f[%a]' .. which[i]:reverse() .. '%f[%A]') end
          if hit then w.wheel[i], any = t.idx, true end
        end
        if not any then for i = 0, 3 do w.wheel[i] = t.idx end end
      end
    end
  end
  return w
end

if FRPR_TEST then return L end

-------------------------------------------------------------------------------
-- 2. Stan
-------------------------------------------------------------------------------

local sim = ac.getSim()
local my = ac.getCar(0)
local cw = my -- auto, przy którym teraz pracujemy: własne albo kolegi
local cfg = L.readConfig(function(_, d) return d end)
local lang = cfg.LANGUAGE
local saved = ac.storage({ lang = '', vol = 1, rec = '', season = 0, crew = 1, panelX = -1, panelY = -1, menuX = -1, menuY = -1, gaugeX = -1, gaugeY = -1, tuneX = -1, tuneY = -1, tune = '', winK = 1, gauge = 1, vrFar = 1.4, vrUp = 0 }, 'frpr_')
local Q = { base = { body = { [0] = 0, 0, 0, 0 }, susp = { [0] = 0, 0, 0, 0 } }, grew = {}, film = { [0] = 0, 0, 0, 0 }, spots = {}, grid = {}, chunks = {}, last = {}, gear = 0 } -- awarie, wskaźniki i plamy oleju
local W = { was = false } -- okna do przesuwania
local U = { open = true, free = true, ref = {}, last = {}, list = {}, n = 0 } -- setup ustawiany ręcznie: ref = to, co jest naprawdę zrobione w aucie
local S = { loops = {}, shots = {} }     -- dźwięki
local F = { list = {}, nuts = {}, spots = {} } -- mechanik, śruby kół i punkty na ekranie
local G = L.G
local N = { peers = {}, helpers = {}, queue = {}, rec = {}, labels = {}, hid = {}, jobs = {}, ctx = {}, sentMark = '0,0,0,0,0,0,0' } -- to, co wiemy o innych graczach

local D = L.newDamage()           -- uszkodzenia pamiętane przez skrypt
local risk = { [0] = 0, 0, 0, 0 } -- źle dokręcone nakrętki na koło
local strip = { [0] = 0, 0, 0, 0 } -- w tym zerwane gwinty
local riskM = { [0] = 0, 0, 0, 0 } -- metry przejechane na źle dokręconym kole
local grip = { [0] = 0, 0, 0, 0 } -- ile przyczepności skrypt teraz zabiera
local graceUntil = 0              -- do tej chwili nie czytamy uszkodzeń z gry (trwa ich zapis)
local dismissed = false           -- kierowca skończył lub przerwał, nie pytaj do wyjazdu z boksu
local steering = false            -- skrypt przesuwa kierownicę
local now = 0
local R = nil                     -- trwająca naprawa
local J = nil                     -- podnośnik
local M = nil                     -- lista prac do wyboru
local note = nil                  -- krótki komunikat { text, till, color }
local startHold = 0
local boxTime = 0                 -- jak długo auto stoi w boksie
local lastFuel = nil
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

function I.steering() -- czym kierowca prowadzi: WHEEL, X360 albo KEYBOARD
  if not I.by then
    local ok, v = pcall(function() return ac.INIConfig.controlsConfig():get('HEADER', 'INPUT_METHOD', 'WHEEL') end)
    I.by = ok and v and tostring(v):upper() or 'WHEEL'
  end
  return I.by
end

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
    kb = { act = key(K.Space), prev = key(K.Left), next = key(K.Right), up = key(K.Up), down = key(K.Down), quit = key(K.Back), tape = key(K.T) },
    pad = { act = padDown(G.A), prev = padDown(G.DPadLeft), next = padDown(G.DPadRight), up = padDown(G.DPadUp), down = padDown(G.DPadDown), quit = padDown(G.B), tape = padDown(G.X) },
    wheel = { act = B.act:down(), prev = B.prev:down(), next = B.next:down(), quit = B.quit:down(), tape = false },
  }
  if I.lane then -- auto jedzie: klawisze, którymi kierowca prowadzi, nie mogą nic zmieniać na liście
    local by = I.steering()
    if by == 'KEYBOARD' then raw.kb = { tape = raw.kb.tape, quit = raw.kb.quit }
    elseif by == 'X360' then raw.pad.act, raw.pad.tape, raw.pad.quit = false, false, false end
  end
  local vr = sim.isVRConnected and ac.getVR() or nil
  if vr then
    raw.vr = {}
    for h = 0, 1 do
      local hand = vr.hands[h]
      if hand.active then
        if trigger(hand) > 0.5 then raw.vr.act = true end
        local x, y = hand.thumbstick and hand.thumbstick.x or 0, hand.thumbstick and hand.thumbstick.y or 0
        if sim.isOpenVRMode or sim.isOpenXRMode then
          local a = hand.openVRAxis[0]
          if a and math.abs(a.x) + math.abs(a.y) > math.abs(x) + math.abs(y) then x, y = a.x, a.y end
        end
        if math.abs(y) > 0.6 and math.abs(y) > math.abs(x) then raw.vr[y > 0 and 'up' or 'down'] = true
        elseif math.abs(x) > 0.6 then raw.vr[x > 0 and 'next' or 'prev'] = true end
      end
    end
  elseif not uis.wantCaptureMouse then
    raw.mouse = { act = uis.isMouseLeftKeyDown and (I.hover ~= nil or I.mouseHeld) }
  end
  I.mouseHeld = raw.mouse and raw.mouse.act or false
  local r = {}
  for _, d in ipairs({ 'kb', 'pad', 'wheel', 'mouse', 'vr' }) do
    local v = raw[d]
    if v then
      for _, a in ipairs({ 'act', 'prev', 'next', 'up', 'down', 'quit', 'tape' }) do
        if v[a] then r[a] = true; dev = d end
      end
    end
  end
  for _, a in ipairs({ 'prev', 'next', 'up', 'down', 'press' }) do
    local on = r[a == 'press' and 'act' or a]
    I[a] = on and not I.was[a] or false
    if on and I.was[a] and a ~= 'press' and M and now > I.was[a] then I[a], I.was[a] = true, now + 0.07 end -- przytrzymana strzałka
    if not on then I.was[a] = nil elseif not I.was[a] then I.was[a] = now + 0.4 end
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
  elseif a == 'lane' then
    if dev == 'vr' then return T('kTrigger') end
    if dev == 'wheel' then return bound(B.act, 'T') end
    return dev == 'pad' and T('kDown') or 'T'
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
local function partName(id) return T('n_' .. id) end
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
-- Położenie wierzchołków siatki w układzie auta
local function carVerts(ref, verts)
  local base = ref:getParent():getWorldTransformationRaw():clone()
  local function toCar(p) return cw.worldToLocal:transformPoint(base:transformPoint(p)) end
  local o = toCar(vec3(0, 0, 0))
  local ex, ey, ez = toCar(vec3(1, 0, 0)) - o, toCar(vec3(0, 1, 0)) - o, toCar(vec3(0, 0, 1)) - o
  local xs, ys, zs, raw = {}, {}, {}, verts.raw
  for v = 0, verts:size() - 1 do
    local p = raw[v].pos
    local x, y, z = p.x, p.y, p.z
    xs[v] = o.x + ex.x * x + ey.x * y + ez.x * z
    ys[v] = o.y + ex.y * x + ey.y * y + ez.y * z
    zs[v] = o.z + ex.z * x + ey.z * y + ez.z * z
  end
  return xs, ys, zs
end

local function boxOf(ref, box)
  local verts = ref:getVertices()
  if not verts or verts:size() == 0 then return box end
  local xs, ys, zs = carVerts(ref, verts)
  box = box or { x0 = 99, y0 = 99, z0 = 99, x1 = -99, y1 = -99, z1 = -99 }
  for v = 0, verts:size() - 1 do
    box.x0, box.x1 = math.min(box.x0, xs[v]), math.max(box.x1, xs[v])
    box.y0, box.y1 = math.min(box.y0, ys[v]), math.max(box.y1, ys[v])
    box.z0, box.z1 = math.min(box.z0, zs[v]), math.max(box.z1, zs[v])
  end
  return box
end

local modelOf, upperPath
local glass = { list = {} } -- siatki pęknięć przedniej szyby

-- Ta sama część w kilku modelach auta (LOD): obok kładziemy tylko najdokładniejszą
local function bestModel(list)
  local sum, best = {}, nil
  for _, ref in ipairs(list) do
    local f, inds = modelOf(ref) or '?', ref:getIndices()
    sum[f] = (sum[f] or 0) + (inds and inds:size() or 0)
    if not best or sum[f] > sum[best] then best = f end
  end
  local r = {}
  for _, ref in ipairs(list) do if (modelOf(ref) or '?') == best then r[#r + 1] = ref end end
  return r, (best and sum[best] or 0) / 3
end

local function getPart(id)
  if parts[id] then return parts[id] end
  local p = { all = {}, main = {} }
  parts[id] = p
  local root = ac.findNodes('carRoot:' .. cw.index)
  if type(id) == 'number' then
    local wheels = root:findNodes(WHEEL_NODES[id])
    local function keep(m, i) return not staysOn(m:name(i)) end
    for n = 1, wheels:size() do collect(p.all, wheels:at(n):findMeshes('?'), keep) end
    -- pierwszy model = najdokładniejszy; rozmyta felga jest tylko do jazdy
    if wheels:size() > 0 then collect(p.main, wheels:at(1):findMeshes('?'), function(m, i) return keep(m, i) and not table.concat((upperPath(m:at(i))), ' '):find('BLUR', 1, true) end) end
    if #p.all == 0 then
      -- nietypowe nazwy: siatki wielkości koła, wyśrodkowane na piaście
      local w = cw.wheels[id]
      local rad = w.tyreRadius and w.tyreRadius > 0.1 and w.tyreRadius or 0.32
      collect(p.all, root:findMeshes('?'), function(m, i)
        local ref = m:at(i)
        local c, size = ref:boundingSphere()
        local pw = c and ref:getParent():getWorldTransformationRaw()
        return pw and keep(m, i) and not tostring(m:name(i)):upper():find('^FRPR') and size > rad * 0.7 and size < rad * 1.8 and pw:transformPoint(c):distance(w.position) < rad * 0.5
      end)
      p.main = p.all
    end
  elseif id == 'z0' and cw.isOpenWheeler and cfg.CUT_BUMPERS ~= 0 and F.named ~= cw.index then -- bolid: nos schodzi razem ze skrzydłem, więc wycinamy go z modelu
  elseif id == 'z0' or id == 'z1' or id == 'wing' then
    local names = '{ ' .. (id == 'z0' and cfg.FRONT_PART or id == 'z1' and cfg.REAR_PART or cfg.WING_PART) .. ' }'
    collect(p.all, root:findNodes(names):findMeshes('?'))
    if #p.all == 0 then collect(p.all, root:findMeshes(names)) end
    if id == 'wing' then -- tylko to, co jest z tyłu (przednie spojlery też tak się nazywają)
      local back, keep = cw.worldToLocal:transformPoint(cw.wheels[2].position).z + 0.3, {}
      for _, ref in ipairs(p.all) do
        local b = boxOf(ref)
        if b and (b.z0 + b.z1) / 2 < back and not L.isLamp((upperPath(ref))) then keep[#keep + 1] = ref end
      end
      p.all = keep
    end
    local tris
    p.main, tris = bestModel(p.all)
    if tris < 60 then p.all, p.main = {}, {} end -- sam znaczek albo śruba to nie zderzak
  elseif id == 'hood' then
    local names, k = '{ ' .. cfg.HOOD_PART .. ' }', F.engineSide()
    local axle = cw.worldToLocal:transformPoint(cw.wheels[k > 0 and 0 or 2].position).z * k
    local x0, x1 = 99, -99
    local function keep(m, i)
      local ref = m:at(i)
      for _, n in ipairs((upperPath(ref))) do for _, w in ipairs({ 'DAMAGE', 'INT_', 'COCKPIT', 'GLASS', 'LIGHT' }) do if n:find(w, 1, true) then return false end end end
      local b = boxOf(ref)
      local z = b and (b.z0 + b.z1) / 2 * k
      if not b or z < axle - 1.1 or z > axle + 0.65 then return false end
      x0, x1 = math.min(x0, b.x0), math.max(x1, b.x1)
      return true
    end
    collect(p.all, root:findNodes(names):findMeshes('?'), keep)
    if #p.all == 0 then collect(p.all, root:findMeshes(names), keep) end
    p.main = bestModel(p.all)
    if x1 - x0 < (cw.isOpenWheeler and 0.35 or 0.75) then p.all, p.main = {}, {} end
  elseif id == 'glass' then
    -- pęknięcia i szyba o takich samych wymiarach
    local list = {}
    for _, g in ipairs(glass.list) do list[#list + 1] = g.mesh end
    if glass.box then
      local b = glass.box
      collect(list, root:findMeshes('?'), function(m, i)
        local ref = m:at(i)
        local centre, size = ref:boundingSphere()
        if not centre or size > 1.6 or size < 0.2 then return false end
        for _, g in ipairs(glass.list) do if ref:name() == g.mesh:name() then return false end end
        local c = cw.worldToLocal:transformPoint(ref:getParent():getWorldTransformationRaw():transformPoint(centre))
        if math.abs(c.x) > 0.25 or math.abs(c.z - (b.z0 + b.z1) / 2) > 0.3 then return false end
        local q = boxOf(ref)
        for _, k in ipairs({ 'x0', 'x1', 'y0', 'y1', 'z0', 'z1' }) do if not q or math.abs(q[k] - b[k]) > 0.09 then return false end end
        return true
      end)
    end
    p.all = list
    p.main = bestModel(list)
  end
  local names = {}
  for i, ref in ipairs(p.all) do names[i] = ref:name() end
  log('part ' .. tostring(id) .. ': ' .. #p.all .. ' meshes ' .. table.concat(names, ', '))
  return p
end

local function setPart(id, visible)
  local p = getPart(id)
  -- część siatek gra sama ukrywa (rozmyte felgi, pęknięcia): po naprawie wracają do poprzedniego stanu
  if not visible and not p.was then
    p.was = {}
    for n, ref in ipairs(p.all) do p.was[n] = ref:isVisible() end
  end
  for n, ref in ipairs(p.all) do
    if not visible then ref:setVisible(false) elseif not p.was or p.was[n] then ref:setVisible(true) end
  end
  if visible then p.was = nil end
  local c = cuts[id]
  if c and c.off and visible then
    c.off = false
    for _, m in ipairs(c.meshes) do
      local other -- drugie wycięcie z tej samej siatki wciąż trwa
      for k, q in pairs(cuts) do if k ~= id and q and q.off then for _, x in ipairs(q.meshes) do if x.orig and x.at == m.at then other = true end end end end
      if not other then
        m.ref:setVisible(true)
        if m.orig then m.ref:alterVertices(m.orig) end
      end
      m.orig = nil
      if m.body then m.body:dispose(); m.body = nil end
    end
  end
  hidden[id] = not visible or nil
end

local function wheelLocal(i)
  local w = cw.wheels[i]
  local p = cw.worldToLocal:transformPoint(w.position)
  local width = w.tyreWidth
  if not width or width < 0.08 or width > 0.6 then width = 0.25 end
  return p, p.x >= 0 and 1 or -1, width
end

-- widać mechanika, więc kamera musi patrzeć z boku
function F.seen() return cfg.MECHANIC ~= 0 and saved.crew ~= 0 and not F.failed and not sim.isVRConnected end

local partBox, hasPart
function F.seat() -- oczy kierowcy i pokrętło na desce, w układzie auta
  local side = Q.field(cw, 'isLeftHandDrive', true) and 1 or -1
  local e = Q.field(cw, 'driverEyesPosition', nil)
  if not e or e:length() < 0.2 then e = vec3(side * 0.36, cw.aabbCenter.y + 0.3, -0.15) end
  return e, vec3(e.x * 0.35, e.y - 0.3, e.z + 0.55), side
end

function F.tunePoints(st) -- regulacje setupu: dwa kierunki kręcenia i nakrętka blokująca
  local id, i = st.id, st.idx
  local function three(q, lock) return { q + vec3(0, 0, -0.1), q + vec3(0, 0, 0.1), q + lock } end
  if st.at == 'adj' or st.at == 'wheel' then
    local p, s, w = wheelLocal(i)
    local f = i < 2 and -1 or 1
    if id == 'air' then local q = p + vec3(s * (w / 2 + 0.015), 0.1, 0); return { q + vec3(0, 0, -0.06), q + vec3(0, 0, 0.06) } end
    if id == 'damp' then
      local what = st.tune and tostring(st.tune[1].what) or ''
      return { p + vec3(-s * 0.15, what:find('REB') and 0.14 or -0.1, what:find('FAST') and 0.05 or 0) }
    end
    if id == 'camber' then return three(p + vec3(-s * 0.22, -0.11, 0), vec3(0, 0.12, 0)) end
    if id == 'toeSet' then return three(p + vec3(-s * 0.18, 0, f * 0.14), vec3(0, 0.13, 0)) end
    if id == 'height' then return three(p + vec3(-s * 0.19, 0.1, 0), vec3(0, 0.13, 0)) end
    if id == 'springOff' or id == 'springOn' then return { p + vec3(-s * 0.24, 0.36, 0), p + vec3(-s * 0.14, -0.12, 0) } end
    return { p + vec3(-s * 0.19, 0.12, 0) }
  end
  local c, d = cw.aabbCenter, cw.aabbSize
  if st.at == 'trim' then
    local front, q = i == 0, nil
    if st.tune and st.tune[1].third then local p = wheelLocal(front and 0 or 2); q = vec3(0, c.y + 0.05, p.z) -- trzeci element nad osią
    elseif front then q = vec3(0, c.y - d.y * 0.24, c.z + d.z / 2 - 0.1)
    else
      local b = cw == my and hasPart('wing') and partBox('wing')
      q = b and vec3(0, b.y0 + 0.02, (b.z0 + b.z1) / 2) or vec3(0, c.y + d.y * 0.3, c.z - d.z / 2 + 0.22)
    end
    return { q + vec3(-0.12, 0, 0), q + vec3(0.12, 0, 0), q + vec3(0, 0.1, 0) }
  elseif st.at == 'cabin' then
    local _, q = F.seat()
    return { q + vec3(0.045, 0, 0), q + vec3(-0.045, 0, 0) } -- patrząc od kierowcy: mniej z lewej, więcej z prawej
  end
  local _, left = wheelLocal(0)
  return { vec3(left * (d.x / 2 - 0.02), c.y + 0.08, 0.1) }
end

-- Punkty nowych kroków (nil = krok obsługuje makeTargets)
function F.points(st)
  local id, i, r = st.id, st.idx, {}
  if st.at == 'adj' or st.at == 'trim' or st.at == 'cabin' or st.at == 'laptop' or st.at == 'wheel' and (id:find('^spring') or id == 'height') then return F.tunePoints(st) end
  local function put(...) for _, q in ipairs({ ... }) do r[#r + 1] = q end return r end
  if st.at == 'wheel' or st.at == 'toe' then
    local p, s, w = wheelLocal(i)
    local f = i < 2 and -1 or 1
    if id:find('^ball') then return put(p + vec3(-s * 0.02, -0.1, 0)) end
    if id == 'rodOff' or id == 'rodOn' then return put(p + vec3(-s * 0.03, 0, f * 0.14), p + vec3(-s * 0.33, 0.02, f * 0.14)) end
    if id == 'rodOut' or id == 'rodIn' then return put(p + vec3(-s * 0.18, 0, f * 0.14)) end
    if id == 'discOff' or id == 'discOn' then return put(p + vec3(-s * 0.03, 0.09, 0.14), p + vec3(-s * 0.03, 0, 0.16)) end
    if id == 'discOut' or id == 'discIn' or id:find('^bear') then return put(p + vec3(s * 0.02, 0, 0)) end
    if id == 'toe' then local q = p + vec3(-s * 0.18, 0, f * 0.14); return put(q + vec3(0, 0, -0.1), q + vec3(0, 0, 0.1), q + vec3(0, 0.13, 0)) end
  elseif st.at == 'under' then
    if id == 'standIn' or id == 'standOut' then local p, s = wheelLocal(i); return put(vec3(p.x + s * 0.05, p.y - 0.15, 0.42)) end
    if id == 'underOff' or id == 'underOn' or id == 'setOff' or id == 'setOn' or id == 'setDo' and st.n > 1 then for n = 1, st.n do put(F.under(st.part, n)) end return r end
    if id:find('^under') or id == 'setDo' then return put(F.under(st.part)) end
  elseif st.at == 'engine' then
    local e = F.engine()
    if id == 'hoodOff' or id == 'hoodOn' or id == 'hoodUp' or id == 'hoodDown' then
      local b = partBox('hood') or { x0 = -0.4, x1 = 0.4, y0 = e.p.y, y1 = e.p.y + 0.1, z0 = e.p.z - 0.4, z1 = e.p.z + 0.4 }
      if id == 'hoodOff' or id == 'hoodOn' then for _, q in ipairs({ { 0.85, 0.8 }, { 0.85, 0.2 }, { 0.15, 0.2 }, { 0.15, 0.8 } }) do put(vec3(b.x0 + (b.x1 - b.x0) * q[1], b.y0 + (b.y1 - b.y0) * 0.5, b.z0 + (b.z1 - b.z0) * q[2])) end return r end
      return put(vec3(0, (b.y0 + b.y1) / 2, cw.isOpenWheeler and (b.z0 + b.z1) / 2 or e.k > 0 and b.z1 or b.z0))
    end
    if (id == 'bayOff' or id == 'bayOn') then for n = 1, st.n do put(F.bayPoint(st.part, n)) end return r end
    return put(F.bayPoint(st.part or 'motor'))
  elseif st.at == 'scan' then
    local c, d = cw.aabbCenter, cw.aabbSize
    local _, left = wheelLocal(0)
    return put(vec3(left * (d.x / 2 - 0.02), c.y + 0.08, 0.1))
  elseif st.at == 'look' then
    for n = 0, 3 do local p, s, w = wheelLocal(n); put(p + vec3(s * (w / 2 + 0.03), 0, 0)) end
    r[3], r[4] = r[4], r[3] -- dookoła auta
    return r
  elseif st.at == 'small' then
    local c, d = cw.aabbCenter, cw.aabbSize
    local what = L.SMALL[i]
    if what == 'lights' then return put(vec3(-d.x * 0.34, c.y + 0.02, c.z + d.z / 2 - 0.12), vec3(d.x * 0.34, c.y + 0.02, c.z + d.z / 2 - 0.12)) end
    if what == 'wipers' then local p = wheelLocal(0); return put(vec3(-0.3, c.y + d.y * 0.17, p.z - 0.5), vec3(0.2, c.y + d.y * 0.17, p.z - 0.5)) end
    return put(vec3(-0.2, c.y + d.y * 0.32, c.z - d.z / 2 + 0.2), vec3(0.2, c.y + d.y * 0.32, c.z - d.z / 2 + 0.2))
  end
end

local function makeTargets(st)
  local t = {}
  local function add(p, extra) t[#t + 1] = { p = p, prog = 0, tape = extra } end
  local own = F.points(st)
  if own then for _, q in ipairs(own) do add(q) end return t end
  if st.at == 'wheel' or st.at == 'under' then
    local p, s, w = wheelLocal(st.idx)
    local out = s * (w / 2 + 0.02)
    if st.id == 'nutsOff' or st.id == 'nutsOn' or st.id == 'nutSwap' then
      for _, q in ipairs(F.nutSpots(st.idx, st.n)) do add(q) end
    elseif st.id == 'jackIn' then add(J.saddle + vec3(s * 0.9, 0, 0))
    elseif st.id == 'jackUp' or st.id == 'jackDown' then add(J.handle)
    elseif st.id == 'armOff' or st.id == 'armOn' then
      add(p + vec3(-s * 0.23, -0.1, 0.17)); add(p + vec3(-s * 0.23, -0.1, -0.17))
    elseif st.id == 'armOut' or st.id == 'armIn' then add(p + vec3(-s * 0.02, -0.1, 0))
    else add(p + vec3(out, 0, 0)) end
  elseif st.at == 'zone' then
    local c, d = cw.aabbCenter, cw.aabbSize
    local many = st.id == 'boltsOff' or st.id == 'boltsOn'
    if st.idx < 2 then
      local z = c.z + (st.idx == 0 and 1 or -1) * (d.z / 2 - 0.1)
      local e = st.idx == 0 and F.nose()
      if many and e then -- dwie śruby z każdej strony nosa
        for _, q in ipairs({ { 1, 0.75 }, { 1, 0.3 }, { -1, 0.3 }, { -1, 0.75 } }) do add(vec3(q[1] * (e.x + 0.015), e.y0 + (e.y1 - e.y0) * q[2], e.z + 0.04)) end
        many = nil
      end
      if many then for _, k in ipairs({ -0.36, -0.12, 0.12, 0.36 }) do add(vec3(k * d.x, c.y, z)) end elseif many == false then add(vec3(0, c.y, z)) end
      if st.tape then add(vec3(0, c.y - 0.22, z), true) end
    else
      local _, left = wheelLocal(0)
      local x = (st.idx == 2 and left or -left) * (d.x / 2)
      if many then for _, k in ipairs({ -0.45, -0.15, 0.15, 0.45 }) do add(vec3(x, c.y, k)) end else add(vec3(x, c.y, 0)) end
      if st.tape then add(vec3(x, c.y - 0.22, 0), true) end
    end
  elseif st.at == 'wing' or st.at == 'glass' then
    local b = partBox(st.at)
    if st.id == 'wingOff' or st.id == 'wingOn' then
      for _, k in ipairs({ -0.35, 0.35 }) do add(vec3(k * (b.x1 - b.x0), b.y0, (b.z0 + b.z1) / 2)) end
    elseif st.id == 'sealOff' or st.id == 'sealOn' or st.id == 'glassPress' then
      add(vec3(b.x0 * 0.9, b.y0, b.z1)); add(vec3(b.x0 * 0.7, b.y1, b.z0)); add(vec3(b.x1 * 0.7, b.y1, b.z0)); add(vec3(b.x1 * 0.9, b.y0, b.z1))
    else add(vec3((b.x0 + b.x1) / 2, (b.y0 + b.y1) / 2, (b.z0 + b.z1) / 2)) end
  elseif st.at == 'fuel' then
    add(F.filler(true).p)
  else
    local c, d = cw.aabbCenter, cw.aabbSize
    local back = cw.enginePosition == 2 or cw.enginePosition == 3
    add(vec3(0, c.y + d.y * 0.2, c.z + (back and -0.3 or 0.3) * d.z))
  end
  return t
end

local function eyeLocal(st)
  local c, d = cw.aabbCenter, cw.aabbSize
  if st.at == 'under' and not st.id:find('^jack') then
    local p, s = wheelLocal(st.idx)
    local t = R.targets[math.min(#R.targets, R.sel)].p
    if st.part == 'arbF' or st.part == 'arbR' or st.part == 'diff' then
      local k = st.part == 'arbF' and 1 or -1
      return vec3(s * 0.75, t.y + 0.12, c.z + k * (d.z / 2 + 0.85)), vec3(s * 0.12, t.y + 0.06, t.z)
    end
    return vec3(s * (d.x / 2 + 1.25), p.y + 0.02, t.z + 1.3), vec3(s * 0.4, p.y - 0.08, t.z)
  elseif st.at == 'engine' then
    local e = F.engine()
    if cw.isOpenWheeler then return e.p + vec3(1.15, 0.95, 0.75), e.p end
    return e.p + vec3(-1.05, 1.0, e.k * 1.25), e.p + vec3(0, -0.03, e.k * 0.06)
  elseif st.at == 'scan' or st.at == 'laptop' then
    local t = R.targets[1].p
    return t + vec3((t.x > 0 and 1 or -1) * 1.9, 0.5, 1.1), t
  elseif st.at == 'cabin' then return F.seat()
  elseif st.at == 'trim' then
    local t = (R.targets[1].p + R.targets[2].p) * 0.5
    if st.tune and st.tune[1].third then return t + vec3(1.25, 0.85, st.idx == 0 and 0.7 or -0.7), t end
    if st.idx == 0 then return t + vec3(-1, 1.05, 1.75), t + vec3(0.1, 0.12, 0) end
    return t + vec3(0.95, 0.65, -1.7), t
  elseif st.at == 'look' then
    local t = R.targets[math.min(#R.targets, R.sel)].p
    return t + vec3((t.x > 0 and 1 or -1) * 1.9, 0.7, 0.9), t
  elseif st.at == 'small' then
    local t = R.targets[R.sel] and R.targets[R.sel].p or R.targets[1].p
    local k = t.z > c.z and 1 or -1
    return t + vec3(0.9, 0.75, k * 1.5), t
  end
  if st.at == 'wheel' or st.at == 'toe' or st.at == 'adj' or st.at == 'under' then
    local p, s = wheelLocal(st.idx)
    if st.id:find('^jack') then
      local q = vec3(p.x, p.y, 0)
      if F.seen() then return q + vec3(s * 2.9, 1.15, 1.75), q + vec3(s * 0.75, 0.08, 0) end
      return q + vec3(s * 2.1, 0.75, 0.75), q + vec3(s * 0.2, -0.05, 0)
    end
    if not F.seen() then return p + vec3(s * 1.3, 0.5, 0.3), p end
    return p + vec3(s * 1.75, 0.8, (st.idx < 2 and -1 or 1) * 0.85), p + vec3(s * 0.15, 0.03, (st.idx < 2 and 1 or -1) * 0.12) -- mechanik klęczy z drugiej strony
  elseif st.at == 'zone' and st.idx < 2 then
    local k = st.idx == 0 and 1 or -1
    local z = c.z + k * d.z / 2
    local e = st.idx == 0 and (st.id == 'boltsOff' or st.id == 'boltsOn') and F.nose()
    if e then return vec3(0.35, e.y1 + 1.5, e.z + 1.5), vec3(0, (e.y0 + e.y1) / 2, e.z + 0.1) end
    if st.id == 'partOff' or st.id == 'partOn' then return vec3(0.7, c.y + 1, z + k * 3), vec3(-0.75, c.y - 0.1, z) end
    if F.seen() then return vec3(-1, c.y + 0.85, z + k * 1.9), vec3(0.1, c.y, z) end
    return vec3(0.35, c.y + 0.75, z + k * 1.7), vec3(0, c.y, z)
  elseif st.at == 'zone' then
    local _, left = wheelLocal(0)
    local s = st.idx == 2 and left or -left
    if F.seen() then return vec3(s * (d.x / 2 + 1.8), c.y + 0.8, -0.95), vec3(s * d.x / 2, c.y, 0.08) end
    return vec3(s * (d.x / 2 + 1.7), c.y + 0.7, 0), vec3(s * d.x / 2, c.y, 0)
  end
  if st.at == 'wing' or st.at == 'glass' then
    local b = partBox(st.at)
    local m = vec3(0, (b.y0 + b.y1) / 2, (b.z0 + b.z1) / 2)
    return m + (st.at == 'wing' and vec3(0.8, 0.8, -2.1) or vec3(0.7, 0.75, 2.2)), m
  elseif st.at == 'fuel' then
    local p = R.targets[1].p
    local s = p.x > 0 and 1 or -1 -- od przodu, żeby mechanik nie zasłaniał wlewu
    return p + vec3(s * 1.55, 0.6, 1.65), p + vec3(s * 0.25, 0.02, -0.12)
  end
  local t = R.targets[1].p
  return t + vec3(d.x / 2 + 0.7, 0.8, 0), t
end

local function world(p) return cw.bodyTransform:transformPoint(p) end

local function groundY()
  if R and R.ground and cw.index == (R.remote or 0) then return R.ground end -- na podnośniku koła wiszą i nie mają kontaktu z ziemią
  local y = math.huge
  for i = 0, 3 do
    local w = cw.wheels[i]
    -- cudze auto nie ma u nas fizyki, więc miejsce styku liczymy z promienia koła
    y = math.min(y, cw == my and w.contactPoint.y or w.position.y - (w.tyreRadius and w.tyreRadius > 0.1 and w.tyreRadius or 0.32))
  end
  return y
end

-- Zderzak wtopiony w karoserię: dzielimy trójkąty siatek na zderzak i resztę auta ---------------

function upperPath(ref)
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
function modelOf(ref)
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

-- Wlew paliwa: szukany raz na auto, po jednej siatce na klatkę; wait = dokończ od razu
F.fillers = {}
function F.fillerSide()
  local _, left = wheelLocal(0)
  return tostring(cfg.FUEL_SIDE):upper() == 'L' and left or -left
end
function F.filler(wait)
  local key = cw.index
  local f = F.fillers[key]
  if not f then
    f = {}
    F.fillers[key] = f
    f.job = coroutine.create(function() F.findFiller(f) end)
  end
  if f.job then
    repeat
      local ok, err = coroutine.resume(f.job)
      if not ok then log('fuel filler: ' .. tostring(err)); f.job = nil
      elseif coroutine.status(f.job) == 'dead' then f.job = nil end
    until not wait or not f.job
  end
  if f.best then return f.best end
  local s, p = F.fillerSide(), wheelLocal(2)
  return { p = vec3(s * (math.abs(p.x) + 0.1), p.y + 0.45, p.z + 0.05), n = vec3(s, 0, 0) }
end

function F.findFiller(f)
  local want, w, open = F.fillerSide(), wheelLocal(2), cw.isOpenWheeler
  local radius = cw.wheels[2].tyreRadius and cw.wheels[2].tyreRadius > 0.1 and cw.wheels[2].tyreRadius or 0.32
  local z0, z1 = w.z - 0.4, w.z + 1.4
  local aims = {} -- kilka miejsc wzdłuż auta, od najlepszego
  for _, dz in ipairs(open and { 0.95, 1.15, 0.75 } or { 0.1, 0.45, 0.8 }) do
    local a = { z = w.z + dz, hits = {} }
    for y = open and 0.8 or 0.3, open and 0.35 or dz > 0.2 and -0.3 or 0.1, -0.04 do a.hits[#a.hits + 1] = { y = (open and 0 or w.y + radius) + y } end
    aims[#aims + 1] = a
  end
  local low = w.y + 0.15 -- niżej nie szukamy okrągłych wlewów
  local list = {}
  local all = ac.findNodes('carRoot:' .. cw.index):findMeshes('?')
  for m = 1, all:size() do
    local ref = all:at(m)
    local path = table.concat((upperPath(ref)), ' ')
    if not path:find('FRPR') and not path:find('WHEEL') and not path:find('RIM_') and not path:find('SUSP') and not path:find('DRIVER') and not path:find('COCKPIT_LR') and not path:find('STEER') and not path:find('DAMAGE_GLASS') and isShown(ref) then list[#list + 1] = { ref = ref, path = path } end
  end
  list = (function() -- tylko najdokładniejszy model auta
    local refs, by = {}, {}
    for _, x in ipairs(list) do refs[#refs + 1] = x.ref; by[x.ref] = x end
    local r = {}
    for _, ref in ipairs((bestModel(refs))) do r[#r + 1] = by[ref] end
    return r
  end)()
  local spots = {}
  for _, x in ipairs(list) do
    local verts, inds = x.ref:getVertices(), x.ref:getIndices()
    if verts and inds and verts:size() > 0 then
      local xs, ys, zs = carVerts(x.ref, verts)
      local near, any = {}, false
      for v = 0, verts:size() - 1 do if zs[v] > z0 and zs[v] < z1 and ys[v] > low and ys[v] < 1.45 and math.abs(xs[v]) > 0.3 then near[v], any = true, true end end
      if any or open then
        local raw, some, k = inds.raw, {}, 0
        local clear = x.path:find('GLASS') or tostring(x.ref:materialName()):upper():find('GLASS')
        for t = 0, inds:size() - 3, 3 do
          local a, b, c = raw[t], raw[t + 1], raw[t + 2]
          if near[a] and near[b] and near[c] then some[k], some[k + 1], some[k + 2] = a, b, c; k = k + 3 end
          if not clear and xs[a] * want > 0.1 then
            local lo, hi = math.min(zs[a], zs[b], zs[c]), math.max(zs[a], zs[b], zs[c])
            for _, g in ipairs(aims) do if lo <= g.z and hi >= g.z then
              local d = (ys[b] - ys[c]) * (zs[a] - zs[c]) + (zs[c] - zs[b]) * (ys[a] - ys[c])
              if math.abs(d) > 1e-9 then
                for _, h in ipairs(g.hits) do -- promień z boku auta
                  local i = ((ys[b] - ys[c]) * (g.z - zs[c]) + (zs[c] - zs[b]) * (h.y - ys[c])) / d
                  local j = ((ys[c] - ys[a]) * (g.z - zs[c]) + (zs[a] - zs[c]) * (h.y - ys[c])) / d
                  if i >= 0 and j >= 0 and i + j <= 1 then
                    local q = i * xs[a] + j * xs[b] + (1 - i - j) * xs[c]
                    if q * want > 0.1 and (not h.x or q * want > h.x * want) then
                      local n = G.cross(vec3(xs[b] - xs[a], ys[b] - ys[a], zs[b] - zs[a]), vec3(xs[c] - xs[a], ys[c] - ys[a], zs[c] - zs[a])):normalize()
                      h.x, h.n = q, n.x * want < 0 and n * -1 or n
                    end
                  end
                end
              end
            end end
          end
        end
        if k > 0 and k < 240000 then
          for _, s in ipairs(L.islands(xs, ys, zs, verts:size(), some, k)) do
            local high, long = s.y1 - s.y0, s.z1 - s.z0
            if #s.tris >= 24 and math.abs(s.x0 + s.x1) > 0.7 and high < 0.26 and long < 0.26 and long > 0.05 and s.x1 - s.x0 < 0.2 and (s.y0 + s.y1) / 2 > (open and 0.4 or 0.6) then
              local q = L.roundSpot(xs, ys, zs, s)
              if q then spots[#spots + 1] = q end
            end
          end
        end
      end
      coroutine.yield()
    end
  end
  for _, q in ipairs(spots) do -- największy po właściwej stronie; gdy tam nie ma, bierzemy drugą
    q.score = q.r + (q.p.x * want > 0 and 1 or 0)
    if not f.best or q.score > f.best.score + 0.002 then f.best = q end
  end
  if f.best then f.best.real = true
  else
    for _, g in ipairs(aims) do
      for _, h in ipairs(g.hits) do if h.x and math.abs(h.x) < math.abs(w.x) * (open and 0.2 or 0.85) then h.x = nil end end -- wnętrze albo klapa, nie bok auta
      local h = L.flatSpot(g.hits)
      if h then f.best = { p = vec3(h.x, h.y, g.z), n = h.n }; break end
    end
  end
  local b = f.best
  if b then b.h = b.p.y - (w.y - radius) end -- wysokość nad ziemią
  log(b and string.format('fuel filler: %s at %.2f %.2f %.2f', b.real and 'model' or 'body', b.p.x, b.p.y, b.p.z) or 'fuel filler: not found')
end

local model -- panele auta przeliczone raz, na czas szukania części

local function scan()
  if model then return model end
  model = { list = {}, meshes = {}, tris = {} }
  local lw, rw = cw.worldToLocal:transformPoint(cw.wheels[0].position), cw.worldToLocal:transformPoint(cw.wheels[2].position)
  local all = ac.findNodes('carRoot:' .. cw.index):findMeshes('?')
  local skipped, sample = 0, nil
  for m = 1, all:size() do
    local ref = all:at(m)
    local inside, whole = upperPath(ref)
    local ours = tostring(ref:name()):upper():find('^FRPR')
    local body, lamp = not ours and L.isBodywork(inside), not ours and L.isLamp(inside)
    if not body and not lamp then
      skipped = skipped + 1
      sample = sample or table.concat(whole, ' < ')
      if L.isArm(inside) then -- nos bolidu łączy się z kokpitem tuż przed mocowaniem przedniego zawieszenia
        local verts = ref:getVertices()
        if verts and verts:size() > 0 then
          local xs, ys, zs = carVerts(ref, verts)
          for v = 0, verts:size() - 1 do if math.abs(xs[v]) < 0.3 and zs[v] < lw.z + 0.45 then model.arms = math.max(model.arms or -99, zs[v]) end end
        end
      end
    else
      local verts, inds = ref:getVertices(), ref:getIndices()
      if verts and inds and verts:size() > 0 then
        local mesh = { ref = ref, file = (modelOf(ref) or '?') .. (isShown(ref) and '' or ' (inactive)'), name = ref:name() }
        mesh.xs, mesh.ys, mesh.zs = carVerts(ref, verts)
        mesh.size = inds:size()
        model.meshes[#model.meshes + 1] = mesh
        model.tris[mesh.file] = (model.tris[mesh.file] or 0) + mesh.size / 3
        for _, s in ipairs(L.islands(mesh.xs, mesh.ys, mesh.zs, verts:size(), inds.raw, mesh.size)) do
          s.mesh, s.light = mesh, not body
          model.list[#model.list + 1] = s
          -- karoseria nad przednim kołem? jeśli nie, koła są odkryte (formuły)
          if body and not model.arch and math.max(s.x1, -s.x0) > math.abs(lw.x) - 0.1 and s.y1 > lw.y + (cw.wheels[0].tyreRadius or 0.3) and s.z1 > lw.z - 0.15 and s.z0 < lw.z + 0.15 then
            for t = 1, #s.tris, 3 do
              local a, b, c = s.tris[t], s.tris[t + 1], s.tris[t + 2]
              local x, y, z = (mesh.xs[a] + mesh.xs[b] + mesh.xs[c]) / 3, (mesh.ys[a] + mesh.ys[b] + mesh.ys[c]) / 3, (mesh.zs[a] + mesh.zs[b] + mesh.zs[c]) / 3
              if math.abs(math.abs(x) - math.abs(lw.x)) < 0.12 and y > lw.y + (cw.wheels[0].tyreRadius or 0.3) and math.abs(z - lw.z) < 0.15 then model.arch = true; break end
            end
          end
        end
      end
    end
  end
  model.front, model.rear = lw.z, -rw.z
  if not model.arch then model.joint = math.max(lw.z + 0.1, math.min(lw.z + 0.38, (model.arms or lw.z + 0.12) + 0.03)) end
  model.wheelY = rw.y
  model.width = cw.aabbSize.x
  log(string.format('model: %d meshes, %d skipped by name, %d panels, open wheels %s, e.g. %s', all:size(), skipped, #model.list, tostring(not model.arch), tostring(sample)))
  return model
end

-- Części, których model auta nie ma osobno: zderzaki ('z0', 'z1') i spojler ('wing')
local function getCut(id)
  if cuts[id] ~= nil then return cuts[id] or nil end
  cuts[id] = false
  if cfg.CUT_BUMPERS == 0 or (id ~= 'z0' and id ~= 'z1' and id ~= 'wing' and id ~= 'hood') then return nil end
  local ok, err = pcall(function()
    local all = scan()
    local picked, info = nil, nil
    local best -- najdokładniejszy model
    for f, n in pairs(all.tris) do if not best or n > all.tris[best] then best = f end end
    local c = { meshes = {}, file = best, box = { x0 = 99, y0 = 99, z0 = 99, x1 = -99, y1 = -99, z1 = -99 } }
    local total, names = 0, {}
    -- każdy model auta (LOD) osobno, bo ma własne panele
    for f in pairs(all.tris) do
      local list = {}
      for _, s in ipairs(all.list) do if s.mesh.file == f then list[#list + 1] = s end end
      local function radius(i) local q = cw.wheels[i].tyreRadius; return q and q > 0.1 and q or 0.32 end
      local wing = #getPart('wing').all == 0 and L.pickWing(list, { axle = all.rear, wheelY = all.wheelY, width = all.width, open = not all.arch }) or nil
      if id == 'wing' then picked = wing or {}
      elseif id == 'hood' then
        local k = F.engineSide()
        picked, info = L.pickHood(list, { k = k, axle = k > 0 and all.front or -all.rear * k, wheelY = all.wheelY, rad = radius(0), width = all.width, open = cw.isOpenWheeler,
          named = function(m) local up = m.name:upper(); return up:find('HOOD', 1, true) or up:find('BONNET', 1, true) or up:find('COFANO', 1, true) or up:find('CAPO', 1, true) end }, wing)
        picked = picked or {}
      else
        local front = id == 'z0'
        local own = front and cfg.FRONT_CUT_M or cfg.REAR_CUT_M
        picked, info = L.pickEnd(list, { k = front and 1 or -1, axle = front and all.front or all.rear, rad = radius(front and 0 or 2), y = own > 0 and own or nil,
          fallback = front and 0.5 or 0.6, open = not all.arch, joint = front and all.joint or nil, width = all.width }, not front and wing or nil)
        if not front then
          for _, ref in ipairs(getPart('wing').all) do for s in pairs(picked) do if s.mesh.name == ref:name() then picked[s] = nil end end end
        end
      end
      local k = id == 'z0' and 1 or -1
      local by = {}
      for s, how in pairs(picked) do
        local m, piece = s.mesh, {}
        if how == 'all' then piece = s.tris
        else
          for t = 1, #s.tris, 3 do
            local a, b, d = s.tris[t], s.tris[t + 1], s.tris[t + 2]
            if info.fits and info.fits(m, a, b, d) or not info.fits and (m.zs[a] + m.zs[b] + m.zs[d]) / 3 * k > info.z and (m.ys[a] + m.ys[b] + m.ys[d]) / 3 < info.y then
              local n = #piece
              piece[n + 1], piece[n + 2], piece[n + 3] = a, b, d
            end
          end
        end
        if #piece > 0 then by[m] = by[m] or {}; table.insert(by[m], { piece = piece, how = how }) end
      end
      -- Co widać, patrząc na auto z przodu (z tyłu)? Gdy prawie wszystko to osobne panele, karoserii nie tniemy.
      local cells, seen, body = {}, 0, 0
      for m, list2 in pairs(by) do
        for _, q in ipairs(list2) do
          for _, v in ipairs(q.piece) do
            local cell = math.floor(m.xs[v] * 20) * 1000 + math.floor(m.ys[v] * 20)
            local z = m.zs[v] * k + (q.how == 'all' and 0.005 or 0)
            local c0 = cells[cell]
            if not c0 or z > c0.z then cells[cell] = { z = z, cut = q.how ~= 'all' } end
          end
        end
      end
      for _, x in pairs(cells) do seen = seen + 1; if x.cut then body = body + 1 end end
      local onlyWhole = info and body < seen * (all.arch and 0.1 or 0.25) and not (id == 'z0' and all.joint)
      if id == 'hood' then onlyWhole = false end -- pod maską bywa druga warstwa karoserii, ją też trzeba otworzyć
      for m, list2 in pairs(by) do
        local inPiece, piece, others = {}, {}, {}
        for _, q in ipairs(list2) do
          if q.how == 'all' or not onlyWhole then
            for t = 1, #q.piece, 3 do
              local a, b, d = q.piece[t], q.piece[t + 1], q.piece[t + 2]
              local n = #piece
              piece[n + 1], piece[n + 2], piece[n + 3] = a, b, d
              inPiece[a * 4294967296 + b * 65536 + d] = true
            end
          end
        end
        if #piece > 0 then
          for _, s in ipairs(all.list) do
            if s.mesh == m then
              for t = 1, #s.tris, 3 do
                local a, b, d = s.tris[t], s.tris[t + 1], s.tris[t + 2]
                if not inPiece[a * 4294967296 + b * 65536 + d] then
                  local n = #others
                  others[n + 1], others[n + 2], others[n + 3] = a, b, d
                end
              end
            end
          end
          c.meshes[#c.meshes + 1] = { ref = m.ref, piece = piece, others = others, name = m.name, file = f }
          if f == best then
            total = total + #piece / 3
            names[#names + 1] = m.name
            for _, v in ipairs(piece) do
              local x, y, z, q = m.xs[v], m.ys[v], m.zs[v], c.box
              if id == 'z0' and all.joint and z < all.joint + 0.15 and math.abs(x) < 0.36 and y > 0.1 then -- przekrój nosa na łączeniu
                local e = c.edge or { x = 0, y0 = 9, y1 = -9, z = all.joint }
                c.edge = e
                e.y0, e.y1 = math.min(e.y0, y), math.max(e.y1, y)
                e[#e + 1] = { math.abs(x), y }
              end
              if x < q.x0 then q.x0 = x end; if x > q.x1 then q.x1 = x end
              if y < q.y0 then q.y0 = y end; if y > q.y1 then q.y1 = y end
              if z < q.z0 then q.z0 = z end; if z > q.z1 then q.z1 = z end
            end
          end
        end
      end
      if f == best and info and info.z then log(string.format('cut %s: line z %.2f y %.2f, body share %.2f%s', id, info.z, info.y, body / math.max(1, seen), onlyWhole and ' (skipped)' or '')) end
    end
    if c.edge then -- szerokość samego nosa, bez łopatek zwisających pod nim
      local e = c.edge
      for _, q in ipairs(e) do if q[2] > (e.y0 + e.y1) / 2 then e.x = math.max(e.x, q[1]) end end
      e.y0 = math.max(e.y0, e.y1 - 0.3)
    end
    log('cut ' .. id .. ': ' .. total .. ' triangles from ' .. #names .. ' meshes, model ' .. tostring(best) .. ': ' .. table.concat(names, ', '))
    if total >= (id == 'hood' and 12 or 60) then cuts[id] = c end
  end)
  if not ok then log('cut failed: ' .. tostring(err)) end
  return cuts[id] or nil
end

function F.engineSide() -- 1 = silnik z przodu, -1 = z tyłu albo za kierowcą
  return (cw.enginePosition == 2 or cw.enginePosition == 3 or cw.isOpenWheeler) and -1 or 1
end

function hasPart(id)
  if id == 'z0' and cw.isOpenWheeler and #getPart(id).all == 0 and not getCut(id) and F.named ~= cw.index then F.named, parts.z0 = cw.index, nil end -- nie da się wyciąć: zostaje samo skrzydło, jeśli ma swoją nazwę
  if id == 'hood' and not parts.hood then -- najpierw kształt karoserii, nazwy bywają mylące; dopiero potem osobna część
    parts.hood = { all = {}, main = {} }
    if getCut('hood') then return true end
    parts.hood = nil
  end
  return #getPart(id).all > 0 or getCut(id) ~= nil
end

function F.nose() -- łączenie nosa bolidu z kadłubem: { x, y0, y1, z } albo nil
  local c = #getPart('z0').all == 0 and getCut('z0')
  local e = c and c.edge
  return e and e.x > 0.05 and e.y1 > e.y0 and e or nil
end

-- Wymiary części w układzie auta: gdzie są śruby i jak położyć ją na ziemi
function partBox(id)
  if cuts[id] then return cuts[id].box end
  local p = getPart(id)
  if not p.box then for _, ref in ipairs(p.main) do p.box = boxOf(ref, p.box) end end
  return p.box
end

local function indexBuffer(list)
  local b = ac.IndicesBuffer(#list)
  for i = 1, #list do b.raw[i - 1] = list[i] end
  return b
end

-- Wierzchołki siatki sprzed cięcia: ta sama karoseria może mieć naraz zdjęty zderzak i otwartą maskę
function F.pristine(ref)
  for _, c in pairs(cuts) do
    if c and c.off then for _, m in ipairs(c.meshes) do if m.orig and m.name == ref:name() and m.ref:getParent() and m.at == F.meshKey(ref) then return m.orig end end end
  end
  return ref:getVertices()
end
function F.meshKey(ref) return ref:name() .. '|' .. tostring(modelOf(ref)) end

-- Ruch zdjętych części ------------------------------------------------------------------------

local function dropLoose(id)
  local w = loose[id]
  loose[id] = nil
  if w then for _, n in ipairs(w.nodes) do n.node:dispose() end end
end

local function pieceMatrix(w, t)
  local function ease(x) x = math.max(0, math.min(1, x)); return x * x * (3 - 2 * x) end
  if w.hinge then return mat4x4.translation(w.hinge * -1):mul(mat4x4.rotation(w.angle * ease(t), w.axis)):mul(mat4x4.translation(w.hinge)) end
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
  node:getTransformationRaw():set(base) -- od pierwszej klatki przy aucie; bez tego mechanik biegł do podnośnika z początku układu toru
  w.nodes[k] = { node = node, base = base }
  local copy = node:createMesh('frpr_mesh_' .. id .. '_' .. k, material:materialName(), verts, inds, false, false)
  if copy then copy:assignMaterialFrom(material) end
  return copy
end

local function carDir(x, y, z) return cw.bodyTransform:transformVector(vec3(x, y, z)):normalize() end

function F.behind(i) dropLoose('armNew' .. i); dropLoose('coil' .. i); dropLoose('spring' .. i .. 'New') end -- to, co narysowane za kołem

local function takeWheelOff(i)
  dropLoose(i)
  local ok, err = pcall(function()
    local _, s, width = wheelLocal(i)
    local out, fwd = carDir(s, 0, 0), carDir(0, 0, 1)
    local hub = cw.wheels[i].position:clone()
    local rest = hub + out * 0.75 - fwd * (i < 2 and 1 or -1) * 0.62
    rest.y = groundY() + width / 2 + 0.01
    local w = { nodes = {}, hub = hub, out = out, pull = 0.4, rest = rest, axis = fwd, angle = math.pi / 2, t = 0, dir = 1 }
    local grip = (cw.wheels[i].tyreRadius and cw.wheels[i].tyreRadius > 0.1 and cw.wheels[i].tyreRadius or 0.32) * 0.95
    w.hold = { hub + out * (width * 0.3) + fwd * grip, hub + out * (width * 0.3) - fwd * grip }
    if mat4x4.rotation(w.angle, w.axis):transformVector(out).y < 0 then w.angle = -w.angle end -- felgą do góry
    w.onBack = function() dropLoose(i); F.behind(i); setPart(i, true) end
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
  if w and #w.nodes > 0 then w.dir = -1 else dropLoose(i); F.behind(i); setPart(i, true) end
end

-- id: 'z0' przód, 'z1' tył, 'wing' spojler, 'glass' przednia szyba
local function takePartOff(id)
  dropLoose(id)
  local cut = #getPart(id).all == 0 and getCut(id) or nil
  local ok, err = pcall(function()
    local k = id == 'z0' and 1 or -1
    local d, b = cw.aabbSize, partBox(id)
    local bumper = id == 'z0' or id == 'z1'
    local hub = cw.bodyTransform:transformPoint(vec3(0, (b.y0 + b.y1) / 2, (b.z0 + b.z1) / 2))
    local out = bumper and carDir(0, 0, k) or carDir(0, 1, id == 'wing' and -0.4 or 0.4)
    -- zderzaki lądują po jednej stronie auta, spojler i szyba po drugiej
    local rest = hub + carDir(0, 0, k) * (bumper and 0.35 or 0) + carDir(1, 0, 0) * ((bumper and -1 or 1) * (d.x / 2 + (b.x1 - b.x0) / 2 + 0.25))
    rest.y = hub.y - (cw.bodyTransform:transformPoint(vec3(0, b.y0, (b.z0 + b.z1) / 2)).y - groundY()) + 0.01
    local w = { nodes = {}, hub = hub, out = out, pull = id == 'z0' and F.nose() and 0.6 or 0.45, rest = rest, axis = vec3(0, 1, 0), angle = 0.3 * k, t = 0, dir = 1 }
    local half = carDir(1, 0, 0) * math.min(0.42, (b.x1 - b.x0) * 0.32)
    w.hold = { hub + half + out * 0.04, hub - half + out * 0.04 }
    w.onBack = function() dropLoose(id); setPart(id, true) end
    if id == 'hood' then
      local e = F.engineSide()
      if cw.isOpenWheeler then w.out, w.angle = carDir(0, 1, 0), 0
      else -- maska otwiera się na zawiasach od strony kabiny
        w.hinge = cw.bodyTransform:transformPoint(vec3(0, b.y1, e > 0 and b.z0 or b.z1))
        w.axis, w.angle = carDir(1, 0, 0), 0.95
        if mat4x4.rotation(0.1, w.axis):transformVector(carDir(0, 0, e)).y < 0 then w.angle = -0.95 end
        local tip = cw.bodyTransform:transformPoint(vec3(0, (b.y0 + b.y1) / 2, e > 0 and b.z1 or b.z0))
        w.hold = { tip + carDir(1, 0, 0) * 0.3, tip - carDir(1, 0, 0) * 0.3 }
      end
    end
    loose[id] = w
    if id == 'glass' then F.cups(w, b) end
    if cut then
      cut.off = true
      for n, m in ipairs(cut.meshes) do
        -- osobno dla każdej siatki, żeby jedna nietypowa nie zepsuła całej reszty
        local fine, why = pcall(function()
          local parent = m.ref:getParent()
          -- reszta karoserii bez zderzaka jako osobna kopia w miejscu auta
          if m.file == cut.file and #m.others > 0 then
            local node = ac.findNodes('dynamicRoot:yes'):createNode('frpr_body_' .. id .. '_' .. n, false)
            node:getTransformationRaw():set(parent:getWorldTransformationRaw())
            local body = node:createMesh('frpr_rest_' .. id .. '_' .. n, m.ref:materialName(), F.pristine(m.ref), indexBuffer(m.others), false, false)
            if not body then node:dispose(); error('no mesh') end
            body:assignMaterialFrom(m.ref)
            m.body = node
          end
          if m.file == cut.file then
            addMesh(w, id, parent:getWorldTransformationRaw():clone(), m.ref, F.pristine(m.ref), indexBuffer(m.piece))
          end
          -- oryginał znika na dwa sposoby: ukrycie i ściśnięcie wszystkich wierzchołków do punktu
          local orig, work = F.pristine(m.ref), m.ref:getVertices()
          local p0 = orig.raw[0].pos
          local x, y, z0 = p0.x, p0.y, p0.z
          for v = 0, work:size() - 1 do
            local q = work.raw[v].pos
            q.x, q.y, q.z = x, y, z0
          end
          m.ref:alterVertices(work)
          m.ref:setVisible(false)
          m.orig, m.at = orig, F.meshKey(m.ref)
        end)
        if not fine then log('bumper mesh ' .. m.name .. ' failed: ' .. tostring(why)) end
      end
    else
      for _, ref in ipairs(getPart(id).main) do
        local verts, inds = ref:getVertices(), ref:getIndices()
        if verts and inds and (id ~= 'glass' or ref:isVisible()) then addMesh(w, id, ref:getParent():getWorldTransformationRaw():clone(), ref, verts, inds) end
      end
    end
    moveLoose(w)
  end)
  if not ok then log('bumper copy failed: ' .. tostring(err)); dropLoose(id); setPart(id, true); say(id .. ': ' .. tostring(err), 8, RED); return end
  setPart(id, false)
  log('' .. id .. ' off: ' .. #loose[id].nodes .. ' pieces')
  if cfg.TEST_MODE ~= 0 then say('Test: ' .. #loose[id].nodes .. ' + ' .. (cut and #cut.meshes or 0), 6, GREY) end
end

function F.cups(w, b) -- przyssawki, którymi trzyma się szybę
  local m = getPart(0).main[1]
  if not m then return end
  local up = vec3(0, b.z1 - b.z0, b.y1 - b.y0):normalize()
  local mid = vec3(0, (b.y0 + b.y1) / 2, (b.z0 + b.z1) / 2)
  F.shape(w, 'cup', m, function(tube)
    for _, k in ipairs({ -1, 1 }) do
      local q = mid + vec3(k * math.min(0.32, (b.x1 - b.x0) * 0.25), 0, 0)
      tube({ q + up * 0.005, q + up * 0.03 }, 0.055)
      tube({ q + up * 0.03 + vec3(0, 0, 0.05), q + up * 0.07 + vec3(0, 0, 0.04), q + up * 0.07 - vec3(0, 0, 0.04), q + up * 0.03 - vec3(0, 0, 0.05) }, 0.012)
    end
  end, rgbm(0.05, 0.05, 0.05, 1))
end

local function putPartOn(id)
  local w = loose[id]
  if w then w.dir = -1 else setPart(id, true) end
end

-- Większość modeli nie ma osobnego wahacza, więc skrypt tworzy własny: krzywy i nowy ------------

local function addShape(w, id, material, list, idx, color)
  local verts = ac.VertexBuffer(#list)
  for v, x in ipairs(list) do
    local q = verts.raw[v - 1]
    q.pos, q.normal, q.uv = x.p, x.n, vec2(0.5, 0.5)
  end
  local copy = addMesh(w, id, cw.bodyTransform:clone(), material, verts, indexBuffer(idx))
  if copy then copy:ensureUniqueMaterials():setMaterialTexture('txDiffuse', color) end
end

-- draw(tube, box): dokłada rurki i skrzynki jednego koloru
function F.shape(w, id, material, draw, color)
  local paths, boxes = {}, {}
  draw(function(path, r) paths[r] = paths[r] or {}; table.insert(paths[r], path) end, function(c, half) boxes[#boxes + 1] = { c, half } end)
  for r, list in pairs(paths) do local v, n = L.tubes(list, r); addShape(w, id, material, v, n, color) end
  if #boxes > 0 then local v, n = L.boxes(boxes); addShape(w, id, material, v, n, color) end
end

-- Stara i nowa część rysowane przez skrypt: stara siedzi w aucie, nowa leży obok
-- at: miejsce w aucie, out: kierunek wyjmowania, side: strona, po której leżą, draw(tube, box, stara)
function F.swap(id, at, out, side, along, draw, away, lay) -- lay: długa część, na ziemi leży na boku
  dropLoose(id .. 'Old'); dropLoose(id .. 'New')
  local material = getPart(0).main[1]
  if not material then return end
  local ok, err = pcall(function()
    local hub, fwd = world(at), carDir(0, 0, 1)
    for n = 1, 2 do
      local old = n == 1
      local rest = world(vec3(side * (cw.aabbSize.x / 2 + (old and 0.75 or 0.4) + (away or 0)), at.y, at.z)) + fwd * (along + (old and 0.25 or -0.1))
      rest.y = groundY() + 0.06
      local w = { nodes = {}, hub = hub, out = carDir(out.x, out.y, out.z), pull = 0.35, rest = rest, axis = lay and fwd or vec3(0, 1, 0), angle = lay and math.pi / 2 - 0.2 or 0.6, t = old and 0 or 1, dir = 0 }
      w.hold = lay and { hub + vec3(0, 0.1, 0), hub - vec3(0, 0.1, 0) } or { hub + fwd * 0.09, hub - fwd * 0.09 }
      loose[id .. (old and 'Old' or 'New')] = w
      F.shape(w, id, material, function(tube, box) draw(tube, box, old) end, old and rgbm(0.24, 0.15, 0.1, 1) or rgbm(0.72, 0.74, 0.77, 1))
      moveLoose(w)
    end
  end)
  if not ok then log(id .. ' failed: ' .. tostring(err)); dropLoose(id .. 'Old'); dropLoose(id .. 'New') end
end

function F.still(id, draws) -- nieruchome rzeczy: silnik pod maską, podpórka, leżanka
  dropLoose(id)
  local material = getPart(0).main[1]
  if not material then return end
  local w = { nodes = {}, t = 0, dir = 0 }
  loose[id] = w
  local ok, err = pcall(function()
    for _, d in ipairs(draws) do F.shape(w, id, material, d[1], d[2]) end
    for _, q in ipairs(w.nodes) do q.node:getTransformationRaw():set(q.base) end
  end)
  if not ok then log(id .. ' failed: ' .. tostring(err)); dropLoose(id) end
end

-- Silnik: środek górnej części, zmieści się pod maską każdego auta
function F.engine()
  local key = cw.index
  F.engines = F.engines or {}
  if F.engines[key] then return F.engines[key] end
  local k = F.engineSide()
  local front, rear = wheelLocal(0), wheelLocal(2)
  local e = { k = k, w = cw.isOpenWheeler and 0.5 or 1 }
  local z = k > 0 and front.z - 0.12 or cw.isOpenWheeler and rear.z + 0.62 or cw.enginePosition == 3 and rear.z - 0.15 or rear.z + 0.42
  local b = hasPart('hood') and partBox('hood')
  local y = b and math.min((b.y0 + b.y1) / 2, b.y1 - 0.1) or front.y + 0.38
  e.p = vec3(0, math.max(front.y + 0.12, y - 0.06), z)
  -- model ma własny silnik? wtedy rysujemy tylko wymieniane części
  pcall(function()
    local m = ac.findNodes('carRoot:' .. cw.index):findMeshes('{ ?ENGINE?, ?MOTOR? }')
    for i = 1, m:size() do
      local ref = m:at(i)
      local name = table.concat((upperPath(ref)), ' ')
      if not name:find('HOOD', 1, true) and not name:find('COVER', 1, true) then
        local q = boxOf(ref)
        if q and q.x1 - q.x0 > 0.2 and math.abs((q.z0 + q.z1) / 2 - z) < 0.6 then e.own = true end
      end
    end
  end)
  F.engines[key] = e
  return e
end

-- Miejsca części pod maską względem silnika
function F.bayPoint(id, n)
  local e = F.engine()
  local w = e.w
  local at = ({ coil = vec3(0, 0.03, 0), plugs = vec3(0, 0, 0), filter = vec3(0.34 * w, 0, 0.12), turbo = vec3(-0.3 * w, -0.04, 0.05), pump = vec3(-0.3 * w, -0.02, -0.18), alternator = vec3(0.27 * w, -0.08, 0.24),
    radiator = vec3(0, -0.06, 0.44), motor = vec3(0, 0.02, 0), oil = vec3(0.09 * w, 0.03, 0.17), exhaust = vec3(-0.24 * w, -0.06, -0.26) })[id] or vec3(0, 0, 0)
  local p = e.p + vec3(at.x, at.y, at.z * e.k)
  if not n then return p end
  if id == 'coil' or id == 'plugs' then return e.p + vec3(0, at.y, (n - 2.5) * 0.095) end
  if id == 'radiator' then return p + vec3((n % 2 == 0 and 1 or -1) * 0.22 * w, n > 2 and 0.03 or -0.1, 0) end
  return p + vec3(0, 0.03, (n - 1.5) * 0.09)
end

F.DRAW = {
  coil = function(tube, box, at) for n = 1, 4 do local q = F.bayPoint('coil', n); box(q, vec3(0.022, 0.018, 0.03)); tube({ q, q + vec3(0, -0.06, 0) }, 0.011) end end,
  plugs = function(tube, box, at) for n = 1, 4 do local q = F.bayPoint('plugs', n); tube({ q + vec3(0, 0.015, 0), q + vec3(0, -0.05, 0) }, 0.008); tube({ q + vec3(0, -0.012, 0), q + vec3(0, -0.026, 0) }, 0.013) end end,
  filter = function(tube, box, at) box(at, vec3(0.075, 0.04, 0.11)); tube({ at + vec3(-0.07, 0, 0), at + vec3(-0.2, 0.02, 0) }, 0.032) end,
  turbo = function(tube, box, at) tube({ at + vec3(0, 0, -0.045), at + vec3(0, 0, 0.045) }, 0.062); tube({ at, at + vec3(0, 0.09, 0) }, 0.028); tube({ at + vec3(0, 0, 0.04), at + vec3(0, 0, 0.1) }, 0.034) end,
  pump = function(tube, box, at) tube({ at + vec3(0, -0.05, 0), at + vec3(0, 0.05, 0) }, 0.034); tube({ at + vec3(0, 0.05, 0), at + vec3(0.09, 0.07, 0) }, 0.008) end,
  alternator = function(tube, box, at) tube({ at + vec3(0, 0, -0.06), at + vec3(0, 0, 0.05) }, 0.06); tube({ at + vec3(0, 0, 0.05), at + vec3(0, 0, 0.075) }, 0.03) end,
  radiator = function(tube, box, at) local w = F.engine().w; box(at, vec3(0.29 * w, 0.13, 0.022)); tube({ at + vec3(-0.27 * w, 0.14, 0), at + vec3(0.27 * w, 0.14, 0) }, 0.02) end,
  exhaust = function(tube, box, at)
    if cw.isOpenWheeler then tube({ at + vec3(0, 0, 0.2), at, at + vec3(0.08, 0.02, -0.3) }, 0.035); return end
    local f = F.under('exhaust', 1); local r = F.under('exhaust', 3)
    tube({ f + vec3(0, 0, 0.35), f, r, r + vec3(0, 0, -0.25) }, 0.03); tube({ (f + r) * 0.5 + vec3(0, 0, 0.18), (f + r) * 0.5 - vec3(0, 0, 0.18) }, 0.075)
  end,
  sump = function(tube, box, at) box(at + vec3(0, 0.03, 0), vec3(0.16, 0.035, 0.18)) end,
  gearbox = function(tube, box, at) box(at + vec3(0, 0.05, 0), vec3(0.11, 0.075, 0.2)); tube({ at + vec3(0, 0.05, 0.2), at + vec3(0, 0.05, 0.3) }, 0.1) end,
}

function F.engineModel()
  local e = F.engine()
  if e.own then return end
  local p, w = e.p, e.w
  F.still('engineBlock', { { function(tube, box) box(p + vec3(0, -0.2, 0), vec3(0.17 * w, 0.14, 0.25)); box(p + vec3(0.2 * w, -0.09, 0), vec3(0.04 * w, 0.03, 0.2)) end, rgbm(0.16, 0.16, 0.17, 1) },
    { function(tube, box) box(p + vec3(0, -0.035, 0), vec3(0.085 * w, 0.03, 0.23)) end, rgbm(0.45, 0.04, 0.03, 1) },
    { function(tube, box)
      for n = 1, 4 do local z = (n - 2.5) * 0.1; tube({ p + vec3(-0.1 * w, -0.08, z), p + vec3(-0.22 * w, -0.1, z), p + vec3(-0.26 * w, -0.2, z * 0.5) }, 0.017) end
      tube({ p + vec3(0.12 * w, -0.02, 0.23 * e.k), p + vec3(0.16 * w, -0.03, 0.4 * e.k) }, 0.02)
    end, rgbm(0.4, 0.4, 0.42, 1) } })
end

-- Miejsca pod autem; n = numer śruby
function F.under(id, n)
  local p = wheelLocal(0)
  local rad = cw.wheels[0].tyreRadius and cw.wheels[0].tyreRadius > 0.1 and cw.wheels[0].tyreRadius or 0.32
  local e, rear = F.engine(), wheelLocal(2)
  local y = p.y - rad + 0.15
  local s = (R and R.step and R.step.at == 'under' and R.step.idx or 1) == 0 and 1 or -1
  if (cw.worldToLocal:transformPoint(cw.wheels[0].position)).x < 0 then s = -s end
  if id == 'exhaust' then
    local z0 = e.k > 0 and math.min(0.35, e.p.z - 0.5) or rear.z + 0.2
    local z1 = rear.z - 0.25
    if e.k < 0 then z1 = rear.z - 0.45 end
    return vec3(s * 0.22, y + 0.02, z0 + (z1 - z0) * ((n or 2) - 1) / 2)
  end
  if id == 'arbF' or id == 'arbR' then -- stabilizator: łączniki po obu stronach, tuż za osią
    local q = vec3(0, y + 0.02, id == 'arbF' and p.z - 0.16 or rear.z + 0.16)
    return n and q + vec3((n == 1 and 1 or -1) * 0.34, 0, 0) or q + vec3(s * 0.34, 0, 0)
  end
  local at = vec3(s * 0.12, y, (id == 'gearbox' or id == 'gears') and e.p.z - 0.62 * (e.k > 0 and 1 or -0.2) or id == 'diff' and rear.z or e.p.z)
  if not n then return at end
  return at + vec3((n % 2 == 0 and 1 or -1) * 0.12, 0, (n > 2 and 1 or -1) * 0.13)
end

function F.stand(st)
  local p, s = wheelLocal(st.idx)
  local x, z = p.x - s * 0.1, 0.42
  local y = F.under('sump').y
  local floor = cw.worldToLocal:transformPoint(vec3(world(vec3(x, 0, z)).x, groundY(), world(vec3(x, 0, z)).z)).y
  F.still('stand', { { function(tube, box)
    local top = vec3(x, y + 0.03, z)
    for _, q in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do tube({ top + vec3(q[1] * 0.02, -0.08, q[2] * 0.02), vec3(x + q[1] * 0.12, floor + 0.01, z + q[2] * 0.12) }, 0.012) end
    tube({ top + vec3(0, -0.12, 0), top }, 0.022); box(top + vec3(0, 0.008, 0), vec3(0.045, 0.008, 0.03))
  end, rgbm(0.75, 0.5, 0.02, 1) } })
end

-- Amortyzator ze sprężyną: na koło patrzymy z zewnątrz, więc rysujemy go w miejscu, gdzie siedzi naprawdę
function F.damper(i, thick)
  local p, s = wheelLocal(i)
  local a, b = p + vec3(-s * 0.14, -0.12, 0), p + vec3(-s * 0.24, 0.36, 0)
  local along = (b - a):normalize()
  local side = G.cross(along, vec3(0, 0, 1)):normalize()
  local function at(k) return a + (b - a) * k end
  return a, b, function(tube) -- sprężyna
    local path = {}
    for q = 0, 60 do local u = q / 10 * 2 * math.pi; path[#path + 1] = at(0.4 + 0.5 * q / 60) + side * (math.cos(u) * 0.047) + vec3(0, 0, math.sin(u) * 0.047) end
    tube(path, thick or 0.0065)
  end, function(tube) -- tłumik
    tube({ a, at(0.62) }, 0.021); tube({ at(0.6), b }, 0.008); tube({ b - along * 0.012, b + along * 0.012 }, 0.03); tube({ a - vec3(0, 0, 0.02), a + vec3(0, 0, 0.02) }, 0.018)
  end, function(tube) tube({ at(0.375), at(0.4) }, 0.05) end -- nakrętka, którą ustawia się wysokość
end

function F.tuneTools(st) -- przyrządy do regulacji; znikają razem z krokiem
  local id, i = st.id, st.idx
  if st.at ~= 'adj' and st.at ~= 'laptop' then return end
  local steel, dark, yellow = rgbm(0.7, 0.72, 0.75, 1), rgbm(0.03, 0.03, 0.03, 1), rgbm(0.75, 0.5, 0.02, 1)
  if id == 'air' then -- manometr na wężu
    local p, s, w = wheelLocal(i)
    local v = p + vec3(s * (w / 2 + 0.005), 0.1, 0)
    local g = v + vec3(s * 0.15, 0.13, 0)
    F.still('tuneTool', { { function(tube) tube({ v, v + vec3(s * 0.035, 0, 0) }, 0.006); tube({ v + vec3(s * 0.035, 0, 0), v + vec3(s * 0.09, -0.02, 0), g + vec3(0, -0.05, 0) }, 0.005)
      local low = p.y - (cw.wheels[i].tyreRadius and cw.wheels[i].tyreRadius > 0.1 and cw.wheels[i].tyreRadius or 0.32) + 0.012
      tube({ g + vec3(0, -0.05, 0), g + vec3(s * 0.07, -0.2, 0.05), vec3(g.x + s * 0.12, low + 0.06, g.z + 0.12), vec3(g.x + s * 0.2, low, g.z + 0.22), vec3(g.x + s * 0.75, low, g.z + 0.5) }, 0.007) end, dark },
      { function(tube) tube({ g - vec3(s * 0.014, 0, 0), g + vec3(s * 0.014, 0, 0) }, 0.056) end, yellow }, { function(tube) tube({ g + vec3(s * 0.013, 0, 0), g + vec3(s * 0.016, 0, 0) }, 0.046) end, rgbm(0.9, 0.9, 0.88, 1) }, { function(tube) tube({ g + vec3(s * 0.018, 0, 0), g + vec3(s * 0.018, 0.026, -0.022) }, 0.0035) end, rgbm(0.7, 0.05, 0.03, 1) } })
  elseif id == 'camber' or id == 'toeSet' then -- przyrząd na feldze
    local p, s, w = wheelLocal(i)
    local q = p + vec3(s * (w / 2 + 0.035), 0, 0)
    F.still('tuneTool', { { function(tube, box) if id == 'camber' then box(q, vec3(0.006, 0.16, 0.02)) else box(q - vec3(0, 0.02, 0), vec3(0.006, 0.02, 0.3)) end; tube({ p + vec3(s * w * 0.35, 0, 0), q }, 0.012) end, steel },
      { function(tube, box) box(q + vec3(s * 0.016, id == 'camber' and 0.06 or 0, 0), vec3(0.012, 0.022, 0.04)) end, yellow } })
  elseif id == 'flash' then -- laptop
    local t = F.tunePoints(st)[1]
    local s = t.x > 0 and 1 or -1
    local q = t + vec3(s * 0.32, 0.12, 0)
    F.still('tuneTool', { { function(_, box) box(q, vec3(0.1, 0.008, 0.15)); box(q + vec3(-s * 0.1, 0.09, 0), vec3(0.005, 0.09, 0.15)) end, dark }, { function(tube) tube({ q + vec3(0, 0, -0.15), q + vec3(0, -0.12, -0.2), t }, 0.005) end, yellow } })
  end
end

-- Co pojawia się przy aucie na początku kroku
function F.enter(st)
  local id, i = st.id, st.idx
  dropLoose('tuneTool')
  F.tuneTools(st)
  if id == 'rodOff' then
    local p, s = wheelLocal(i)
    local f = i < 2 and -1 or 1
    local a, b = p + vec3(-s * 0.03, 0, f * 0.14), p + vec3(-s * 0.33, 0.02, f * 0.14)
    F.swap('rod' .. i, (a + b) * 0.5, vec3(s, 0, 0), s, f * 0.2, function(tube, box, old)
      tube({ a, (a + b) * 0.5 + (old and vec3(0, -0.05, 0.03) or vec3(0, 0, 0)), b }, 0.011); tube({ a + vec3(0, 0.025, 0), a + vec3(0, -0.03, 0) }, 0.017)
    end)
  elseif id == 'discOff' then
    local p, s = wheelLocal(i)
    F.swap('disc' .. i, p, vec3(s, 0, 0), s, i < 2 and 0.3 or -0.3, function(tube, box) tube({ p + vec3(-s * 0.02, 0, 0), p + vec3(s * 0.01, 0, 0) }, 0.15); box(p + vec3(-s * 0.005, 0.05, 0.13), vec3(0.03, 0.055, 0.03)) end)
  elseif id == 'underOff' and F.DRAW[st.part] then
    local at = F.under(st.part)
    F.swap(st.part, at, vec3(0, -0.15, 0), wheelLocal(i).x > 0 and 1 or -1, 0, function(tube, box, old) F.DRAW[st.part](tube, box, at, old) end, 1.25)
  elseif id == 'springOff' then
    local a, b, coil, tube1, nut = F.damper(i)
    dropLoose('coil' .. i)
    F.swap('spring' .. i, (a + b) * 0.5, vec3(wheelLocal(i).x > 0 and 1 or -1, 0, 0), wheelLocal(i).x > 0 and 1 or -1, i < 2 and 0.35 or -0.35, function(tube) coil(tube); tube1(tube); nut(tube) end, nil, true)
  elseif id == 'height' and not loose['spring' .. i .. 'New'] then
    local _, _, coil, tube1, nut = F.damper(i)
    F.still('coil' .. i, { { coil, rgbm(0.5, 0.05, 0.03, 1) }, { tube1, rgbm(0.12, 0.12, 0.13, 1) }, { nut, rgbm(0.75, 0.5, 0.02, 1) } })
  elseif id == 'setOff' then
    local list
    if st.part == 'arbF' or st.part == 'arbR' then
      local a, b = F.under(st.part, 1), F.under(st.part, 2)
      local back = st.part == 'arbF' and -0.17 or 0.17
      list = { { function(tube) tube({ a + vec3(0, 0.02, 0), a + vec3(0, 0.02, back), b + vec3(0, 0.02, back), b + vec3(0, 0.02, 0) }, 0.013) end, rgbm(0.12, 0.12, 0.13, 1) },
        { function(tube) for _, q in ipairs({ a, b }) do tube({ q + vec3(0, 0.02, 0), q + vec3(0, 0.15, 0) }, 0.008); tube({ q - vec3(0.018, -0.02, 0), q + vec3(0.018, 0.02, 0) }, 0.013) end end, rgbm(0.7, 0.72, 0.75, 1) } }
    elseif st.part == 'gears' then local at = F.under('gearbox'); list = { { function(tube, box) F.DRAW.gearbox(tube, box, at) end, rgbm(0.45, 0.46, 0.48, 1) } }
    else local at = F.under('diff'); list = { { function(tube, box) tube({ at + vec3(-0.1, 0.07, 0), at + vec3(0.1, 0.07, 0) }, 0.1); tube({ at + vec3(0, 0.07, 0.05), at + vec3(0, 0.07, 0.22) }, 0.04) end, rgbm(0.45, 0.46, 0.48, 1) } } end
    F.still('tunePart', list)
  elseif id == 'hoodUp' then F.engineModel()
  elseif id == 'bayOff' and not loose[st.part .. 'Old'] and F.DRAW[st.part] then
    local at = F.bayPoint(st.part)
    F.swap(st.part, at, vec3(0, 1, 0), 1, F.engine().k * 0.3, function(tube, box, old) F.DRAW[st.part](tube, box, at, old) end)
  end
end

local function makeArms(i)
  dropLoose('armOld' .. i); dropLoose('armNew' .. i)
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
      local rest = hub + out * (t > 0 and 0.45 or 0.95) + fwd * along
      rest.y = groundY() + 0.03
      local w = { nodes = {}, hub = hub, out = out, pull = 0.25, rest = rest, axis = vec3(0, 1, 0), angle = 0.5, t = t, dir = t > 0 and 1 or 0 }
      w.hold = { hub + fwd * 0.12, hub - fwd * 0.12 }
      loose[id] = w
      addShape(w, id, material, list, idx, color)
      moveLoose(w)
    end
    build('armOld' .. i, { { mount[1], mid[1] + vec3(0, 0.08, 0.05), joint }, { mount[2], mid[2] + vec3(s * 0.04, -0.06, 0.06), joint } }, rgbm(0.28, 0.16, 0.1, 1), 0.1, 0)
    build('armNew' .. i, { { mount[1], mid[1], joint }, { mount[2], mid[2], joint }, { mid[1], mid[2] } }, rgbm(0.75, 0.77, 0.8, 1), -0.08, 1)
  end)
  if not ok then log('arm failed: ' .. tostring(err)); dropLoose('armOld' .. i); dropLoose('armNew' .. i) end
end

-- Podnośnik --------------------------------------------------------------------------------------
-- Podnosi auto naprawdę: siłą przyłożoną pod progiem, więc widzą to też inni kierowcy.

local function dropJack(j)
  if j then for _, n in ipairs(j.nodes) do n.node:dispose() end end
end

function N.lift(j) return 0.05 + (j and j.high and cfg.JACK_HIGH_M or cfg.JACK_LIFT_M) end
function N.pumps(st) return st.high and cfg.JACK_PUMPS_HIGH or cfg.JACK_PUMPS end

local function makeJack(i)
  local p, s = wheelLocal(i)
  local z = 0 -- środek ciężkości auta, więc oba koła tej strony idą w górę razem
  local x = p.x - s * 0.02
  local under = world(vec3(x, 0, z)) -- przy podniesionej drugiej stronie auto jest przechylone
  local floor = cw.worldToLocal:transformPoint(vec3(under.x, groundY(), under.z)).y
  local j = { nodes = {}, i = i, slide = 1, h = 0, goal = 0, swing = 0, out = carDir(s, 0, 0), axis = carDir(0, 0, 1),
    point = vec3(x, floor + 0.2, z), hinge = world(vec3(x + s * 0.38, floor + 0.09, z)), grip = world(vec3(x + s * 0.46, floor + 0.1, z)),
    handle = vec3(x + s * 0.8, floor + 0.55, z), saddle = vec3(x, floor + 0.13, z) }
  j.y0 = world(j.point).y
  local ok, err = pcall(function()
    local m = getPart(i).main[1]
    local red, dark, steel = rgbm(0.55, 0.03, 0.02, 1), rgbm(0.03, 0.03, 0.03, 1), rgbm(0.5, 0.52, 0.55, 1)
    local function at(dx, y, dz) return vec3(x + s * dx, floor + y, z + dz) end
    local v, n = L.boxes({ { at(0.2, 0.07, 0.1), vec3(0.32, 0.03, 0.015) }, { at(0.2, 0.07, -0.1), vec3(0.32, 0.03, 0.015) }, { at(0.46, 0.08, 0), vec3(0.07, 0.045, 0.1) } })
    addShape(j, 'jack', m, v, n, red)
    v, n = L.boxes({ { at(-0.08, 0.035, 0.12), vec3(0.035, 0.035, 0.015) }, { at(-0.08, 0.035, -0.12), vec3(0.035, 0.035, 0.015) },
      { at(0.48, 0.035, 0.12), vec3(0.035, 0.035, 0.015) }, { at(0.48, 0.035, -0.12), vec3(0.035, 0.035, 0.015) } })
    addShape(j, 'jack', m, v, n, dark)
    v, n = L.boxes({ { at(0.19, 0.1, 0), vec3(0.2, 0.02, 0.035) }, { at(0, 0.125, 0), vec3(0.05, 0.012, 0.05) } })
    addShape(j, 'jackArm', m, v, n, red)
    v, n = L.tubes({ { at(0.46, 0.1, 0), at(0.86, 0.62, 0) }, { at(0.86, 0.62, -0.1), at(0.86, 0.62, 0.1) } }, 0.014)
    addShape(j, 'jackHandle', m, v, n, steel)
    -- w którą stronę obrót unosi ramię: sprawdzamy zamiast zakładać znak
    local up = mat4x4.rotation(0.1, j.axis):transformVector(j.out * -1).y
    j.sign = up > 0 and 1 or -1
  end)
  if not ok then log('jack model failed: ' .. tostring(err)) end
  return j
end

-- Kanister wyścigowy: zawór, kolanko, stożek i walec z uchwytami. Układ: z = oś wlewu na zewnątrz, y = do góry
F.CAN = { up = 0.3, tall = 0.44, wide = 0.115 }
function F.canDir(n, h) -- kierunek kanistra w układzie wlewu: jak najbardziej pionowo, ale uchwyty najwyżej na wysokości barków
  local c, up = math.max(0.3, math.min(0.85, 0.8 - n.y * 0.45)), math.sqrt(math.max(0, 1 - n.y * n.y))
  while c > -0.3 and (h or 0.8) + 0.13 * n.y + 0.485 * (c * up + math.sqrt(1 - c * c) * n.y) > 1.38 do c = c - 0.03 end
  return vec3(0, c, math.sqrt(1 - c * c))
end
function F.canParts(n, h) -- kawałki { wierzchołki, indeksy, kolor }
  local d, knee = F.canDir(n, h), vec3(0, 0, 0.13)
  local red, steel, dark = rgbm(0.62, 0.03, 0.02, 1), rgbm(0.6, 0.62, 0.65, 1), rgbm(0.035, 0.035, 0.04, 1)
  local r, up, tall, list = F.CAN.wide, F.CAN.up, F.CAN.tall, {}
  local base = knee
  local function put(a, dir, profile, color, sides) local v, i = L.lathe(a, dir, profile, sides); list[#list + 1] = { v, i, color } end
  local z = vec3(0, 0, 1)
  put(vec3(), z, { { -0.02, 0 }, { -0.02, 0.034 }, { 0.03, 0.034 }, { 0.03, 0.046 }, { 0.055, 0.046 }, { 0.055, 0.03 }, { 0.12, 0.03 } }, steel)
  put(knee - z * 0.02, z, { { 0, 0.032 }, { 0.022, 0.032 }, { 0.04, 0.02 }, { 0.045, 0 } }, dark)
  put(base, d, { { -0.03, 0 }, { -0.03, 0.03 }, { 0.1, 0.03 }, { 0.1, 0.038 }, { 0.12, 0.038 } }, dark)
  put(base, d, { { 0.12, 0.034 }, { 0.17, 0.045 }, { up - 0.05, r - 0.012 }, { up, r } }, steel)
  put(base, d, { { up, r }, { up + tall, r } }, red, 28)
  for _, k in ipairs({ 0.02, tall / 2, tall - 0.02 }) do put(base, d, { { up + k - 0.012, r }, { up + k - 0.012, r + 0.005 }, { up + k + 0.012, r + 0.005 }, { up + k + 0.012, r } }, steel, 28) end
  put(base, d, { { up + tall, r }, { up + tall + 0.022, r - 0.02 }, { up + tall + 0.022, 0.03 }, { up + tall + 0.045, 0.03 }, { up + tall + 0.045, 0 } }, steel, 28)
  -- uchwyty z boków walca
  local paths = {}
  for _, s in ipairs({ -1, 1 }) do
    local x = vec3(s, 0, 0)
    local lo, hi = base + d * (up + 0.1), base + d * (up + 0.27)
    paths[#paths + 1] = { lo + x * (r - 0.01), lo + x * (r + 0.055), hi + x * (r + 0.055), hi + x * (r - 0.01) }
  end
  local v, i = L.tubes(paths, 0.0115)
  list[#list + 1] = { v, i, dark }
  local grip = base + d * (up + 0.185)
  return list, { grip + vec3(r + 0.055, 0, 0), grip - vec3(r + 0.055, 0, 0) }, d
end
function F.canFrame(f) -- układ wlewu w układzie auta: wiersze x, y, z, środek
  local n = f.n
  local y = (vec3(0, 1, 0) - n * n.y):normalize()
  return G.rows(G.cross(y, n), y, n, f.p)
end

local function makeCan()
  if loose.can then return end
  local ok, err = pcall(function()
    local f = F.filler(true)
    local s = f.p.x > 0 and 1 or -1
    local frame, fwd = F.canFrame(f), carDir(0, 0, 1)
    local parts, hold, d = F.canParts(f.n, f.h)
    local axis = G.dir(frame, d)
    axis = carDir(axis.x, axis.y, axis.z) -- od wlewu do dna kanistra
    local rest = world(f.p + vec3(s * 0.62, 0, -0.95))
    rest.y = groundY() + F.CAN.up + F.CAN.tall + 0.17
    local turn = G.cross(axis, vec3(0, -1, 0)):normalize()
    local w = { nodes = {}, t = 1, dir = 0, hub = world(f.p), out = carDir(f.n.x, f.n.y, f.n.z), pull = 0.22, rest = rest, axis = turn, angle = math.acos(math.max(-1, math.min(1, -axis.y))) }
    if mat4x4.rotation(w.angle, turn):transformVector(axis).y > -0.9 then w.angle = -w.angle end -- stoi na ziemi zaworem do góry
    w.hold = { world(G.point(frame, hold[1])), world(G.point(frame, hold[2])) }
    loose.can = w
    local material = getPart(2).main[1]
    for _, x in ipairs(parts) do
      for _, q in ipairs(x[1]) do q.p, q.n = G.point(frame, q.p), G.dir(frame, q.n) end
      addShape(w, 'can', material, x[1], x[2], x[3])
    end
    moveLoose(w)
    if not f.real then -- model bez wlewu: dokładamy gniazdo na karoserii
      dropLoose('filler')
      local e = { nodes = {}, t = 0, dir = 0 }
      loose.filler = e
      local v, i = L.lathe(f.p, f.n, { { -0.01, 0.07 }, { 0.006, 0.066 }, { 0.006, 0.042 }, { -0.004, 0.04 } }, 24)
      addShape(e, 'filler', material, v, i, rgbm(0.6, 0.62, 0.65, 1))
      v, i = L.lathe(f.p, f.n, { { 0.002, 0.042 }, { 0.002, 0 } }, 24)
      addShape(e, 'filler', material, v, i, rgbm(0.02, 0.02, 0.02, 1))
    end
  end)
  if not ok then log('can failed: ' .. tostring(err)); dropLoose('can'); dropLoose('filler') end
end

local function jackRise(j) return j and world(j.point).y - j.y0 or 0 end

-- push: podnosimy auto naprawdę (tylko na komputerze jego właściciela). Zwraca true, gdy podnośnik odjechał
local function updateJack(j, dt, push)
  j.slide = math.max(0, math.min(1, j.slide + (j.away and 1 or j.come and -1 or 0) * dt / 0.7))
  j.h = j.h + (j.goal - j.h) * (1 - math.exp(-7 * dt))
  j.swing = math.max(0, j.swing - dt / 0.3)
  local target = j.h - 0.05 -- pierwsze 5 cm to dojście siodełka do progu
  if push and (not j.away and j.goal > 0 or jackRise(j) > 0.01 and not j.away) then
    local force = target > -0.02 and L.jackForce(j, jackRise(j), math.max(0, target), cw.mass or 1200, math.max(dt, 0.002)) or 0
    j.top = math.max(j.top or 0, jackRise(j))
    if force > 0 then
      physics.awakeCar(0)
      -- siła działa przez jeden krok fizyki (3 ms), więc przeliczamy ją na całą klatkę
      physics.addForce(0, j.point, true, vec3(0, force * math.min(dt, 0.05) * 333, 0), false)
    end
  end
  if j.sign then
    local away = j.out * (j.slide * j.slide * (3 - 2 * j.slide) * 0.9)
    local function turn(pivot, a) return mat4x4.translation(pivot * -1):mul(mat4x4.rotation(a, j.axis)):mul(mat4x4.translation(pivot + away)) end
    local arm = turn(j.hinge, j.sign * math.asin(math.min(0.9, j.h / 0.38)))
    local handle = turn(j.grip, -j.sign * 0.5 * math.sin(j.swing * math.pi))
    for k, n in ipairs(j.nodes) do
      n.node:getTransformationRaw():set(n.base:mul(k <= 2 and mat4x4.translation(away) or k == 3 and arm or handle))
    end
  end
  return j.away and j.slide >= 1
end

-- Podnośniki stron: R.jacks[0] lewa, R.jacks[1] prawa; up = strona wisi
local function setUp(j) if j then j.up = true end end
local function lower(side) -- opuszcza i odjeżdża
  local j = R.jacks[side]
  if not j then return end
  R.jacks[side] = nil
  j.goal, j.h, j.away = 0, 0, true
  R.oldJacks[#R.oldJacks + 1] = j
end
function N.sideBusy(side, mine) -- ktoś właśnie podnosi tę stronę
  local function lifting(st) return st and (st.at == 'wheel' or st.at == 'under') and st.idx % 2 == side and (st.id == 'jackIn' or st.id == 'jackUp') end
  if R.jacks[side] and R.jacks[side].up then return false end
  if mine and lifting(R.step) then return true end
  for _, m in pairs(R.mates) do if lifting(R.steps[m.at]) then return true end end
  return false
end
function N.sideOpen(side, g) -- na tej stronie zostało jeszcze inne koło do zrobienia
  if R.remote then
    for n, job in ipairs(L.decodeJobs(N.jobs[R.remote])) do
      if n ~= R.gid and job.idx % 2 == side and job.state ~= '!' and (job.kind == 'W' or job.kind == 'A' or job.kind == 'T' or job.kind == 'U') then return true end
    end
    return false
  end
  for n, x in ipairs(R.groups) do if n ~= g and (x.at == 'wheel' or x.at == 'under') and x.idx % 2 == side and not x.done then return true end end
  return false
end

function N.blocked(g) -- na tę pracę trzeba jeszcze poczekać
  if g.at == 'wheel' or g.at == 'under' then return N.sideBusy(g.idx % 2) end
  if g.at ~= 'toe' and g.at ~= 'adj' then return false end
  if R.jacks[g.idx % 2] then return true end -- zbieżność dopiero na kołach
  for _, x in ipairs(R.groups) do if x.at == 'wheel' and x.idx == g.idx and not x.done then return true end end
  return false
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

-- Przednia szyba ---------------------------------------------------------------------------------
-- Modele mają pęknięcia jako osobne siatki DAMAGE_GLASS_..., które gra pokazuje po kraksie.

local function cracked()
  for _, g in ipairs(glass.list) do if g.mesh:isVisible() and isShown(g.mesh) then return true end end
  return false
end

local function findGlass()
  glass = { list = {}, ready = true }
  local ok, err = pcall(function()
    local nodes = ac.findNodes('carRoot:' .. cw.index):findNodes('?DAMAGE_GLASS?')
    local hub = cw.worldToLocal:transformPoint(cw.wheels[0].position)
    for n = 1, nodes:size() do
      local node = nodes:at(n)
      local meshes = node:findMeshes('?')
      for m = 1, meshes:size() do
        local mesh = meshes:at(m)
        local b = boxOf(mesh)
        -- przednia szyba: na środku, nad kołami, za przednią osią
        if b and math.abs(b.x0 + b.x1) < 0.3 and b.x1 - b.x0 > 0.25 and (b.y0 + b.y1) / 2 > hub.y + 0.2 and (b.z0 + b.z1) / 2 < hub.z - 0.1 and (b.z0 + b.z1) / 2 > -0.3 then
          glass.list[#glass.list + 1] = { node = node, mesh = mesh, nodeOn = node:isActive(), meshOn = mesh:isVisible() }
          glass.box = glass.box or b
        end
      end
    end
  end)
  glass.reliable = ok and not cracked()
  log('windscreen: ' .. #glass.list .. ' crack meshes, state readable ' .. tostring(glass.reliable) .. (ok and '' or ', ' .. tostring(err)))
end

N.findGlass = findGlass

local function showCrack(on)
  for _, g in ipairs(glass.list) do
    if on then g.node:setVisible(true); g.mesh:setVisible(true)
    elseif glass.reliable then g.node:setVisible(g.nodeOn); g.mesh:setVisible(g.meshOn)
    else g.mesh:setVisible(false) end
  end
end

local function trackGlass()
  if cw ~= my then return end
  if not glass.ready then
    if now > 1 and my.damage[0] < 1 and my.damage[1] < 1 then findGlass() end
    return
  end
  if #glass.list == 0 or hidden.glass then return end
  if glass.fixed then
    if D.body[0] > glass.fixed + 5 then glass.fixed = nil else showCrack(false); return end
  end
  if not D.glass and cfg.on.glass then
    if glass.reliable and cracked() or not glass.reliable and D.body[0] >= cfg.GLASS_MIN then
      D.glass = true
      log('windscreen cracked, front damage ' .. math.floor(D.body[0]))
    end
  elseif D.glass then showCrack(true) end -- naprawa przodu nie naprawia szyby
end

-- Przenosi pracę na inne auto; części każdego auta pamiętamy osobno
local function focus(car)
  if car.index == cw.index then return end
  N.ctx[cw.index] = { parts, hidden, loose, cuts, glass }
  local c = N.ctx[car.index] or { {}, {}, {}, {}, { list = {} } }
  cw = car
  parts, hidden, loose, cuts, glass, model = c[1], c[2], c[3], c[4], c[5], nil
end

local function setGrip(i, v)
  if math.abs(v - grip[i]) > 0.01 or v == 0 and grip[i] ~= 0 then grip[i] = v; physics.setGripDecrease(0, i, v) end
end

-- Dźwięki -----------------------------------------------------------------------------------------

function S.load()
  if S.asked or cfg.SOUNDS == 0 or not web or not web.loadRemoteAssets or not ac.AudioEvent then return end
  S.asked = true
  web.loadRemoteAssets(cfg.SOUNDS_URL, function(err, folder)
    if folder and folder ~= '' then S.folder = folder end
    log('sounds: ' .. (S.folder and 'ready' or 'failed, ' .. tostring(err)))
  end)
end

function S.make(name, pos, loop, vol, far)
  if not S.folder or cfg.SOUNDS == 0 or saved.vol <= 0 then return nil end
  local ok, ev = pcall(function()
    local e = ac.AudioEvent.fromFile({ filename = S.folder .. '/' .. name .. '.wav', use3D = true, loop = loop, minDistance = 2, maxDistance = far or 45 }, false)
    e.volume, e.cameraInteriorMultiplier, e.cameraExteriorMultiplier, e.cameraTrackMultiplier = (vol or 1) * saved.vol, 1, 1, 1
    e:setPosition(pos)
    e:start()
    return e
  end)
  if not ok then log('sound failed: ' .. tostring(ev)); S.folder = nil; return nil end
  return ev
end

function S.play(name, pos, vol)
  local e = S.make(name, pos, false, vol)
  if e then S.shots[#S.shots + 1] = { e = e, till = now + 1.5 } end
end

-- key: kto hałasuje, name: nil = cisza
function S.loop(key, name, pos, vol, far, pitch)
  local l = S.loops[key]
  if l and l.name ~= name then l.e:dispose(); S.loops[key] = nil; l = nil end
  if l then l.e:setPosition(pos); if pitch then l.e.pitch = pitch end; if far and vol then l.e.volume = vol * saved.vol end
  elseif name then
    local e = S.make(name, pos, true, vol, far)
    if e then S.loops[key] = { name = name, e = e } end
  end
end

function S.update()
  for i = #S.shots, 1, -1 do if now > S.shots[i].till then S.shots[i].e:dispose(); table.remove(S.shots, i) end end
end

function S.stop()
  for k, l in pairs(S.loops) do l.e:dispose(); S.loops[k] = nil end
  for _, x in ipairs(S.shots) do x.e:dispose() end
  S.shots = {}
end

-- Inni gracze: kto naprawia, kto pomaga, wspólna tabela ---------------------------------------------

function N.sameTeam(i)
  if cfg.HELP == 'ALL' then return true end
  if cfg.HELP ~= 'TEAM' or not ac.getDriverTeam then return false end
  local a, b = ac.getDriverTeam(0), ac.getDriverTeam(i)
  return a ~= nil and a ~= '' and a == b
end

if ac.OnlineEvent then
  local I8, I16, I32, Str = ac.StructItem.byte, ac.StructItem.int16, ac.StructItem.int32, ac.StructItem.string
  local space = ac.SharedNamespace.ServerScript
  -- meldunek o naprawie: co sekundę i przy każdej zmianie
  N.sendStatus = ac.OnlineEvent({ key = ac.StructItem.key('frpr_status_v2'), parts = I8(), flags = I8(), state = I8(), step = I8(), idx = I8(), at = I8(), total = I8(), act = I8(), wheels = I8(), secs = I16() }, function(sender, d)
    if not sender or sender.index == 0 then return end
    N.peers[sender.index] = { state = d.state, step = d.step, idx = d.idx, at = d.at, total = d.total, act = d.act == 1, wheels = d.wheels, parts = d.parts or 0, flags = d.flags or 0, secs = d.secs, time = now }
  end, space)
  -- wspólny plan awarii: wygrywa najstarszy, więc kto dołączy później, przejmuje plan reszty
  N.sendPlan = ac.OnlineEvent({ key = ac.StructItem.key('frpr_plan_v1'), seed = I32(), born = I32(), session = I8() }, function(sender, d)
    if not sender or sender.index == 0 or not cfg.byLuck or cfg.FAULT_FAIR == 'OFF' or d.session ~= Q.session() then return end
    if not Q.plan or d.born < Q.born or d.born == Q.born and d.seed < Q.seed then Q.newPlan(d.seed, d.born)
    elseif d.seed ~= Q.seed then Q.answer, Q.planAt = true, now + Q.rnd() * 2 end
  end, space)
  -- lista prac przy moim aucie, żeby koledzy widzieli, co jest wolne
  N.sendJobs = ac.OnlineEvent({ key = ac.StructItem.key('frpr_jobs_v1'), list = Str(80) }, function(sender, d)
    if sender and sender.index ~= 0 then N.jobs[sender.index] = tostring(d.list) end
  end, space)
  -- pomocnik do właściciela auta. op: 1 = biorę pracę g, 2 = jestem na kroku step, 3 = skończone, 4 = rezygnuję
  N.sendTask = ac.OnlineEvent({ key = ac.StructItem.key('frpr_task_v1'), to = I16(), op = I8(), g = I8(), step = I8(), n = I8(), torn = I8() }, function(sender, d)
    if not sender or sender.index == 0 or d.to ~= my.sessionID or not R or R.remote or cfg.HELP == 'OFF' or not N.sameTeam(sender.index) then return end
    N.onTask(sender, d)
  end, space)
  -- „pomagam ci”: co 0,4 s, dopóki pomocnik trzyma przycisk
  N.sendHelp = ac.OnlineEvent({ key = ac.StructItem.key('frpr_help_v1'), to = I16() }, function(sender, d)
    if not sender or sender.index == 0 or not R or d.to ~= my.sessionID or not sender.isInPitlane or not N.sameTeam(sender.index) then return end
    N.helpers[sender.index] = now
  end, space)
  N.sendRec = ac.OnlineEvent({ key = ac.StructItem.key('frpr_rec_v1'), season = I16(), job = I8(), ms = I32(), day = I32(), name = Str(32), car = Str(40) }, function(sender, d)
    if not sender or sender.index == 0 or not N.ready or d.season ~= cfg.RECORDS_SEASON then return end
    if L.recPut(N.rec, { j = d.job, ms = d.ms, day = d.day, name = L.cut8(d.name, 31), car = L.cut8(d.car, 39) }) then N.store() end
  end, space)
  -- „mam taką tabelę”: gdy różni się od mojej, wymieniamy się wpisami
  N.sendHello = ac.OnlineEvent({ key = ac.StructItem.key('frpr_hello_v1'), season = I16(), to = I16(), back = I8(), digest = I32() }, function(sender, d)
    if not sender or sender.index == 0 or not N.ready or d.season ~= cfg.RECORDS_SEASON or d.to ~= my.sessionID then return end
    if d.digest == L.digest(L.recEncode(N.rec)) then return end
    N.queue = {}
    for i, x in ipairs(N.rec) do N.queue[i] = x end
    if d.back == 0 then N.answer = sender.sessionID end
  end, space)
end

function N.store() saved.rec, saved.season = L.recEncode(N.rec), cfg.RECORDS_SEASON end

function N.load()
  N.rec = saved.season == cfg.RECORDS_SEASON and L.recDecode(saved.rec) or {}
  N.ready = cfg.RECORDS ~= 0
  N.tries, N.nextHello = 0, now + 4
  N.webAt = now + 5
end

-- Strona z tabelą: wysyłamy całą swoją tabelę, a w odpowiedzi dostajemy najlepsze czasy ze strony
function N.updateWeb()
  if not N.webAt or now < N.webAt then return end
  N.webAt = nil
  if not N.ready or cfg.RECORDS_URL == '' or not web or not web.post or not ac.getServerIP or not ac.getServerIP() then return end
  local body = JSON.stringify({ server = ac.getServerIP() .. '_' .. ac.getServerPortHTTP(), name = (ac.getServerName() or '') .. (cfg.DIFFICULTY == 'NORMAL' and '' or ' (' .. cfg.DIFFICULTY:lower() .. ')'), season = cfg.RECORDS_SEASON, rec = L.recEncode(N.rec) })
  web.post(cfg.RECORDS_URL .. '/v1', { ['Content-Type'] = 'application/json' }, body, function(err, res)
    if err and err ~= '' or not res or res.status ~= 200 then
      log('records page: ' .. tostring(err ~= '' and err or res and res.status))
      if not res or res.status ~= 403 then N.webTry = (N.webTry or 0) + 1; if N.webTry < 6 then N.webAt = now + 60 * N.webTry end end
      return
    end
    N.webTry = 0
    local ok, d = pcall(JSON.parse, res.body)
    local new = false
    for _, e in ipairs(ok and d and L.recDecode(d.rec) or {}) do if L.recPut(N.rec, e) then new = true end end
    if new then N.store() end
  end)
end

function N.others() return {} end
local function others()
  local r = {}
  for i = 1, (sim.carsCount or 1) - 1 do
    local c = ac.getCar(i)
    if c and c.isConnected then r[#r + 1] = c end
  end
  table.sort(r, function(a, b) return a.sessionID < b.sessionID end)
  return r
end

N.others = others

function N.say(e) return N.sendRec({ season = cfg.RECORDS_SEASON, job = e.j, ms = e.ms, day = e.day, name = e.name, car = e.car }) end

-- Zapis czasu ukończonej pracy; zwraca komunikat dla kierowcy
function N.finish(job, secs, helped, car)
  local j
  for i, name in ipairs(L.JOBS) do if name == job then j = i end end
  local what, time = T('r_' .. job), L.fmtMs(secs * 1000)
  if not N.ready then return T('recTime', what, time), WHITE end
  local e = { j = j + (helped and 20 or 0), ms = math.floor(secs * 1000), day = math.floor(os.time() / 86400), name = L.cut8(ac.getDriverName(0) or '?', 31), car = L.cut8(ac.getCarName and ac.getCarName(car or 0) or '', 39) }
  local place = L.recPut(N.rec, e)
  if not place then return T('recTime', what, time), WHITE end
  N.store()
  if N.sendRec then N.queue[#N.queue + 1] = e end
  N.webAt = now + 2
  return place == 1 and T('recNew', what, time) or T('recPlace', what, time, place), GREEN
end

function N.status()
  local mask, own = 0, cw == my and hidden or N.ctx[0][2]
  for i = 0, 3 do if own[i] then mask = mask + 2 ^ i end end
  local off = 0
  for n, id in ipairs(N.PARTS) do if own[id] then off = off + 2 ^ (n - 1) end end
  local flags = Q.flags()
  if not R or R.remote then return { state = (mask > 0 or off > 0) and 2 or flags > 0 and 3 or 0, wheels = mask, parts = off, flags = flags } end
  local st = R.steps[R.i]
  return { state = 1, step = L.STEP_NO[st.id], idx = st.id == 'engine' and L.PART_NO.motor or st.part and L.PART_NO[st.part] or st.idx, parts = off, flags = flags, at = math.min(255, R.i), total = math.min(255, #R.steps), act = R.started and 1 or 0, wheels = mask, secs = math.min(30000, math.floor(now - R.t0)) }
end

function N.jobWords(p) -- co robi inny gracz, z nazwą części
  local at = L.stepAt(L.STEPS[p.step] or '')
  local part = (at == 'engine' or at == 'under' or at == 'small') and L.PART_NO[p.idx]
  return T(L.jobText(p.step)) .. (part and (at == 'small' and ' ' or ': ') .. partName(part) or '')
end

-- Zderzaki, spojler, szyba i maska zdjęte u innego gracza. Wycinanie z karoserii chwilę trwa, więc nigdy podczas jazdy
N.PARTS = { 'z0', 'z1', 'wing', 'glass', 'hood' }
function N.showParts(i, mask, dt)
  local have = N.off and N.off[i] or 0
  local c = ac.getCar(i)
  if have == 0 and mask == 0 and not N.ctx[i] then return end
  if not c or R and R.remote == i then return end
  local own = { cw, parts, hidden, loose, cuts, glass, model, J }
  local ctx = N.ctx[i] or { {}, {}, {}, {}, { list = {} } }
  cw, parts, hidden, loose, cuts, glass, model = c, ctx[1], ctx[2], ctx[3], ctx[4], ctx[5], nil
  local ok, err = pcall(function()
    N.off = N.off or {}
    local near = c.position:distance(sim.isVRConnected and sim.headsetPosition or sim.cameraPosition) < 60
    for n, id in ipairs(N.PARTS) do
      local want, on = L.bit(mask, n), L.bit(have, n)
      if want and not on and near and (my.speedKmh < 15 or my.isInPitlane) then
        if id == 'glass' and not glass.ready then N.findGlass() end
        have = have + 2 ^ (n - 1)
        if hasPart(id) and (id ~= 'glass' or #glass.list > 0) then takePartOff(id) end
      elseif on and not want then
        have = have - 2 ^ (n - 1)
        if loose[id] and near then putPartOn(id) else dropLoose(id); if hidden[id] then setPart(id, true) end end
      end
    end
    N.off[i] = have
    for id in pairs(hidden) do if type(id) == 'string' then setPart(id, false) end end
    updateLoose(dt)
  end)
  N.ctx[i] = { parts, hidden, loose, cuts, glass }
  if not next(loose) and have == 0 then N.off[i] = nil; if not next(hidden) then N.ctx[i] = nil end end
  cw, parts, hidden, loose, cuts, glass, model, J = own[1], own[2], own[3], own[4], own[5], own[6], own[7], own[8]
  if not ok then log('parts of others failed: ' .. tostring(err)); N.off[i] = mask end
end

function N.showWheels(i, mask) -- koła zdjęte u innego gracza znikają też tutaj
  local h = N.hid[i] or {}
  N.hid[i] = h
  for w = 0, 3 do
    local off = math.floor(mask / 2 ^ w) % 2 == 1
    local mine = R and R.remote == i and R.steps[1].at == 'wheel' and R.steps[1].idx == w -- to koło zdejmuję ja
    if not mine then
    if off and not h[w] then
      h[w] = {}
      local nodes = ac.findNodes('carRoot:' .. i):findNodes(WHEEL_NODES[w])
      for n = 1, nodes:size() do
        local m = nodes:at(n):findMeshes('?')
        for k = 1, m:size() do if not staysOn(m:name(k)) then local ref = m:at(k); h[w][#h[w] + 1] = { ref = ref, was = ref:isVisible() } end end
      end
    end
    for _, x in ipairs(h[w] or {}) do if off then x.ref:setVisible(false) elseif x.was then x.ref:setVisible(true) end end
    if not off then h[w] = nil end
    end
  end
end

-- Komu z zespołu mogę teraz pomóc
function N.findWork()
  if R or M or N.asking or cfg.HELP == 'OFF' or not my.isInPitlane or my.speedKmh > 2 or sim.isReplayActive then return nil end
  local best
  for i, p in pairs(N.peers) do
    local c = ac.getCar(i)
    if p.state == 1 and c and c.isConnected and N.sameTeam(i) and (not best or c.sessionID < ac.getCar(best).sessionID) then best = i end
  end
  return best
end

function N.boost()
  for i, t in pairs(N.helpers) do
    if now - t < 1 then
      R.helped = true
      return 1 + cfg.HELP_SPEED, ac.getDriverName(i)
    end
  end
  return 1, nil
end

function N.update(dt)
  -- meldunek o sobie
  if N.sendStatus and cfg.SHOW_OTHERS + (cfg.HELP ~= 'OFF' and 1 or 0) > 0 then
    local st = N.status()
    local mark = table.concat({ st.state, st.step or 0, st.idx or 0, st.act or 0, st.wheels, st.parts, st.flags }, ',')
    local wait = now - (N.sentAt or -9)
    if mark ~= N.sentMark and wait > 0.35 or st.state > 0 and wait > (st.state == 1 and 1 or 3) then
      if N.sendStatus(st) ~= false then N.sentMark = mark end
      N.sentAt = now
    end
  end
  for i, p in pairs(N.peers) do
    local c = ac.getCar(i)
    if not c or not c.isConnected or now - p.time > 6 then N.peers[i] = nil; p.state, p.wheels, p.parts, p.flags, p.act = 0, 0, 0, 0, false end
    if cfg.SHOW_OTHERS ~= 0 then
      if p.wheels > 0 or N.hid[i] and next(N.hid[i]) then pcall(N.showWheels, i, p.wheels) end
      N.showParts(i, p.parts, dt)
      S.loop('car' .. i, p.state == 1 and p.act and c and L.loopSound(L.STEPS[p.step] or '') or nil, c and c.position, 0.8)
    end
    if p.state == 0 or p.state == 2 then N.jobs[i] = nil end
    if p.state == 0 then N.peers[i] = nil end
  end
  N.updateTasks()
  N.updateWeb()
  -- tabela: pytamy kolejno trzech graczy, potem wysyłamy swoje wpisy po jednym
  if N.ready and N.sendHello then
    if N.answer then
      if N.sendHello({ season = cfg.RECORDS_SEASON, to = N.answer, back = 1, digest = 0 }) ~= false then N.answer = nil end
    elseif N.tries < 3 and now > N.nextHello then
      N.nextHello = now + 15
      local list = others()
      if #list > 0 then
        N.tries = N.tries + 1
        local c = list[N.tries]
        if c then N.sendHello({ season = cfg.RECORDS_SEASON, to = c.sessionID, back = 0, digest = L.digest(L.recEncode(N.rec)) }) else N.tries = 3 end
      end
    elseif N.queue[1] and now > (N.nextRec or 0) then
      N.nextRec = now + 0.4
      if N.say(N.queue[1]) ~= false then table.remove(N.queue, 1) end
    end
  end
end

function N.text()
  local name = ac.getServerName and ac.getServerName() or ''
  return L.recText(N.rec, T, T('recTitle') .. (name ~= '' and ' · ' .. name or '') .. ' · ' .. os.date('%d.%m.%Y'))
end

-------------------------------------------------------------------------------
-- 5. Kamera
-------------------------------------------------------------------------------

local PW, PH, MH = 760, 200, 412 -- szerokość, wysokość panelu i wysokość listy prac
local cam, camPos, camLook, camShare, camStep = nil, nil, nil, 0, nil

local function updateCamera(dt)
  if R and not cam and now > (R.noCam or 0) then
    local c, err = ac.grabCamera('FR Pit Repair')
    if not c then if not R.noCam then log('camera is busy: ' .. tostring(err)) end; R.noCam = now + 2; F.camWhy = tostring(err or '?'); return end -- próbujemy dalej co 2 s
    F.camWhy = nil
    cam, camShare, camStep = c, 0, nil
  end
  if not cam then return end
  if not R then
    camShare = sim.isVRConnected and 0 or math.max(0, camShare - dt * 2)
    if camShare <= 0 then cam:dispose(); cam = nil; return end
    cam.ownShare = camShare
    return
  end
  local st = R.step.view or R.step
  local e, t = eyeLocal(st)
  e, t = world(e), world(t)
  if sim.isVRConnected then
    -- VR: bez płynnych przejazdów i bez pochylania horyzontu, żeby nie mdliło
    if camStep ~= st.at .. st.idx then
      camStep = st.at .. st.idx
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
-- 5b. Mechanik: własny model (crew_v2.zip, źródło w tools/crew), kości ustawia skrypt
-------------------------------------------------------------------------------

function F.mat(m) return mat4x4(vec4(m[1], m[2], m[3], 0), vec4(m[4], m[5], m[6], 0), vec4(m[7], m[8], m[9], 0), vec4(m[10], m[11], m[12], 1)) end
function F.read(raw)
  local a, b, c, d = raw.row1, raw.row2, raw.row3, raw.row4
  return { a.x, a.y, a.z, b.x, b.y, b.z, c.x, c.y, c.z, d.x, d.y, d.z }
end
-- Ukryte rzeczy są zmniejszone do ziarenka i zostają przy aucie
function F.speck(p) return { 0.001, 0, 0, 0, 0.001, 0, 0, 0, 0.001, p.x, p.y, p.z } end
function F.set(f, node, m) node:getTransformationRaw():set(F.mat(m)) end
function F.away(f) local p = cw.position; return F.speck(vec3(p.x, p.y + 0.2, p.z)) end
F.GUN = { tip = vec3(0, 0.153, 0.23), left = vec3(0.01, 0.12, -0.095), right = vec3(-0.147, 0.177, 0.016) } -- w układzie pistoletu z modelu

function F.drop(key)
  local f = F.list[key]
  F.list[key] = nil
  if not f then return end
  f.dead = true
  for _, w in pairs(f.tools) do for _, n in ipairs(w.nodes) do n.node:dispose() end end
  if f.root then f.root:dispose() end
  for _, w in ipairs(f.limbs or {}) do for _, n in ipairs(w.nodes) do n.node:dispose() end end
end
function F.hide(f)
  if f.root then F.set(f, f.root, F.away(f)) end
  for _, w in ipairs(f.limbs or {}) do for _, n in ipairs(w.nodes) do F.set(f, n.node, F.away(f)) end end
end

-- Klucze: gniazdo wzdłuż z, rękojeść wzdłuż y
function F.makeTools(f)
  local m = F.material or getPart(0).main[1]
  if not m then return end
  F.material = m
  local steel, dark, red = rgbm(0.55, 0.57, 0.6, 1), rgbm(0.05, 0.05, 0.05, 1), rgbm(0.6, 0.04, 0.02, 1)
  local function rod(w, id, a, b, r, color) local v, n = L.tubes({ { a, b } }, r); addShape(w, id, m, v, n, color) end
  local w
  for id, t in pairs({ wrench = { 0.36, steel }, torque = { 0.5, red } }) do
    w = { nodes = {}, len = t[1] }
    f.tools[id] = w
    rod(w, id, vec3(0, 0, -0.012), vec3(0, 0, 0.075), 0.0155, steel)
    rod(w, id, vec3(0, -0.03, 0.075), vec3(0, t[1] * 0.68, 0.075), id == 'torque' and 0.013 or 0.0095, steel)
    rod(w, id, vec3(0, t[1] * 0.66, 0.075), vec3(0, t[1], 0.075), 0.0165, id == 'torque' and t[2] or dark)
  end
  w = { nodes = {}, len = 0 } -- przedłużka: pręt o długości 1, skracany do potrzebnej
  f.tools.ext = w
  rod(w, 'wrenchExt', vec3(0, 0, 0), vec3(0, 0, 1), 0.0085, steel)
  w = { nodes = {}, len = 0.15 } -- pistolet do kleju: dysza, tuba i rękojeść
  f.tools.glue = w
  rod(w, 'glue', vec3(0, 0, 0), vec3(0, 0, 0.07), 0.008, dark)
  rod(w, 'glue', vec3(0, 0, 0.07), vec3(0, 0, 0.29), 0.027, steel)
  rod(w, 'glue', vec3(0, 0, 0.24), vec3(0, 0.16, 0.28), 0.014, red)
end

-- Prosta postać rysowana przez skrypt, gdy modelu z gry nie da się użyć: { kość, rodzic, x, y, z }
F.BONES = { { 'RIG_Center', nil, 0, 0.91, -0.1 }, { 'RIG_Hips', 1, 0, 0.2, 0 }, { 'RIG_Cest', 2, 0, 0.2, 0 }, { 'RIG_Nek', 3, 0, 0.22, 0 }, { 'RIG_Head', 4, 0, 0.06, 0 },
  { 'RIG_Arm_L', 3, 0.18, 0.06, 0 }, { 'RIG_ForeArm_L', 6, 0.06, -0.29, -0.02 }, { 'RIG_HAND_L', 7, 0.02, -0.25, 0.06 }, { 'RIG_Arm_R', 3, -0.18, 0.06, 0 }, { 'RIG_ForeArm_R', 9, -0.06, -0.29, -0.02 }, { 'RIG_HAND_R', 10, -0.02, -0.25, 0.06 },
  { 'RIG_Leg_L', 1, 0.09, 0, 0 }, { 'RIG_Shin_L', 12, 0.03, -0.39, 0.01 }, { 'RIG_Hill_L', 13, 0.01, -0.4, -0.03 }, { 'RIG_Leg_R', 1, -0.09, 0, 0 }, { 'RIG_Shin_R', 15, -0.03, -0.39, 0.01 }, { 'RIG_Hill_R', 16, -0.01, -0.4, -0.03 } }

function F.simpleBody(f)
  local m = F.material or getPart(0).main[1]
  if not m then error('no material') end
  local bones = {}
  for i, b in ipairs(F.BONES) do bones[i] = { name = b[1], parent = b[2], m = { 1, 0, 0, 0, 1, 0, 0, 0, 1, b[3], b[4], b[5] } } end
  f.limbs = {}
  local red, dark, white = rgbm(0.55, 0.05, 0.04, 1), rgbm(0.04, 0.04, 0.04, 1), rgbm(0.8, 0.8, 0.8, 1)
  local function limb(bone, draw, color)
    local w = { nodes = {}, bone = bone }
    F.shape(w, 'crewBody' .. bone, m, draw, color)
    f.limbs[#f.limbs + 1] = w
  end
  local function to(i) return vec3(F.BONES[i][3], F.BONES[i][4], F.BONES[i][5]) end
  limb(1, function(tube, box) box(vec3(0, 0.05, 0), vec3(0.15, 0.09, 0.09)) end, red)
  limb(2, function(tube, box) box(vec3(0, 0.08, 0), vec3(0.14, 0.13, 0.085)) end, red)
  limb(3, function(tube, box) box(vec3(0, 0.06, 0), vec3(0.19, 0.14, 0.1)) end, red)
  limb(5, function(tube, box) tube({ vec3(0, -0.02, 0.01), vec3(0, 0.1, 0.01), vec3(0, 0.21, 0.01) }, 0.115) end, white)
  limb(5, function(tube, box) box(vec3(0, 0.11, 0.1), vec3(0.085, 0.035, 0.03)) end, dark)
  for _, a in ipairs({ { 6, 7, 0.05 }, { 7, 8, 0.042 }, { 9, 10, 0.05 }, { 10, 11, 0.042 }, { 12, 13, 0.075 }, { 13, 14, 0.056 }, { 15, 16, 0.075 }, { 16, 17, 0.056 } }) do
    limb(a[1], function(tube) tube({ vec3(0, 0, 0), to(a[2]) }, a[3]) end, red)
  end
  for _, i in ipairs({ 8, 11 }) do limb(i, function(tube, box) box(vec3(0, -0.03, 0.03), vec3(0.035, 0.045, 0.05)) end, dark) end
  for _, i in ipairs({ 14, 17 }) do limb(i, function(tube, box) box(vec3(0, -0.07, 0.07), vec3(0.045, 0.045, 0.13)) end, dark) end
  f.rig = G.rig(bones)
  f.simple = true
end

function F.trouble(key, why) -- kłopot z jednym mechanikiem nie wyłącza pozostałych
  F.why = tostring(why):gsub('^.-:%d+: ', '')
  log('mechanic ' .. key .. ' failed: ' .. tostring(why))
  F.drop(key)
  F.later = F.later or {}
  F.later[key] = now + 5
end

-- Skryptowi z serwera gra nie pozwala czytać modeli z dysku („File is missing”), więc mechanik jest pobierany tak jak dźwięki
F.PATHS = {}
F.src = 1
function F.load()
  if F.asked or cfg.MECHANIC == 0 then return end
  F.asked, F.askedAt = true, now
  local function ready(path, how)
    if not path or path == '' then return end
    F.PATHS[#F.PATHS + 1] = path
    log('mechanic model: ' .. how)
    if #F.PATHS == 1 or F.tries == 2 then -- prostą postać zamieniamy na właściwą
      F.src, F.tries, F.why = #F.PATHS, 0, nil
      for key in pairs(F.list) do F.drop(key) end
    end
  end
  local function second(why)
    if F.second then return end
    F.second = true
    log('mechanic model, second way: ' .. tostring(why))
    if not (web and web.loadRemoteModel) then F.src, F.tries, F.why = 1, 2, tostring(why); return end
    web.loadRemoteModel(cfg.MECHANIC_URL, function(err, file)
      if file and file ~= '' then ready(file, 'model ready') else F.src, F.tries, F.why = 1, 2, tostring(err or why) end
    end)
  end
  F.retry = second
  if not (web and web.loadRemoteAssets) then second('no loadRemoteAssets'); return end
  web.loadRemoteAssets(cfg.MECHANIC_URL, function(err, folder)
    if folder and folder ~= '' then ready(folder .. '/frpr_crew.kn5', 'assets ready') else second(err) end
  end)
end

function F.noModel(key, f, why) -- następna ścieżka, a po ostatniej prosta postać
  if f.src == F.src then
    if F.src < #F.PATHS then F.src = F.src + 1
    else
      F.src, F.tries = 1, 2
      if F.retry then F.retry(why) end
    end
  end
  F.trouble(key, why)
  F.later[key] = nil
end

function F.get(key)
  local f = F.list[key]
  if f then
    if not f.rig and f.t0 and now - f.t0 > 8 then -- gra nie odpowiedziała na prośbę o model
      F.tries = (F.tries or 0) + 1
      F.trouble(key, 'model timeout')
      F.later[key] = nil
      return nil
    end
    return f
  end
  if F.failed or F.later and F.later[key] and now < F.later[key] then return nil end
  if #F.PATHS == 0 and (F.tries or 0) < 2 and now - (F.askedAt or now) < 20 then return nil end -- jeszcze się pobiera
  f = { src = F.src, tools = {}, step = 0, kneel = 0, yaw = 0, t = 0, key = key, t0 = now }
  F.list[key] = f
  local fineTools, whyTools = pcall(F.makeTools, f)
  if not fineTools then log('tools failed: ' .. tostring(whyTools)) end
  if (F.tries or 0) >= 2 or #F.PATHS == 0 then -- dwa razy się nie udało: własna postać
    local ok, err = pcall(F.simpleBody, f)
    if not ok then F.failed = true; F.trouble(key, err); return nil end
    return f
  end
  local ok, err = pcall(function()
    f.root = ac.findNodes('dynamicRoot:yes'):createNode('frpr_crew_' .. key, false)
    local q = R and R.targets and R.targets[1] and R.step.at ~= 'wait' and world(R.targets[1].p) or cw.position
    F.set(f, f.root, { 1, 0, 0, 0, 1, 0, 0, 0, 1, q.x, groundY(), q.z }) -- od razu tam, gdzie będzie pracował
    f.root:loadKN5Async(F.PATHS[f.src], function(e, loaded)
      if f.dead then return end
      local fine, why = pcall(function()
        if not loaded then error(e and e ~= '' and e or 'no model') end
        local bones, refs = {}, {}
        local function walk(ref, parent)
          local raw = ref:getTransformationRaw()
          if not raw then return end -- siatka, nie węzeł
          bones[#bones + 1] = { name = ref:name(), parent = parent, m = F.read(raw) }
          local me = #bones
          refs[me] = ref
          local kids = ref:getChildren()
          for i = 1, kids:size() do walk(kids:at(i), me) end
        end
        walk(loaded, nil)
        local rig, missing = G.rig(bones)
        if not rig then error('bone ' .. tostring(missing) .. ' not found among ' .. #bones) end
        f.rig, f.refs = rig, refs
        local good, bad = pcall(F.detail, f, loaded)
        if not good then log('mechanic detail: ' .. tostring(bad)) end
        F.why = nil
        log('mechanic ' .. key .. ': ' .. #bones .. ' bones, path ' .. f.src)
      end)
      if not fine then F.noModel(key, f, why) end
    end)
  end)
  if not ok then F.noModel(key, f, err); return nil end
  return f
end

-- Model ma dwie wersje siatek: pełną i lekką „_far”. Z daleka rysujemy lekką.
F.MESHES = { 'FRPR:Suit', 'FRPR:Gear', 'FRPR:Helmet_shell', 'FRPR:Helmet_visor', 'FRPR:Gun' }
function F.detail(f, loaded)
  local near, far = {}, {}
  for _, name in ipairs(F.MESHES) do
    local a, b = loaded:findMeshes(name), loaded:findMeshes(name .. '_far')
    if a and b and a:size() > 0 and b:size() > 0 then near[#near + 1], far[#far + 1] = a, b; b:setVisible(false) end
  end
  if #far > 0 then f.near, f.far, f.isFar = near, far, false end
end

function F.look(f) -- wybiera wersję dla odległości kamery, przy zbliżeniu z telewizyjnej kamery liczy się też kąt widzenia
  if not f.far or not f.at then return end
  local eye = sim.isVRConnected and sim.headsetPosition or sim.cameraPosition
  local d = f.at:distance(eye) * math.min(1, (sim.cameraFOV or 60) / 60)
  local far = d > (f.isFar and 11 or 13)
  if far == f.isFar then return end
  f.isFar = far
  for _, m in ipairs(f.near) do m:setVisible(not far) end
  for _, m in ipairs(f.far) do m:setVisible(far) end
end

function F.axes(node) -- początek i osie węzła w układzie auta
  local raw = node:getWorldTransformationRaw():clone()
  local function toCar(p) return cw.worldToLocal:transformPoint(raw:transformPoint(p)) end
  local o = toCar(vec3(0, 0, 0))
  return o, toCar(vec3(1, 0, 0)) - o, toCar(vec3(0, 1, 0)) - o, toCar(vec3(0, 0, 1)) - o
end

function F.hubs() -- śruby kół auta, przy którym pracujemy: { n, [koło] = położenia względem piasty }
  local key = cw.index
  if F.nuts[key] then return F.nuts[key] end
  local h = { n = L.nutsFor(cfg.NUTS_CARS, ac.getCarID and ac.getCarID(key) or '') }
  F.nuts[key] = h
  local from = h.n and 'config'
  for i = 0, 3 do
    local ok, err = pcall(function()
      local p, s = wheelLocal(i)
      local list = {}
      for _, ref in ipairs(getPart(i).main) do
        local verts, inds = ref:getVertices(), ref:getIndices()
        if verts and inds and inds:size() < 90000 then
          local xs, ys, zs = carVerts(ref, verts)
          local count = verts:size()
          for v = 0, count - 1 do xs[v], ys[v], zs[v] = (xs[v] - p.x) * s, ys[v] - p.y, zs[v] - p.z end
          for _, x in ipairs(L.islands(xs, ys, zs, count, inds.raw, inds:size())) do list[#list + 1] = x end
        end
      end
      local n, spots = L.hubNuts(list)
      if n and not h.n then h.n, from = n, 'model' end
      if n and n == h.n then
        -- koło po jeździe stoi inaczej, więc śruby zapamiętujemy w układzie samego koła
        local node = getPart(i).main[1]:getParent()
        local o, ex, ey, ez = F.axes(node)
        for _, q in ipairs(spots) do
          local d = p + vec3(s * q.x, q.y, q.z) - o
          q.a, q.b, q.c = d:dot(ex) / ex:dot(ex), d:dot(ey) / ey:dot(ey), d:dot(ez) / ez:dot(ez)
        end
        spots.node = node
        h[i] = spots
      end
    end)
    if not ok then log('nuts of wheel ' .. i .. ': ' .. tostring(err)) end
  end
  if not h.n then
    h.n, from = cw.isOpenWheeler and 1 or cfg.NUTS, cw.isOpenWheeler and 'open wheeler' or 'default'
  end
  log('wheel nuts: ' .. h.n .. ' (' .. from .. ')')
  return h
end

function F.cfg() return setmetatable({ NUTS = F.hubs().n, OPEN = cw.isOpenWheeler or false }, { __index = cfg }) end -- ustawienia dla auta, przy którym pracujemy

function F.nutSpots(i, n) -- miejsca śrub w układzie auta
  local p, s, w = wheelLocal(i)
  local h, r = F.hubs(), {}
  if h[i] and #h[i] == h.n then
    local ok = pcall(function()
      local o, ex, ey, ez = F.axes(h[i].node)
      for k = 1, math.min(n, h.n) do local q = h[i][k]; r[k] = o + ex * q.a + ey * q.b + ez * q.c + vec3(s * 0.012, 0, 0) end
    end)
    if ok and #r > 0 and r[1]:distance(p) < 0.4 then return r end
    r = {}
  end
  local rad = h.n > 1 and 0.055 or 0
  for k = 0, n - 1 do local a = k * 2 * math.pi / math.max(n, h.n); r[k + 1] = p + vec3(s * (w / 2 + 0.02), math.cos(a) * rad, math.sin(a) * rad) end
  return r
end

-- Punkt pracy przy cudzym aucie albo u kolegi: bez dokładnego celu, z tego, co wiadomo o kroku
function F.point(st, now2)
  local c, d = cw.aabbCenter, cw.aabbSize
  local turn = math.floor(now2 / 1.2)
  if not st.id:find('^hood') then -- bez szukania maski w cudzym modelu
    local own = F.points(st)
    if own then return own[turn % #own + 1] end
  end
  if st.at == 'wheel' or st.at == 'under' then
    local p, s, w = wheelLocal(st.idx)
    if st.id == 'nutsOff' or st.id == 'nutsOn' or st.id == 'nutSwap' then local k = turn % 5 * 2 * math.pi / 5; return p + vec3(s * (w / 2 + 0.02), math.cos(k) * 0.055, math.sin(k) * 0.055) end
    if st.id == 'armOff' or st.id == 'armOn' then return p + vec3(-s * 0.23, -0.1, turn % 2 == 0 and 0.17 or -0.17) end
    return p + vec3(s * (w / 2), 0, 0)
  elseif st.at == 'zone' and st.idx < 2 then return vec3((turn % 4 - 1.5) * 0.24 * d.x, c.y, c.z + (st.idx == 0 and 1 or -1) * (d.z / 2 - 0.1))
  elseif st.at == 'zone' then
    local _, left = wheelLocal(0)
    return vec3((st.idx == 2 and left or -left) * d.x / 2, c.y, (turn % 4 - 1.5) * 0.3)
  elseif st.at == 'wing' then return vec3((turn % 2 == 0 and -0.3 or 0.3) * d.x, c.y + d.y * 0.3, c.z - d.z / 2 + 0.2)
  elseif st.at == 'glass' then return vec3((turn % 2 == 0 and 0.35 or 0.25) * d.x, c.y + d.y * 0.25, c.z + 0.12 * d.z)
  elseif st.at == 'fuel' then
    return F.filler().p
  end
  local back = cw.enginePosition == 2 or cw.enginePosition == 3
  return vec3(0, c.y + d.y * 0.2, c.z + (back and -0.3 or 0.3) * d.z)
end

-- Co robi mechanik: gdzie stoi (układ auta), czym i za co trzyma (układ świata)
-- t = cel w układzie auta, act = praca trwa, prog 0-1, jk = podnośnik, own = części zdjęte z tego auta leżą u nas
function F.plan(st, t, act, prog, jk, own)
  local c, d = cw.aabbCenter, cw.aabbSize
  local j = { x = t.x, z = t.z, look = t, act = act, prog = prog, kneel = 1 }
  local id, key = st.id, st.at == 'zone' and 'z' .. st.idx or st.at == 'wheel' and st.idx or st.at
  local function grab(a, b) j.left, j.right = world(a), world(b) end
  if st.at == 'under' and not id:find('^jack') then
    local p, s = wheelLocal(st.idx)
    if id:find('^stand') then j.x, j.z = p.x + s * 0.55, t.z; grab(t + vec3(0, 0, 0.08), t - vec3(0, 0, 0.08))
    else -- leży na leżance pod autem, głową do środka
      j.lie, j.x, j.z, j.kneel, j.side, j.under, j.look = 1, s * (d.x / 2 + 0.35), t.z, 0, s, t, t + vec3(s * 4, 0, 0)
      if st.part == 'arbF' or st.part == 'arbR' or st.part == 'diff' then -- przy osi leży obok koła, nie pod nim
        j.z = t.z + (st.part == 'arbF' and -0.32 or 0.4)
        j.under = vec3(t.x, t.y, j.z)
      end
      if id == 'underOff' or id == 'underOn' or id == 'setOff' or id == 'setOn' then j.tool, j.nut, j.n = 'wrench', t, vec3(0, -1, 0)
      else grab(t + vec3(0, 0, 0.12), t - vec3(0, 0, 0.12)); key = st.part and st.part .. (id == 'underOut' and 'Old' or 'New') end
    end
  elseif st.at == 'engine' then
    local e = F.engine()
    if cw.isOpenWheeler then j.x, j.z = -0.95, t.z else j.x, j.z = 0.42, math.min(t.z * e.k + 0.92, c.z * e.k + d.z / 2 + 0.3) * e.k end
    j.kneel = 0
    if id == 'bayOff' or id == 'bayOn' then
      if st.part == 'filter' or st.part == 'coil' then grab(t + vec3(0.03, 0.04, 0), t + vec3(-0.08, 0.05, 0)) else j.tool, j.nut, j.n = 'wrench', t, vec3(0, 1, 0) end
    elseif id == 'hoodOff' or id == 'hoodOn' then j.tool, j.nut, j.n = 'wrench', t, vec3(0, 1, 0)
    elseif id == 'hoodUp' or id == 'hoodDown' then
      local w = own and loose.hood
      if w and w.hinge then local m = pieceMatrix(w, w.t); j.left, j.right = m:transformPoint(w.hold[1]), m:transformPoint(w.hold[2]); j.z = (c.z * e.k + d.z / 2 + 0.25) * e.k
      else grab(t + vec3(0.3, 0, 0), t - vec3(0.3, 0, 0)); if not cw.isOpenWheeler then j.z = (c.z * e.k + d.z / 2 + 0.25) * e.k end end
      key = 'hood'
    elseif id == 'bayOut' or id == 'bayIn' then grab(t + vec3(0.07, 0.03, 0), t - vec3(0.07, -0.03, 0)); key = st.part and st.part .. (id == 'bayOut' and 'Old' or 'New')
    else
      local r = act and math.sin(now * 7) * 0.05 or 0
      grab(t + vec3(-0.12 + r, 0.05, 0.03), t + vec3(0.13, 0.05, 0.03 - r))
    end
  elseif st.at == 'laptop' then
    local s = t.x > 0 and 1 or -1
    local r = act and math.sin(now * 13) * 0.02 or 0
    j.x, j.kneel = t.x + s * 0.72, 0
    grab(t + vec3(s * 0.36, 0.15 + r, 0.07), t + vec3(s * 0.36, 0.15 - r, -0.07))
  elseif st.at == 'cabin' then -- sięga przez okno od strony kierowcy
    local _, _, s = F.seat()
    local x = s * (d.x / 2 - 0.02)
    j.x, j.z, j.kneel, j.look = s * (d.x / 2 + 0.42), t.z - 0.12, 0, vec3(x, t.y, t.z)
    grab(vec3(x, math.max(t.y + 0.12, c.y + 0.12), t.z + 0.05), vec3(x, math.max(t.y + 0.15, c.y + 0.15), t.z - 0.25))
  elseif st.at == 'trim' then
    local k = st.idx == 0 and 1 or -1
    if st.tune and st.tune[1].third then j.x, j.z = -(d.x / 2 * 0.5 + 0.35), t.z
    else j.x, j.z = t.x + 0.4 * k, c.z + k * (d.z / 2 + 0.36) end
    j.kneel = t.y > 0.75 and 0 or t.y > 0.55 and 0.5 or 1
    j.tool, j.nut, j.n = 'wrench', t, vec3(0, st.idx == 0 and 0.4 or 0.7, k * 0.8)
  elseif st.at == 'scan' or st.at == 'look' or st.at == 'small' then
    local s = t.x > 0 and 1 or -1
    if st.at == 'small' then
      local k = t.z > c.z and 1 or -1
      if L.SMALL[st.idx] == 'wipers' then j.x, j.z = s * (d.x / 2 + 0.3), t.z else j.x, j.z = t.x + 0.1, c.z + k * (d.z / 2 + 0.35) end
      j.kneel = t.y > 0.75 and 0 or 0.7
      j.tool, j.nut, j.n = 'wrench', t, vec3(0, 0.6, k * 0.8)
    else
      j.x, j.kneel = t.x + s * 0.5, st.at == 'look' and 1 or 0
      local r = act and math.sin(now * 3) * 0.1 or 0
      grab(t + vec3(s * 0.04, 0.1 + r, 0.1), t + vec3(s * 0.04, 0.1 - r, -0.1))
    end
  elseif st.at == 'wheel' or st.at == 'toe' or st.at == 'adj' or st.at == 'under' then
    local p, s, w = wheelLocal(st.idx)
    local f = st.idx < 2 and 1 or -1 -- podnośnik stoi od strony środka auta, mechanik z drugiej
    local rad = cw.wheels[st.idx].tyreRadius and cw.wheels[st.idx].tyreRadius > 0.1 and cw.wheels[st.idx].tyreRadius or 0.32
    j.x, j.z, j.look = p.x + s * 0.56, p.z + f * 0.54, p
    j.lead = s * f > 0 and 'L' or 'R' -- kolano z przodu ma nie zasłaniać kamery
    if id:find('^jack') then
      local h = vec3(p.x + s * 0.84, p.y - rad + 0.62, 0)
      local n = jk and jk.sign and jk.nodes[#jk.nodes]
      if n then
        local raw = n.node:getTransformationRaw()
        j.left, j.right = raw:transformPoint(h + vec3(0, 0, 0.08)), raw:transformPoint(h - vec3(0, 0, 0.08))
        h = cw.worldToLocal:transformPoint((j.left + j.right) * 0.5)
      else grab(h + vec3(0, 0, 0.08), h - vec3(0, 0, 0.08)) end
      j.x, j.z, j.look = math.max(math.abs(h.x), math.abs(p.x) + 0.6) * s + s * 0.42, h.z, vec3(p.x, p.y, h.z)
    elseif id == 'nutsOff' or id == 'nutsOn' or id == 'nutSwap' or id == 'armOff' or id == 'armOn' or id:find('^ball') or id == 'rodOff' or id == 'rodOn' or id == 'discOff' or id == 'discOn' or id == 'toe' or id == 'camber' or id == 'toeSet' or id == 'height' or id == 'springOff' or id == 'springOn' then
      local nuts = id == 'nutsOff' or id == 'nutsOn' or id == 'nutSwap'
      if st.tornNow and st.tornNow > 1 then grab(t + vec3(s * 0.12, -0.11, 0.07), t + vec3(s * 0.12, -0.12, -0.08)) -- dłonie pod szpilką, żeby było ją widać
      else
      j.tool = nuts and F.hubs().n == 1 and 'gun' or st.tornNow and 'wrench' or id == 'nutsOn' and 'torque' or 'wrench'
      j.nut, j.n = t, vec3(s, 0, 0)
      end
    elseif id == 'air' then local r = act and math.sin(now * 5) * 0.012 or 0; grab(vec3(t.x + s * 0.13, p.y + 0.15 + r, p.z + 0.03), vec3(t.x + s * 0.04, p.y + 0.09, p.z - 0.03))
    elseif id == 'damp' then grab(t + vec3(s * 0.05, 0, 0.03), t + vec3(s * 0.05, 0, -0.03))
    elseif id == 'rodOut' or id == 'rodIn' or id == 'discOut' or id == 'discIn' or id == 'springOut' or id == 'springIn' then grab(t + vec3(0, 0, 0.1), t - vec3(0, 0, 0.1)); key = id:sub(1, id:find('[OI]') - 1) .. st.idx .. (id:find('Out') and 'Old' or 'New')
    elseif id:find('^bear') then local r = act and math.sin(now * 9) * 0.03 or 0; grab(t + vec3(s * (0.05 + r), 0.05, 0.05), t + vec3(s * (0.05 + r), -0.05, -0.05))
    elseif id == 'armOut' or id == 'armIn' then grab(t + vec3(0, 0, 0.12), t - vec3(0, 0, 0.12)); key = id == 'armOut' and 'armOld' .. st.idx or 'armNew' .. st.idx
    else grab(p + vec3(s * w * 0.3, 0.05, rad * 0.95), p + vec3(s * w * 0.3, 0.05, -rad * 0.95)) end
  elseif st.at == 'zone' then
    local front = st.idx < 2
    local k = front and (st.idx == 0 and 1 or -1) or t.x > 0 and 1 or -1
    if front then j.x, j.z = t.x + 0.42, c.z + k * (d.z / 2 + 0.36) else j.x, j.z = k * (d.x / 2 + 0.42), t.z + 0.42 end
    local n = front and vec3(0, 0, k) or vec3(k, 0, 0)
    if id == 'boltsOff' or id == 'boltsOn' then
      if st.tapeNow then
        local r = math.sin(now * 5) * 0.16
        grab(t + n * 0.03 + (front and vec3(r, 0, 0) or vec3(0, 0, r)), t + n * 0.03 + (front and vec3(0.2, 0.05, 0) or vec3(0, 0.05, 0.2)))
      else j.tool, j.nut, j.n = 'wrench', t, n end
      if st.nose and not st.tapeNow then -- bolid: mechanik staje obok przedniego skrzydła i sięga do łączenia nosa
        local s = t.x > 0 and 1 or -1
        j.n, j.kneel = vec3(s, 0, 0), 0
        j.x, j.z = s * math.max(0.62, d.x / 2 - 0.1), t.z + 0.42
      end
    elseif id == 'panel' then
      local r = act and math.abs(math.sin(now * 9)) * 0.12 or 0.05
      grab(t + n * r, t + (front and vec3(0.25, 0, 0) or vec3(0, 0, 0.25)))
    else grab(vec3(-0.3 * d.x, c.y, t.z + k * 0.03), vec3(0.3 * d.x, c.y, t.z + k * 0.03)); j.x = 0 end
  elseif st.at == 'wing' then
    j.x, j.z, j.kneel = t.x - 0.35, c.z - d.z / 2 - 0.32, 0
    if id == 'wingOff' or id == 'wingOn' then j.tool, j.nut, j.n = 'wrench', t, vec3(0, 1, 0)
    else j.x = 0; grab(t + vec3(-0.35, 0, -0.05), t + vec3(0.35, 0, -0.05)) end
  elseif st.at == 'glass' then
    local s = t.x < -0.1 and -1 or 1
    j.x, j.z, j.kneel = s * (d.x / 2 + 0.3), t.z + 0.05, 0
    local r = act and math.sin(now * 6) * 0.06 or 0
    if id == 'sealOn' then j.tool, j.nut, j.n = 'glue', t + vec3(0, 0, act and (prog - 0.5) * -0.25 or 0), vec3(s * 0.4, 0.8, 0.3)
    else grab(t + vec3(s * 0.02, 0.03, r), t + vec3(s * 0.14, 0.02, r + 0.16)) end
  elseif st.at == 'fuel' then
    local s = t.x > 0 and 1 or -1
    j.x, j.z, j.kneel = s * math.max(math.abs(t.x) + 0.55, d.x / 2 + 0.28), t.z - 0.42, 0
    if id == 'fuel' then
      local f = F.filler()
      local m = F.canFrame(f)
      local _, d = F.canParts(f.n, f.h)
      if not own then j.can, m.h = m, f.h end -- u innych kanister jest narzędziem mechanika
      local a, b = G.point(m, d[1]), G.point(m, d[2])
      j.left, j.right = world(a), world(b)
      j.look = (a + b) * 0.5
    else grab(t + vec3(s * 0.05, 0.02, 0.03), t + vec3(s * 0.05, -0.05, -0.08)) end
  else
    j.x, j.z, j.kneel = 0.25, c.z + (t.z > c.z and 1 or -1) * (d.z / 2 + 0.28), 0
    j.z = t.z + (t.z > c.z and 1 or -1) * math.min(0.95, math.abs(j.z - t.z))
    local r = act and math.sin(now * 7) * 0.08 or 0
    grab(t + vec3(-0.18 + r, 0.04, 0.1), t + vec3(0.22, 0.04, 0.1 - r))
  end
  -- część w drodze albo leżąca obok: dłonie trzymają ją tam, gdzie teraz jest
  local w = own and (st.at == 'fuel' and loose.can or loose[key])
  if own and not (w and w.hold and w.dir ~= 0 and w.t > 0 and w.t < 1) and st.at == 'wheel' then
    for _, k in ipairs({ st.idx, 'armOld' .. st.idx, 'armNew' .. st.idx, 'rod' .. st.idx .. 'Old', 'rod' .. st.idx .. 'New', 'disc' .. st.idx .. 'Old', 'disc' .. st.idx .. 'New', 'spring' .. st.idx .. 'Old', 'spring' .. st.idx .. 'New' }) do local x = loose[k]; if x and x.hold and x.dir ~= 0 and x.t > 0 and x.t < 1 then w = x end end
  end
  if w and w.hinge then w = nil end
  if w and w.hold and st.at ~= 'under' and (w.t > 0 and w.t < 1 and w.dir ~= 0 or (id == 'wheelOn' or id == 'rodIn' or id == 'discIn' or id == 'bayIn' or id == 'partOn' or id == 'wingIn' or id == 'glassIn' or id == 'armIn' or id == 'springIn') and w.dir >= 0) then
    local m = pieceMatrix(w, w.t)
    j.left, j.right, j.tool = m:transformPoint(w.hold[1]), m:transformPoint(w.hold[2]), nil
    local q = cw.worldToLocal:transformPoint((j.left + j.right) * 0.5)
    j.look = q
    if st.at == 'zone' then j.x, j.z = q.x, q.z + (st.idx == 0 and 1 or -1) * 0.5
    elseif st.at == 'wing' then j.x, j.z = q.x, math.min(q.z - 0.45, c.z - d.z / 2 - 0.3)
    elseif st.at == 'fuel' then j.x, j.z = nil, nil
    elseif st.at == 'glass' then j.x, j.z = math.max(d.x / 2 + 0.3, q.x + 0.4), q.z + 0.1 end
    j.kneel = q.y > 0.75 and 0 or 1
    if st.at == 'fuel' then
      local s = t.x > 0 and 1 or -1
      j.x, j.z, j.kneel = s * math.max(math.abs(t.x) + 0.55, d.x / 2 + 0.28), t.z - 0.42, math.max(0, math.min(0.6, (0.95 - q.y) * 1.6))
    end
  end
  if not j.lie then j.wall = F.wall(st) end
  return j
end

-- Bok albo przód auta jako ściana, za którą nie wchodzi głowa ani tułów: { punkt, kierunek od auta }
function F.wall(st)
  local c, d = cw.aabbCenter, cw.aabbSize
  if st.at == 'wheel' or st.at == 'toe' or st.at == 'adj' or st.at == 'under' and st.id:find('^stand') then
    local p, s, w = wheelLocal(st.idx)
    return { vec3(p.x + s * (w / 2 + 0.05), p.y, p.z), vec3(s, 0, 0) }
  elseif st.at == 'zone' and st.idx >= 2 then
    local p, s, w = wheelLocal(0)
    local k = st.idx == 2 and s or -s
    return { vec3(k * (math.abs(p.x) + w / 2 + 0.05), p.y, c.z), vec3(k, 0, 0) }
  elseif st.at == 'zone' or st.at == 'trim' and not (st.tune and st.tune[1].third) then
    local k = st.idx == 0 and 1 or -1
    return { vec3(c.x, c.y, c.z + k * (d.z / 2 - 0.05)), vec3(0, 0, k) }
  end
end

function F.update(f, j, dt, hideBody)
  f.t = f.t + dt
  local ground, d = F.ground(), cw.aabbSize
  local c = cw.aabbCenter
  if f.x and math.abs(f.x - j.x) + math.abs(f.z - j.z) > 15 then f.x, f.hl, f.hr, f.nut = nil, nil, nil, nil end -- za daleko, żeby biec: od razu na miejsce
  if not f.x then f.x, f.z = j.x + (j.x > c.x and 0.5 or -0.5), j.z; f.yaw = math.atan2(j.look.x - f.x, j.look.z - f.z) end
  -- dojście na miejsce, naokoło auta
  local a = { x = f.x - c.x, z = f.z - c.z }
  local bx, bz, tx, tz = d.x / 2 + 0.12, d.z / 2 + 0.12, math.abs(j.x - c.x), math.abs(j.z - c.z)
  if tx < bx and tz < bz then -- staje przy samym aucie, np. obok nosa bolidu: obrys zwężamy tak, żeby dało się tam dojść
    if tx / bx > tz / bz then bx = math.max(0.3, tx - 0.02) else bz = math.max(0.3, tz - 0.02) end
  end
  local goal = L.around(a, { x = j.x - c.x, z = j.z - c.z }, bx, bz)
  local all = 0
  do local q = a; for _, g in ipairs(goal) do all = all + math.sqrt((g.x - q.x) ^ 2 + (g.z - q.z) ^ 2); q = g end end
  local far = all > (f.walking and 0.12 or 0.7) and not (j.lie and (f.lie or 0) > 0) -- na leżance przesuwa się bez wstawania
  f.walking = far
  local speed = math.max(0.5, math.min(4.5, all * 2.4)) * (far and math.max(0.15, 1 - f.kneel * 1.3) or 1)
  local dx, dz = goal[1].x - a.x, goal[1].z - a.z
  local len = math.sqrt(dx * dx + dz * dz)
  local go = math.min(len, speed * dt)
  if len > 0.0005 then f.x, f.z = f.x + dx / len * go, f.z + dz / len * go end
  f.pace = (f.pace or 0) + ((dt > 0 and go / dt or 0) - (f.pace or 0)) * (1 - math.exp(-10 * dt))
  f.step = f.step + go * 4.6
  local want = far and len > 0.05 and math.atan2(dx, dz) or math.atan2(j.look.x - f.x, j.look.z - f.z)
  local off = (want - f.yaw + math.pi) % (2 * math.pi) - math.pi
  f.yaw = f.yaw + off * (1 - math.exp(-9 * dt))
  local kneel = far and 0 or j.kneel
  f.kneel = f.kneel + math.max(-dt * 3.4, math.min(dt * 3.4, kneel - f.kneel))

  local ahead = carDir(math.sin(f.yaw), 0, math.cos(f.yaw))
  ahead = vec3(ahead.x, 0, ahead.z):normalize()
  local at = world(vec3(f.x, 0, f.z))
  local up = vec3(0, 1, 0)
  local wall = j.wall and not j.lie and { p = world(j.wall[1]), n = carDir(j.wall[2].x, 0, j.wall[2].z) }
  if wall then wall.n = vec3(wall.n.x, 0, wall.n.z):normalize() end
  f.push = wall and f.push or math.max(0, (f.push or 0) - dt)
  if wall then f.pushN = wall.n end
  if f.pushN and f.push > 0 then at = at + f.pushN * f.push end
  local root = G.rows(G.cross(up, ahead), up, ahead, vec3(at.x, ground, at.z))
  f.at = vec3(at.x, ground, at.z)
  pcall(F.look, f)
  f.lie = math.max(0, math.min(1, (f.lie or 0) + (j.lie and not far and 1 or -1) * dt * 1.6))
  if f.lie > 0 then -- kładzie się na plecach i wjeżdża głową pod auto
    local e = f.lie * f.lie * (3 - 2 * f.lie)
    local s = j.side or f.side or 1
    f.side = s
    local head = carDir(-s, 0, 0)
    head = vec3(head.x, 0, head.z):normalize()
    local spine = (vec3(0, 1, 0) * (1 - e) + head * e + vec3(0, 0.001, 0)):normalize() -- od stóp do głowy
    local chest = vec3(0, 1, 0) * e - head * (1 - e)
    chest = (chest - spine * chest:dot(spine)):normalize()
    local q = j.under or f.under or j.look
    f.under = q
    local under = world(vec3(q.x, 0, q.z)) - head * 1.5
    f.lieAt = f.lieAt and f.lieAt + (under - f.lieAt) * (1 - math.exp(-6 * dt)) or under
    local foot = vec3(at.x, ground, at.z) * (1 - e) + vec3(f.lieAt.x, ground + 0.13, f.lieAt.z) * e
    root = G.rows(G.cross(spine, chest), spine, chest, foot)
  else f.lieAt = nil end
  local back = G.inv(root)

  -- narzędzie i dłonie
  local k = 1 - math.exp(-16 * dt)
  local tool, m, ext = j.tool, nil, nil
  local hl, hr
  local walkArm = math.sin(f.step) * 0.16 * math.min(1, f.pace)
  if far then
    hl, hr = G.point(root, vec3(0.3, 0.9, 0.05 - walkArm)), G.point(root, vec3(-0.3, 0.9, 0.05 + walkArm))
    f.nut = nil
  end
  if tool then
    local n = carDir(j.n.x, j.n.y, j.n.z)
    if not far then
      local nut = world(j.nut)
      f.nut = f.nut and f.nut + (nut - f.nut) * k or nut
      nut = f.nut
      local body = G.point(root, vec3(0, 0.95 - f.kneel * 0.25, 0.1))
      if tool == 'gun' then
        nut = nut + n * (j.act and 0.003 * math.sin(f.t * 70) or 0)
        local r = G.frame(n * -1, up)
        local o = nut - G.dir(r, F.GUN.tip)
        m = { r[1], r[2], r[3], r[4], r[5], r[6], r[7], r[8], r[9], o.x, o.y, o.z }
        hl, hr = G.point(m, F.GUN.left), G.point(m, F.GUN.right)
      else
        local arm = (body - nut):normalize() * 0.55 + up -- rękojeść do góry, żeby było ją widać zza ręki
        arm = arm - n * arm:dot(n)
        if arm:length() < 0.05 then arm = ahead * -1 end
        arm = arm:normalize()
        local swing = 0
        if tool == 'glue' then swing = 0 elseif j.act then swing = tool == 'torque' and 1.5 * math.min(1, j.prog or 0) - 0.5 or 0.42 * math.sin(f.t * 11) elseif tool == 'torque' then swing = -0.5 end
        if wall and tool ~= 'glue' then -- śruba w głębi: przedłużka, żeby ręce zostały na zewnątrz
          local deep = (wall.p - nut):dot(n) - 0.09
          if deep > 0.04 then
            local e = math.min(0.5, deep)
            local x = G.cross(arm, n)
            ext = ({ x.x, x.y, x.z, arm.x, arm.y, arm.z, n.x * e, n.y * e, n.z * e, nut.x + n.x * 0.05, nut.y + n.y * 0.05, nut.z + n.z * 0.05 })
            nut = nut + n * e
          end
        end
        f.swing = (f.swing or 0) + (swing - (f.swing or 0)) * (1 - math.exp(-20 * dt))
        local y = arm * math.cos(f.swing) + G.cross(n, arm) * math.sin(f.swing)
        m = G.rows(G.cross(y, n), y, n, nut)
        local length = f.tools[tool] and f.tools[tool].len or 0.36
        local function wrist(p) return p + (body - p):normalize() * 0.07 end
        hr, hl = wrist(nut + n * 0.075 + y * (length * 0.84)), wrist(nut + n * 0.11)
      end
    end
  elseif not far then hl, hr = j.left, j.right end
  if wall and not far and not tool then -- część głęboko w aucie: dłonie sięgają po nią, ale nie dalej niż na przedramię
    local function out(p) local deep = (wall.p - p):dot(wall.n) - 0.26; return deep > 0 and p + wall.n * deep or p end
    hl, hr = out(hl), out(hr)
  end
  -- żeby ręce się nie krzyżowały
  hl, hr = G.point(back, hl), G.point(back, hr)
  if tool ~= 'gun' and not far then
    if hl.x < hr.x - (f.swap and -0.06 or 0.06) then f.swap = true elseif hl.x > hr.x + 0.06 then f.swap = false end
    if f.swap then hl, hr = hr, hl end
  end
  f.hl, f.hr = f.hl and f.hl + (hl - f.hl) * k or hl, f.hr and f.hr + (hr - f.hr) * k or hr
  if tool and far then -- niesie narzędzie w prawej ręce
    local h = G.point(root, f.hr)
    if tool == 'gun' then
      m = { root[1], root[2], root[3], root[4], root[5], root[6], root[7], root[8], root[9], 0, 0, 0 }
      local o = h - G.dir(m, vec3(0.027, 0.0, -0.05))
      m[10], m[11], m[12] = o.x, o.y, o.z
    else
      local y = G.dir(root, vec3(0, -0.5, 0.86)) * -1
      local n = G.dir(root, vec3(1, 0, 0))
      m = G.rows(G.cross(y, n), y, n, h + y * (-(f.tools[tool] and f.tools[tool].len or 0.36) * 0.84) - n * 0.075)
    end
  end
  local canAt
  if j.can and not far then
    if not f.tools.can then
      local w = { nodes = {}, len = 0 }
      f.tools.can = w
      pcall(function() for _, x in ipairs((F.canParts(vec3(j.can[7], j.can[8], j.can[9]), j.can.h))) do addShape(w, 'canOf', F.material, x[1], x[2], x[3]) end end)
    end
    local o = world(vec3(j.can[10], j.can[11], j.can[12]))
    canAt = G.rows(carDir(j.can[1], j.can[2], j.can[3]), carDir(j.can[4], j.can[5], j.can[6]), carDir(j.can[7], j.can[8], j.can[9]), o)
  end
  for id, w in pairs(f.tools) do
    local x = id == 'ext' and ext or id == tool and m or id == 'can' and canAt or F.speck(at + up * 0.4)
    for _, q in ipairs(w.nodes) do F.set(f, q.node, x) end
  end
  if not f.rig then return end
  if hideBody then F.hide(f); return end
  if f.root then F.set(f, f.root, root) end
  if f.kneel < 0.1 or not f.lead then f.lead = j.lead or 'R' end
  local pose = { lead = f.lead, kneel = f.kneel * f.kneel * (3 - 2 * f.kneel), step = f.step, stride = math.min(1, f.pace / 1.2), left = f.hl, right = f.hr,
    look = far and vec3(0, 1.4, 2) or G.point(back, tool and m and vec3(m[10], m[11], m[12]) or (G.point(root, f.hl) + G.point(root, f.hr)) * 0.5) }
  if wall and not far then
    pose.wallN = G.dir(back, wall.n)
    pose.wallD = pose.wallN:dot(G.point(back, wall.p))
  end
  local set = G.solve(f.rig, pose)
  if pose.wallN then -- odsuwa się, aż głowa i barki są poza autem; wraca, gdy ma miejsce
    local want = math.max(0, math.min(0.5, f.push + (pose.inside or 0)))
    f.push = f.push + (want - f.push) * (1 - math.exp(-(want > f.push and 12 or 3) * dt))
  end
  local gun = f.rig.at.AIRGUN
  if gun then
    local parent = f.rig.world[f.rig.bones[gun].parent]
    set[gun] = tool == 'gun' and m and G.mul(G.mul(m, back), G.inv(parent)) or F.speck(vec3(0, 0.4, 0))
  end
  if f.simple then for _, w in ipairs(f.limbs) do local x = G.mul(f.rig.world[w.bone], root); for _, n in ipairs(w.nodes) do F.set(f, n.node, x) end end
  else for i, x in pairs(set) do f.refs[i]:getTransformationRaw():set(F.mat(x)) end end
  f.pose = pose
  if f.key == 'me' then -- do logu: gdzie jest i czy gra powinna go widzieć
    f.age = (f.age or 0) + dt
    if f.age > (f.told or 1.5) then
      f.told = f.age + 12
      local text = string.format('mechanic: at %.1f %.1f %.1f, walking %s, push %.2f, tool %s', at.x, at.y, at.z, tostring(far), f.push or 0, tostring(tool))
      local function add(what) local ok, v = pcall(what); text = text .. ', ' .. (ok and v or 'err ' .. tostring(v)) end
      add(function() return string.format('camera %.1f m', at:distance(sim.cameraPosition)) end)
      add(function() return 'in view ' .. tostring(ac.isVisibleInMainCamera(at + up, 0.5, false)) end)
      log(text)
    end
  end
end

function N.peerStep(p) -- krok innego gracza z jego meldunku
  local id = L.STEPS[p.step]
  local st = { id = id, idx = p.idx, at = L.stepAt(id), n = 4 }
  if st.at == 'engine' then st.part, st.idx = L.PART_NO[p.idx], 0; st.n = st.part and L.FAULT[st.part] and L.FAULT[st.part].n or 1
  elseif st.at == 'under' then st.part, st.idx = L.PART_NO[p.idx] or 'sump', 1; st.n = (L.FAULT[st.part] or { n = 2 }).n or 1
  elseif st.at == 'small' then st.part, st.idx = L.PART_NO[p.idx], math.max(1, p.idx - 12)
  elseif st.at == 'look' then st.idx = 0 end
  return st
end

function F.ground() -- ziemia pod autem, przy którym stoi mechanik
  if R and R.ground and cw.index == (R.remote or 0) then return R.ground end
  return groundY()
end

-- Wszyscy widoczni mechanicy: ja, koledzy przy moim aucie i naprawy innych graczy
function F.frame(dt)
  local keep = {}
  if cfg.MECHANIC ~= 0 and saved.crew ~= 0 and not F.failed then
    if R and R.step and R.step.kind ~= 'wait' then
      local f = F.get('me')
      if f then
        keep.me = true
        local t = R.targets[R.sel]
        R.step.tapeNow, R.step.tornNow = t.tape, t.torn
        R.step.nose = R.step.at == 'zone' and R.step.idx == 0 and F.nose() ~= nil
        local ok, err = pcall(function() F.update(f, F.plan(R.step, t.p, R.started, t.prog, J, true), dt, sim.isVRConnected) end)
        if not ok then F.trouble('me', err) end
      end
    elseif R and F.list.me then keep.me = true; F.list.me.hl = nil; F.rest(F.list.me) end
    if R then
      for n, m in pairs(R.mates) do
        local st = R.steps[m.at]
        local f = st and F.get('mate' .. n)
        if f then
          keep['mate' .. n] = true
          local ok, err = pcall(function() F.update(f, F.plan(st, F.point(st, now - m.t0), true, (now * 0.4) % 1, R.jacks[st.idx % 2], true), dt) end)
          if not ok then F.trouble('mate' .. n, err) end
        end
      end
    end
    if cfg.SHOW_OTHERS ~= 0 then
      local eye, shown = sim.isVRConnected and sim.headsetPosition or sim.cameraPosition, 0
      for i, p in pairs(N.peers) do
        local c = ac.getCar(i)
        if p.state == 1 and shown < 3 and c and c.position:distance(eye) < 45 and not (R and R.remote == i) and L.STEPS[p.step] then
          shown = shown + 1
          local f = F.get('peer' .. i)
          if f then
            keep['peer' .. i] = true
            local was = cw
            cw = c -- tylko położenie auta, bez zmiany części
            local ok, err = pcall(function()
              local st = N.peerStep(p)
              F.update(f, F.plan(st, F.point(st, now), p.act, (now * 0.4) % 1, nil, false), dt)
            end)
            cw = was
            if not ok then F.trouble('peer' .. i, err) end
          end
        end
      end
    end
  end
  for key in pairs(F.list) do if not keep[key] then F.drop(key) end end
end

function F.rest(f) -- praca u kolegów trwa, mój mechanik znika do następnej
  F.hide(f)
  for _, w in pairs(f.tools) do for _, q in ipairs(w.nodes) do F.set(f, q.node, F.away(f)) end end
end

-- Trzy monitory: punkty rysowane na ekranie i podgląd śrub obok panelu ------------------------------------

function F.wide()
  return not sim.isVRConnected and (sim.isTripleMode or sim.windowWidth / math.max(1, sim.windowHeight) > 3)
end

-- Miejsce punktu na ekranie w pikselach. Gra ma kilka sposobów liczenia, a na trzech monitorach nie każdy jest dobry,
-- więc sprawdzamy wynik odwrotnie: promień z tego miejsca ekranu musi trafić w ten punkt.
function F.project(p)
  local w, h = sim.windowWidth, sim.windowHeight
  local function good(v)
    if not v or v.x ~= v.x or math.abs(v.x) > 1e5 or math.abs(v.y) > 1e5 then return nil end
    if v.x < 0 or v.y < 0 or v.x > w or v.y > h then return nil end
    if render.createPointRay(v):sphere(p, 0.07) < 0 then return nil end
    return v
  end
  local ways = {
    function() return ui.projectPoint(p, false) end,
    function() local v = render.projectPoint(p, render.ProjectFace.Screen); return vec2(v.x * w, v.y * h) end,
    function()
      local v, q = render.projectPoint(p, render.ProjectFace.Center), ac.getTripleConfiguration().screens[1]
      return vec2((q.xFrom + v.x * (q.xTo - q.xFrom)) * w, v.y * h)
    end,
  }
  for k = 1, #ways do
    local n = ((F.way or 1) + k - 2) % #ways + 1
    local ok, v = pcall(function() return good(ways[n]()) end)
    if ok and v then
      if F.way ~= n then F.way = n; log('screen points: way ' .. n) end
      return v
    end
  end
end

function F.color(i, t) return t.done and (t.bad and RED or GREEN) or t.torn and RED or i == R.sel and YELLOW or t.tape and rgbm(0.5, 0.75, 1, 1) or WHITE end

function F.dot(x, y, r, i, t)
  ui.drawCircleFilled(vec2(x, y), r + 3, rgbm(0.05, 0.05, 0.06, 0.9), 24)
  ui.drawCircle(vec2(x, y), r, F.color(i, t), 24, i == R.sel and 5 or 3)
  if t.prog > 0 then
    local c = t.bad and RED or GREEN
    if t.torn or t.leave then c = t.torn and RED or WHITE elseif R.step.kind == 'torque' and not t.done then c = (L.level.blind and not R.step.glue or t.nm < L.NM_OK) and WHITE or t.nm <= L.NM_OVER and GREEN or RED end
    ui.drawCircleFilled(vec2(x, y), (r - 4) * math.sqrt(math.min(1, t.prog)), c, 24)
  end
  F.spots[#F.spots + 1] = { x = x, y = y, r = r + 6, i = i }
end

function F.screen(o, k, scale) -- o, k: położenie i skala panelu
  F.spots = {}
  if not F.wide() or not R or R.step.kind == 'wait' then return end
  F.onScreen = 0
  for i, t in ipairs(R.targets) do
    local v = F.project(world(t.p))
    if v then F.onScreen = F.onScreen + 1; F.dot(v.x / scale, v.y / scale, i == R.sel and 15 or 11, i, t) end
  end
  if #R.targets < 2 then return end
  -- podgląd: ten sam układ śrub, zawsze widoczny
  local e, c = eyeLocal(R.step)
  local look = (c - e):normalize()
  local side = G.cross(vec3(0, 1, 0), look):normalize()
  local up = G.cross(look, side)
  local x0, x1, y0, y1, q = 99, -99, 99, -99, {}
  for i, t in ipairs(R.targets) do
    local x, y = t.p:dot(side), t.p:dot(up)
    q[i], x0, x1, y0, y1 = { x, y }, math.min(x0, x), math.max(x1, x), math.min(y0, y), math.max(y1, y)
  end
  local fit = 58 / math.max(0.001, (x1 - x0) / 2, (y1 - y0) / 2)
  local w = 170 * k
  local a = vec2(o.x + (PW + 12) * k, o.y + PH * k - w)
  ui.drawRectFilled(a, vec2(a.x + w, a.y + w), rgbm(0.06, 0.07, 0.08, 0.88), 8 * k)
  for i, t in ipairs(R.targets) do
    F.dot(a.x + w / 2 + (q[i][1] - (x0 + x1) / 2) * fit * k, a.y + w / 2 - (q[i][2] - (y0 + y1) / 2) * fit * k, (i == R.sel and 14 or 11) * k, i, t)
  end
end

function F.mouse() -- punkt pod kursorem na ekranie albo w podglądzie
  if not F.wide() or not I.ui.mousePos then return nil end
  local m = I.ui.mousePos
  for n = #F.spots, 1, -1 do
    local s = F.spots[n]
    if (m.x - s.x) ^ 2 + (m.y - s.y) ^ 2 < s.r * s.r and R.targets[s.i] and not R.targets[s.i].done then return s.i end
  end
end

-------------------------------------------------------------------------------
-- 6. Zapis naprawy do gry
-------------------------------------------------------------------------------

local function writeBody() physics.setCarBodyDamage(0, vec4(D.body[0], D.body[1] + D.wingKeeps, D.body[2], D.body[3])) end

local function mountTyre(i, compound)
  if physics.setTyresCompound then physics.setTyresCompound(0, i, compound) end
  physics.setTyresVirtualKM(0, i, 0)
end

-- fix = { body, engine, susp = { [koło] }, tyre = { [koło] = mieszanka } }
local function applyRepairs(fix)
  if not (fix.body or fix.engine or next(fix.susp) or next(fix.tyre)) then return end
  graceUntil = now + 3
  if fix.engine then physics.setCarEngineLife(0, D.engine) end
  if fix.body then writeBody() end
  local flat = blownNow()
  for i, compound in pairs(fix.tyre) do mountTyre(i, compound) end
  local direct = physics.setSuspensionDamage ~= nil
  if direct then for i in pairs(fix.susp) do physics.setSuspensionDamage(0, i, 0) end end

  -- Gdy gra nie przyjęła naprawy zawieszenia albo opony, przywracamy całe auto, a potem oddajemy
  -- paliwo, zużycie opon i uszkodzenia, których kierowca nie naprawił.
  local function reset()
    local fuel, km = my.fuel, {}
    for i = 0, 3 do km[i] = my.wheels[i].tyreVirtualKM end
    log('repair: full reset needed')
    graceUntil = now + 3
    physics.resetCarState(0, 0.5)
    local function restore()
      physics.setCarFuel(0, fuel)
      for i = 0, 3 do
        if fix.tyre[i] then mountTyre(i, fix.tyre[i]) else physics.setTyresVirtualKM(0, i, km[i]) end
      end
      physics.setCarEngineLife(0, D.engine)
      writeBody()
    end
    setTimeout(restore, 0.2)
    setTimeout(function()
      restore()
      for i = 0, 3 do if flat[i] and not fix.tyre[i] then physics.blowTyres(0, i) end end
    end, 1)
  end
  if next(fix.susp) and not direct then reset(); return end
  setTimeout(function()
    for i in pairs(fix.susp) do if my.suspensionDamage[i] >= cfg.SUSP_MIN then reset(); return end end
    for i in pairs(fix.tyre) do if my.wheels[i].isBlown then reset(); return end end
    log('repair: done without a reset')
  end, 0.7)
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

local function countSkips(steps) -- ile kroków podnośnika wypada do danego miejsca listy
  local r, skip, n = {}, L.jackSkips(steps), 0
  for i = 1, #steps do if skip[i] then n = n + 1 end; r[i] = n end
  return r
end

local enterStep, nextGroup
function enterStep(i)
  R.i, R.step = i, R.steps[i]
  if R.step.first and R.groups[R.step.g] then R.groups[R.step.g].by = 0 end
  if R.step.first then R.jobT, R.jobEnd, R.helped, R.poor = now, nil, false, false end
  if R.step.id:find('^jack') then
    local side = R.step.idx % 2
    J = R.jacks[side]
    if R.step.id ~= 'jackDown' and J and J.up and (J.high or not R.step.high or R.step.id == 'jackIn') then enterStep(i + 1); return end -- strona już wisi
    if not J then J = makeJack(R.step.idx); R.jacks[side] = J end
    if R.step.high then J.high = true end
  end
  F.enter(R.step)
  R.targets = makeTargets(R.step)
  if R.step.id == 'nutSwap' then for _, t in ipairs(R.targets) do t.torn = 1 end end
  if R.step.id == 'jackUp' and J.up then R.targets[1].count, R.targets[1].prog = cfg.JACK_PUMPS, cfg.JACK_PUMPS / cfg.JACK_PUMPS_HIGH end -- wisi nisko, dopompowujemy
  if R.step.id == 'toe' then Q.toeStart(R.step) end
  R.sel, R.needRelease, R.started = 1, true, false
  if R.step.kind == 'dial' then U.start(R.step) end
  if R.step.at == 'fuel' then makeCan() end
  if loose.can and not R.remote then loose.can.dir = R.step.id == 'fuel' and -1 or loose.can.t < 1 and 1 or 0 end -- do wlewu tylko na czas lania
  if R.step.id == 'fuel' then R.fuelFrom, R.added, R.fuelSent = my.fuel, 0, 0 end
  if R.step.id == 'ballOff' then makeArms(R.step.idx) end
end

local function releaseHands()
  if not sim.isVRConnected then return end
  for h = 0, 1 do ac.setVRHandBusy(h, false) end
end

local function stopRepair(apply)
  if not R then return end
  local r = R
  R = nil
  S.loop('me', nil)
  N.helpers = {}
  if not r.remote then dismissed = true end
  for _, j in pairs(r.jacks) do dropJack(j) end
  for _, j in pairs(r.oldJacks) do dropJack(j) end
  I.hover = nil
  J = nil
  local ids = {}
  for id in pairs(loose) do ids[#ids + 1] = id end
  for _, id in ipairs(ids) do dropLoose(id) end
  for id in pairs(hidden) do
    if r.remote or not (type(id) == 'number' and D.lost[id]) then setPart(id, true) end
  end
  focus(my)
  releaseHands()
  physics.lockUserControlsFor(0)
  physics.forceUserBrakesFor(0)
  if apply then
    applyRepairs(r.fix)
    Q.after(r)
    local best = r.note and '   ' .. r.note or r.still and '   ' .. T('stillShort') or ''
    if r.again and note then N.info = { note.text, note.color } else say(T('done', L.fmtTime(now - r.t0)) .. best, 6, GREEN) end
    S.play('done', world(vec3(0, 1, 0)))
    if cfg.CHAT ~= 0 and #r.log > 0 and ac.sendChatMessage then
      ac.sendChatMessage(L.cut8(string.format((L.TEXT[cfg.LANGUAGE] or L.TEXT.EN).chat, table.concat(r.log, ', '), L.fmtTime(now - r.t0)), 180))
    end
  end
end

local function startRepair(plan)
  local steps = L.buildSteps(D, F.cfg(), plan, hasPart, strip, my.compoundIndex)
  model = nil -- panele przeliczone, pamięć do zwolnienia
  if #steps == 0 then return end
  R = { steps = L.tagJobs(steps), t0 = now, fix = { susp = {}, tyre = {} }, quit = 0, log = {}, mates = {}, jacks = {}, oldJacks = {} }
  R.groups, R.skips = L.groups(R.steps), countSkips(R.steps)
  N.remember()
  note = nil
  R.ground = groundY()
  enterStep(1)
end

function N.remember() -- co kierowca wiedział, gdy układał listę
  R.knew = {}
  for id in pairs(D.known) do R.knew[id] = true end
end

function N.current() -- praca, którą kierowca ma w rękach
  local g = R and not R.step.only and R.step.kind ~= 'wait' and R.groups[R.step.g]
  return g and not g.done and g or nil
end

-- Plan z prac, których jeszcze nie skończono (także te u kolegów)
function N.leftPlan()
  local left, cur = {}, N.current()
  for _, g in ipairs(R.groups) do
    if not g.done then
      for k = g == cur and R.i or g.first, g.last do
        local s = R.steps[k]
        if s.id == 'fuel' and g == cur and k == R.i then s.added = R.added end
        left[#left + 1] = s
      end
    end
  end
  return L.planLeft(left, F.cfg().OPEN)
end

-- Nowa lista w trakcie pracy: skończone zostają, zaczęta jest kończona albo składana z powrotem, reszta według wyboru
function N.edit(before, plan)
  local function build(p)
    return L.byKey(L.buildSteps(D, F.cfg(), p, hasPart, strip, my.compoundIndex))
  end
  local cur = N.current()
  if cur and cur.at == 'wheel' then -- nowy drążek jest już w ręku: trzeba go dokręcić i ustawić zbieżność
    for _, x in ipairs(cur.past or {}) do if x.id == 'rodIn' then plan.on[cur.idx].rod = true end end
    for k = cur.first, R.i - 1 do if R.steps[k].id == 'rodIn' and not R.steps[k].back then plan.on[cur.idx].rod = true end end
    for k = cur.first, R.i - 1 do if R.steps[k].id == 'rodOn' and not R.steps[k].back then plan.on[cur.idx].rod = before.on[cur.idx].rod end end
  end
  for i = 0, 3 do if plan.on[i].rod then plan.toe[i] = nil end end
  local a, b, order = build(before), nil, nil
  b, order = build(plan)
  model = nil
  local add, here, lift, changed, had, trail = {}, nil, nil, false, {}, nil
  for _, g in ipairs(R.groups) do
    if not g.done then
      local k = L.key(R.steps[g.first])
      had[k] = true
      if g.by and g.by ~= 0 or L.sameJob(a[k], b[k]) then b[k] = nil
      else
        changed = true
        if g == cur then
          local touched = false
          for _, t in ipairs(R.targets) do if R.step.kind ~= 'tap' and not R.step.id:find('^jack') and (t.done or t.torn and t.torn > 1 or (t.prog or 0) > 0.15 or (t.nm or 0) > 0) then touched = true end end
          here, trail = L.resume({ unpack(R.steps, g.first, g.last) }, R.i - g.first, touched, b[k] or {}, g.at == 'wheel' and D.lost[g.idx], g.past)
          for n = 1, #here do add[n] = here[n] end
          lift = (g.at == 'wheel' or g.at == 'under') and g.idx % 2 or nil
          b[k] = nil
        end
        g.done = true
        for n = g == cur and R.i or g.first, g.last do R.steps[n].gone = true end
      end
    end
  end
  for k in pairs(a) do if not had[k] and L.sameJob(a[k], b[k]) then b[k] = nil end end -- kolega skończył to, gdy lista była otwarta
  for _, k in ipairs(order) do
    if b[k] then changed = true; for _, s in ipairs(b[k]) do add[#add + 1] = s end end
  end
  N.remember()
  R.needRelease, R.started = true, false
  if not changed then return end
  local base, count = #R.steps, #R.groups
  local list = L.tagJobs(add)
  local groups = L.groups(list)
  for n, s in ipairs(list) do
    s.g = s.g + count
    if here and n <= #here then s.job = nil end -- zaczęte wcześniej, więc czas nie idzie do tabeli
    R.steps[base + n] = s
  end
  for n, g in ipairs(groups) do
    g.first, g.last = g.first + base, g.last + base
    if here and #here > 0 and n == 1 then g.own, g.past = true, trail end
    R.groups[count + n] = g
  end
  R.skips = countSkips(R.steps)
  N.jobsMark = nil
  say(T('editDone'), 3, GREEN)
  if R.step.id == 'jackDown' and J then J.goal = N.lift(J) end -- ktoś zaczął opuszczać, a jest jeszcze praca
  if not here and not R.step.only and R.step.kind ~= 'wait' then return end -- zaczęta praca bez zmian
  if here and #here > 0 then enterStep(base + 1); return end
  if lift and R.jacks[lift] and not R.jacks[lift].up and not N.sideBusy(lift) then lower(lift) end
  nextGroup()
end

-- Krótkie dźwięki przy ukończeniu kroku
S.ON = { wheelOff = 'off', partOff = 'off', wingOut = 'off', armOut = 'off', glassOut = 'glass', glassIn = 'glass', wheelOn = 'on', partOn = 'on', wingIn = 'on', armIn = 'on', jackIn = 'on', capOff = 'click', capOn = 'click', panel = 'on',
  rodOut = 'off', rodIn = 'on', discOut = 'off', discIn = 'on', bearOn = 'on', hoodUp = 'off', hoodDown = 'on', bayOut = 'click', bayIn = 'click', underOut = 'off', underIn = 'on', standIn = 'on', standOut = 'off', scan = 'done', springOut = 'off', springIn = 'on', setDo = 'on', flash = 'done' }

-- Co widać po ukończeniu kroku (też u kolegi, który patrzy na tę pracę)
local function showStep(st)
  local id, i = st.id, st.idx
  if id == 'wheelOff' then takeWheelOff(i)
  elseif id == 'wheelOn' then putWheelOn(i)
  elseif id == 'armOut' then if loose['armOld' .. i] then loose['armOld' .. i].dir = 1 end
  elseif id == 'armIn' then local w = loose[(st.back and 'armOld' or 'armNew') .. i]; if w then w.dir = -1 end
  elseif id == 'partOff' then takePartOff('z' .. i)
  elseif id == 'partOn' then putPartOn('z' .. i)
  elseif id == 'wingOut' then takePartOff('wing')
  elseif id == 'wingIn' then putPartOn('wing')
  elseif id == 'glassOut' then takePartOff('glass')
  elseif id == 'glassIn' then putPartOn('glass')
  elseif id == 'capOn' then dropLoose('can'); dropLoose('filler')
  elseif id == 'hoodUp' then takePartOff('hood')
  elseif id == 'hoodDown' then dropLoose('engineBlock'); putPartOn('hood')
  elseif id == 'standIn' then F.stand(st)
  elseif id == 'standOut' then dropLoose('stand'); dropLoose('tunePart')
  elseif id == 'setOn' then dropLoose('tunePart')
  elseif id == 'springOut' or id == 'springIn' then
    local w = loose['spring' .. i .. ((id == 'springOut' and not st.rev or st.back) and 'Old' or 'New')]
    if w then w.dir = id == 'springOut' and 1 or -1 end
  elseif id == 'springOn' then if st.back then dropLoose('spring' .. i .. 'New') end
  elseif st.at == 'adj' or st.at == 'laptop' then dropLoose('tuneTool')
  elseif id == 'rodOut' or id == 'discOut' or id == 'rodIn' or id == 'discIn' or id == 'bayOut' or id == 'bayIn' or id == 'underOut' or id == 'underIn' then
    local out = id:find('Out') ~= nil
    local name = st.part or (id:find('^rod') and 'rod' or 'disc') .. i
    -- przy świecach wracają te same cewki
    local w = loose[name .. ((out or st.old) and 'Old' or 'New')]
    if w then w.dir = out and 1 or -1 end
    if out and not R.remote then Q.show(st) end
  elseif st.back and (id == 'rodOn' or id == 'discOn' or id == 'bayOn' or id == 'underOn' or id == 'ballOn') then -- stara część znów na miejscu
    local name = id == 'ballOn' and 'arm' or st.part or (id == 'rodOn' and 'rod' or 'disc') .. i
    dropLoose(name .. 'Old' .. (id == 'ballOn' and i or '')); dropLoose(name .. 'New' .. (id == 'ballOn' and i or ''))
  end
end

-- Co krok zmienia w stanie mojego auta
local function applyStep(st, bad, torn)
  if st.back then return end -- stara część wróciła, nic się nie zmienia
  local id, i = st.id, st.idx
  if st.sets then U.done(st.sets) end
  if id == 'armOn' then D.susp[i], R.fix.susp[i], D.straight[i] = 0, true, nil
  elseif id == 'wheelOn' then
    if st.tyre then
      if D.lost[i] then D.lost[i] = false end
      R.fix.tyre[i] = st.tyre
      D.wheel[i].puncture, D.wknown[i].puncture, D.flat[i] = nil, nil, nil
    end
  elseif id == 'nutsOn' then
    risk[i], strip[i], riskM[i] = bad > 0 and F.hubs().n == 1 and 3 or bad, torn, 0 -- jedna centralna śruba trzyma całe koło
    risk.told = nil
    setGrip(i, 0)
  elseif id == 'boltsOn' then
    if i == 1 and D.wing then D.wingKeeps = math.max(D.wingKeeps, D.body[1] * 0.3) end -- krzywy spojler dalej przeszkadza
    D.body[i], R.fix.body = 0, true
  elseif id == 'wingOn' then D.wing, D.wingKeeps, R.fix.body = false, 0, true
  elseif id == 'glassPress' then D.glass, glass.fixed = false, D.body[0]
  elseif id == 'engine' then D.engine, R.fix.engine = 1000, true
  elseif id == 'scan' then Q.scan() end
  if st.fix then Q.fixed(st) end
end

local function logJob(st, secs, name)
  local texts = L.TEXT[cfg.LANGUAGE] or L.TEXT.EN
  if st.at == 'scan' or st.at == 'look' or st.mute then return end
  local key = (st.at == 'adj' or st.at == 'trim' or st.at == 'cabin' or st.at == 'laptop') and 'setup' or st.at == 'toe' and 'toe' or st.at == 'under' and 'under' or st.at == 'small' and 'n_' .. L.SMALL[st.idx] or st.at == 'wheel' and (st.job == 'arm' and 'arm' or 'wheel') or st.at == 'zone' and 'z' .. st.idx or st.at == 'engine' and 'zengine' or st.at
  R.log[#R.log + 1] = (texts[key] or key):lower() .. ((st.at == 'wheel' or st.at == 'toe' or st.at == 'adj') and ' (' .. texts['w' .. st.idx] .. ')' or '') .. ' ' .. L.fmtTime(secs) .. (name and ' [' .. name .. ']' or '')
end

-- Następna wolna praca; gdy zostały tylko te u kolegów, czekamy na nich
function nextGroup()
  local busy = false
  for side = 0, 1 do -- po zmianie listy: na tej stronie nie ma już nic do zrobienia
    local j = R.jacks[side]
    if j and j.up and not N.sideOpen(side) then
      J = j
      R.step = { id = 'jackDown', at = 'wheel', idx = j.i, kind = 'hold', n = 1, secs = 1.5, only = true }
      R.targets, R.sel, R.needRelease, R.started = makeTargets(R.step), 1, true, false
      return
    end
  end
  for _, g in ipairs(R.groups) do
    if not g.done then
      if not g.by and not N.blocked(g) then enterStep(g.first); return end
      busy = true
    end
  end
  if not busy then
    for side = 0, 1 do -- po przerwaniu: auto wraca na ziemię
      local j = R.jacks[side]
      if j then
        J = j
        R.step = { id = 'jackDown', at = 'wheel', idx = j.i, kind = 'hold', n = 1, secs = 1.5, only = true }
        R.targets, R.sel, R.needRelease, R.started = makeTargets(R.step), 1, true, false
        return
      end
    end
    stopRepair(true)
    if U.n > 0 then U.ask = true end -- coś z setupu zostało, np. gdy koło miał w rękach kolega
    return
  end
  R.step = { id = 'waiting', at = 'wait', idx = 0, kind = 'wait', n = 1 }
  R.targets, R.sel, R.started = { { p = vec3(0, 1, 0), prog = 0 } }, 1, false
end

local function finishStep()
  local st = R.step
  if S.ON[st.id] then S.play(S.ON[st.id], world(R.targets[1].p)) end
  if st.id == 'jackIn' then J.come = true
  elseif st.id == 'jackUp' then
    setUp(J)
    R.jobT = now -- do tabeli liczy się praca przy kole, bez podnoszenia
    log(string.format('jack: side raised by %.3f m, best %.3f m', jackRise(J), J.top or 0))
  elseif st.id == 'jackDown' then lower(st.idx % 2)
  elseif st.id == 'nutsOn' then
    R.bad, R.torn = 0, 0
    for _, t in ipairs(R.targets) do
      if t.bad then R.bad = R.bad + 1 end -- także dokręcona nie na krzyż
      if t.bad == 'strip' then R.torn = R.torn + 1 end
    end
    R.poor = R.bad > 0 -- byle jak dokręcone koło nie trafia do tabeli
    R.jobEnd = now
  end
  if st.id == 'nutsOn' or st.id == 'nutSwap' then F.nutClear() end
  showStep(st)
  if not R.remote then applyStep(st, R.bad, R.torn) end
  if st.only then nextGroup(); return end
  local after = R.steps[R.i + 1]
  local stay = (st.id == 'nutsOn' or st.id == 'standOut') and not st.last and after and after.id == 'jackDown' and N.sideOpen(st.idx % 2, st.g) -- drugie koło tej strony czeka, auto zostaje w górze
  if not st.last and not stay then enterStep(R.i + 1); return end
  local secs = (R.jobEnd or now) - R.jobT
  if st.job and not R.poor then
    local text, color = N.finish(st.job, secs, R.helped, R.remote)
    say(text, R.remote and 5 or 3, color)
    R.note = color == GREEN and text or nil
  elseif R.remote then say(T('mateDone'), 4, GREEN) end
  if R.remote then
    -- wynik wysyłamy, dopóki kolega go nie potwierdzi
    N.pending = { host = R.remote, g = R.gid, bad = R.bad or 0, torn = R.torn or 0, till = now + 8 }
    S.play('done', world(R.targets[1].p))
    R.finished = true
    stopRepair(false)
    return
  end
  logJob(st, secs)
  R.groups[st.g].done = true
  if R.groups[#R.groups].done ~= true or #R.groups > 1 and st.g < #R.groups then R.note = nil end
  nextGroup()
end

local function finishTape()
  local z = R.step.idx
  D.body[z], R.fix.body = D.body[z] * cfg.TAPE_KEEPS, true
  R.groups[R.step.g].done = true
  nextGroup()
end

-- Praca kolegi przy moim aucie ---------------------------------------------------------------------

-- Pokazuje wszystko, co kolega zrobił do kroku k
local function followMate(m, g, k, n)
  while m.at < k do
    local st = R.steps[m.at]
    local side = st.idx % 2
    local j = R.jacks[side]
    if st.id == 'jackIn' and not j then j = makeJack(st.idx); j.come = true; R.jacks[side] = j
    elseif st.id == 'jackUp' and j and not j.up then j.high = j.high or st.high; j.goal = N.lift(j); setUp(j)
    elseif st.id == 'jackDown' and not N.sideOpen(side, st.g) then lower(side) end
    showStep(st)
    m.at = m.at + 1
    if m.at <= g.last then if R.steps[m.at].id == 'ballOff' then makeArms(st.idx) end; F.enter(R.steps[m.at]) end
  end
  if m.at <= g.last and R.steps[m.at].id == 'jackUp' and R.jacks[g.idx % 2] and not R.jacks[g.idx % 2].up then
    local j = R.jacks[g.idx % 2]
    j.high = j.high or R.steps[m.at].high
    local goal = N.lift(j) * math.min(1, (n or 0) / N.pumps(R.steps[m.at]))
    if goal > j.goal then j.goal, j.swing = goal, 1; S.play('pump', j.grip, 0.7) end
  end
end

-- Kolega odszedł w połowie: praca wraca na listę, a części na auto
local function releaseMate(n)
  local m, g = R.mates[n], R.groups[n]
  if (g.at == 'wheel' or g.at == 'under') and N.sideBusy(g.idx % 2) then lower(g.idx % 2) end -- nie zdążył podnieść
  R.mates[n] = nil
  local id = g.at == 'wheel' and g.idx or g.at == 'zone' and 'z' .. g.idx or g.at
  if g.at == 'wheel' then dropLoose('armOld' .. g.idx); dropLoose('armNew' .. g.idx) end
  if g.at == 'engine' then id = 'hood'; dropLoose('engineBlock') end
  for k = g.first, g.last do -- narysowane części tej pracy
    local st = R.steps[k]
    for _, q in ipairs({ st.part, st.at == 'wheel' and 'rod' .. st.idx or nil, st.at == 'wheel' and 'disc' .. st.idx or nil, st.at == 'under' and 'stand' or nil }) do dropLoose(q .. 'Old'); dropLoose(q .. 'New'); dropLoose(q) end
  end
  if loose[id] then dropLoose(id) end
  if hidden[id] and not (type(id) == 'number' and D.lost[id]) then setPart(id, true) end
  g.by, g.byId = nil, nil
end

function N.onTask(sender, d)
  local g, m = R.groups[d.g], R.mates[d.g]
  if not g then return end
  if d.op == 1 then
    if g.done or g.by or g.own or not sender.isInPitlane or (g.at == 'wheel' or g.at == 'under') and N.sideBusy(g.idx % 2, true) then N.jobsMark = nil; return end
    for _, x in pairs(R.mates) do if x.car == sender.index then return end end
    g.by, g.byId = sender.index, sender.sessionID
    R.mates[d.g] = { car = sender.index, name = ac.getDriverName(sender.index) or '?', at = g.first, time = now, t0 = now }
  elseif g.done then N.jobsMark = nil -- nie dostał potwierdzenia, powtarzamy listę
  elseif m and m.car == sender.index then
    m.time = now
    if d.op == 2 then
      for k = m.at, g.last do if R.steps[k].id == L.STEPS[d.step] then followMate(m, g, k, d.n); break end end
    elseif d.op == 3 then
      followMate(m, g, g.last + 1)
      for k = g.first, g.last do applyStep(R.steps[k], d.n, d.torn) end
      logJob(R.steps[g.last], now - m.t0, m.name)
      g.done, R.mates[d.g] = true, nil
    elseif d.op == 4 then releaseMate(d.g) end
  end
end

-- Zerwany gwint: t.torn = 1 odkręcanie nakrętki, 2 wybijanie szpilki, 3 nowa szpilka; potem zwykłe dokręcanie
F.TORN = { secs = 2.2, hits = 2 }
function F.kind(t) -- co robi się teraz z tą śrubą
  if t.leave then return 'tap' end
  if t.tape or t.torn == 1 then return 'hold' end
  return t.torn and 'tap' or R.step.kind
end

function F.leaveSpot() -- dodatkowy punkt „zostaw”, dopóki jest zerwana nakrętka
  local torn, at = false, nil
  for i, t in ipairs(R.targets) do if t.leave then at = i elseif t.torn then torn = true end end
  if torn and not at and R.step.id == 'nutsOn' then
    local p, s, w = wheelLocal(R.step.idx)
    R.targets[#R.targets + 1] = { p = p + vec3(s * (w / 2 + 0.02), -0.17, 0), prog = 0, tape = true, leave = true }
  elseif at and not torn then
    table.remove(R.targets, at)
    if R.sel >= at then R.sel = firstOpen(1) or 1 end
  end
end

function F.nutParts(i) -- co widać na piaście przy wymianie
  local t = R.targets[i]
  local key = 'torn' .. i
  local want = t.torn or t.renewed and 4 or nil
  local w = loose[key]
  if w and w.stage ~= want then dropLoose(key); w = nil end
  if not want then return end
  local _, s = wheelLocal(R.step.idx)
  local centre = R.step.n == 1
  local x = vec3(s, 0, 0)
  if not w then
    w = { nodes = {}, t = 0, dir = 0, stage = want, hub = world(t.p), out = carDir(s, 0, 0), d = want == 3 and 0.045 or 0 }
    loose[key] = w
    local m = getPart(R.step.idx).main[1]
    if not m then return end
    local size, long = centre and 0.036 or 0.0125, centre and 0.04 or 0.018
    local rust, old, steel = rgbm(0.23, 0.12, 0.07, 1), rgbm(0.1, 0.09, 0.085, 1), rgbm(0.75, 0.77, 0.8, 1)
    local function put(a, profile, color, sides) local v, n = L.lathe(a, x, profile, sides); addShape(w, 'nut', m, v, n, color) end
    local function nut(color) put(t.p - x * long, { { 0, size * 0.55 }, { 0, size }, { long, size }, { long, size * 0.55 } }, color, 6) end
    if want == 1 then nut(rust)
    elseif want == 4 then
      if not centre then put(t.p - x * 0.03, { { 0, 0.0062 }, { 0.044, 0.0062 }, { 0.046, 0 } }, steel, 10) end
      w.nut = #w.nodes + 1
      nut(steel)
    elseif centre then nut(steel)
    elseif want == 2 then
      local v, n = L.tubes({ { t.p - x * 0.03, t.p + x * 0.004, t.p + x * 0.02 + vec3(0, -0.006, 0.003) } }, 0.0062)
      addShape(w, 'nut', m, v, n, old)
    else put(t.p - x * 0.03, { { 0, 0.0062 }, { 0.044, 0.0062 }, { 0.046, 0 } }, steel, 10) end
  end
  local far, turn = 0, 0
  if want == 1 then far, turn = 0.045 * t.prog, -16 * t.prog
  elseif want == 2 then far = 0.022 * (t.hits or 0)
  elseif want == 3 then far = 0.045
  else local k = math.min(1, (t.nm or 0) / L.NM_LOOSE); far, turn = 0.022 * (1 - k), 9 * k end
  w.d = w.d + (far - w.d) * 0.35
  for k, n in ipairs(w.nodes) do
    local moves = want ~= 4 or k == w.nut
    local m = moves and mat4x4.translation(w.hub * -1):mul(mat4x4.rotation(turn, w.out)):mul(mat4x4.translation(w.hub + w.out * w.d)) or mat4x4.translation(vec3())
    n.node:getTransformationRaw():set(n.base:mul(m))
  end
end

function F.nutClear()
  local ids = {}
  for id in pairs(loose) do if tostring(id):find('^torn') then ids[#ids + 1] = id end end
  for _, id in ipairs(ids) do dropLoose(id) end
end

local completeTarget
function F.tornNext(t) -- skończony jeden ruch przy zerwanej nakrętce
  R.needRelease, R.started = true, false
  if t.torn == 1 then
    S.play('off', world(t.p))
    t.torn, t.prog, t.hits = R.step.n == 1 and 3 or 2, 0, 0
  elseif t.torn == 2 then
    t.hits = (t.hits or 0) + 1
    t.prog = t.hits / F.TORN.hits
    S.play('on', world(t.p))
    if t.hits >= F.TORN.hits then t.torn, t.prog = 3, 0 end
  else
    S.play('on', world(t.p))
    t.torn, t.prog, t.nm, t.renewed = nil, 0, 0, true
    if R.step.id == 'nutSwap' then completeTarget(t) end
  end
end

function F.tornLeave() -- kierowca jedzie z zerwanym gwintem
  for _, t in ipairs(R.targets) do if t.torn then t.torn, t.done, t.bad, t.prog = nil, true, 'strip', 1 end end
  F.leaveSpot()
  R.needRelease, R.started = true, false
  say(T('tornLeft'), 3, RED)
  local nextSel = firstOpen(R.sel)
  if not nextSel then return true end
  R.sel = nextSel
end

function completeTarget(t)
  t.done, t.prog = true, 1
  R.needRelease = true
  if sim.isVRConnected and I.hand then ac.setVRHandVibration(I.hand, 0, 0.4, 0.06) end
  if t.leave then if F.tornLeave() then finishStep() end; return end
  if t.tape then finishTape(); return end
  if R.step.kind == 'torque' then S.play(t.bad == 'strip' and 'strip' or 'click', world(t.p)) elseif R.step.kind == 'hold' then S.play('click', world(t.p), 0.7) end
  if R.step.id == 'nutsOn' then R.lastNut = R.sel end
  if R.step.id == 'look' then Q.looked(R.sel) end
  if R.step.kind == 'toe' or R.step.kind == 'dial' then finishStep(); return end
  local nextSel = firstOpen(R.sel)
  if not nextSel then finishStep() elseif not L.level.pick or R.step.id == 'look' then R.sel = nextSel end -- na trudnym śrubę wybiera kierowca
end

function N.besideNut(i) -- śruba obok ostatnio dokręconej, a koło dokręca się na krzyż
  if not L.level.cross or not R or R.step.id ~= 'nutsOn' then return false end
  local done = {}
  for k, t in ipairs(R.targets) do done[k] = t.done end
  return L.wrongOrder(i, R.lastNut, #R.targets - (R.targets[#R.targets].leave and 1 or 0), done)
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
    I.hover = F.mouse() or I.hover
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

local openMenu
local function updateRepair(dt, hold) -- hold: otwarta lista prac, więc ręce kierowcy są zajęte
  physics.lockUserControlsFor(0.5)
  physics.forceUserBrakesFor(0.5, 1)
  for id in pairs(hidden) do setPart(id, false) end -- gra może pokazać część z powrotem przy zmianie LOD

  updateLoose(dt)
  for _, j in pairs(R.jacks) do updateJack(j, dt, not R.remote) end
  for n, m in pairs(R.mates) do
    local c = ac.getCar(m.car)
    if now - m.time > 6 or not c or not c.isConnected then releaseMate(n); break end
  end
  for i, j in pairs(R.oldJacks) do if updateJack(j, dt, not R.remote) then dropJack(j); R.oldJacks[i] = nil end end
  if R.remote then
    -- kolega przerwał naprawę albo oddał tę pracę komuś innemu
    local p, job = N.peers[R.remote], L.decodeJobs(N.jobs[R.remote])[R.gid]
    if not p or p.state ~= 1 or now - R.t0 > 3 and (not job or job.state ~= N.myMark()) then say(T('mateGone'), 4, YELLOW); stopRepair(false); return end
  end
  if hold then return end
  if U.edit and U.canEdit() then U.edit = nil; openMenu('edit'); M.info = { T('tuneEdit'), YELLOW }; return end
  if R.step.kind == 'wait' then
    for _, g in ipairs(R.groups) do
      if not g.done and (not g.by or g.by == 0) and not N.blocked(g) then nextGroup(); return end
    end
    local n, m = next(R.mates)
    if not m then nextGroup(); return end
    local g = R.groups[n]
    if R.step.watch ~= n then
      R.step.watch, R.step.view = n, { id = 'look', at = g.at, idx = g.idx, n = 1 }
      R.targets = { makeTargets(R.step.view)[1] }
      R.targets[1].prog = 0
    end
    R.targets[1].prog = (m.at - g.first) / (g.last - g.first + 1)
  end
  pointSelect()
  if not (I.act and R.started) then
    if I.prev then moveSel(-1) end
    if I.next then moveSel(1) end
  end

  local act = I.act
  local boost
  boost, R.helper = N.boost()
  if R.step.id == 'nutsOn' or R.step.id == 'nutSwap' then
    F.leaveSpot()
    for i, x in ipairs(R.targets) do if not x.leave then F.nutParts(i) end end
  end
  if I.tape and (R.step.tape or R.targets[#R.targets].leave) then
    for i, t in ipairs(R.targets) do if t.tape then R.sel = i; act = true end end
  end

  if not I.quit then
    local tap = R.quit > 0 and R.quit < 0.5 and not R.quitHeld
    R.quit, R.quitHeld = 0, false
    if (tap or dev == 'vr' and I.down) and not R.remote then
      if R.step.id == 'nutsOn' then for _, t in ipairs(R.targets) do if t.torn or t.bad == 'strip' then say(T('nutFirst'), 2, YELLOW); return end end end
      openMenu('edit')
      return
    end
  elseif not R.quitHeld then
    R.quit = R.quit + dt
    if R.quit > 0.8 then
      R.quit, R.quitHeld = 0, true
      if R.remote then N.leave = { host = R.remote, g = R.gid, n = 3 }; stopRepair(false); return end
      if next(R.mates) then say(T('quitMate'), 2, YELLOW); return end
      for id in pairs(hidden) do if type(id) == 'number' and not D.lost[id] then say(T('quitNo'), 2, YELLOW); return end end
      if R.step.at == 'wheel' or R.step.at == 'under' then
        -- przerwać można, zanim zacznie się koło; podniesioną stronę trzeba najpierw opuścić
        local fresh = R.step.id == 'jackIn' or R.step.id == 'standIn' or (R.step.id == 'nutsOff' or R.step.id == 'nutSwap') and R.targets[1].prog == 0 and firstOpen(1) == 1
        if not fresh or R.step.only then say(T('quitNo'), 2, YELLOW); return end
        for _, t in ipairs(R.targets) do if t.done then say(T('quitNo'), 2, YELLOW); return end end
      end
      if R.step.id == 'jackIn' and J and not J.up then dropJack(J); R.jacks[R.step.idx % 2] = nil end
      if next(R.jacks) then
        for _, g in ipairs(R.groups) do g.done = true end
        say(T('jackDown'), 2, YELLOW)
        nextGroup()
        return
      end
      stopRepair(true)
      return
    end
  end

  local t = R.targets[R.sel]
  local kind = F.kind(t)
  L.scale = R.step.scale or 1
  if kind == 'wait' then return end
  if t.done then if not act then R.needRelease = false end; return end -- czeka na wybór następnej śruby
  if R.needRelease and (kind ~= 'pump' or act) then
    if not act then R.needRelease = false end
    if kind ~= 'pump' then return end
    act = false
  elseif kind == 'pump' then R.needRelease = false end
  if t.torn == 1 then
    if act and not R.started then S.play('strip', world(t.p), 0.5) end -- zatarty gwint zgrzyta
    R.started = act
    if act then t.prog = t.prog + dt * boost / F.TORN.secs end
    if t.prog >= 1 then F.tornNext(t) end
  elseif t.torn then
    if act then F.tornNext(t) end
  elseif kind == 'tap' then
    if act then completeTarget(t) end
  elseif kind == 'pump' then
    local pumps = N.pumps(R.step)
    if act and t.count ~= pumps then
      t.count = (t.count or 0) + 1
      t.prog = t.count / pumps
      S.play('pump', J.grip)
      J.swing, J.goal = 1, N.lift(J) * t.prog
      R.needRelease = true
    end
    -- krok kończy się, gdy auto naprawdę wisi (albo po 4 s, gdyby gra nie pozwoliła go unieść)
    if t.count == pumps then
      t.wait = (t.wait or 0) + dt
      if (R.remote and t.wait > 1 or jackRise(J) > (N.lift(J) - 0.05) * 0.75) and t.wait > 0.35 or t.wait > 4 then completeTarget(t) end
    end
  elseif kind == 'hold' then
    R.started = act
    if act then
      t.prog = t.prog + dt * boost / (t.tape and cfg.TAPE_SECS or R.step.secs)
      if R.step.id == 'jackDown' then J.goal = N.lift(J) * math.max(0, 1 - t.prog) end
      if t.prog >= 1 then R.started = false; completeTarget(t) end
    end
  elseif kind == 'oil' then -- poziom widać tylko teraz, na bagnecie
    R.started = act
    if act then R.oil = math.min(1, (R.oil or (R.remote and 0.3 or D.oil)) + dt * 0.2 * boost) end
    t.prog = R.oil or (R.remote and 0.3 or D.oil)
    if t.prog >= 1 then R.started, R.oil = false, nil; completeTarget(t) end
  elseif kind == 'toe' then
    R.started = act
    if act and R.sel < 3 then
      local v = R.toe
      R.toe = math.max(-9, math.min(9, v + (R.sel == 1 and -1 or 1) * dt * (L.level.pick and 3.4 or 2.2)))
      if L.level.stop and v * R.toe <= 0 then R.toe, R.started, R.needRelease = 0, false, true; R.sel = 3 end
      t.prog = (now * 0.6) % 1
    elseif act then
      t.prog = t.prog + dt / 0.6
      if t.prog >= 1 then R.started = false; completeTarget(t) end
    else R.targets[1].prog, R.targets[2].prog, R.targets[3].prog = 0, 0, 0 end
  elseif kind == 'dial' then U.turn(t, act, dt)
  elseif kind == 'clicks' then U.click(t, act)
  elseif kind == 'fuel' then
    if loose.can and loose.can.t > 0 then act = false end -- kanister jest jeszcze w drodze
    R.started = act
    if act then
      R.added = math.min(R.step.litres, R.added + cfg.FUEL_LPS * dt * boost)
      t.prog = R.added / R.step.litres
    end
    -- zapis co pół litra, żeby nie zasypywać gry
    if R.added - R.fuelSent > 0.5 or not act and R.added > R.fuelSent or t.prog >= 1 then
      R.fuelSent = R.added
      lastFuel = R.fuelFrom + R.added
      physics.setCarFuel(0, lastFuel)
    end
    if t.prog >= 1 then R.started = false; completeTarget(t) end
  else
    if act then
      R.started = true
      t.nm = (t.nm or 0) + dt * L.NM_PER_S
      t.prog = t.nm / L.NM_MAX
    end
    if R.started and act and L.level.stop and t.nm >= (L.NM_OK + L.NM_OVER) / 2 then act = false end
    if R.started and (not act or t.nm >= L.NM_MAX) then
      R.started = false
      local s = L.nmState(t.nm)
      if s == 'none' then t.nm, t.prog = 0, 0; return end
      if R.step.id ~= 'nutsOn' and s ~= 'ok' then -- śruby części trzeba poprawić od razu
        t.nm, t.prog, R.needRelease = 0, 0, true
        S.play('strip', world(t.p), 0.6)
        if R.step.glue then say(T('glueBad'), 2.5, RED) else say(T('again', L.nm(L.NM_OK), L.nm(L.NM_OVER)), 2.5, RED) end
        return
      end
      if s == 'strip' and R.step.id == 'nutsOn' then -- kierowca decyduje: wymienia od razu albo zostawia
        S.play('strip', world(t.p))
        t.torn, t.prog, t.nm, t.renewed, R.needRelease = 1, 0, 0, nil, true
        note = nil -- na ekranie jest teraz wybór: wymienić albo zostawić
        F.leaveSpot()
        return
      end
      if s == 'ok' and N.besideNut(R.sel) then s = 'cross' end
      t.bad = s ~= 'ok' and s or nil
      say(R.step.glue and T('glueOk') or s == 'strip' and T('strip') or T(s, L.nm(t.nm)), s == 'cross' and 3 or 1.5, s == 'ok' and GREEN or RED)
      local held = I.act
      completeTarget(t)
      if R then R.needRelease = held end
    end
  end
end

-- Pomocnik: wybór pracy przy aucie kolegi i meldunki o postępie ----------------------------------------

function N.myMark() return string.char(64 + my.sessionID % 60) end

function N.partNames(kind, mask)
  local t = {}
  for n, id in ipairs(kind == 'E' and L.BAY or L.UNDER) do if L.bit(mask or 0, n) then t[#t + 1] = partName(id) end end
  return table.concat(t, ', ')
end
function N.jobName(job)
  if job.kind == 'E' or job.kind == 'U' then local x = N.partNames(job.kind, job.mask); return x ~= '' and x or T(job.kind == 'E' and 'zengine' or 'under') end
  if job.kind == 'K' then return partName(L.SMALL[job.idx]) end
  if job.kind == 'R' then return T('mToe', T('w' .. job.idx)) end
  if job.kind == 'D' or job.kind == 'L' then return T(job.kind == 'D' and 'mScan' or 'mLook') end
  if job.kind == 'W' then return T('t_wheel') .. ' (' .. T('w' .. job.idx) .. ')' end
  if job.kind == 'A' then return T('t_arm') .. ' (' .. T('w' .. job.idx) .. ')' end
  if job.kind == 'T' then return T('t_tight') .. ' (' .. T('w' .. job.idx) .. ')' end
  if job.kind == 'Z' then return T('mZone', T('z' .. job.idx)) end
  return T(({ S = 'wing', G = 'glass', E = 'zengine', F = 'fuel' })[job.kind] or 'setup')
end

function N.freeJobs(i)
  local r = {}
  for g, job in ipairs(L.decodeJobs(N.jobs[i])) do
    local lifting = (job.kind == 'W' or job.kind == 'A' or job.kind == 'T' or job.kind == 'U') and L.sideState(N.jobs[i], job.idx % 2) == '2' -- chwilę poczeka, aż ta strona pójdzie w górę
    if job.state == '.' and not lifting then
      r[#r + 1] = { label = N.jobName(job):gsub('^[%l\196\197\195][\128-\191]?', L.big), take = g, time = L.estimate(L.taskSteps(job, cfg, nil), cfg) }
    end
  end
  return r
end

function N.openHelp(i)
  M = { rows = N.freeJobs(i), sel = 1, top = 1, release = true, help = i, seen = N.jobs[i] }
end

local function startTask(i, g)
  local job = L.decodeJobs(N.jobs[i])[g]
  focus(ac.getCar(i))
  if job.kind == 'G' then findGlass() end
  local steps = L.taskSteps(job, F.cfg(), hasPart)
  model = nil
  R = { steps = steps, t0 = now, fix = { susp = {}, tyre = {} }, quit = 0, log = {}, mates = {}, jacks = {}, oldJacks = {}, remote = i, gid = g, groups = L.groups(steps), skips = countSkips(steps) }
  note = nil
  R.ground = groundY()
  if cfg.USE_JACK ~= 0 and (steps[1].at == 'wheel' or steps[1].at == 'under') and L.sideState(N.jobs[i], job.idx % 2):find('[13]') then -- właściciel już podniósł tę stronę
    local j = makeJack(job.idx)
    j.high = L.sideState(N.jobs[i], job.idx % 2) == '3'
    j.come, j.slide, j.up, j.goal, j.h = true, 0, true, N.lift(j), N.lift(j)
    R.jacks[job.idx % 2] = j
  end
  enterStep(1)
end

function N.updateTasks()
  if not N.sendTask then return end
  local function send(host, op, g, step, n, torn)
    local c = ac.getCar(host)
    return c and N.sendTask({ to = c.sessionID, op = op, g = g, step = step or 0, n = n or 0, torn = torn or 0 }) ~= false
  end
  -- właściciel auta: lista prac dla innych
  if R and not R.remote and cfg.HELP ~= 'OFF' then
    local function side(s) return R.jacks[s] and R.jacks[s].up and (R.jacks[s].high and '3' or '1') or N.sideBusy(s, true) and '2' or '0' end
    local text = L.encodeJobs(R.groups, '|' .. side(0) .. side(1))
    local wait = now - (N.jobsAt or -9)
    if text ~= N.jobsMark and wait > 0.3 or wait > 2 then
      if N.sendJobs({ list = text }) ~= false then N.jobsMark = text end
      N.jobsAt = now
    end
  else N.jobsMark = nil end
  local a = N.asking
  if a then
    local job = L.decodeJobs(N.jobs[a.host])[a.g]
    if job and job.state == N.myMark() and not R then N.asking = nil; startTask(a.host, a.g)
    elseif not job or now > a.till or job.state ~= '.' then N.asking = nil; say(T('taken'), 3, YELLOW)
    elseif now > a.next then a.next = now + 0.5; send(a.host, 1, a.g) end
  end
  if R and R.remote then
    local t = R.targets[R.sel]
    local mark = R.step.id .. (t and t.count or '')
    local wait = now - (R.sentAt or -9)
    if mark ~= R.sentMark and wait > 0.25 or wait > 1 then
      if send(R.remote, 2, R.gid, L.STEP_NO[R.step.id], t and t.count) then R.sentMark = mark end
      R.sentAt = now
    end
  end
  local p = N.pending
  if p and now > (p.next or 0) then
    local job = L.decodeJobs(N.jobs[p.host])[p.g]
    if not job or job.state == '!' or now > p.till then N.pending = nil
    else p.next = now + 0.4; send(p.host, 3, p.g, 0, p.bad, p.torn) end
  end
  local l = N.leave
  if l and now > (l.next or 0) then
    l.next, l.n = now + 0.4, l.n - 1
    send(l.host, 4, l.g)
    if l.n <= 0 then N.leave = nil end
  end
end

-- Lista prac: kierowca sam decyduje, co robi, a co zostawia ---------------------------------------

local function tyreList()
  local r = {}
  if ac.getTyresName then
    for i = 0, 15 do
      local short = ac.getTyresName(0, i)
      if not short or short == '' or r[#r] and r[#r].short == short then break end
      if not ac.areTyresLegal or ac.areTyresLegal(short) then
        r[#r + 1] = { idx = i, short = short, name = ac.getTyresLongName and ac.getTyresLongName(0, i, true) or short }
      end
    end
  end
  if #r == 0 then r[1] = { idx = my.compoundIndex or 0, name = '' } end
  return r
end

local function tyreName(idx)
  for _, t in ipairs(tyreList()) do if t.idx == idx then return t.name end end
  return ''
end

-- Czas całości i ile dokłada każda pozycja
local function countTimes()
  local plan = M.plan
  local function total() return L.estimate(L.buildSteps(D, F.cfg(), plan, hasPart, strip, my.compoundIndex), F.cfg()) end
  M.total = total()
  for _, r in ipairs(M.rows) do
    if r.fuel then r.time = plan.fuel > 0 and plan.fuel / cfg.FUEL_LPS + 2.5 or nil
    elseif r.values then
      local keep, wheels = r.get(), {}
      for i = 0, 3 do wheels[i] = plan.wheel[i] end
      local on = keep
      if not on then for _, v in ipairs(r.values) do if v[1] and v[1] ~= 'tight' then on = v[1]; break end end end
      r.set(on)
      local with = total()
      r.set(false)
      r.time = with - total()
      if keep ~= nil then r.set(keep) end
      for i = 0, 3 do plan.wheel[i] = wheels[i] end
    end
  end
end

function W.wish() -- odczyt z gry; do logu trafia dokładnie to, co podała
  if cfg.MANUAL_PIT == 0 or not ac.getPitstopSpinners then return nil end
  local ok, list = pcall(ac.getPitstopSpinners)
  if not ok or not list then return nil end
  local out = {}
  for _, x in ipairs(list) do out[#out + 1] = string.format('%s/%s=%s (%s..%s)', tostring(x.name), tostring(x.type), tostring(x.value), tostring(x.min), tostring(x.max)) end
  local text = table.concat(out, ', ')
  if text ~= W.wishLog then W.wishLog = text; log('pit window: ' .. text) end
  local all = {}
  for i = 0, 15 do
    local short = ac.getTyresName and ac.getTyresName(0, i)
    if not short or short == '' or all[#all] and all[#all].short == short then break end
    all[#all + 1] = { idx = i, short = short }
  end
  return L.pitWish(list, all)
end

-- Mechanicy gry zakładają opony sami i nie da się ich zatrzymać, więc oddajemy stare: mieszankę, zużycie i przebicie
function W.keepTyres()
  if cfg.MANUAL_PIT == 0 then return end
  local busy = crewBusy()
  if busy and not W.busy then W.asked = W.wish() end -- wybór z chwili zatrzymania
  if busy or W.busy or now < (W.checkTill or 0) then
    if W.busy and not busy then W.checkTill = now + 1.5 end
    local k = W.tyres
    if k and now > graceUntil then -- także w trakcie naprawy: nowe opony zakłada kierowca, nie gra
      for i = 0, 3 do
        if my.wheels[i].tyreVirtualKM < k.km[i] - 0.05 or k.flat[i] and not my.wheels[i].isBlown then
          if physics.setTyresCompound then physics.setTyresCompound(0, i, k.compound[i]) end
          physics.setTyresVirtualKM(0, i, k.km[i])
          if k.flat[i] then physics.blowTyres(0, i) end
          if now > (W.undoAt or 0) then log('pit window: old tyres given back'); say(T('pitUndo'), 7, YELLOW) end
          W.undoAt = now + 10
        end
      end
    end
  else
    local k = { km = {}, compound = {}, flat = blownNow() }
    for i = 0, 3 do k.km[i], k.compound[i] = my.wheels[i].tyreVirtualKM or 0, Q.field(my.wheels[i], 'tyreCompoundIndex', nil) or my.compoundIndex or 0 end
    W.tyres = k
  end
  W.busy = busy
end

function W.quick(off) -- szybkie menu gry reaguje na te same strzałki, więc przy naszej liście i naprawie jest wyłączone
  if cfg.MANUAL_PIT == 0 or not ac.disableQuickMenuPitstop or W.off == off then return end
  W.off = off
  ac.disableQuickMenuPitstop(off)
end

function openMenu(mode) -- mode: nil w boksie, 'lane' w alei serwisowej, 'edit' w trakcie pracy
  local flat = blownNow()
  local edit = mode == 'edit'
  if edit then for i = 0, 3 do if R.fix.tyre[i] then flat[i] = false end end end
  local plan = L.defaultPlan(D, cfg, flat, risk, my.compoundIndex)
  local rows, tyres = {}, tyreList()
  local wish = not edit and not W.used and (W.asked or W.wish()) or nil -- raz na postój
  if mode ~= 'lane' then W.asked = nil end
  local wished = {}
  if wish then
    local n = 0
    for i = 0, 3 do for _, t in ipairs(tyres) do if wish.wheel[i] == t.idx then plan.wheel[i] = t.idx; n = n + 1 end end end
    if n > 0 then wished[1] = T('pitWheels', n) end
    local litres = math.min(math.floor(wish.fuel), math.max(0, math.floor((my.maxFuel or 0) - my.fuel)))
    if litres > 0 then plan.fuel = litres; wished[#wished + 1] = litres .. ' L' end
  end
  if U.on and mode ~= 'lane' then plan.setup = U.works() end
  -- values: { wartość w planie, tekst }; get/set łączą wiersz z planem
  local mates = {}
  if edit then for n, m in pairs(R.mates) do mates[L.key(R.steps[R.groups[n].first])] = m.name end end
  local function row(label, values, get, set, effect, job) -- job: praca, do której należy wiersz
    local r = { label = label, values = values, get = get, set = set, effect = effect, lock = job and mates[job] }
    rows[#rows + 1] = r
    return r
  end
  local function yesNo(label, get, set, effect, job) row(label, { { true, T('fixIt') }, { false, T('leave') } }, get, set, effect, job) end
  rows[1] = { label = T(edit and 'editStart' or mode == 'lane' and 'laneStart' or 'start'), start = true }
  U.rows(plan, row)
  for z = 0, 3 do
    if plan.zone[z] then yesNo(T('mZone', T('z' .. z)), function() return plan.zone[z] or false end, function(v) plan.zone[z] = v end, 'effZone', 'zone' .. z) end
  end
  if D.wing then yesNo(T('mWing'), function() return plan.wing end, function(v) plan.wing = v end, 'effWing', 'wing0') end
  if D.glass then yesNo(T('mGlass'), function() return plan.glass end, function(v) plan.glass = v end, 'effGlass', 'glass0') end
  Q.rows(plan, row, yesNo)
  if plan.engine then yesNo(T('mEngine'), function() return plan.engine end, function(v) plan.engine = v end, 'effEngine', 'engine0') end
  for i = 0, 3 do
    if plan.arm[i] then yesNo(T('mArm', T('w' .. i)), function() return plan.arm[i] end, function(v) plan.arm[i] = v end, 'effArm', 'wheel' .. i) end
    Q.wheelRows(plan, i, row, yesNo)
  end
  local function wheelValues(i)
    local v = { { false, T(i and D.lost[i] and 'noWheel' or 'oldT') } }
    if i and risk[i] > 0 and not D.lost[i] then v[#v + 1] = { 'tight', T('tight') } end
    for _, t in ipairs(tyres) do v[#v + 1] = { t.idx, T('newT', t.name) } end
    return v
  end
  local function wheelRow(i)
    row(T('mWheel', T('w' .. i)), wheelValues(i), function() return plan.wheel[i] or false end, function(v) plan.wheel[i] = v or nil end, (flat[i] or D.wheel[i].puncture) and 'effFlat' or risk[i] > 0 and 'effLoose' or nil, 'wheel' .. i)
  end
  for i = 0, 3 do if plan.arm[i] or plan.wheel[i] or flat[i] then wheelRow(i) end end
  row(T('allWheels'), wheelValues(nil), function()
    for i = 1, 3 do if (plan.wheel[i] or false) ~= (plan.wheel[0] or false) then return nil end end
    return plan.wheel[0] or false
  end, function(v) for i = 0, 3 do if not mates['wheel' .. i] then plan.wheel[i] = v or nil end end end).all = true
  for i = 0, 3 do if not (plan.arm[i] or plan.wheel[i] or flat[i]) then wheelRow(i) end end
  local room = math.max(0, math.floor((my.maxFuel or 0) - my.fuel))
  if room > 0 then rows[#rows + 1] = { label = T('mFuel', math.floor(my.fuel)), fuel = room } end
  if U.on and not mode then rows[#rows + 1] = { label = T('tuneMenu'), game = true } end
  local info = N.info or #wished > 0 and { T('pitWish', table.concat(wished, ', ')), GREEN } or nil
  local before
  if edit then -- na liście jest to, co zostało do zrobienia
    before = N.leftPlan()
    local mine, first = N.leftPlan(), {}
    for id in pairs(D.known) do if not R.knew[id] then first[id] = true end end -- usterka znaleziona przed chwilą
    for _, t in ipairs({ 'bay', 'under', 'small' }) do for id, v in pairs(plan[t]) do if first[id] then mine[t][id] = v end end end
    for k in pairs(plan) do plan[k] = nil end
    for k, v in pairs(mine) do plan[k] = v end
    plan.setup = U.on and U.works() or nil -- wartości prosto z menu gry
    info = { T('editHint'), GREY }
    R.started = false
  elseif W.saved then -- wybrane w alei serwisowej
    for _, r in ipairs(rows) do
      local v = W.saved[r.fuel and 'fuel' or r.label]
      if v ~= nil and r.fuel then plan.fuel = math.min(v, r.fuel)
      elseif v ~= nil and r.values then for _, x in ipairs(r.values) do if x[1] == v then r.set(v); break end end end
    end
    if mode ~= 'lane' then W.saved = nil; info = info or { T('laneReady'), GREEN } end
  end
  M = { rows = rows, plan = plan, sel = 1, top = 1, release = true, tapeWas = true, info = info, edit = edit, before = before, lane = mode == 'lane', mark = U.on and mode ~= 'lane' and U.mark or nil }
  N.info, N.reopen = nil, nil
  countTimes()
end

local function rowText(r)
  if r.take then return T('takeIt'), true end
  if r.game then return T('tuneOpen'), true end
  if r.lock then return T('mateRow', r.lock), false end
  if r.start then
    local p, n = M.plan, 0
    for i = 0, 3 do n = n + (p.arm[i] and 1 or 0) + (p.wheel[i] and 1 or 0) + (p.zone[i] and 1 or 0) end
    for i = 0, 3 do for _, v in pairs(p.on[i]) do n = n + (v and 1 or 0) end end
    for _, q in ipairs({ p.bay, p.under, p.small, p.toe or {}, { p.scan, p.look } }) do for _, v in pairs(q) do n = n + (v and 1 or 0) end end
    for _ in pairs(p.setup or {}) do n = n + 1 end
    n = n + (p.wing and 1 or 0) + (p.glass and 1 or 0) + (p.engine and 1 or 0) + (p.fuel > 0 and 1 or 0)
    return n > 0 and T('jobs', n) .. ', ' .. T('about', L.fmtTime(M.total)) or T('nothing'), n > 0 or M.edit or M.lane
  elseif r.fuel then
    if M.plan.fuel == 0 then return T('leave'), false end
    return '+' .. M.plan.fuel .. ' L' .. (M.plan.fuel == r.fuel and ' (' .. T('full') .. ')' or ''), true
  end
  local now0 = r.get()
  for _, v in ipairs(r.values) do if v[1] == now0 then return v[2], now0 ~= false end end
  return '...', true
end

local function changeRow(r, d, byButton)
  if r.lock or r.game then return end
  if r.must then r.warn = now + 3; return end
  if r.fuel then
    local p = M.plan
    if byButton then p.fuel = p.fuel >= r.fuel and 0 or math.min(r.fuel, p.fuel + 5)
    else p.fuel = math.max(0, math.min(r.fuel, p.fuel + d)) end
  elseif r.values then
    local at = 0
    for i, v in ipairs(r.values) do if v[1] == r.get() then at = i end end
    if at == 0 then at = d > 0 and 0 or 1 end
    r.set(r.values[(at - 1 + d) % #r.values + 1][1])
  end
  countTimes()
end

function U.refresh() -- setup w menu gry zmienił się przy otwartej liście: nowe wiersze setupu, reszta wyboru zostaje
  local edit, fuel, kept = M.edit, M.plan.fuel, {}
  for _, r in ipairs(M.rows) do if r.values and not r.all and not r.must then kept[r.label] = r.get() end end
  openMenu(edit and 'edit' or nil)
  for _, r in ipairs(M.rows) do
    if r.fuel then M.plan.fuel = math.min(fuel, r.fuel)
    elseif r.values and not r.all and not r.must and not r.lock and kept[r.label] ~= nil then
      for _, v in ipairs(r.values) do if v[1] == kept[r.label] then r.set(v[1]); break end end
    end
  end
  countTimes()
  M.info = { T(edit and 'tuneEdit' or 'tuneNew'), YELLOW }
  if edit then U.edit = nil
  elseif U.n == 0 and not select(2, rowText(M.rows[1])) then M, dismissed = nil, true end -- wszystko cofnięte, a nic innego nie ma do zrobienia
end

local MENU_ROWS, ROW_H, ROW_Y = 6, 38, 58

local function menuRowAt(x, y) -- punkt w układzie panelu
  if x < 0 or x > 760 or y < ROW_Y then return nil end
  local i = M.top + math.floor((y - ROW_Y) / ROW_H)
  return i < M.top + MENU_ROWS and M.rows[i] and i or nil
end

local function keepMenu() -- lista z alei czeka na zatrzymanie w boksie
  W.saved = {}
  for _, r in ipairs(M.rows) do
    if r.fuel then W.saved.fuel = M.plan.fuel
    elseif r.values and not r.all then W.saved[r.label] = r.get() end
  end
  M = nil
end

local function startMenu()
  if M.lane then keepMenu(); say(T('laneKept'), 3, GREEN); return end
  if M.edit then
    local before, plan = M.before, M.plan
    M = nil
    N.edit(before, plan)
    return
  end
  W.used = true
  local plan = M.plan
  M = nil
  startRepair(plan)
  if not R then dismissed = true end
end

local function updateMenu(dt)
  F.filler() -- zanim zacznie się tankowanie, wlew jest już znaleziony
  if not M.lane then
    physics.lockUserControlsFor(0.5)
    physics.forceUserBrakesFor(0.5, 1)
  end
  I.hover = nil
  if M.help and N.jobs[M.help] ~= M.seen then -- ktoś wziął albo skończył pracę
    local sel = M.rows[M.sel] and M.rows[M.sel].take
    M.rows, M.seen = N.freeJobs(M.help), N.jobs[M.help]
    if #M.rows == 0 then M = nil; return end
    M.sel, M.top = 1, 1
    for i, r in ipairs(M.rows) do if r.take == sel then M.sel = i end end
  end
  if not sim.isVRConnected and M.box and not I.ui.wantCaptureMouse and I.ui.mousePos then
    local px, py = (I.ui.mousePos.x - M.box.x) / M.box.k, (I.ui.mousePos.y - M.box.y) / M.box.k
    local i = menuRowAt(px, py)
    local m = I.ui.mouseDelta
    M.onGo = not M.help and px >= 24 and px <= 344 and py >= MH - 54 and py <= MH - 12
    local roll = I.ui.mouseWheel or 0
    if roll ~= 0 and px >= 0 and px <= PW and py >= 0 and py <= MH then -- kółko przewija listę, a zaznaczenie zostaje pod kursorem
      M.roll = (M.roll or 0) - roll * 2
      local step = M.roll > 0 and math.floor(M.roll) or math.ceil(M.roll)
      M.roll, dev = M.roll - step, 'mouse'
      M.top = math.max(1, math.min(math.max(1, #M.rows - MENU_ROWS + 1), M.top + step))
      i = menuRowAt(px, py)
      M.sel = i or math.max(M.top, math.min(M.top + MENU_ROWS - 1, #M.rows, M.sel))
    end
    if M.onGo then
      I.hover = 0
      if math.abs(m.x) + math.abs(m.y) > 0 then dev = 'mouse' end
    end
    if i then
      I.hover = i
      if math.abs(m.x) + math.abs(m.y) > 0 or I.ui.isMouseLeftKeyDown then M.sel, dev = i, 'mouse' end
    end
  elseif sim.isVRConnected and M.eyeY and now > (M.manualTill or 0) then
    local i = menuRowAt(380, M.eyeY)
    if i then M.sel = i end
  end
  local d = (I.down and 1 or 0) - (I.up and 1 or 0)
  local change = (I.next and 1 or 0) - (I.prev and 1 or 0)
  if dev == 'wheel' then d, change = d + change, 0 end -- kierownica ma tylko dwa przyciski wyboru
  if d ~= 0 then
    M.sel = (M.sel - 1 + d) % #M.rows + 1
    M.manualTill = now + 3
  end
  if M.sel < M.top then M.top = M.sel elseif M.sel >= M.top + MENU_ROWS then M.top = M.sel - MENU_ROWS + 1 end
  if change ~= 0 and not M.help then
    if M.lane and M.rows[M.sel].start and dev == 'pad' then startMenu(); return end -- pad w czasie jazdy: sam krzyżak
    changeRow(M.rows[M.sel], change)
  end
  local go = I.tape and not M.tapeWas and not M.help
  M.tapeWas = I.tape
  if go and select(2, rowText(M.rows[1])) then startMenu(); return end -- T albo X zatwierdza z każdego miejsca listy
  if M.release then
    if not I.act then M.release = false end
  elseif I.press and M.onGo and dev == 'mouse' then
    if select(2, rowText(M.rows[1])) then startMenu(); return end
  elseif I.press then
    local r = M.rows[M.sel]
    if r.take then
      N.asking = { host = M.help, g = r.take, till = now + 4, next = 0 }
      M = nil
      return
    end
    if r.start then
      startMenu()
      return
    end
    if r.game then U.openGame(); return end
    changeRow(r, 1, true)
  end
  if I.quit then
    if M.lane then startMenu(); return end
    if M.edit then R.quitHeld, R.needRelease = true, true
    elseif not M.help then dismissed = true end
    M = nil
  end
end

function W.lane() -- wjazd do alei serwisowej: listę można ułożyć, zanim auto stanie w boksie
  if not my.isInPitlane then W.inLane, W.coming, W.saved, W.arrived = false, false, nil, false; return false end
  if not W.inLane then W.inLane, W.coming, W.laneAt = true, my.speedKmh > 5, now end
  if my.isInPit and my.speedKmh < 2 then
    if W.coming then W.arrived, W.asked = true, W.asked or W.wish() end -- wybór z okna gry, zanim je schowamy
    W.coming = false
  end
  return W.coming and cfg.LANE_LIST ~= 0 and not R and not N.work and not N.asking and not my.isInPit and not sim.isReplayActive
end

-------------------------------------------------------------------------------
-- 8. Śledzenie uszkodzeń i skutki na torze
-------------------------------------------------------------------------------

-- Awarie: skąd się biorą, co robią na torze i jak się je znajduje --------------------------------------

function Q.field(car, name, def) -- starsze wersje CSP nie mają wszystkich pól
  local ok, v = pcall(function() return car[name] end)
  if ok and v ~= nil then return v end
  return def
end

function Q.call(name, ...) -- funkcja gry, której może nie być albo którą serwer blokuje
  local f = physics[name] or ac[name]
  if not f or Q.no and Q.no[name] then return end
  local ok, err = pcall(f, ...)
  if not ok then Q.no = Q.no or {}; Q.no[name] = true; log(name .. ' failed: ' .. tostring(err)) end
end

function Q.can(id) -- administrator pozwala i to auto ma taką część
  if not cfg.on[id] or L.FAULT[id].game then return false end
  if id == 'turbo' then return Q.field(my, 'turboCount', 0) > 0 end
  if id == 'drs' then return Q.field(my, 'drsPresent', false) == true end
  if id == 'wipers' and my.isOpenWheeler then return false end
  return not D.fault[id]
end

function Q.rnd() return math.random() end

function Q.add(id, wheel, kind, r)
  local f = L.FAULT[id]
  local sure = f.open or cfg.DIAGNOSTICS == 'EASY'
  if wheel then
    if D.wheel[wheel][id] then return end
    D.wheel[wheel][id] = true
    if sure then D.wknown[wheel][id] = true end
  else
    if D.fault[id] then return end
    D.fault[id] = true
    D.cond[id], D.seen[id] = nil, nil
    if id == 'gearbox' then Q.boxNew(kind, r) end
    if sure then D.known[id] = true end
  end
  dismissed = false
  log('fault: ' .. id .. (wheel and ' ' .. wheel or ''))
end

function Q.secs(id)
  Q.times = Q.times or {}
  if not Q.times[id] then Q.times[id] = L.repairSecs(id, cfg) end
  return Q.times[id]
end

function Q.room() -- ile sekund napraw mogą jeszcze dołożyć uderzenia
  local left = cfg.FAULT_MAX_SECS
  for id in pairs(D.fault) do left = left - Q.secs(id) end
  for i = 0, 3 do for id in pairs(D.wheel[i]) do left = left - Q.secs(id) end end
  return left
end

function Q.hit(ev)
  local function can(id, wheel) return Q.can(id) and not (wheel and D.wheel[wheel][id]) end
  if cfg.FAULT_FAIR == 'OFF' then return L.hitFaults(ev, can, cfg.FAULT_CHANCE, Q.rnd) end
  return L.fairHit(ev, can, cfg.FAULT_CHANCE, Q.rnd, Q.secs, Q.room())
end

local function spread(list) for _, x in ipairs(list) do if L.faultCount(D) < 7 then Q.add(x[1], x[2]) end end end

-- Uderzenie trwa kilka klatek, więc oceniamy je dopiero, gdy uszkodzenie przestanie rosnąć
function Q.crash()
  for i = 0, 3 do
    for key, v in pairs({ body = my.damage[i] - (i == 1 and D.wingKeeps or 0), susp = my.suspensionDamage[i] }) do
      local base, min = Q.base[key], key == 'body' and 8 or 0.03
      local g = Q.grew[key .. i]
      if v < base[i] - min then base[i] = v end
      if v > base[i] + min and (not g or v > g.v + min * 0.2) then Q.grew[key .. i] = { v = v, at = now }
      elseif g and now - g.at > 0.4 then
        Q.grew[key .. i] = nil
        local rise = g.v - base[i]
        base[i] = g.v
        if cfg.byHits then
          if key == 'body' then spread(Q.hit({ zone = i, hit = math.max(rise, g.v * 0.7) }))
          else
            local was = L.badArm(D, cfg, i) and D.susp[i] - rise >= cfg.SUSP_MIN
            spread(Q.hit({ wheel = i, bend = rise }))
            if D.wheel[i].rod and rise < 0.25 and not was then D.straight[i] = true end -- słabsze uderzenie: tylko drążek
          end
        end
        if key == 'body' and not cfg.on.bumper then Q.call('setCarBodyDamage', 0, vec4(0, D.wingKeeps, 0, 0)) end
        if key == 'susp' and not cfg.on.arm then Q.call('setSuspensionDamage', 0, i, 0) end
      end
    end
  end
  if (Q.worn or 0) > (cfg.FAULT_FAIR == 'OFF' and 60 or 100) then
    if cfg.byHits then spread(Q.hit({ engine = Q.worn })) end
    Q.worn = 0
  end
end

-- Skrzynia biegów -----------------------------------------------------------------------------------------

function Q.topGear() return math.max(4, math.min(10, Q.field(my, 'gearCount', 6))) end

function Q.boxNew(kind, r)
  if not kind then
    local list = {}
    for _, b in ipairs(L.BOX) do if cfg.on[b[1]] then list[#list + 1] = b[1] end end
    kind = list[math.min(#list, 1 + math.floor(Q.rnd() * #list))] or 'stuck'
  end
  local top = Q.topGear()
  D.box = { kind = kind, shifts = 0, gear = kind ~= 'stuck' and math.min(top - 1, 2 + math.floor((r or Q.rnd()) * (top - 2))) or nil, last = Q.field(my, 'gear', 0) }
end

function Q.boxName()
  local b = D.box
  if not b then return partName('gearbox') end
  if b.kind == 'stuck' then return b.gear and T('b_stuck2', b.gear) or T('b_stuck') end
  return T('b_' .. b.kind, b.gear)
end

function Q.lever() -- drążek H? wtedy bieg wybiera sama ręka kierowcy i skrypt tylko wyrzuca na luz
  if Q.hLever == nil then
    local ok, v = pcall(function() return ac.INIConfig.controlsConfig():get('SHIFTER', 'ACTIVE', 0) end)
    Q.hLever = ok and tonumber(v) == 1 or false
  end
  return Q.hLever
end

function Q.neutral() if Q.lever() then Q.call('lockUserGearboxFor', 0.35, true) end end -- wyrzuca na luz tylko drążek H, bez unieważniania okrążenia
function Q.grind(vol) S.play('strip', my.position, vol or 0.9) end

function Q.gears(gas, speed)
  local b, gear = D.box, Q.field(my, 'gear', 0)
  if not b or not D.fault.gearbox then return end
  local shifted = gear ~= b.last
  if shifted and gear > 0 and speed > 5 then b.shifts = b.shifts + 1 end
  if b.kind == 'stuck' then
    if b.gear then
      -- trzyma tylko na zaciętym biegu: gdy gra wrzuci luz (np. po teleporcie), kierowca może znów ruszyć
      if gear == b.gear then Q.call('lockUserGearboxFor', 0.3) elseif gear > 0 then b.gear = gear end
    elseif shifted and gear > 0 and speed > 15 then
      if b.shifts > 0 and b.shifts <= 3 then Q.grind(0.6); Q.call('lockUserGearboxFor', 0.5) end
      if b.shifts == 1 then say(T('boxGrind'), 5, YELLOW) end
      if Q.rnd() < L.boxChance('stuck', b.shifts) then
        b.gear = gear
        Q.call('lockUserGearboxFor', 0.3)
        Q.grind()
        say(T('boxStuck', gear), 6, RED)
        log('gearbox stuck in ' .. gear)
      end
    end
  elseif b.kind == 'nogear' then
    if gear ~= b.gear then b.dead = nil
    elseif shifted and Q.rnd() < L.boxChance('nogear', b.shifts) then
      b.dead = now
      Q.grind()
      say(T('boxNo', gear), 3, RED)
      Q.neutral()
    end
    if b.dead and gear == b.gear then Q.cut(0.12) end -- w sekwencyjnej bieg zostaje, ale nie ciągnie: trzeba go ominąć
  else
    if gear == b.gear and gas > 0.5 and speed > 20 then
      b.wait = b.wait or now + math.max(1.2, 5 - 0.35 * b.shifts) * (0.6 + 0.8 * Q.rnd())
      if now > b.wait then
        b.wait, b.shifts = nil, b.shifts + 1
        b.out = now
        Q.grind(0.7)
        say(T('boxPop', gear), 2.5, RED)
        Q.neutral()
      end
    elseif gear ~= b.gear then b.wait = nil end
    if b.out then
      -- w sekwencyjnej bieg wraca po chwili sam, do tego czasu auto nie ma napędu
      if gear == b.gear and now - b.out < 0.8 then Q.cut(0.12) end
      if now - b.out > 0.8 then b.out = nil end
    end
  end
  b.last = gear
end

-- Awarie same z siebie: wspólny plan, więc każdy ma ich tyle samo i równie ciężkie
function Q.newPlan(seed, born)
  Q.seed, Q.born = seed, born
  local last
  pcall(function() local x = ac.getSession(sim.currentSessionIndex); if x and x.laps and x.laps > 0 then last = x.laps end end)
  Q.plan = L.schedule(seed, cfg, 60, last)
  local at = Q.progress()
  Q.turn = 1
  while Q.plan[Q.turn] and Q.plan[Q.turn].at < at - 1 do Q.turn = Q.turn + 1 end -- kto wrócił na serwer, nie dostaje zaległych naraz
  log(string.format('fault plan %d: %d faults, next no. %d', seed, #Q.plan, Q.turn))
end

function Q.session() return math.max(0, math.min(100, Q.field(sim, 'currentSessionIndex', 0))) end

function Q.progress() -- przejechane okrążenia z częścią albo minuty jazdy; drugi wynik: czy można teraz porównywać
  if cfg.FAULT_MINUTES > 0 then return (Q.driven or 0) / 60, true end
  local part = Q.field(my, 'splinePosition', 0)
  return Q.field(my, 'lapCount', 0) + part, part > 0.04 and part < 0.96 -- przy linii mety licznik i pozycja zmieniają się nie w tej samej klatce
end

function Q.random(dt) -- awarie same z siebie: tylko podczas jazdy
  if not cfg.byLuck then return end
  Q.age = (Q.age or 0) + dt
  if not Q.plan then
    if cfg.FAULT_FAIR == 'OFF' or not N.sendPlan then Q.newPlan(math.floor(Q.rnd() * 2147483000), os.time())
    else
      local first = true
      for i, c in ipairs(N.others()) do if c.sessionID < my.sessionID then first = false end end
      -- plan tworzy gracz o najniższym numerze, a pozostali na niego czekają
      if Q.age > (first and 6 or 20) then Q.newPlan(math.floor(Q.rnd() * 2147483000), os.time()); Q.planAt = 0 end
    end
    return
  end
  if cfg.FAULT_FAIR ~= 'OFF' and N.sendPlan and now > (Q.planAt or 0) then
    Q.planAt = now + 12
    local first = true
    for _, c in ipairs(N.others()) do if c.sessionID < my.sessionID then first = false end end
    if first or Q.answer then Q.answer = nil; N.sendPlan({ seed = Q.seed, born = Q.born, session = Q.session() }) end
  end
  if my.speedKmh > 5 and not my.isInPitlane then Q.driven = (Q.driven or 0) + dt end
  if my.speedKmh < 40 or my.isInPitlane then return end
  local x, at, sure = Q.plan[Q.turn], Q.progress()
  if not x or not sure or at < x.at then return end
  Q.turn = Q.turn + 1
  local id, wheel = x.id, x.wheel
  if cfg.FAULT_FAIR ~= 'SAME' then
    id = cfg.FAULT_FAIR == 'OFF' and id or L.similar(x.id, Q.can, Q.secs, Q.rnd())
    wheel = L.FAULT[id].at == 'wheel' and math.min(3, math.floor(Q.rnd() * 4)) or nil
  end
  if D.fault[id] then return end
  Q.add(id, wheel, cfg.FAULT_FAIR == 'SAME' and x.kind or nil, x.r)
end

-- Nazwy znanych usterek i objawy nieznanych
function Q.list(t, onlySigns)
  local said = {}
  local function one(id, known, wheel)
    local text = known and not onlySigns and (id == 'gearbox' and Q.boxName() or partName(id)) .. (wheel and ' (' .. T('w' .. wheel) .. ')' or '') or T('q_' .. L.FAULT[id].sign)
    if not said[text] then said[text] = true; t[#t + 1] = text end
  end
  for _, f in ipairs(L.FAULTS) do if D.fault[f.id] then one(f.id, D.known[f.id]) end end
  for i = 0, 3 do for _, f in ipairs(L.FAULTS) do if D.wheel[i][f.id] then one(f.id, D.wknown[i][f.id], i) end end end
  return t
end

-- Stan części w procentach: zepsuta 3-20%, dobra 60-97%
function Q.cond(key, bad)
  if not D.cond[key] then D.cond[key] = bad and 3 + math.floor(Q.rnd() * 17) or 60 + math.floor(Q.rnd() * 37) end
  return D.cond[key]
end

function Q.show(st) -- stara część w ręku: widać, ile z niej zostało
  local id = st.part or st.id:find('^rod') and 'rod' or 'brake'
  local bad, key = D.fault[id], id
  if not st.part then bad, key = D.wheel[st.idx][id], id .. st.idx end
  local v = Q.cond(key, bad)
  local text = T('cond', partName(id):gsub('^[%l\196\197\195][\128-\191]?', L.big), v)
  if v >= 30 and st.fix ~= id and not st.old and st.at == 'engine' then text = text .. ', ' .. T('editGood') end
  say(text, 6, v < 30 and RED or GREEN)
end

function Q.fixed(st)
  local id = st.fix
  if id == 'look' then return end
  if id == 'check' then
    local bad = D.fault[st.part] or false
    D.seen[st.part] = Q.cond(st.part, bad)
    if bad then D.known[st.part] = true end
    R.again = true
    say(T('cond', partName(st.part):gsub('^[%l\196\197\195][\128-\191]?', L.big), D.seen[st.part]), 4, bad and RED or GREEN)
    return
  end
  if id == 'oil' then D.oil = 1; return end
  if st.at == 'wheel' then
    local i = st.idx
    D.wheel[i][id], D.wknown[i][id], D.cond[id .. i] = nil, nil, 100
    if id == 'rod' and D.straight[i] then D.susp[i], D.straight[i], R.fix.susp[i] = 0, nil, true end
    return
  end
  if id == 'gearbox' then D.box = nil end
  if id == 'radiator' then D.heat = 0 end
  if id == 'alternator' then D.volts = 1 end
  if id == 'lights' or id == 'alternator' then Q.lightsBack = Q.dark; Q.dark = nil end
  if id == 'wipers' then Q.wipersOff = nil end
  if id == 'drs' then Q.call('allowCarDRS', 0, false) end
  D.fault[id], D.known[id], D.cond[id], D.seen[id] = nil, nil, 100, 100
end

function Q.scan() -- komputer pokazuje układ, nie część
  local t = {}
  D.sys = {}
  for id in pairs(D.fault) do local y = L.FAULT[id].sys; if y and not D.sys[y] then D.sys[y] = true; t[#t + 1] = T('y_' .. y) end end
  for y in pairs(D.sys) do -- w układzie jest tylko jedna część: od razu wiadomo
    local only, n = nil, 0
    for _, f in ipairs(L.FAULTS) do if f.sys == y and (D.fault[f.id] or Q.can(f.id)) then only, n = f.id, n + 1 end end
    if n == 1 and D.fault[only] then D.known[only] = true end
  end
  R.again = true
  say(#t > 0 and T('scanDone', table.concat(t, ', ')) or T('scanNone'), 6, #t > 0 and YELLOW or GREEN)
end

function Q.looked(n) -- oględziny koła numer n (dookoła auta)
  local i, t = ({ 0, 1, 3, 2 })[n], {}
  for _, f in ipairs(L.FAULTS) do if D.wheel[i][f.id] then D.wknown[i][f.id] = true; t[#t + 1] = partName(f.id) end end
  R.again = true
  local name = T('w' .. i):gsub('^[%l\196\197\195][\128-\191]?', L.big)
  say(#t > 0 and T('lookBad', name, table.concat(t, ', ')) or T('lookOk', name), 3, #t > 0 and RED or GREEN)
end

function Q.after(r) -- koniec naprawy: czy objaw zniknął
  local left = {}
  for id in pairs(D.fault) do if not D.known[id] then left[1] = id end end
  if r.again then N.reopen = now + 0.6; dismissed = false
  elseif left[1] then
    for _, st in ipairs(r.steps) do if st.fix and st.at == 'engine' and st.fix ~= 'oil' then r.still = true end end
  end
end

-- Zbieżność ------------------------------------------------------------------------------------------

function Q.tol() return L.level.stop and 0.8 or L.level.blind and 0.3 or L.level.pick and 0.4 or 0.6 end
function Q.toeStart(st)
  local v = D.toe[st.idx]
  if math.abs(v) < 1 then v = (Q.rnd() < 0.5 and -1 or 1) * (3 + Q.rnd() * 3.5) end -- nowy drążek jest skręcony na oko
  R.toe = v
end

function Q.title(st)
  local id = st.id
  if cw.isOpenWheeler and (id == 'hoodUp' or id == 'hoodDown') then return T(id .. 'O') end
  if st.back then
    if id == 'boltsOn' then return T('boltsBack') end
    local back = ({ partOn = 'partBack', rodIn = 'n_rod', discIn = 'n_brake', bearOn = 'n_bearing', armIn = 'arm', wingIn = 'wing', glassIn = 'glass' })[id]
    if back then return T('bayInOld', T(back)) end
  end
  if L.STEP_NO[id] and L.STEP_NO[id] >= L.STEP_NO.air then return U.title(st) end
  if not st.part or id == 'oil' or id == 'bayFill' then return T(id) end
  local name = partName(st.part)
  if id == 'underOff' or id == 'underOut' or id == 'underIn' or id == 'underOn' then id = 'bay' .. id:sub(6) end
  if st.old and id == 'bayIn' then id = 'bayInOld' end
  if st.part == 'filter' and (id == 'bayOff' or id == 'bayOn') then id = id == 'bayOff' and 'bayClip' or 'bayClipOn' end
  return T(id, name)
end

-- Lista prac: wiersze awarii ---------------------------------------------------------------------------

function Q.rows(plan, row, yesNo) -- na końcu wiersza: praca, do której należy
  if plan.scan then row(T('mScan'), { { true, T('doIt') }, { false, T('leave') } }, function() return plan.scan end, function(v) plan.scan = v end, 'effMotorPart') end
  if plan.look then row(T('mLook'), { { true, T('lookIt') }, { false, T('leave') } }, function() return plan.look end, function(v) plan.look = v end, 'effWheelPart') end
  local blind = false
  for id in pairs(D.fault) do if not D.known[id] and L.FAULT[id].at == 'engine' then blind = true end end
  for _, id in ipairs(L.BAY) do
    local f = L.FAULT[id]
    if f and not f.game and id ~= 'exhaust' then
      -- trudna diagnostyka: przy objawie można ruszyć każdą część, komputer zawęża do układu
      local guess = blind and not f.open and (D.fault[id] or Q.can(id)) and (cfg.DIAGNOSTICS == 'HARD' or cfg.DIAGNOSTICS == 'TOOL' and D.sys[f.sys])
      if D.known[id] or guess then
        local label = partName(id):gsub('^[%l\196\197\195][\128-\191]?', L.big)
        if D.seen[id] then label = T('mPart', label, D.seen[id]) end
        local v = { { 'new', T('fixIt') }, { false, T('leave') } }
        if not D.known[id] and not D.seen[id] then table.insert(v, 2, { 'check', T('check') }) end
        row(label, v, function() return plan.bay[id] or false end, function(x) plan.bay[id] = x or nil end, id == 'radiator' and 'effRadiator' or 'effMotorPart', 'engine0')
      end
    end
  end
  if D.oil < 0.98 or D.fault.sump then row(T('mOil'), { { 'new', T('pour') }, { false, T('leave') } }, function() return plan.bay.oil or false end, function(x) plan.bay.oil = x or nil end, 'effMotorPart', 'engine0') end
  for _, id in ipairs(L.UNDER) do
    if D.fault[id] then yesNo((id == 'gearbox' and Q.boxName() or partName(id)):gsub('^[%l\196\197\195][\128-\191]?', L.big), function() return plan.under[id] or false end, function(v) plan.under[id] = v or nil end, id == 'sump' and 'effSump' or id == 'exhaust' and 'effExhaust' or 'effGearbox', id == 'exhaust' and F.cfg().OPEN and 'engine0' or 'under') end
  end
  for k, id in ipairs(L.SMALL) do
    if D.fault[id] then yesNo(partName(id):gsub('^[%l\196\197\195][\128-\191]?', L.big), function() return plan.small[id] or false end, function(v) plan.small[id] = v or nil end, 'effSmall', 'small' .. k) end
  end
end

function Q.wheelRows(plan, i, row, yesNo)
  for _, id in ipairs(L.WHEELS) do
    if D.wheel[i][id] and D.wknown[i][id] then
      yesNo(partName(id):gsub('^[%l\196\197\195][\128-\191]?', L.big) .. ': ' .. T('w' .. i), function() return plan.on[i][id] or false end, function(v) plan.on[i][id] = v or nil end, id == 'rod' and 'effArm' or 'effWheelPart', 'wheel' .. i)
    end
  end
  if D.toe[i] ~= 0 and not plan.on[i].rod then
    plan.toe = plan.toe or {}
    plan.toe[i] = true
    row(T('mToe', T('w' .. i)), { { true, T('set') }, { false, T('leave') } }, function() return plan.toe[i] or false end, function(v) plan.toe[i] = v or nil end, 'effArm')
  end
end

-- Setup ręczny ----------------------------------------------------------------------------------------------
-- Skrypt z serwera widzi setup, ale nie może w nim nic zapisać. Dlatego wartość wybiera się w menu gry, a auto
-- nie wyjedzie z boksu, dopóki kierowca nie zrobi tej zmiany przy aucie albo jej nie cofnie.

function U.name(c)
  if c.what == 'GEAR' then return T('v_GEAR', c.gear) end
  if c.what then return T('v_' .. c.what) end
  local label = tostring(c.sp.label or '')
  return label ~= '' and label or c.name:lower():gsub('_', ' ')
end
function U.text(c) -- „ciśnienie 26 → 28 psi”, a gdy menu gry liczy w klikach: „zbieżność +2”
  if L.inClicks(c.sp) then return string.format('%s %+d', U.name(c), c.dir * c.n) end
  return U.name(c) .. ' ' .. L.tuneValue(c.sp, c.from, true) .. ' → ' .. L.tuneValue(c.sp, c.to)
end
function U.words(list, most)
  local t = {}
  for i, c in ipairs(list) do if i <= (most or 99) then t[i] = U.text(c) end end
  return table.concat(t, ', ') .. (#list > (most or 99) and ', ...' or '')
end
function U.place(p)
  if type(p) == 'number' then return T('w' .. p) end
  return T(({ under = 'under', front = 'z0', rear = 'z1', cabin = 'tuneCabin', laptop = 'tuneLaptop' })[p])
end
function U.title(st)
  local id = st.id
  if st.back then return T(id == 'springIn' and 'bayInOld' or id == 'setDo' and 'setBack' or id, st.part and partName(st.part) or T('v_SPRING')) end
  if id == 'setOff' or id == 'setOn' then return T(id, partName(st.part)) end
  if id == 'setDo' then
    local text = st.tune and (R and st.n > 1 and U.text(st.tune[math.min(#st.tune, R.sel)]) or U.words(st.tune, 2)) or partName(st.part)
    return T((st.part == 'arbF' or st.part == 'arbR') and 'setArb' or 'setDo', text)
  end
  if id == 'springIn' or id == 'flash' then return T(id, st.tune and U.words(st.tune, 2) or '') end
  if st.tune and (id == 'damp' or id == 'trim' or id == 'knob') then return U.words(st.tune):gsub('^[%l\196\197\195][\128-\191]?', L.big) .. '' end
  return T(id)
end

function U.read() -- wartości z menu gry: { nazwa = wartość }, lista
  if not ac.getSetupSpinners then return nil end
  local ok, list = pcall(ac.getSetupSpinners)
  if not ok or type(list) ~= 'table' or not list[1] then return nil end
  local v = {}
  for _, sp in ipairs(list) do v[sp.name] = tonumber(sp.value) end
  return v, list
end

function U.compare()
  local before = U.mark
  U.list = L.changes(U.ref, U.now, cfg.setupFree)
  U.n = #U.list
  local t = {}
  for i, c in ipairs(U.list) do t[i] = c.name .. '=' .. c.to end
  U.mark = table.concat(t, ';')
  if U.mark ~= before then
    U.secs = U.n > 0 and L.estimate(L.buildSteps(L.newDamage(), setmetatable({ NUTS = F.nuts[0] and F.nuts[0].n or cfg.NUTS, OPEN = false }, { __index = cfg }),
      { wheel = {}, arm = {}, zone = {}, under = {}, fuel = 0, setup = U.works() }, nil, nil, 0), cfg) or 0
    if U.n > 0 then log('setup to do by hand: ' .. U.mark) end
  end
end
function U.works() return L.byPlace(U.list) end

function U.editable() -- czy gra mówi, że setup można teraz edytować
  if not ac.isSetupAvailableToEdit then return false end
  local ok, v = pcall(ac.isSetupAvailableToEdit)
  return ok and v == true
end

function U.look(editing) -- editing: otwarte menu gry, więc zmienia kierowca
  local v, list = U.read()
  if not v then return end
  U.now = list
  if editing and not U.heard and (U.open and not U.loaded or U.free) then -- gra nie zgłosiła wczytania pliku: widać je po wielu wartościach naraz
    local n = 0
    for name, x in pairs(v) do if U.last[name] ~= nil and U.last[name] ~= x and not L.among(name, L.NOT_SETUP) then n = n + 1 end end
    if n > 3 then U.onFile('load', true) end
  end
  if U.open or U.visit then U.ref = v
  elseif now < (U.calm or 0) then -- nowa sesja: gra mogła sama przywrócić setup fabryczny
    local n = 0
    for name, x in pairs(v) do if U.last[name] ~= x and not L.among(name, L.NOT_SETUP) then n = n + 1 end end
    if n > 0 then U.ref = v; log('setup changed by the game at session start: ' .. n) end
    if n > 2 then U.free = true end
  elseif not editing then -- pokrętło w kokpicie: to nie jest praca przy aucie
    local open = U.editable()
    for name, x in pairs(v) do
      if U.ref[name] == nil then U.ref[name] = x
      elseif U.last[name] ~= nil and x ~= U.last[name] then
        local place = L.tuneOf(name).place
        local mine = open and place ~= 'cabin' and place ~= 'laptop' -- setup otwarty do edycji, chociaż gra nie zgłasza menu
        if (U.odd or 0) < 12 then U.odd = (U.odd or 0) + 1; log(string.format('setup changed outside the menu: %s %s -> %s, editable %s', name, tostring(U.last[name]), tostring(x), tostring(open))) end
        if not mine and U.ref[name] == U.last[name] then U.ref[name] = x end
      end
    end
  end
  U.last = v
  U.compare()
end

function U.session() -- numer sesji i chwila jej początku: po powrocie na serwer wiadomo, czy to ta sama
  return math.floor(Q.field(sim, 'currentSessionIndex', 0)), math.floor(os.time() - Q.field(sim, 'currentSessionTime', 0) / 1000)
end
function U.store()
  if U.open then return end
  local index, start = U.session()
  saved.tune = L.tuneSave(ac.getCarID(0), index, start, U.free, U.ref)
end
function U.restore()
  local index, start = U.session()
  local ref, free = L.tuneLoad(saved.tune, ac.getCarID(0), index, start)
  if not ref then return end
  U.open, U.free, U.ref, U.last = false, free, ref, U.read() or {}
  U.returned = true
  log('setup: same session, the car keeps its setup')
end
function U.reset() U.open, U.free, U.loaded, U.visit, U.told, U.ask, U.edit, U.ref, U.last = true, true, nil, nil, nil, nil, nil, {}, {}; saved.tune = ''; U.nextAt = 0; U.look(true) end

function U.onFile(op, guess) -- gra wczytała plik setupu
  if op ~= 'load' or not U.on then return end
  if not guess then U.heard = true end
  if U.open then U.loaded = true
  elseif U.free then U.free, U.visit = false, true end
  log((guess and 'many setup values changed at once, ' or 'setup file loaded, ') .. (U.open and 'before the first exit' or U.visit and 'free load used' or 'to be done by hand'))
end

function U.done(sets) -- praca przy aucie skończona
  for _, c in ipairs(sets) do U.ref[c.name] = c.to; log(string.format('setup done by hand: %s %s -> %s', c.name, tostring(c.from), tostring(c.to))) end
  U.compare()
  U.store()
end

function U.openGame()
  local ok, v = pcall(function() return ac.tryToOpenRaceMenu('setup') end)
  if ok and v then M, dismissed = nil, false
  else M.info = { T('tuneNoMenu'), YELLOW }; M.sel, M.release = 1, true; M.top = 1 end
end

function U.canEdit() -- przy zerwanej nakrętce lista poczeka
  if R.remote or G.menu or R.step.kind == 'wait' then return false end
  if R.step.id == 'nutsOn' then for _, t in ipairs(R.targets) do if t.torn or t.bad == 'strip' then return false end end end
  return true
end

function U.rows(plan, row)
  local all = plan.setup or {}
  for _, p in ipairs(L.PLACES) do
    local list = all[p]
    if list then
      local r = row(T('tuneRow', U.place(p)), { { true, #list == 1 and U.text(list[1]) or T('tuneN', #list) } }, function() return plan.setup and plan.setup[p] ~= nil or false end,
        function(v) plan.setup = plan.setup or {}; plan.setup[p] = v and list or nil end)
      r.must, r.detail = true, U.words(list)
    end
  end
end

-- Kręcenie: v = ile klików już jest, n = ile ma być; kierunek i nakrętkę blokującą wybiera się strzałkami
function U.start(st)
  local c = st.tune[1]
  local rate, tol = L.dialOf(c.n)
  R.dial = { v = 0, n = c.n, dir = c.dir, rate = rate, tol = tol, span = math.max(1.5, c.n * 0.4), c = c }
  if not L.level.blind then R.sel = c.dir > 0 and 2 or 1 end
end
function U.good() local d = R.dial; return math.abs(d.v - d.n) <= d.tol end
function U.turn(t, act, dt)
  local d, lock = R.dial, R.targets[3]
  local function hint() -- na trudnych poziomach kierowca wybiera sam
    if L.level.pick then return end
    R.sel = U.good() and lock and 3 or (d.v < d.n and d.dir or -d.dir) > 0 and 2 or 1
    R.manualTill = now + 3
  end
  if t == lock then
    if act and not U.good() then say(T('dialFirst'), 2, YELLOW); R.needRelease, R.started = true, false; hint(); return end
    R.started = act
    t.prog = act and t.prog + dt / 0.6 or 0
    if t.prog >= 1 then R.started = false; completeTarget(t) end
    return
  end
  if act then
    local was = d.v
    d.v = math.max(-d.span, math.min(d.n + d.span, was + (R.sel == 2 and 1 or -1) * d.dir * d.rate * dt))
    R.started, t.prog = true, (now * 0.6) % 1
    if L.level.stop and (was - d.n) * (d.v - d.n) <= 0 then d.v, act, R.needRelease = d.n, false, true end
  end
  if R.started and not act then
    R.started, t.prog = false, 0
    if U.good() then
      S.play('click', world(t.p), 0.7)
      if not lock then completeTarget(t); return end
      if not L.level.blind then say(T('dialGood'), 2, GREEN) end
    elseif not L.level.blind then say(T(d.v < d.n and 'dialMore' or 'dialLess'), 1.5, YELLOW) end
    hint()
  end
end
function U.click(t, act) -- pokrętło amortyzatora: naciśnięcie = jeden klik, przytrzymanie = kolejne
  if not act then R.started = false; return end
  if now < (R.clickAt or 0) then return end
  R.clickAt, R.started = now + 0.28, true
  t.count = (t.count or 0) + 1
  t.prog = t.count / R.step.clicks
  S.play('click', world(t.p), 0.6)
  if t.count >= R.step.clicks then R.started = false; completeTarget(t) end
end

function U.prompt(kind, t)
  if kind == 'clicks' then return T('clickNow', math.min(R.step.clicks, (t.count or 0) + 1), R.step.clicks), WHITE end
  if R.sel == 3 then return T('toeHold', T('toe3')), U.good() and GREEN or WHITE end
  return T('toeHold', T(R.step.id .. R.sel)), R.started and U.good() and GREEN or WHITE
end
function U.grid() -- pola startowe: menu setupu działa aż do startu, a pracy przy aucie nie ma tam gdzie zrobić
  if sim.raceSessionType ~= ac.SessionType.Race or my.isInPitlane or my.isInPit then U.onGrid = nil; return end
  if Q.field(sim, 'timeToSessionStart', -1) > 0 or Q.field(sim, 'currentSessionTime', 1) < 0 then
    U.onGrid = true
    if U.n > 0 and not G.menu and now > (U.warnAt or 0) then U.warnAt = now + 7; say(T('tuneGrid'), 5, RED) end
  elseif U.onGrid then
    U.onGrid = nil
    if U.n > 0 then
      log('setup changed on the grid: start from the pits')
      pcall(function() physics.teleportCarTo(0, ac.SpawnSet.Pits, true) end)
      U.ask, U.warnAt = true, nil
      say(T('tunePit'), 10, RED)
    end
  end
end

function U.update()
  U.on = cfg.MANUAL_SETUP ~= 0 and not sim.fixedSetup and ac.getSetupSpinners ~= nil
  if not U.on then U.n = 0; return end
  U.from = U.from or now
  if not U.ready then
    if now < U.from + 1 then return end -- chwila, aż gra poda czas sesji
    U.ready = true
    U.restore()
  end
  local menu = sim.isInMainMenu or false
  if menu then U.menuTill = now + 1.2 end -- gra zapisuje ostatnie zmiany chwilę po zamknięciu menu
  local editing = now < (U.menuTill or 0)
  local closed = U.was and not editing
  if editing and not U.was then U.look(false); U.nextAt = 0 end -- stan sprzed otwarcia menu
  if editing ~= (U.was or false) and (U.menus or 0) < 8 then U.menus = (U.menus or 0) + 1; log('game menu ' .. (editing and 'open' or 'closed') .. ', setup editable ' .. tostring(U.editable()) .. ', changes ' .. tostring(U.n or 0)) end
  U.was = editing
  if closed or now >= (U.nextAt or 0) then
    U.nextAt = now + (editing and 0.25 or my.isInPitlane and 0.5 or 2)
    U.look(editing or closed)
  end
  if M and M.mark and M.mark ~= U.mark and not editing then U.refresh() end
  if U.sess and now > (U.calm or 0) then U.sess = nil; U.store() end
  if closed then
    if U.visit then U.visit = nil; U.store(); say(T('tuneUsed'), 7, YELLOW)
    elseif U.open and not U.told then U.told = true; say(T('tuneFree'), 9, YELLOW) end
    if R and not R.remote then U.edit = not L.samePlan(N.leftPlan().setup, U.works())
    elseif U.n > 0 then U.ask = true; dismissed = false end
    U.asked = U.mark
  elseif not editing and U.n > 0 and U.returned then U.returned, U.asked, U.ask = nil, U.mark, true; say(T('tuneBack'), 9, YELLOW)
  elseif not editing and U.n > 0 and U.asked ~= U.mark and my.isInPit and not R and not M then U.asked = U.mark; U.ask = true; dismissed = false end
  if U.open and not menu and not my.isInPit and my.speedKmh > 8 and next(U.ref) then
    U.open, U.free = false, not U.loaded
    U.store()
    log('setup closed, loaded from a file: ' .. tostring(U.loaded or false))
    say(T(U.free and 'tuneShutFree' or 'tuneShut'), 6, YELLOW)
  end
  U.grid()
  if U.n > 0 and my.isInPit and not menu and not R and not M then -- stoi, dopóki zmiana nie jest zrobiona albo cofnięta
    physics.lockUserControlsFor(0.5)
    physics.forceUserBrakesFor(0.5, 1)
  end
end

-- Skutki na torze ---------------------------------------------------------------------------------------

function Q.flags() -- co widzą i słyszą inni: 1 = głośny wydech, 2 = cieknie olej
  return (D.fault.exhaust and 1 or 0) + (D.fault.sump and D.oil > 0.02 and 2 or 0)
end

-- Zanik mocy ogranicznikiem dolotu: przejęcie pedału gazu unieważniałoby okrążenie
function Q.cut(secs)
  if now > (Q.cutTill or 0) then Q.cutAt, Q.power = now, Q.field(my, 'drivetrainPower', nil) end
  Q.cutTill = math.max(Q.cutTill or 0, now + secs)
end

function Q.weaken(share) -- strata mocy: 0-0.8
  share = cfg.EFFECTS ~= 0 and math.min(0.8, share) or 0
  if cfg.EFFECTS ~= 0 and now < (Q.cutTill or 0) then
    share = 1
    if Q.cutAt and now - Q.cutAt > 0.06 and (Q.cutLog or 0) < 5 then -- do sprawdzenia w grze, jak mocno to działa
      log(string.format('power cut: %s -> %s, lap valid %s', tostring(Q.power), tostring(Q.field(my, 'drivetrainPower', nil)), tostring(Q.field(my, 'isLapValid', nil))))
      Q.cutAt, Q.cutLog = nil, (Q.cutLog or 0) + 1
    end
  end
  if math.abs(share - (Q.weak or 0)) > 0.01 or share == 0 and (Q.weak or 0) ~= 0 then Q.weak = share; Q.call('setCarRestrictor', 0, share * 400) end
end

function Q.drive(dt, steal) -- zwraca, o ile przesunąć kierownicę
  if cfg.EFFECTS == 0 then Q.weaken(0); return 0 end
  local f, loss, offset = D.fault, 0, 0
  local gas, speed = my.gas or 0, my.speedKmh
  local moving = math.min(1, speed / 60)
  if f.coil then loss = loss + 0.16 end
  if f.plugs then loss = loss + 0.08 end
  if (f.coil or f.plugs) and gas > 0.15 then -- przerywa: krótkie zaniki gazu w nierównych odstępach
    if now > (Q.nextCut or 0) then
      local hard = f.coil and 1 or 0.5
      Q.cut(0.05 + 0.09 * Q.rnd() * (0.5 + hard))
      Q.nextCut = now + (f.coil and 0.22 or 0.5) + Q.rnd() * (f.coil and 0.7 or 1.3)
    end
  end
  if f.filter then loss = loss + 0.09 end
  if f.turbo then loss = loss + 0.3 end
  if f.exhaust then loss = loss + 0.06 end
  if f.pump then -- na pełnym gazie brakuje paliwa
    Q.full = gas > 0.85 and (Q.full or 0) + dt or 0
    if Q.full > 1.3 then Q.cut(0.3); Q.full = 0.7 end
  end
  if D.heat > 15 then loss = loss + 0.35 * math.min(1, (D.heat - 15) / 30) end
  if D.oil < 0.3 then loss = loss + 0.3 * (1 - D.oil / 0.3) end
  if f.alternator and D.volts < 0.25 and gas > 0.15 and now > (Q.nextVolt or 0) then Q.cut(0.12); Q.nextVolt = now + 0.4 + Q.rnd() end
  if f.gearbox then Q.gears(gas, speed) end
  Q.weaken(loss)
  for i = 0, 3 do
    local w, side = D.wheel[i], i % 2 == 0 and -1 or 1
    if w.rod then offset = offset + side * (i < 2 and 0.03 or 0.015) * moving
    elseif D.toe[i] ~= 0 then offset = offset + D.toe[i] / 6 * side * (i < 2 and 0.018 or 0.009) * moving end
    if w.brake and (my.brake or 0) > 0.08 then offset = offset - side * 0.03 * my.brake * moving; steal[i] = steal[i] + 0.2 * my.brake end
    if w.bearing then steal[i] = steal[i] + 0.07; offset = offset + math.sin(now * 23) * 0.0025 * math.min(1, speed / 120) end
    if w.puncture then
      if not my.isInPitlane then D.flat[i] = (D.flat[i] or 0) + dt * math.min(1, speed / 80) end
      steal[i] = steal[i] + 0.45 * math.min(1, (D.flat[i] or 0) / 240)
      offset = offset + side * 0.015 * math.min(1, (D.flat[i] or 0) / 240) * moving
      if (D.flat[i] or 0) > 260 and not my.wheels[i].isBlown then physics.blowTyres(0, i) end
    end
    if Q.film[i] > 0 and cfg.OIL_SLIP > 0 then steal[i] = steal[i] + cfg.OIL_SLIP / 100 * Q.film[i] end
  end
  return offset
end

function Q.wear(points) -- niszczy silnik, ale zostawia go na tyle całego, żeby dojechać do boksu
  local life = math.max(150, D.engine - points)
  if life < D.engine and cfg.EFFECTS ~= 0 then
    D.engine = life
    Q.wearAt = Q.wearAt or now
    if now - Q.wearAt > 1 then Q.wearAt = now; physics.setCarEngineLife(0, D.engine) end
  end
end

function Q.update(dt)
  local f, gas = D.fault, my.gas or 0
  local running = (Q.field(my, 'rpm', 0)) > 300
  if not R then
    Q.random(dt)
    if f.sump and running and D.oil > 0 then
      D.oil = math.max(0, D.oil - dt / (math.max(0.5, cfg.OIL_EMPTY_MIN) * 60) * (my.speedKmh > 5 and 1 or 0.4))
      if D.oil < 0.12 and not Q.dryTold then Q.dryTold = true; say(T('oilOut'), 6, RED) end
    end
    if D.oil < 0.12 and running then Q.wear(dt * 5) end
    if f.radiator then D.heat = math.max(0, math.min(60, D.heat + dt * (running and (0.12 + 0.3 * gas) or -0.4)))
    elseif D.heat > 0 then D.heat = math.max(0, D.heat - dt * 0.8) end
    if D.heat > 30 and running then
      Q.wear(dt * 4)
      if not Q.hotTold then Q.hotTold = true; say(T('hotNow'), 6, RED) end
    end
    if f.alternator and running then D.volts = math.max(0, D.volts - dt / 420) end
    -- światła, wycieraczki, DRS
    if (f.lights or f.alternator and D.volts < 0.35) and now > (Q.lampAt or 0) then
      Q.lampAt = now + 0.5
      if Q.field(my, 'headlightsActive', false) then Q.dark = true; Q.call('setHeadlights', false) end
    end
    if f.wipers and now > (Q.wipeAt or 0) then Q.wipeAt = now + 0.5; if Q.field(my, 'wiperMode', 0) ~= 0 then Q.call('setWiperMode', 0) end end
    if f.drs and now > (Q.drsAt or 0) then Q.drsAt = now + 2; Q.call('allowCarDRS', 0, true) end
    if Q.lightsBack then Q.lightsBack = nil; Q.call('setHeadlights', true) end
  end
  -- głośny wydech i huczące łożysko
  local function roar(key, car, on)
    if not on or not car then S.loop(key, nil); return end
    local rpm = Q.field(car, 'rpm', 1000)
    local k = math.max(0.1, math.min(1, rpm / math.max(3000, Q.field(car, 'rpmLimiter', 7000))))
    S.loop(key, rpm > 200 and 'exhaust' or nil, car.position, (0.7 + 1.3 * (car.gas or 0.5)) * (0.5 + k), 260, 0.55 + 1.15 * k)
  end
  roar('exh0', my, f.exhaust and not R)
  for i, p in pairs(N.peers) do local c = ac.getCar(i); roar('exh' .. i, c, L.bit(p.flags or 0, 1) and p.state ~= 1 and c) end
  for k in pairs(S.loops) do local i = tonumber(k:match('^exh(%d+)$')); if i and i > 0 and not N.peers[i] then S.loop(k, nil) end end
  local hum
  for i = 0, 3 do if D.wheel[i].bearing then hum = i end end
  local v = my.speedKmh
  S.loop('hum', hum and v > 15 and not R and 'hum' or nil, hum and my.wheels[hum].position or my.position, 0.2 + 0.8 * math.min(1, v / 160), 60, 0.5 + v / 160)
  Q.oil(dt)
end

-- Olej na torze: każdy gracz sam rysuje plamy za autem, które zgłasza wyciek ------------------------------

Q.CELL = 4
function Q.key(x, z) return math.floor(x / Q.CELL) * 65536 + math.floor(z / Q.CELL) end

function Q.drip(i, car)
  local w = car.wheels[0]
  local p = car.position
  local last = Q.last[i]
  if last and last.p:distance(p) < 2.2 and not (car.speedKmh and car.speedKmh < 3 and now - last.t > 8 and last.n < 3) then return end
  Q.last[i] = { p = vec3(p.x, p.y, p.z), t = now, n = last and last.p:distance(p) < 2.2 and last.n + 1 or 0 }
  local seed = math.abs(math.sin(p.x * 12.9898 + p.z * 78.233) * 43758.5453) % 1
  local y = w.position.y - (Q.field(w, 'tyreRadius', 0) > 0.1 and w.tyreRadius or 0.32)
  local s = { x = p.x + (seed - 0.5) * 0.5, y = y, z = p.z, r = 0.45 + 0.35 * seed, t = now, owner = i }
  Q.spots[#Q.spots + 1] = s
  local key = Q.key(s.x, s.z)
  Q.grid[key] = Q.grid[key] or {}
  table.insert(Q.grid[key], s)
  -- malowanie partiami, żeby stare dało się zmazać
  local c = Q.chunks[#Q.chunks]
  if not c or c.n >= 120 or now - c.t > 40 then
    c = { n = 0, t = now }
    if ac.TrackPaint then local ok, e = pcall(function() c.paint = ac.TrackPaint(); c.paint.bulgeFactor = 0; c.paint.ageFactor = 0.1 end); if not ok then log('oil paint failed: ' .. tostring(e)) end end
    Q.chunks[#Q.chunks + 1] = c
  end
  c.n, c.last = c.n + 1, now
  if c.paint then
    local ok, e = pcall(function()
      local dark = rgbm(0.012, 0.011, 0.01, 0.9)
      c.paint:circle(vec3(s.x, y, s.z), s.r, false, dark, 16)
      for k = 1, 3 do
        local a = seed * 20 + k * 2.1
        c.paint:circle(vec3(s.x + math.cos(a) * (s.r + 0.25), y, s.z + math.sin(a) * (s.r + 0.5 * k)), 0.07 + 0.05 * k * seed, false, dark, 10)
      end
    end)
    if not ok then c.paint = nil; log('oil paint failed: ' .. tostring(e)) end
  end
end

function Q.oil(dt)
  if Q.flags() >= 2 and (Q.field(my, 'rpm', 0)) > 300 then Q.drip(0, my) end
  for i, p in pairs(N.peers) do
    local c = L.bit(p.flags or 0, 2) and ac.getCar(i)
    if c and c.isConnected then Q.drip(i, c) end
  end
  if #Q.spots == 0 then return end
  local life = math.max(0.5, cfg.OIL_MINUTES) * 60
  while Q.spots[1] and (now - Q.spots[1].t > life or #Q.spots > 4000) do
    local s = table.remove(Q.spots, 1)
    local cell = Q.grid[Q.key(s.x, s.z)]
    for k, x in ipairs(cell or {}) do if x == s then table.remove(cell, k); break end end
    if cell and #cell == 0 then Q.grid[Q.key(s.x, s.z)] = nil end
  end
  while Q.chunks[1] and now - (Q.chunks[1].last or 0) > life do
    local c = table.remove(Q.chunks, 1)
    if c.paint then pcall(function() c.paint:release() end) end
  end
  -- moje koła na plamie
  local touch
  for i = 0, 3 do
    local q = my.wheels[i].position
    local best = 0
    if not my.isInPitlane then
      for dx = -1, 1 do for dz = -1, 1 do
        for _, s in ipairs(Q.grid[Q.key(q.x + dx * Q.CELL, q.z + dz * Q.CELL)] or {}) do
          if (s.owner ~= 0 or now - s.t > 6) and (s.x - q.x) ^ 2 + (s.z - q.z) ^ 2 < (s.r + 0.2) ^ 2 and math.abs(s.y - q.y) < 2 then best = math.max(best, 1 - 0.6 * (now - s.t) / life) end
        end
      end end
    end
    Q.film[i] = math.max(best, Q.film[i] - dt / 1.6) -- olej zostaje chwilę na oponie
    if best > 0 then touch = true end
  end
  if touch and cfg.OIL_SLIP > 0 and now > (Q.slipTold or 0) and my.speedKmh > 30 then Q.slipTold = now + 25; say(T('oilSlip'), 2.5, RED) end
  if cfg.OIL_WARNING ~= 0 and now > (Q.lookAt or 0) and my.speedKmh > 40 and not my.isInPitlane then
    Q.lookAt = now + 0.5
    if now > (Q.warned or 0) then
      local look = my.bodyTransform:transformVector(vec3(0, 0, 1))
      for k = #Q.spots, 1, -1 do
        local s = Q.spots[k]
        local dx, dz = s.x - my.position.x, s.z - my.position.z
        local far = math.sqrt(dx * dx + dz * dz)
        if s.owner ~= 0 and far < 160 and far > 5 and (dx * look.x + dz * look.z) / far > 0.8 then
          Q.warned = now + 45
          say(T('oilAhead', ac.getDriverName(s.owner) or '?'), 5, YELLOW)
          break
        end
      end
    end
  end
end

function Q.reset()
  for i = 0, 3 do Q.base.body[i], Q.base.susp[i], Q.film[i] = my.damage[i] or 0, my.suspensionDamage[i] or 0, 0 end
  Q.plan, Q.age, Q.driven, Q.planAt, Q.answer = nil, 0, 0, nil, nil
  Q.grew, Q.worn, Q.dryTold, Q.hotTold, N.reopen = {}, 0, nil, nil, nil
  Q.weaken(0)
  if Q.drsAt then Q.drsAt = nil; Q.call('allowCarDRS', 0, false) end
end

function Q.release()
  Q.weaken(0)
  for _, c in ipairs(Q.chunks) do if c.paint then pcall(function() c.paint:release() end) end end
  Q.chunks, Q.spots, Q.grid = {}, {}, {}
end

local function damageList(withLoose)
  local n, t = L.needs(D, cfg, nil), {}
  for i = 0, 3 do
    if D.lost[i] then t[#t + 1] = T('wheel') .. ' (' .. T('w' .. i) .. ')' end
    if L.badArm(D, cfg, i) then t[#t + 1] = T('arm') .. ' (' .. T('w' .. i) .. ')' end
  end
  for _, z in ipairs(n.zones) do t[#t + 1] = T('z' .. z) end
  if D.wing then t[#t + 1] = T('wing') end
  if D.glass then t[#t + 1] = T('glass') end
  if n.engine then t[#t + 1] = T('zengine') end
  Q.list(t)
  for i = 0, 3 do if withLoose and risk[i] > 0 then t[#t + 1] = T('looseWheel') .. ' (' .. T('w' .. i) .. ')' end end
  return table.concat(t, ', '), #t
end

local knownCount, crashAt = 0, nil
local function trackDamage()
  if now < graceUntil or R then return end -- w trakcie naprawy gra ma jeszcze stare uszkodzenia
  local reapply = false
  Q.crash()
  for i = 0, 3 do
    local b, s = my.damage[i], my.suspensionDamage[i]
    if not cfg.on.bumper then b = 0 end
    if not cfg.on.arm then s = 0 end
    if i == 1 then b = b - D.wingKeeps end
    if b > D.body[i] then D.body[i] = b elseif b < D.body[i] - 1 then reapply = true end
    if s > D.susp[i] then D.susp[i] = s end
  end
  if cfg.on.wing and D.body[1] >= cfg.WING_MIN and not D.wing and not D.noWing and not (my.speedKmh > 5) then
    if hasPart('wing') then D.wing = true else D.noWing = true end -- szukanie części tylko na postoju
  end
  if my.engineLifeLeft < D.engine then Q.worn = (Q.worn or 0) + D.engine - my.engineLifeLeft; D.engine = my.engineLifeLeft end
  if reapply then
    if cfg.BLOCK_AUTO_REPAIR ~= 0 then
      if now - lastReapply > 1 then lastReapply = now; writeBody() end
    else
      for i = 0, 3 do D.body[i] = my.damage[i]; D.susp[i] = my.suspensionDamage[i] end
      D.wingKeeps = 0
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
  local steal = { [0] = 0, 0, 0, 0 }
  for id in pairs(hidden) do setPart(id, false) end -- odpadnięte koło zostaje ukryte
  for i = 0, 3 do
    -- gra naprawiła zawieszenie bez udziału kierowcy: skrypt udaje krzywy wahacz
    if cfg.BLOCK_AUTO_REPAIR ~= 0 and D.susp[i] >= cfg.SUSP_MIN and my.suspensionDamage[i] < D.susp[i] * 0.5 then
      offset = offset + (i % 2 == 0 and -1 or 1) * 0.03 * math.min(1, D.susp[i] * 2)
    end
    if risk[i] > 0 and not my.isInPitlane then riskM[i] = riskM[i] + my.speedMs * dt end
    if risk[i] > 0 and cfg.EFFECTS ~= 0 then
      -- luźne koło: z każdym metrem mocniej ściąga i dłużej hamuje
      local k = L.looseness(risk[i], riskM[i])
      offset = offset + (i % 2 == 0 and -1 or 1) * 0.02 * k * math.min(1, my.speedKmh / 60)
      steal[i] = 0.18 * k
    end
    if risk[i] > 0 and riskM[i] > 300 then
      offset = offset + math.sin(now * 38) * 0.006 * math.min(3, risk[i]) * math.min(1, my.speedKmh / 100)
      if not risk.told then risk.told = true; say(T('wobble'), 5, RED) end
      if risk[i] > 1 and cfg.WHEEL_LOSS ~= 0 and riskM[i] > cfg.WHEEL_LOSS_M and my.speedKmh > 60 then
        risk[i], D.lost[i] = 0, true
        setPart(i, false)
        physics.blowTyres(0, i)
        say(T('lost'), 6, RED)
        dismissed = false
      end
    end
  end
  offset = offset + Q.drive(dt, steal)
  for i = 0, 3 do
    if D.lost[i] then steal[i] = 0.85
    elseif i > 1 and D.wing and cfg.EFFECTS ~= 0 then steal[i] = steal[i] + 0.15 * math.min(1, (my.speedKmh / 200) ^ 2) end -- krzywy spojler
    setGrip(i, math.min(0.95, steal[i]))
  end
  if offset ~= 0 or steering then
    physics.offsetUserSteering(offset, false)
    steering = offset ~= 0
  end
end

local function clearAll()
  stopRepair(false)
  for i = 0, 3 do
    if D.lost[i] then D.lost[i] = false; setPart(i, true) end
    setGrip(i, 0)
    risk[i], strip[i], riskM[i] = 0, 0, 0
  end
  risk.told = nil
  if D.glass then showCrack(false) end
  M, glass.fixed = nil, nil
  D = L.newDamage()
  Q.reset()
  knownCount, crashAt, dismissed = 0, nil, false
  graceUntil = now + 2
end

-------------------------------------------------------------------------------
-- 9. Panel z podpowiedzią (ekran i VR rysują to samo)
-------------------------------------------------------------------------------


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
  local kind = F.kind(t)
  if R.needRelease and I.act and kind ~= 'pump' and kind ~= 'wait' then return T('letGo'), WHITE end
  if kind == 'pump' and t.count == N.pumps(R.step) then return T('jackUp') .. '...', GREEN end
  if kind == 'wait' then
    local m = R.mates[R.step.watch]
    return m and T('wait', m.name, N.jobName(R.groups[R.step.watch])) or '...', WHITE
  end
  if kind == 'fuel' then return T('fuelHold'), WHITE end
  if kind == 'oil' then return T('oilHold'), WHITE end
  if kind == 'dial' or kind == 'clicks' then return U.prompt(kind, t) end
  if kind == 'toe' then return T('toeHold', T('toe' .. R.sel)), R.sel == 3 and math.abs(R.toe) <= Q.tol() and GREEN or WHITE end
  if R.step.glue and kind == 'torque' and not t.done then
    if R.started and t.nm and t.nm >= L.NM_OK then return T('glueLet'), t.nm <= L.NM_OVER and GREEN or RED end
    return T('glue'), WHITE
  end
  if t.done then return T('pickNext'), YELLOW end
  if kind == 'torque' and L.level.blind then
    if R.started and t.nm then return string.format('%d Nm', L.nm(t.nm)), WHITE end
    return T('torqueBlind', L.nm(L.NM_OK), L.nm(L.NM_OVER)), WHITE
  end
  if kind == 'torque' and not R.started and not L.level.blind and N.besideNut(R.sel) then return T('besideNut'), YELLOW end
  if kind == 'torque' and R.started and t.nm and t.nm >= L.NM_OK then
    return T('release'), t.nm <= L.NM_OVER and GREEN or RED
  end
  return T(kind), WHITE
end

local canOpen
local function drawMenu(o, k)
  ui.drawRectFilled(o, vec2(o.x + PW * k, o.y + MH * k), rgbm(0.06, 0.07, 0.08, 0.92), 8 * k)
  put(M.help and T('helpTitle', ac.getDriverName(M.help) or '?') or M.edit and T('editTitle') or M.lane and T('laneTitle') or T('menu') .. ' · ' .. T('l' .. cfg.DIFFICULTY), 24, 24, 14, WHITE, k, o)
  local count = M.sel .. '/' .. #M.rows
  put(count, 20, PW - 24 - ui.measureDWriteText(count, 20 * k).x / k, 17, GREY, k, o)
  for n = 0, MENU_ROWS - 1 do
    local i = M.top + n
    local r = M.rows[i]
    if r then
      local y, sel = ROW_Y + n * ROW_H, i == M.sel
      if sel then bar(16, y, PW - 32, ROW_H - 4, rgbm(1, 0.82, 0.12, 0.22), k, o) end
      put(r.label, 22, 28, y + 2, sel and YELLOW or r.start and WHITE or rgbm(0.88, 0.9, 0.92, 1), k, o)
      local text, on = rowText(r)
      if sel and not (r.start or r.take or r.must or r.game) then text = '<  ' .. text .. '  >' end
      local size = 22
      local w = ui.measureDWriteText(text, size * k).x / k
      local room = r.start and 520 or 290
      if w > room then size = size * room / w; w = room end
      put(text, size, PW - 28 - w, y + 2, on and GREEN or GREY, k, o)
      if r.time and r.time > 0.5 then
        local time = L.fmtTime(r.time)
        put(time, 18, 420 - ui.measureDWriteText(time, 18 * k).x / k, y + 5, on and WHITE or GREY, k, o)
      end
    end
  end
  if #M.rows > MENU_ROWS then -- pasek przewijania
    local h = MENU_ROWS * ROW_H - 4
    bar(PW - 10, ROW_Y, 4, h, rgbm(1, 1, 1, 0.15), k, o)
    bar(PW - 10, ROW_Y + h * (M.top - 1) / #M.rows, 4, h * MENU_ROWS / #M.rows, GREY, k, o)
  end
  local cur = M.rows[M.sel]
  if cur.effect and cur.values and not cur.get() then put(T(cur.effect), 18, 28, ROW_Y + MENU_ROWS * ROW_H + 6, YELLOW, k, o) end
  local info = cur.warn and now < cur.warn and { T('tuneMust'), YELLOW } or cur.detail and { cur.detail, WHITE } or M.info
  if info and not (cur.effect and cur.values and not cur.get()) then put(info[1], math.min(18, 18 * 700 / math.max(1, ui.measureDWriteText(info[1], 18 * k).x / k)), 28, ROW_Y + MENU_ROWS * ROW_H + 6, info[2], k, o) end
  local hint = dev == 'vr' and 'menuVR' or dev == 'mouse' and (#M.rows > MENU_ROWS and 'menuRoll' or 'menuMouse') or dev == 'wheel' and 'menuWheel' or 'menuKeys'
  if M.help then hint = dev == 'vr' and 'menuTakeVR' or 'menuTake' end
  local text = T(hint)
  local y1, y2 = MH - 88, MH - 48
  local x = putKey(text, keyName('act'), fit(text, keyName('act'), 17, k), 24, y1, GREY, k, o)
  if dev == 'wheel' then putKey(T('move'):gsub(':.*', ''), keyName('move'), 17, x + 24, y1, GREY, k, o) end
  local kind = M.edit and 'edit' or M.lane and 'lane'
  -- drugi wiersz: zawsze widać, czym zatwierdzić
  if not M.help then
    local _, ready = rowText(M.rows[1])
    if dev == 'mouse' then
      bar(24, MH - 54, 320, 42, ready and (M.onGo and rgbm(0.2, 0.75, 0.38, 1) or rgbm(0.13, 0.55, 0.27, 1)) or rgbm(1, 1, 1, 0.1), k, o)
      local go = T(ready and (kind and kind .. 'Btn' or 'menuGoBtn') or 'menuNone')
      local size = math.min(22, 22 * 296 / math.max(1, ui.measureDWriteText(go, 22 * k).x / k))
      put(go, size, 24 + (320 - ui.measureDWriteText(go, size * k).x / k) / 2, y2, ready and WHITE or GREY, k, o)
    elseif not ready then put(T('menuNone'), 22, 24, y2, YELLOW, k, o)
    elseif M.lane and dev == 'pad' and I.steering() == 'X360' then put(T('laneStart') .. ': 1/' .. #M.rows .. ', D-pad →', 20, 24, y2, GREEN, k, o)
    elseif cur.start then putKey(T(kind and kind .. 'Go' or 'menuGo'), keyName('act'), 22, 24, y2, GREEN, k, o)
    elseif dev == 'kb' or dev == 'pad' then putKey(T(kind and kind .. 'Go' or 'menuGo'), keyName('tape'), 22, 24, y2, GREEN, k, o)
    elseif kind then put(T(kind .. 'Start') .. ': 1/' .. #M.rows .. ', ' .. keyName('act'), 20, 24, y2, GREEN, k, o)
    else putKey(T('menuGoTop'), keyName('act'), 20, 24, y2, GREEN, k, o) end
  end
  if dev ~= 'vr' and not M.lane then
    local q, key = T(M.edit and 'editQuit' or 'menuQuit'), keyName('quit')
    local a1, b1 = L.split(q)
    local w = ui.measureDWriteText(a1 .. (b1 or ''), 17 * k).x / k + ui.measureDWriteText(key, 17 * k).x / k + 22
    putKey(q, key, 17, PW - 24 - w, y2 + 3, GREY, k, o)
  end
end

local function drawPanel(o, k)
  ui.drawRectFilled(o, vec2(o.x + PW * k, o.y + PH * k), rgbm(0.06, 0.07, 0.08, 0.88), 8 * k)
  if not R and N.work then
    local p, c = N.peers[N.work], ac.getDriverName(N.work) or '?'
    local at = L.stepAt(L.STEPS[p.step] or '')
    local where = (p.step <= 2 or p.step == 12) and ' (' .. T('s' .. p.idx % 2) .. ')' or (at == 'wheel' or at == 'toe' or at == 'adj') and ' (' .. T('w' .. p.idx) .. ')' or at == 'zone' and ' (' .. T('z' .. p.idx) .. ')' or ''
    local head = T('helpHead', c, N.jobWords(p)) .. where
    put(head, fit(head, '', 22, k), 24, 20, GREY, k, o)
    local pick = #N.freeJobs(N.work) > 0
    local text = T(pick and 'helpPick' or N.working and 'helpWork' or 'helpAct')
    putKey(text, keyName('act'), fit(text, keyName('act'), 34, k), 24, 58, N.working and GREEN or WHITE, k, o)
    bar(24, 118, PW - 48, 12, rgbm(1, 1, 1, 0.15), k, o)
    bar(24, 118, (PW - 48) * p.at / math.max(1, p.total), 12, GREEN, k, o)
    put(L.fmtTime(p.secs + now - p.time) .. '   ' .. p.at .. '/' .. p.total, 18, 24, 142, GREY, k, o)
    if canOpen() and dev ~= 'vr' then putKey(T('helpMenu'), dev == 'pad' and 'D-pad →' or dev == 'wheel' and bound(B.next, '→') or '→', 18, 220, 142, GREY, k, o) end
    return
  end
  if not R and I.lane then
    local list, n = damageList(true)
    local head = n > 0 and T('prompt') .. ': ' .. list or T('laneAsk')
    local key = keyName('lane')
    put(head, fit(head, '', 22, k), 24, 22, GREY, k, o)
    putKey(T('laneOpen'), key, fit(T('laneOpen'), key, 34, k), 24, 66, WHITE, k, o)
    return
  end
  if not R then
    local list, n = damageList(true)
    local head = U.n > 0 and T('tuneHead', U.n) or n > 0 and T('prompt') .. ': ' .. list or T('service')
    put(head, fit(head, '', 22, k), 24, 22, U.n > 0 and YELLOW or GREY, k, o)
    putKey(T('serviceAct'), keyName('act'), fit(T('serviceAct'), keyName('act'), 34, k), 24, 66, WHITE, k, o)
    if U.n > 0 then put(T('tuneUndo'), fit(T('tuneUndo'), '', 18, k), 24, 118, GREY, k, o) end
    bar(24, 150, PW - 48, 12, rgbm(1, 1, 1, 0.15), k, o)
    bar(24, 150, (PW - 48) * math.min(1, startHold / 0.6), 12, GREEN, k, o)
    return
  end
  local st, t = R.step, R.targets[R.sel]
  local done, total = 0, 0
  for _, x in ipairs(R.targets) do if not x.tape then total = total + 1; if x.done then done = done + 1 end end end
  local where = st.at == 'under' and ' · ' .. T('under') or st.at == 'look' and ' · ' .. T('w' .. ({ 0, 1, 3, 2 })[R.sel]) or (st.at == 'toe' or st.at == 'adj') and ' · ' .. T('w' .. st.idx) or st.at ~= 'wheel' and st.at ~= 'zone' and '' or ' · ' .. T(st.id:find('^jack') and 's' .. st.idx % 2 or (st.at == 'wheel' and 'w' or 'z') .. st.idx)
  local head = (t.leave and T('tornLeave') or t.torn and T(({ 'tornOff', 'tornStud', st.n == 1 and 'tornCentre' or 'tornNew' })[t.torn]) or t.tape and T('tape') or st.id == 'wheelOn' and (st.tyre and T('wheelOnNew', tyreName(st.tyre)) or T('wheelOnOld')) or Q.title(st)) .. where .. (total > 1 and st.kind ~= 'toe' and st.kind ~= 'dial' and string.format('  %d/%d', done, total) or '')
  if st.id == 'fuel' then head = head .. string.format('  %.1f / %d L', R.added, st.litres) end
  put(head, math.min(24, 24 * 560 / ui.measureDWriteText(head, 24 * k).x * k), 24, 16, WHITE, k, o)
  local mate
  for n, m in pairs(R.mates) do
    local g = R.groups[n]
    mate = (mate and mate .. ', ' or '') .. m.name .. ': ' .. N.jobName(g) .. ' ' .. (m.at - g.first) .. '/' .. (g.last - g.first + 1)
  end
  if mate and st.kind ~= 'wait' then
    local size = math.min(18, 18 * 400 / ui.measureDWriteText(mate, 18 * k).x * k)
    put(mate, size, PW - 24 - ui.measureDWriteText(mate, size * k).x / k, 86, GREEN, k, o)
  end
  if R.helper then local h = T('helped', R.helper); put(h, 18, PW - 24 - ui.measureDWriteText(h, 18 * k).x / k, 50, GREEN, k, o) end
  local clock = L.fmtTime(now - R.t0) .. '   ' .. R.i - R.skips[R.i] .. '/' .. #R.steps - R.skips[#R.steps]
  put(clock, 20, PW - 24 - ui.measureDWriteText(clock, 20 * k).x / k, 19, GREY, k, o)

  local text, color = currentPrompt()
  putKey(text, keyName('act'), fit(text, keyName('act'), 34, k), 24, 54, color, k, o)

  local w = PW - 48
  bar(24, 112, w, 14, rgbm(1, 1, 1, 0.15), k, o)
  if st.kind == 'toe' then -- skala od -8 do 8 mm
    local tol = Q.tol()
    if not L.level.blind then bar(24 + w * (0.5 - tol / 16), 112, w * tol / 8, 14, rgbm(0.35, 0.9, 0.5, 0.55), k, o) end
    bar(24 + w * math.max(0, math.min(1, 0.5 + R.toe / 16)) - 3, 108, 6, 22, WHITE, k, o)
    put(T('toeNow', R.toe), 20, 24, 134, WHITE, k, o)
  elseif st.kind == 'dial' then U.draw(w, k, o, note and now < note.till)
  elseif st.kind == 'oil' then -- bagnet
    bar(24 + w * 0.55, 108, 3, 22, YELLOW, k, o); bar(24 + w - 3, 108, 3, 22, GREEN, k, o)
    bar(24, 112, w * math.min(1, R.oil or (R.remote and 0.3 or D.oil)), 14, rgbm(0.8, 0.55, 0.15, 1), k, o)
    put(T('oilMin'), 16, 24 + w * 0.55 + 8, 132, GREY, k, o); put(T('oilMax'), 16, 24 + w - 40, 132, GREY, k, o)
  elseif st.kind == 'torque' and not t.tape and not t.torn then
    if not L.level.blind or st.glue then bar(24 + w * L.NM_OK / L.NM_MAX, 112, w * (L.NM_OVER - L.NM_OK) / L.NM_MAX, 14, rgbm(0.35, 0.9, 0.5, 0.55), k, o) end
    bar(24, 116, w * math.min(1, t.prog), 6, WHITE, k, o)
  else bar(24, 112, w * math.min(1, t.prog), 14, GREEN, k, o) end

  if note and now < note.till and st.kind ~= 'toe' and st.kind ~= 'oil' then put(note.text, math.min(20, 20 * (PW - 48) / math.max(1, ui.measureDWriteText(note.text, 20 * k).x / k)), 24, 134, note.color, k, o)
  elseif R.targets[#R.targets].leave then putKey(T('leaveHint'), dev == 'vr' and T('tornLeave') or dev == 'wheel' and keyName('move') or keyName('tape'), 18, 24, 136, GREY, k, o)
  elseif st.tape then putKey(T('tapeHint'), dev == 'vr' and T('tape') or keyName('tape'), 18, 24, 136, GREY, k, o) end

  local x = 24
  if dev == 'vr' then x = put(T('moveVR'), 18, x, 166, GREY, k, o) + x
  elseif dev == 'mouse' then x = put(T('moveMouse'), 18, x, 166, GREY, k, o) + x
  elseif total > 1 or st.tape then x = putKey(T((st.kind == 'toe' or st.kind == 'dial') and 'moveToe' or 'move'), keyName('move'), 18, x, 166, GREY, k, o) end
  if dev == 'vr' then if not R.remote then put(T('editVR'), 18, x + 24, 166, GREY, k, o) end
  else putKey(T(R.remote and 'quit' or 'edit'), keyName('quit'), 18, x + 24, 166, GREY, k, o) end
end

function canOpen() return not R and not M and my.isInPit and my.speedKmh < 2 and not sim.isReplayActive end

local function wantPrompt()
  if N.work then return true end
  if I.lane then return not W.saved and not dismissed and (L.needs(D, cfg, blownNow(), risk).any or now - (W.laneAt or 0) < 8) end
  if U.n > 0 and canOpen() then return true end -- setup czeka na pracę przy aucie: panel nie znika
  if dismissed or not canOpen() then return false end
  return L.needs(D, cfg, blownNow(), risk).any or boxTime < 12 -- sprawne auto: krótkie przypomnienie, potem panel znika
end

local canvas
local quad = {
  async = true, p1 = vec3(), p2 = vec3(), p3 = vec3(), p4 = vec3(), at = vec3(), width = 0.95, height = 0.25,
  textures = { txPanel = false }, values = { gWhite = 1, gMid = vec3(), gRight = vec3(1, 0, 0), gSize = vec2(1, 1) },
  -- miejsce na obrazie liczymy z położenia w świecie: pin.Tex gra odwraca i w VR napisy były do góry nogami
  shader = [[float4 main(PS_IN pin) {
    float3 d = pin.PosC + gCameraPosition - gMid;
    float4 c = txPanel.Sample(samAnisotropic, float2(0.5 + dot(d, gRight) / gSize.x, 0.5 - d.y / gSize.y));
    return float4(c.rgb * gWhite, c.a);
  }]],
}

-- Pionowy prostokąt zwrócony do patrzącego; p1..p4: lewy górny, prawy górny, prawy dolny, lewy dolny
function F.board(q, eye)
  local f = vec3(q.at.x - eye.x, 0, q.at.z - eye.z)
  if f:length() < 0.001 then return end
  f = f:normalize()
  local x, h, v = vec3(-f.z, 0, f.x), q.width / 2, vec3(0, q.height / 2, 0) -- prawa strona patrzącego
  q.p1, q.p2, q.p3, q.p4 = q.at - x * h + v, q.at + x * h + v, q.at + x * h - v, q.at - x * h - v
  local g = q.values
  g.gMid, g.gRight, g.gSize = q.at, x, vec2(q.width, q.height)
  g.gWhite = sim.whiteReferencePoint
  render.shaderedQuad(q)
end
function F.newBoard(texture, width, height)
  return { async = true, p1 = vec3(), p2 = vec3(), p3 = vec3(), p4 = vec3(), at = vec3(), width = width, height = height, textures = { txPanel = texture },
    values = { gWhite = 1, gMid = vec3(), gRight = vec3(1, 0, 0), gSize = vec2(1, 1) }, shader = quad.shader }
end

local function withFont(fn, ...)
  ui.pushDWriteFont('Segoe UI;Weight=Bold')
  fn(...)
  ui.popDWriteFont()
end

function U.draw(w, k, o, quiet) -- podziałka w klikach; w prawo zawsze więcej
  local d = R.dial
  local all = d.n + 2 * d.span
  local function x(v) local u = (v + d.span) / all; return 24 + w * (d.dir > 0 and u or 1 - u) end
  local function mark(v, width, y, h, color) bar(math.max(24, math.min(24 + w - width, x(v) - width / 2)), y, width, h, color, k, o) end
  if d.n <= 30 then for q = 0, d.n do mark(q, 2, 112, 14, rgbm(1, 1, 1, 0.25)) end end
  if not L.level.blind then mark(d.n, w * 2 * d.tol / all, 112, 14, rgbm(0.35, 0.9, 0.5, 0.55)) end
  mark(d.v, 6, 108, 22, U.good() and GREEN or WHITE)
  if quiet then return end
  local c, fine = d.c, L.level.blind and not (d.c.sp.items and #d.c.sp.items > 0) -- bez zielonego pola zostaje dokładniejszy wskaźnik
  local v = fine and d.v or math.floor(d.v + 0.5)
  local at = c.from + (c.to - c.from) * v / c.n
  local text = L.inClicks(c.sp) and T('dialClick', string.format(fine and '%+.1f' or '%+d', c.dir * v), c.dir * c.n) or T('dialVal', L.tuneValue(c.sp, fine and at or math.floor(at + 0.5)), L.tuneValue(c.sp, c.to))
  put(text, 20, 24, 134, WHITE, k, o)
end

function U.strip(w, h) -- pasek w menu gry: co kierowcę czeka przy aucie
  local k = saved.winK
  local first = U.n > 0 and (U.onGrid and T('tuneGrid') or T('tuneCost', U.n, L.fmtTime(U.secs))) or T(U.open and 'tuneFree' or U.free and 'tuneOnce' or 'tuneCalm')
  local more = U.n > 0 and U.words(U.list, 4) or nil
  withFont(function()
    local a = ui.measureDWriteText(first, 20 * k).x
    local b = more and ui.measureDWriteText(more, 17 * k).x or 0
    local wide, tall = math.min(w - 20, math.max(a, b) + 36 * k), (more and 68 or 40) * k
    local o = W.place('tune', wide, tall, w, h, w / 2 - wide / 2, 10, tall)
    ui.drawRectFilled(o, vec2(o.x + wide, o.y + tall), rgbm(0.06, 0.07, 0.08, 0.92), 8 * k)
    ui.dwriteDrawText(first, 20 * k * math.min(1, (wide - 36 * k) / math.max(1, a)), vec2(o.x + 18 * k, o.y + 7 * k), U.n > 0 and YELLOW or WHITE)
    if more then ui.dwriteDrawText(more, 17 * k * math.min(1, (wide - 36 * k) / math.max(1, b)), vec2(o.x + 18 * k, o.y + 38 * k), GREY) end
  end)
end

-- Napis nad autem, które ktoś naprawia
function N.updateLabels()
  if cfg.SHOW_OTHERS == 0 then return end
  local eye = sim.isVRConnected and sim.headsetPosition or sim.cameraPosition
  for i, l in pairs(N.labels) do if not N.peers[i] or N.peers[i].state ~= 1 then l.canvas:dispose(); N.labels[i] = nil end end
  for i, p in pairs(N.peers) do
    local c = ac.getCar(i)
    if p.state == 1 and c and c.position:distance(eye) < 70 then
      local l = N.labels[i]
      if not l then
        l = { canvas = ui.ExtraCanvas(vec2(640, 128), 4), at = -9 }
        l.quad = F.newBoard(l.canvas, 1.8, 0.36)
        N.labels[i] = l
      end
      if now - l.at > 0.5 then
        l.at = now
        l.canvas:clear(rgbm(0, 0, 0, 0))
        l.canvas:update(function() withFont(function()
          ui.drawRectFilled(vec2(0, 0), vec2(640, 128), rgbm(0.06, 0.07, 0.08, 0.85), 14)
          local function line(text, size, y, color)
            local w = ui.measureDWriteText(text, size).x
            if w > 600 then size = size * 600 / w; w = 600 end
            ui.dwriteDrawText(text, size, vec2(320 - w / 2, y), color)
          end
          line(ac.getDriverName(i) or '', 34, 8, WHITE)
          line(N.jobWords(p) .. '   ' .. L.fmtTime(p.secs + now - p.time), 34, 56, YELLOW)
          ui.drawRectFilled(vec2(20, 108), vec2(20 + 600 * p.at / math.max(1, p.total), 118), GREEN, 4)
        end) end)
        l.canvas:mipsUpdate()
      end
    end
  end
end

function N.drawLabels(eye)
  for i, l in pairs(N.labels) do
    local c = ac.getCar(i)
    if c and l.at > 0 then
      local size = math.max(1, math.min(3, c.position:distance(eye) / 14))
      l.quad.at = c.position + vec3(0, 1.75 + 0.2 * size, 0)
      l.quad.width, l.quad.height = 1.8 * size, 0.36 * size
      F.board(l.quad, eye)
    end
  end
end

-- Pęknięta szyba widziana z kabiny: rysy i lekkie zmatowienie
function N.drawCracks()
  local b = glass.box
  if not D.glass or not b or cfg.EFFECTS == 0 or R or not (sim.isVRConnected or sim.cameraMode == ac.CameraMode.Cockpit) then return end
  N.cracks = N.cracks or L.cracks()
  local wide, up = b.x1 - b.x0, vec3(0, b.y1 - b.y0, b.z0 - b.z1)
  local function at(u, v) -- u: w poprzek, v: od dołu do góry; szyba zwęża się ku górze
    return world(vec3((b.x0 + b.x1) / 2 + (u - 0.5) * wide * (0.94 - 0.2 * v), b.y0 + up.y * v, b.z1 - 0.04 + up.z * v))
  end
  render.setBlendMode(render.BlendMode.AlphaBlend)
  render.setDepthMode(render.DepthMode.ReadOnly)
  render.setCullMode(render.CullMode.None)
  render.quad(at(0, 0), at(0, 1), at(1, 1), at(1, 0), rgbm(0.75, 0.8, 0.85, 0.1), nil, true)
  local tall = up:length()
  for _, c in ipairs(N.cracks) do
    local dx, dy = (c[3] - c[1]) * wide, (c[4] - c[2]) * tall
    local len = math.max(0.001, math.sqrt(dx * dx + dy * dy))
    local nx, ny = -dy / len * 0.0011 / wide, dx / len * 0.0011 / tall
    render.quad(at(c[1] + nx, c[2] + ny), at(c[3] + nx, c[4] + ny), at(c[3] - nx, c[4] - ny), at(c[1] - nx, c[2] - ny), rgbm(0.85, 0.9, 0.95, 0.55), nil, true)
  end
end

local function updateVRPanel()
  if not sim.isVRConnected or not (R or M or wantPrompt()) then return end
  canvas = canvas or ui.ExtraCanvas(vec2(PW, MH) * 2, 4)
  canvas:clear(rgbm(0, 0, 0, 0))
  canvas:update(function() if M then withFont(drawMenu, vec2(0, 0), 2) else withFont(drawPanel, vec2(0, (MH - PH) * 2), 2) end end)
  canvas:mipsUpdate()
end

-------------------------------------------------------------------------------
-- 10. Wywołania z gry
-------------------------------------------------------------------------------

function script.update(dt)
  now = now + dt
  G.ran, G.clock = true, os.preciseClock()
  if sim.isReplayActive or sim.isPaused and not sim.isOnlineRace then return end
  G.menu = sim.isPaused or sim.isInMainMenu or false -- ESC online: świat jedzie dalej, więc naprawa trwa, ale klawisze należą do menu
  U.update()
  trackDamage()
  if my.speedKmh > 20 then dismissed, W.used, W.asked = false, nil, nil end

  trackGlass()
  -- mechanicy gry nie tankują za kierowcę
  Q.update(dt)
  -- mechanicy gry
  if cfg.MANUAL_PIT ~= 0 and yes(my.isRefueling) and lastFuel and my.fuel > lastFuel + 0.05 then physics.setCarFuel(0, lastFuel)
  else lastFuel = my.fuel end
  W.keepTyres()
  W.quick(M ~= nil or R ~= nil or my.isInPit and my.speedKmh < 2) -- w boksie zamiast okna gry jest nasza lista

  S.update()
  N.update(dt)
  N.work = not (canOpen() and (U.n > 0 or not dismissed and L.needs(D, cfg, blownNow(), risk).any)) and N.findWork() or nil
  if not N.work then N.working = false end

  local prompt = canOpen()
  boxTime = my.isInPit and my.speedKmh < 2 and boxTime + dt or 0
  I.lane = W.lane()
  if R or M or prompt or N.work or N.asking or I.lane then poll() end
  if G.menu then I.act, I.press, I.prev, I.next, I.up, I.down, I.quit, I.tape = false, false, false, false, false, false, false, false end
  if M and M.lane then
    if I.lane then updateMenu(dt)
    elseif my.isInPitlane then keepMenu() -- auto stoi w boksie: lista zaraz wróci do zatwierdzenia
    else M = nil end
  elseif M then
    if R then updateRepair(dt, true) end -- podnośniki i kolega pracują dalej
    if my.speedKmh > 5 or not (M.help and my.isInPitlane or my.isInPit) or M.edit and not R then M = nil else updateMenu(dt) end
  elseif I.lane then
    if I.tape and not I.tapeHeld or dev == 'pad' and I.down or (dev == 'wheel' or dev == 'vr') and I.press then
      openMenu('lane')
      if I.steering() == 'KEYBOARD' then dev = 'mouse' end
    end
  elseif prompt and U.ask and not G.menu then U.ask = nil; if U.n > 0 then openMenu() end -- setup zmieniony w menu gry
  elseif prompt and not N.work and (W.saved or W.arrived and (W.asked or L.needs(D, cfg, blownNow(), risk).any)) then W.arrived = false; openMenu() -- po zjeździe lista otwiera się sama
  elseif R then
    if my.speedKmh > 10 then
      stopRepair(false) -- ktoś wypchnął auto z boksu
    else updateRepair(dt) end
  elseif N.asking then startHold = 0
  elseif N.work and not (prompt and I.next) and #N.freeJobs(N.work) > 0 then
    N.working = false
    startHold = I.act and startHold + dt or 0
    if startHold > 0.6 then startHold = 0; N.openHelp(N.work) end
  elseif N.work and not (prompt and I.next) then
    startHold = 0
    N.working = I.act
    if N.working and now - (N.helpAt or 0) > 0.4 then N.helpAt = now; N.sendHelp({ to = ac.getCar(N.work).sessionID }) end
    if N.working and N.peers[N.work] then S.loop('me', 'ratchet', ac.getCar(N.work).position) else S.loop('me', nil) end
  elseif N.work then openMenu()
  elseif prompt and N.reopen and now > N.reopen then N.reopen = nil; openMenu() -- po diagnostyce od razu wyniki
  elseif prompt then
    if I.act then
      startHold = startHold + dt
      if startHold > 0.6 then startHold = 0; openMenu() end
    else startHold = 0 end
  else startHold = 0 end

  I.tapeHeld = I.tape
  if R then
    local t = R.targets[R.sel]
    S.loop('me', R.started and L.loopSound(t.torn and 'nutsOff' or R.step.id, t.tape and not t.leave) or nil, world(t.p))
  else
    if not N.working then S.loop('me', nil) end
    driveEffects(dt)
  end
  N.updateLabels()
  F.frame(dt)
  if not G.menu then updateCamera(dt) end
  updateVRPanel()
  W.vrUpdate()
end

-- Gdyby gra przy otwartym menu nie wołała update, podnośniki trzyma rysowanie
function G.hold()
  local ran = G.ran
  G.ran = false
  if ran or not R or not sim.isOnlineRace or sim.isReplayActive then return end
  local t = os.preciseClock()
  local dt = math.min(0.05, t - (G.clock or t))
  G.clock = t
  if dt <= 0 then return end
  if not G.held then G.held = true; log('update stopped, jacks held from draw') end
  for _, j in pairs(R.jacks) do updateJack(j, dt, not R.remote) end
end

function script.draw3D()
  G.hold()
  if sim.isReplayActive then return end
  local eye = sim.isVRConnected and sim.headsetPosition or sim.cameraPosition
  N.drawCracks()
  if next(N.labels) then
    render.setBlendMode(render.BlendMode.AlphaBlend)
    render.setDepthMode(render.DepthMode.ReadOnly)
    render.setCullMode(render.CullMode.None)
    N.drawLabels(eye)
  end
  if R then
    render.setBlendMode(render.BlendMode.AlphaBlend)
    render.setDepthMode(render.DepthMode.Off)
    render.setCullMode(render.CullMode.None)
    for i, t in ipairs((R.step.kind == 'wait' or F.wide() and (F.onScreen or 0) >= #R.targets) and {} or R.targets) do
      local p = world(t.p)
      local dir = (eye - p):normalize()
      local sel = i == R.sel
      local size = (R.step.n and R.step.n > 1 and not t.tape and 0.022 or 0.04) * (sel and 1.35 or 1)
      local ring = t.done and (t.bad and RED or GREEN) or t.torn and RED or sel and YELLOW or t.tape and rgbm(0.5, 0.75, 1, 0.9) or rgbm(1, 1, 1, 0.8)
      render.circle(p, dir, size, ring, nil, true)
      render.circle(p + dir * 0.001, dir, size * 0.74, rgbm(0.05, 0.05, 0.06, 0.95), nil, true)
      if t.prog > 0 then
        local c = GREEN
        if t.torn or t.leave then c = t.torn and RED or WHITE elseif R.step.kind == 'torque' and not t.done then c = (L.level.blind and not R.step.glue or t.nm < L.NM_OK) and WHITE or t.nm <= L.NM_OVER and GREEN or RED
        elseif t.bad then c = RED end
        render.circle(p + dir * 0.002, dir, size * 0.7 * math.sqrt(math.min(1, t.prog)), c, nil, true)
      end
    end
  end
  if canvas and sim.isVRConnected and (R or M or wantPrompt()) then
    if M then
      -- lista wisi w miejscu, żeby dało się patrzeć na kolejne wiersze
      if M.rel then M.pos = world(M.rel) end -- w czasie jazdy lista jedzie z autem
      if not M.pos then M.pos = eye + vec3(sim.headsetLook.x, 0, sim.headsetLook.z):normalize() * saved.vrFar + vec3(0, saved.vrUp - (MH / 2 - ROW_Y - ROW_H / 2) / PW, 0) end -- wzrok trafia od razu w „Zacznij”
      if M.lane and not M.rel then M.rel = cw.worldToLocal:transformPoint(M.pos) end
      quad.at, quad.width = M.pos, 1
      local n = vec3(eye.x - M.pos.x, 0, eye.z - M.pos.z):normalize()
      local a = sim.headsetLook:dot(n)
      if a < -0.2 then
        local hit = eye + sim.headsetLook * ((M.pos - eye):dot(n) / a)
        local across = vec3(hit.x - M.pos.x, 0, hit.z - M.pos.z):length()
        M.eyeY = across < 0.55 and ((M.pos.y - hit.y) / quad.width * PW + MH / 2) or nil
      end
    elseif R then
      local t = world(R.targets[1].p)
      local d = vec3(eye.x - t.x, 0, eye.z - t.z):normalize()
      quad.at = vec3(t.x + d.x * 0.15, math.max(t.y + 0.42, R.step.at == 'under' and groundY() + 0.75 or -1e9) + saved.vrUp, t.z + d.z * 0.15)
      quad.width = 0.95
    else
      quad.at = eye + vec3(sim.headsetLook.x, 0, sim.headsetLook.z):normalize() * saved.vrFar + vec3(0, saved.vrUp - 0.15, 0)
      quad.width = 0.8
    end
    quad.height = quad.width * MH / PW
    if not M then quad.at = quad.at + vec3(0, (MH - PH) / 2 / PW * quad.width, 0) end -- panel leży na dole płótna
    quad.textures.txPanel = canvas
    render.setBlendMode(render.BlendMode.AlphaBlend)
    render.setDepthMode(render.DepthMode.Off)
    render.setCullMode(render.CullMode.None)
    F.board(quad, eye)
  end
  W.vrDraw()
  render.setCullMode(render.CullMode.Back)
  render.setDepthMode(render.DepthMode.Normal)
  render.setBlendMode(render.BlendMode.Opaque)
end

-- Okna: kierowca przeciąga je myszą, położenie zostaje zapamiętane ------------------------------------------

-- Zwraca lewy górny róg okna. hold: wysokość paska, za który można złapać
function W.place(name, w, h, sw, sh, dx, dy, hold)
  local x, y = saved[name .. 'X'], saved[name .. 'Y'] -- 0-1 wolnego miejsca, -1 = domyślnie
  x = x >= 0 and x * math.max(1, sw - w) or dx
  y = y >= 0 and y * math.max(1, sh - h) or dy
  local u = ac.getUI()
  local m, down = u.mousePos, u.isMouseLeftKeyDown
  if m and not sim.isVRConnected and (my.speedKmh < 5 or W.edit) then
    if down and not W.was and not W.on and not I.hover and not u.wantCaptureMouse and m.x >= x and m.x <= x + w and m.y >= y and m.y <= y + hold then W.on = { name = name, x = m.x - x, y = m.y - y, x0 = m.x, y0 = m.y } end
    local q = W.on
    if q and q.name == name and down then
      if q.moved or math.abs(m.x - q.x0) + math.abs(m.y - q.y0) > 4 then
        q.moved = true
        x, y = math.max(0, math.min(sw - w, m.x - q.x)), math.max(0, math.min(sh - h, m.y - q.y))
        saved[name .. 'X'], saved[name .. 'Y'] = x / math.max(1, sw - w), y / math.max(1, sh - h)
      end
    end
  end
  return vec2(x, y)
end

function W.reset()
  for _, n in ipairs({ 'panel', 'menu', 'gauge' }) do saved[n .. 'X'], saved[n .. 'Y'] = -1, -1 end
  saved.winK, saved.vrFar, saved.vrUp = 1, 1.4, 0
end

W.GW, W.ROW = 330, 34
-- Wartości na wskaźnikach: { nazwa, tekst, 0-1, kolor }. Ciśnienie zamiast poziomu oleju: poziom widać tylko na bagnecie
function W.values()
  local rpm, limit = Q.field(my, 'rpm', 0), Q.field(my, 'rpmLimiter', 7500)
  if limit < 1000 then limit = 7500 end
  local bar0 = L.oilPressure(rpm, limit, D.oil)
  local low = rpm > 300 and D.oil < 0.45
  local r = { { T('gOil'), string.format('%.1f bar', bar0), bar0 / 6, low and (D.oil < 0.2 and RED or YELLOW) or GREEN } }
  local water = Q.field(my, 'waterTemperature', 0)
  if water < 30 then W.warm = math.min(88, (W.warm or 60) + (rpm > 300 and 0.02 or 0)); water = W.warm end -- auto bez czujnika
  water = math.min(water, 100) + D.heat
  r[2] = { T('gWater'), string.format('%d °C', math.floor(water + 0.5)), (water - 40) / 100, water > 118 and RED or water > 105 and YELLOW or GREEN }
  local share = my.fuel / math.max(1, my.maxFuel or 1)
  r[3] = { T('gFuel'), string.format('%.1f L', my.fuel), share, share < 0.05 and RED or share < 0.12 and YELLOW or GREEN }
  if cfg.on.alternator then
    local v = 9 + 4.9 * D.volts
    r[4] = { T('gVolt'), string.format('%.1f V', v), (v - 8) / 6.5, v < 10.8 and RED or v < 12.2 and YELLOW or GREEN }
  end
  return r
end

function W.draw(o, k)
  local list = W.values()
  local h = #list * W.ROW + 16
  ui.drawRectFilled(o, vec2(o.x + W.GW * k, o.y + h * k), rgbm(0.06, 0.07, 0.08, 0.82), 8 * k)
  for n, v in ipairs(list) do
    local y = 9 + (n - 1) * W.ROW
    put(v[1], 17, 14, y + 1, GREY, k, o)
    local w = ui.measureDWriteText(v[2], 20 * k).x / k
    local blink = v[4] == RED and now % 0.8 < 0.35
    put(v[2], 20, W.GW - 14 - w, y - 1, blink and WHITE or v[4], k, o)
    bar(14, y + 24, W.GW - 28, 4, rgbm(1, 1, 1, 0.14), k, o)
    bar(14, y + 24, (W.GW - 28) * math.max(0, math.min(1, v[3])), 4, v[4], k, o)
  end
end

function W.height() return ((cfg.on.alternator and 4 or 3) * W.ROW + 16) end
function W.shown() return cfg.GAUGES ~= 0 and saved.gauge ~= 0 and not sim.isReplayActive end

function W.gauges(w, h)
  if W.shown() then
    local k = saved.winK
    withFont(W.draw, W.place('gauge', W.GW * k, W.height() * k, w, h, w - (W.GW + 24) * k, h * 0.42, W.height() * k), k)
  end
  local u = ac.getUI()
  if not u.isMouseLeftKeyDown then W.on = nil end
  W.was = u.isMouseLeftKeyDown
end

-- VR: wskaźniki wiszą w kabinie z prawej strony, nad kierownicą
function W.vrUpdate()
  if not sim.isVRConnected or not W.shown() or now < (W.vrAt or 0) then return end
  W.vrAt = now + 0.2
  W.canvas = W.canvas or ui.ExtraCanvas(vec2(W.GW, 4 * W.ROW + 16) * 2, 3)
  W.canvas:clear(rgbm(0, 0, 0, 0))
  W.canvas:update(function() withFont(W.draw, vec2(0, 0), 2) end)
  W.canvas:mipsUpdate()
end

function W.vrDraw()
  if not sim.isVRConnected or not W.canvas or not W.shown() or R or M or sim.cameraMode ~= ac.CameraMode.Cockpit then return end
  local eye = Q.field(my, 'driverEyesPosition', nil) or vec3(0, my.aabbCenter.y + 0.25, -0.1)
  local k = math.min(1.1, saved.vrFar * 0.55)
  W.quad = W.quad or F.newBoard(false, 0.2, 0.1)
  W.quad.at = my.bodyTransform:transformPoint(vec3(eye.x - 0.34 * k, eye.y - 0.2 + saved.vrUp, eye.z + 0.75 * k))
  W.quad.width = 0.26 * k
  W.quad.height = W.quad.width * (4 * W.ROW + 16) / W.GW
  W.quad.textures.txPanel = W.canvas
  render.setBlendMode(render.BlendMode.AlphaBlend)
  render.setDepthMode(render.DepthMode.Off)
  render.setCullMode(render.CullMode.None)
  F.board(W.quad, sim.headsetPosition)
end

function script.drawUI()
  if sim.isReplayActive or sim.isVRConnected then return end
  local scale = ac.getUI().uiScale or 1
  local w, h = sim.windowWidth / scale, sim.windowHeight / scale
  if U.on and sim.isInMainMenu then U.strip(w, h); return end
  if R or M or wantPrompt() then
    local k = math.min(saved.winK, (w - 40) / PW)
    local name, tall = M and 'menu' or 'panel', M and MH or PH
    local o = W.place(name, PW * k, tall * k, w, h, w / 2 - PW * k / 2, h - (tall + 60) * k, M and 52 * k or tall * k)
    if M then M.box = { x = o.x, y = o.y, k = k }; withFont(drawMenu, o, k) else withFont(drawPanel, o, k); F.screen(o, k, scale) end
  elseif W.edit then
    local k = math.min(saved.winK, (w - 40) / PW)
    local o = W.place('panel', PW * k, PH * k, w, h, w / 2 - PW * k / 2, h - (PH + 60) * k, PH * k)
    withFont(function() ui.drawRectFilled(o, vec2(o.x + PW * k, o.y + PH * k), rgbm(0.06, 0.07, 0.08, 0.88), 8 * k); put(T('winHere'), 34, 24, 70, YELLOW, k, o) end)
  end
  W.gauges(w, h)
  if not (R or M) and note and now < note.till then
    withFont(function()
      local s = ui.measureDWriteText(note.text, 26)
      ui.drawRectFilled(vec2(w / 2 - s.x / 2 - 18, h * 0.16), vec2(w / 2 + s.x / 2 + 18, h * 0.16 + s.y + 16), rgbm(0.06, 0.07, 0.08, 0.85), 6)
      ui.dwriteDrawText(note.text, 26, vec2(w / 2 - s.x / 2, h * 0.16 + 8), note.color)
    end)
  end
end

ac.onOnlineWelcome(function(_, config)
  cfg = L.readConfig(function(k, d)
    if type(d) ~= 'string' then return config:get('FR_PIT_REPAIR', k, d) end
    local v = config:get('FR_PIT_REPAIR', k, nil) -- gra dzieli tekst po przecinkach, więc składamy listę z powrotem
    if type(v) == 'table' then v = #v > 0 and table.concat(v, ', ') or nil end
    return v or d
  end)
  pcall(math.randomseed, os.time() + (my.sessionID or 0) * 977)
  lang = saved.lang ~= '' and saved.lang or cfg.LANGUAGE
  parts, cuts, model, glass, N.ctx, F.nuts = {}, {}, nil, { list = {} }, {}, {}
  if #cfg.on.bad > 0 then log('unknown names in FAULTS: ' .. table.concat(cfg.on.bad, ', ')) end
  F.engines, Q.times, Q.plan, Q.age = {}, nil, nil, 0
  S.load()
  F.load()
  N.load()
  log('v' .. VERSION .. ' loaded, language ' .. lang .. ', VR ' .. tostring(sim.isVRConnected))
  U.ready, U.from = nil, now
  log('settings: TEST_MODE ' .. tostring(cfg.TEST_MODE) .. ', MANUAL_SETUP ' .. tostring(cfg.MANUAL_SETUP) .. ', FAULTS ' .. tostring(cfg.FAULTS) .. ', DIFFICULTY ' .. tostring(cfg.DIFFICULTY))
  if cfg.TEST_MODE ~= 0 then say(T('testHint'), 15, YELLOW) end
end)

ac.onSessionStart(function() clearAll(); U.calm, U.sess, U.onGrid = now + 4, true, nil end)
if ac.onSetupFile then ac.onSetupFile(function(op) U.onFile(op) end) end

ac.onCarJumped(0, function()
  if now < graceUntil then return end -- to nasz własny zapis naprawy
  stopRepair(false)
  if sim.raceSessionType ~= ac.SessionType.Race or cfg.KEEP_AFTER_TELEPORT == 0 then clearAll() end
end)

ac.onRelease(function()
  stopRepair(false)
  S.stop()
  for key in pairs(F.list) do F.drop(key) end
  for i in pairs(N.hid) do pcall(N.showWheels, i, 0) end
  for i in pairs(N.off or {}) do N.showParts(i, 0, 1) end
  Q.release()
  for i = 0, 3 do setGrip(i, 0) end
  for id in pairs(hidden) do setPart(id, true) end
  if steering then physics.offsetUserSteering(0, false) end
  if cam then cam:dispose() end
  W.quick(false)
end)

local function simulate(body, susp, rear)
  if body then D.body[0] = 60 end
  if rear then D.body[1] = 60 end
  if body and #glass.list > 0 then D.glass, glass.fixed = true, nil end
  if susp then D.susp[1] = 0.6 end
  writeBody()
  dismissed, graceUntil = false, now + 2
end

local function crashButtons()
  ui.text(T('test'))
  if ui.button(T('testFront')) then simulate(true, false) end
  if ui.button(T('testRear')) then simulate(false, false, true) end
  if ui.button(T('testWheel')) then simulate(false, true) end
  if ui.button(T('testAll')) then simulate(true, true, true) end
  if ui.button(T('testClear')) then clearAll(); writeBody() end
  if cfg.MANUAL_SETUP ~= 0 and ui.button(T('testSetup')) then U.reset() end
end

-- Osobne okno testu: widać je na liście tylko przy TEST_MODE = 1
ui.registerOnlineExtra(ui.Icons.Bug or ui.Icons.Repair, L.TEXT[lang].testTitle, function() return cfg.TEST_MODE ~= 0 end, function()
  crashButtons()
  ui.separator()
  ui.text(T('testFault'))
  local space = ui.availableSpace()
  ui.childWindow('##frprFaults', vec2(math.max(space.x, 260), math.max(space.y, 220)), function()
    local any
    for _, b in ipairs(L.BOX) do if cfg.on[b[1]] then any = true; if ui.button(T('t_' .. b[1])) then Q.fixed({ fix = 'gearbox' }); Q.add('gearbox', nil, b[1]) end end end
    for _, f in ipairs(L.FAULTS) do
      if not f.game and f.id ~= 'gearbox' and cfg.on[f.id] then
        any = true
        if ui.button(partName(f.id)) then Q.add(f.id, f.at == 'wheel' and 1 or nil); dismissed = false end
      end
    end
    if not any then ui.textWrapped(T('testNone')) end
  end)
  return false
end, nil, ui.OnlineExtraFlags.Tool, ui.WindowFlags.None, vec2(340, 560))

ui.registerOnlineExtra(ui.Icons.Repair, L.TEXT[lang].setTitle, function() return true end, function()
  ui.text('v' .. VERSION)
  ui.textWrapped(T(cfg.TEST_MODE ~= 0 and 'testOn' or 'testOff'))
  if cfg.TEST_MODE ~= 0 then crashButtons(); ui.separator() end
  if U.on then
    ui.textWrapped(T('tuneState', T(U.open and 'tuneStOpen' or U.free and 'tuneStOnce' or 'tuneStShut')))
    for _, c in ipairs(U.list) do ui.text('  ' .. U.text(c) .. (type(c.place) == 'number' and ' (' .. T('w' .. c.place) .. ')' or '')) end
  end
  if ui.button(T('setLang', lang)) then lang = lang == 'PL' and 'EN' or 'PL'; saved.lang = lang end
  ui.textWrapped(T('setInfo'))
  ui.separator()
  for _, b in ipairs({ { 'bAct', B.act }, { 'bPrev', B.prev }, { 'bNext', B.next }, { 'bQuit', B.quit } }) do
    ui.text(T(b[1]))
    b[2]:control(vec2(260, 0))
  end
  if cfg.MECHANIC ~= 0 and ui.checkbox and ui.checkbox(T('crew'), saved.crew ~= 0) then saved.crew = saved.crew ~= 0 and 0 or 1 end
  if F.why then ui.textWrapped(T('crewWhy', F.why)) elseif cfg.MECHANIC ~= 0 and F.asked and #F.PATHS == 0 then ui.text(T('crewLoad')) end
  if F.camWhy then ui.textWrapped(T('camWhy', F.camWhy)) end
  if cfg.SOUNDS ~= 0 and ui.slider then saved.vol = ui.slider('##frprVol', saved.vol * 100, 0, 200, T('volume') .. ': %.0f%%') / 100 end
  if cfg.GAUGES ~= 0 and ui.checkbox and ui.checkbox(T('winGauge'), saved.gauge ~= 0) then saved.gauge = saved.gauge ~= 0 and 0 or 1 end
  if ui.slider then
    if sim.isVRConnected then
      saved.vrFar = ui.slider('##frprFar', saved.vrFar, 0.6, 2.5, T('vrFar') .. ': %.1f m')
      saved.vrUp = ui.slider('##frprUp', saved.vrUp, -0.6, 0.6, T('vrUp') .. ': %.2f m')
    else saved.winK = ui.slider('##frprWin', saved.winK * 100, 50, 150, T('winSize') .. ': %.0f%%') / 100 end
  end
  if not sim.isVRConnected and ui.checkbox and ui.checkbox(T('winEdit'), W.edit or false) then W.edit = not W.edit end
  if ui.button(T('winReset')) then W.reset() end
  return false
end, nil, ui.OnlineExtraFlags.Tool, ui.WindowFlags.None, vec2(340, 640))

-- Tabela rekordów: widzi i kopiuje ją każdy kierowca
ui.registerOnlineExtra(ui.Icons.Trophy, 'FR Pit Repair: ' .. L.TEXT[lang].recTitle:lower(), function() return N.ready end, function()
  if #N.rec == 0 then ui.textWrapped(T('recNone')); return false end
  if ui.button(T('recCopy'), vec2(260, 32)) then
    local text = N.text()
    if not pcall(ac.setClipboardText, text) then pcall(ui.setClipboardText, text) end
    if ui.toast then ui.toast(ui.Icons.Copy, T('recCopied')) end
  end
  local last, n
  for _, x in ipairs(N.rec) do
    if x.j ~= last then
      ui.separator()
      ui.text(T('r_' .. L.JOBS[x.j % 20]) .. (x.j > 20 and ' (' .. T('recHelp') .. ')' or ''))
      last, n = x.j, 0
    end
    n = n + 1
    ui.text(string.format('%d.  %s   %s   %s', n, L.fmtMs(x.ms), x.name, x.car))
  end
  if cfg.RECORDS_URL ~= '' and ui.copyable then ui.separator(); ui.copyable(cfg.RECORDS_URL) end
  return false
end, nil, ui.OnlineExtraFlags.Tool, ui.WindowFlags.None, vec2(420, 460))

log('v' .. VERSION .. ' start')
