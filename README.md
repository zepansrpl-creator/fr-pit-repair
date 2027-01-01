# FR Pit Repair 0.19.0 (wersja testowa)

Skrypt online CSP do Assetto Corsa. Po kraksie kierowca zjeżdża do swojego boksu i sam naprawia auto: odkręca, wymienia i dokręca części. Na ekranie, a w VR na panelu obok auta, cały czas widać, co teraz nacisnąć.

## Włączenie na serwerze

1. Skrypt wczytuje się prosto z tego repo, niczego nie trzeba wgrywać na serwer.
2. W ACSM, w **CSP Extra Options** serwera TEST, dopisz:

```ini
[SCRIPT_...]
SCRIPT = "https://raw.githubusercontent.com/zepansrpl-creator/fr-pit-repair/main/fr_pit_repair.lua"

[FR_PIT_REPAIR]
LANGUAGE = PL
DIFFICULTY = NORMALNY
FAULTS = WSZYSTKO
TEST_MODE = 1
```

   Adres z `main` zawsze wczytuje najnowszą wersję (po zmianie może to potrwać kilka minut). Na wyścig wpisz zamiast `main` identyfikator zapisu (commit), wtedy skrypt się nie zmieni.

3. Ustaw na serwerze uszkodzenia (Damage) powyżej 0%.
4. Na prawdziwy wyścig ustaw `TEST_MODE = 0`.

## Lista prac

W swoim boksie przytrzymaj „Pracę”, a otworzy się lista. Działa także w sprawnym aucie (opony, paliwo). Uszkodzenia są od razu zaznaczone do naprawy, więc drugie naciśnięcie zaczyna pracę. Każdą pozycję można zmienić na „zostaw”, wtedy uszkodzenie zostaje w aucie.

Listę można ułożyć już w alei serwisowej, w czasie jazdy: `T`, na padzie krzyżak w dół, na kierownicy „Akcja”, w VR spust. Po zatrzymaniu w boksie lista otwiera się sama i wystarczy ją zatwierdzić. Kto kieruje klawiaturą, zmienia wiersze myszą, a na padzie działa wtedy tylko krzyżak.

W trakcie pracy można zmienić zdanie: krótkie naciśnięcie `Backspace` (pad `B`, kierownica „Przerwij”, VR gałka w dół) otwiera listę z tym, co zostało. Skończone prace zostają. Rozkręconą część, z której rezygnujesz, składasz z powrotem, a maska zostaje otwarta, jeśli pod nią dochodzi coś nowego. Pracy, którą robi kolega, nie można odznaczyć.

- **Koła**: stare, nowe z wybraną mieszanką albo samo dokręcenie luźnego; każde osobno lub wszystkie naraz.
- **Wahacze, zderzaki, boki, spojler, przednia szyba, silnik**: wymień albo zostaw.
- **Paliwo**: wybierasz litry (strzałki po 1 L, spacja po 5 L), a potem tankujesz, trzymając „Pracę”.

Strzałki góra/dół wybierają wiersz, lewo/prawo zmieniają wartość. Na kierownicy wiersz wybierają „Poprzednia” i „Następna”, a wartość zmienia „Akcja”. W VR patrzysz na wiersz albo używasz gałki.

Przy każdej pozycji jest szacowany czas, a przy „Zacznij” suma. Gdy zostawiasz uszkodzenie, lista mówi, jaki będzie skutek.

## Ręczny setup (opcja)

`MANUAL_SETUP = 1` włącza tryb, w którym kierowca wczytuje setup raz, a potem każdą zmianę robi sam przy aucie.

1. Do pierwszego wyjazdu z boksu setup wczytuje się i ustawia w menu gry jak zwykle. Kto wyjechał bez wczytania pliku, może go wczytać raz później.
2. Później nową wartość wybiera się w menu gry, a auto stoi zablokowane w boksie, dopóki zmiana nie zostanie zrobiona ręcznie. Po wyjściu z menu lista prac otwiera się sama.
3. Cofnięcie wartości w menu zwalnia auto od razu. Wczytanie drugiego pliku oznacza zrobienie wszystkich różnic ręcznie.

- **Przy kole na ziemi**: ciśnienie, pochylenie, zbieżność, amortyzatory (kliki).
- **Przy zdjętym kole**: sprężyna, wysokość zawieszenia, ograniczniki skoku.
- **Od spodu**: stabilizatory, dyferencjał, przełożenia.
- **Na końcu**: skrzydła, pokrętła w kabinie, ustawienia z laptopa.

Kręcenie: przytrzymaj „Pracę”, aż wskazówka wejdzie w zielone pole, puść i zablokuj nakrętką. Na `TRUDNY` kierunek wybiera kierowca, na `EKSPERT` nie ma zielonego pola.

Paliwo i opony się nie liczą, mają własne pozycje na liście. Pokrętła zmieniane w kokpicie w czasie jazdy są wolne. Zmiana na polach startowych daje ostrzeżenie, a bez cofnięcia start z boksu. Powrót na serwer w tej samej sesji nie daje nowego wczytania. Prace przy setupie robi tylko właściciel auta.

## Poziomy trudności

Poziom wybiera administrator w `DIFFICULTY`, więc na całym serwerze jest taki sam.

| | `LATWY` | `NORMALNY` | `TRUDNY` | `EKSPERT` |
|---|---|---|---|---|
| Dobry moment | 90-135 Nm, klucz sam puszcza | 100-130 Nm | 104-122 Nm | 105-121 Nm |
| Zielone pole i „PUŚĆ” | tak | tak | tak | nie, widać tylko liczbę Nm |
| Wybór następnej śruby | sam przeskakuje | sam przeskakuje | wybiera kierowca | wybiera kierowca |
| Koło dokręcane na krzyż | nie | nie | tak, z podpowiedzią | tak, bez podpowiedzi |
| Śruby części | przytrzymanie | przytrzymanie | z momentem, zła do poprawy | z momentem, zła do poprawy |
| Klej szyby | przytrzymanie | przytrzymanie | puść na końcu krawędzi | puść na końcu krawędzi |
| Zbieżność, ile może zostać | 0,8 mm, sama staje | 0,6 mm | 0,4 mm | 0,3 mm, bez zielonego pola |

Śruba koła dokręcona obok poprzedniej, a nie po drugiej stronie, liczy się jak źle dokręcona. Dotyczy to kół z co najmniej czterema śrubami. Każdy poziom ma osobną tabelę najszybszych napraw.

## Awarie

`FAULTS` przyjmuje `PROSTE`, `SREDNIE`, `WSZYSTKO` albo listę nazw po przecinku. Minus wyłącza jedną rzecz, np. `FAULTS = WSZYSTKO, -skrzynia`.

| Nazwa | Poziom | Skutek na torze | Gdzie się naprawia |
|---|---|---|---|
| `zderzak`, `wahacz`, `silnik`, `skrzydlo`, `szyba` | proste | jak dotąd | |
| `cewka` | średnie | silnik przerywa, wyraźnie mniej mocy | pod maską |
| `swiece` | średnie | silnik przerywa rzadziej, trochę mniej mocy | pod maską, pod cewkami |
| `filtr` | średnie | mniej mocy | pod maską |
| `chlodnica` | średnie | woda się grzeje, potem spada moc i niszczy się silnik | pod maską |
| `drazek` | średnie | kierownica krzywo, auto ściąga | przy zdjętym kole, potem zbieżność |
| `kapec` | średnie | powoli schodzi powietrze, po kilku minutach opona pęka | nowa opona |
| `turbo` | wszystko | duża strata mocy (tylko auta z turbo) | pod maską |
| `pompa` | wszystko | silnik gaśnie na pełnym gazie | pod maską |
| `alternator` | wszystko | spada napięcie, gasną światła, w końcu silnik przerywa | pod maską |
| `wydech` | wszystko | bardzo głośno, trochę mniej mocy | od spodu, w bolidzie z góry |
| `wyciek` | wszystko | spada ciśnienie oleju, za autem zostają śliskie plamy | od spodu, potem dolewka |
| `zaciecie` | wszystko | skrzynia zgrzyta, a po kilku zmianach zostaje na biegu, na którym jedziesz | od spodu |
| `bieg` | wszystko | jeden bieg czasem, a potem nigdy nie wchodzi; w sekwencyjnej auto na nim nie ciągnie i trzeba go ominąć, z drążkiem H zostaje luz | od spodu |
| `wyskakuje` | wszystko | jeden bieg wyskakuje pod gazem, coraz częściej (w sekwencyjnej na chwilę ginie napęd) | od spodu |
| `skrzynia` | wszystko | włącza trzy powyższe | od spodu |
| `hamulec` | wszystko | ściąga i słabiej hamuje | przy zdjętym kole |
| `lozysko` | wszystko | huczy koło, mniej przyczepności | przy zdjętym kole |
| `swiatla`, `wycieraczki`, `drs` | wszystko | nie działają | przy aucie |

Olej cieknie tylko po mocnym uderzeniu. Lekki kontakt kołem może skrzywić sam drążek, mocniejszy także wahacz.

### Sprawiedliwe awarie

- **Same z siebie:** `FAULT_LAPS = 10` oznacza awarię średnio co 10 okrążeń (odstęp waha się o 25%). Wszyscy mają wspólny plan, który gry uzgadniają między sobą. Kto dołączy później, przejmuje plan reszty.
  - `TA_SAMA`: każdy dostaje tę samą awarię na tym samym swoim okrążeniu i w tym samym miejscu toru. Turbo, DRS i wycieraczek w planie nie ma, bo nie każde auto je ma.
  - `PODOBNA`: ten sam moment, ale awarie różne, z czasem naprawy różniącym się najwyżej o 25% (przy krótkich naprawach o 2,5 s).
  - `BRAK`: każdy losuje sam.
- **Z uderzeń:** taka sama siła uderzenia daje podobny łączny czas naprawy. Losowe jest tylko to, co się zepsuło.
- Na pierwszym okrążeniu i na dwóch ostatnich (gdy wyścig ma ustaloną liczbę okrążeń) nic nie psuje się samo.
- Wyrównany jest czas samej naprawy. Uszkodzenia nadwozia i zawieszenia liczy gra, a pomyłki w diagnostyce kosztują tyle, ile kosztują.

### Diagnostyka

- `LATWA`: lista od razu mówi, co się zepsuło.
- `KOMPUTER`: widać objaw. Podłączasz komputer, a on wskazuje układ (np. zapłon). Potem sprawdzasz części albo od razu wymieniasz.
- `TRUDNA`: widać tylko objaw i części, które mogą być zepsute. Zła decyzja kosztuje czas, a objaw zostaje.

Stan części w procentach widać po sprawdzeniu i po wyjęciu starej. Usterki kół (drążek, hamulec, łożysko) znajduje się, oglądając koła. To, co widać lub słychać (wydech, wyciek, chłodnica, skrzynia, światła), jest nazwane od razu.

### Zbieżność

Ustawia się ją po wymianie drążka, gdy auto stoi już na kołach. Skręcasz drążek w jedną albo drugą stronę, aż wskaźnik wejdzie w zielone pole, i blokujesz nakrętką. Po wymianie wahacza nie trzeba tego robić.

### Olej na torze

Plamę rysuje u siebie każdy gracz za autem, z którego cieknie. Kto dołączy później, zobaczy tylko nowe plamy. Poziom oleju widać wyłącznie na bagnecie podczas dolewania, a na wskaźniku jest ciśnienie.

## Okna

Panel z instrukcją, listę prac i wskaźniki przeciągasz myszą, gdy auto stoi (listę prac za górny pasek). W **FR Pit Repair: sterowanie** jest rozmiar, włączenie wskaźników i powrót na domyślne miejsca, a w VR odległość i wysokość.

## Mechanik i śruby

Mechanik to własny model (`crew_v2.zip`, pobierany raz przez każdego gracza), który skrypt ustawia przy aktualnej śrubie. Widać go też przy autach innych graczy. Kierowca może go wyłączyć w panelu „FR Pit Repair: sterowanie”. W VR widać tylko narzędzie, bo mechanikiem jest sam kierowca.

Skrypt sam odczytuje z modelu, ile śrub ma koło. Gdy się pomyli, wpisz auto w `NUTS_CARS`.

## Podnośnik

Podnośnik stoi pod środkiem progu i unosi całą stronę auta. Kolejność: lewa strona w górę, oba lewe koła, lewa strona w dół, potem to samo z prawej. Strona zostaje w górze, dopóki jest na niej jeszcze koło do zrobienia.

## Skutki tego, co zostawisz

- **Luźne koło**: ściąga na bok i wydłuża hamowanie, coraz mocniej z każdym metrem, w końcu odpada.
- **Krzywy spojler**: mniej przyczepności z tyłu, im szybciej, tym bardziej.
- **Pęknięta szyba**: rysy i lekkie zmatowienie w kabinie, także w VR.
- **Wahacz, nadwozie, silnik, przebita opona**: skutki liczy sama gra.

## Pomoc kolegi

Kierowca z tego samego zespołu (nazwa zespołu na liście startowej serwera) może pomagać, gdy stoi w alei serwisowej, a jego auto nie wymaga naprawy.

- **Osobna praca:** przytrzymuje SPACJĘ, wybiera z listy wolną pracę przy Twoim aucie (np. lewe tylne koło) i robi ją sam, od podnośnika do dokręcenia. Gdy ta strona auta już wisi, nie podnosi jej drugi raz. Gdy ktoś ją właśnie podnosi, koła z tej strony pojawią się na liście za chwilę. Ty w tym czasie robisz swoją. Kto skończy pierwszy, bierze następną wolną. Gdy zostanie tylko praca kolegi, czekasz na niego.
- **Przyspieszanie:** gdy wolnych prac już nie ma, trzyma SPACJĘ, a Twoje odkręcanie, przykręcanie i tankowanie idzie o 60% szybciej.

Źle dokręcone przez kolegę koło będzie luźne u Ciebie. Gdy kolega przerwie albo straci połączenie, praca wraca na Twoją listę. Tankować może tylko właściciel auta. Czas trafia do tabeli na nazwisko tego, kto zrobił pracę.

## Co widzą inni

Nad naprawianym autem wisi napis, co się dzieje i od jak dawna. Słychać klucz, a zdjęte koła znikają. Po naprawie na czacie jest podsumowanie z czasami.

## Tabela najszybszych napraw

Osobno dla koła, koła z wahaczem, zderzaków, boków, spojlera i szyby, oraz osobno dla napraw z pomocą kolegi. Koło z choć jedną źle dokręconą nakrętką się nie liczy.

Tabela jest w nowym czacie CSP: ikona żarówki, **FR Pit Repair: najszybsze naprawy**. Przycisk **Kopiuj tabelę na Discorda** wkłada ją do schowka. Każdy kierowca ma u siebie kopię, a gry uzupełniają je między sobą, więc nie trzeba żadnej bazy. Każdy serwer (adres i port) ma własną tabelę.

**Bez gry:** ta sama tabela jest na stronie internetowej (`RECORDS_URL`), także z przyciskiem do kopiowania na Discorda. Gra wysyła tam rekordy sama. Strona to Cloudflare Worker z katalogu [worker](worker/worker.js), z bazą D1 podłączoną pod nazwą `DB`. Przyjmuje czasy tylko z serwerów wpisanych na początku pliku (`SERVERS`).

## Sterowanie

| Czynność | Klawiatura | Pad | Kierownica | Mysz | VR |
|---|---|---|---|---|---|
| Praca | spacja | A | przycisk „Akcja” | lewy przycisk na śrubie | spust |
| Inna śruba | strzałki | krzyżak | „Poprzednia” / „Następna” | najedź kursorem | spójrz albo dotknij dłonią |
| Taśma | T | X | wybierz niebieski punkt | niebieski punkt | niebieski punkt |
| Zmiana listy w trakcie pracy (naciśnij) | Backspace | B | „Przerwij” | Backspace | gałka w dół |
| Przerwanie (przytrzymaj) | Backspace | B | „Przerwij” | Backspace | Backspace |

Przyciski kierownicy przypisuje się w grze: nowy czat CSP, ikona żarówki, **FR Pit Repair: sterowanie**. W VR można używać także klawiatury, pada i kierownicy.

Podnośnik: przed zdjęciem koła wsuń go pod próg i pompuj kolejnymi naciśnięciami „Pracy”. Po dokręceniu koła opuść auto, przytrzymując ten sam przycisk.

Dokręcanie nakrętek koła: trzymaj i puść na zielonym (100-130 Nm na poziomie normalnym). Jedna źle dokręcona nakrętka daje drgania kierownicy. Dwie lub więcej: koło odpada po 1500 m. Zanim odpadnie, można zjechać do boksu i je dokręcić (zerwane nakrętki trzeba najpierw wymienić).

## Ustawienia `[FR_PIT_REPAIR]`

| Klucz | Domyślnie | Opis |
|---|---|---|
| `LANGUAGE` | `EN` | `EN` albo `PL` |
| `FAULTS` | `PROSTE` | jakie awarie mogą wystąpić, patrz „Awarie” |
| `FAULTS_FROM` | `BLEDY` | `BLEDY` = z uderzeń i przekręcania silnika, `LOSOWE` = same z siebie, `OBA` |
| `FAULT_CHANCE` | `1` | mnożnik szansy na awarię po uderzeniu, `0.5` = o połowę rzadziej |
| `FAULT_LAPS` | `0` | awaria sama z siebie średnio co tyle okrążeń, np. `10`; `0` = wyłączone (przy `LOSOWE` i `OBA` wtedy co 10) |
| `FAULT_MINUTES` | `0` | to samo w minutach jazdy; gdy większe od 0, zastępuje okrążenia |
| `FAULT_FAIR` | `TA_SAMA` | `TA_SAMA`, `PODOBNA` albo `BRAK`, patrz „Sprawiedliwe awarie” |
| `FAULT_MAX_SECS` | `90` | uderzenia nie dołożą awarii ponad tyle sekund łącznej naprawy |
| `DIAGNOSTICS` | `KOMPUTER` | `LATWA`, `KOMPUTER` albo `TRUDNA`, patrz „Diagnostyka” |
| `GAUGES` | `1` | `1` = okno z ciśnieniem oleju, temperaturą wody i paliwem |
| `OIL_SLIP` | `40` | ile procent przyczepności zabiera plama oleju |
| `OIL_MINUTES` | `5` | po ilu minutach plama znika |
| `OIL_EMPTY_MIN` | `4` | po ilu minutach jazdy z wyciekiem kończy się olej |
| `OIL_WARNING` | `1` | `1` = ostrzeżenie przed plamą z nazwiskiem kierowcy, z którego auta cieknie |
| `HOOD_PART` | lista nazw | nazwy maski w modelu auta, gdy nie da się jej znaleźć po kształcie |
| `DIFFICULTY` | `NORMALNY` | poziom trudności: `LATWY`, `NORMALNY`, `TRUDNY`, `EKSPERT` |
| `NUTS` | `5` | nakrętki na koło, gdy nie da się ich odczytać z modelu auta, `1` = centralna |
| `NUTS_CARS` | puste | liczba śrub dla wybranych aut, np. `ks_porsche*:5, rss_gt*:1` |
| `MECHANIC` | `1` | `1` = przy aucie widać mechanika z narzędziami |
| `BODY_MIN` | `15` | od jakiego uszkodzenia nadwozia (km/h) trzeba naprawiać |
| `SUSP_MIN` | `0.05` | od jakiego uszkodzenia zawieszenia (0-1) |
| `ENGINE_MIN` | `700` | poniżej tej wartości silnik wymaga naprawy (nowy ma 1000) |
| `ENGINE_SECS` | `8` | czas naprawy silnika w sekundach |
| `TAPE_SECS` | `4` | czas oklejania taśmą w sekundach |
| `TAPE_KEEPS` | `0.5` | ile uszkodzenia zostaje po oklejeniu |
| `BLOCK_AUTO_REPAIR` | `1` | `1` = zwykły pit stop nie naprawia auta za kierowcę |
| `KEEP_AFTER_TELEPORT` | `1` | `1` = teleport do boksu w wyścigu nie kasuje uszkodzeń |
| `WHEEL_LOSS` | `1` | `1` = źle dokręcone koło może odpaść |
| `WHEEL_LOSS_M` | `1500` | po ilu metrach |
| `FRONT_PART`, `REAR_PART` | lista nazw | nazwy zderzaków w modelu auta |
| `USE_JACK` | `1` | `1` = koło można zdjąć dopiero po podniesieniu auta |
| `JACK_PUMPS` | `2` | ile razy trzeba pompnąć do wymiany kół (na każdym poziomie tyle samo) |
| `JACK_PUMPS_HIGH` | `4` | ile razy, gdy auto musi być wyżej, np. do wydechu |
| `JACK_HIGH_M` | `0.2` | na ile metrów unosi się auto do pracy od spodu |
| `JACK_LIFT_M` | `0.1` | na ile metrów unosi się auto |
| `CUT_BUMPERS` | `1` | `1` = zderzak wtopiony w karoserię jest wycinany z modelu |
| `FRONT_CUT_M` | `0` | wysokość cięcia przodu w metrach od ziemi, `0` = skrypt dobiera ją do auta |
| `REAR_CUT_M` | `0` | to samo dla tyłu |
| `WING_PART` | lista nazw | nazwy spojlera w modelu auta |
| `WING_MIN` | `40` | od jakiego uszkodzenia tyłu do wymiany jest też spojler |
| `GLASS_MIN` | `40` | od jakiego uszkodzenia przodu pęka szyba, gdy gra nie podaje jej stanu |
| `LANE_LIST` | `1` | `1` = listę prac można ułożyć już w alei serwisowej |
| `MANUAL_PIT` | `1` | `1` = mechanicy gry nie tankują i nie zmieniają opon; to, co kierowca zaznaczy w oknie pit stopu gry (opony, paliwo), samo zaznacza się na liście prac |
| `MANUAL_SETUP` | `0` | `1` = setup można wczytać raz, potem każdą zmianę kierowca robi ręcznie przy aucie |
| `SETUP_FREE` | puste | pozycje, które dalej wolno zmieniać w menu, np. `PRESSURE_*, FRONT_BIAS` |
| `MECHANIC_URL` | adres `crew_v2.zip` | skąd gra pobiera model mechanika |
| `FUEL_LPS` | `3` | litry na sekundę przy tankowaniu |
| `FUEL_SIDE` | `R` | strona wlewu: `L` albo `R` |
| `EFFECTS` | `1` | `1` = nienaprawione uszkodzenia przeszkadzają w jeździe |
| `HELP` | `TEAM` | kto może pomagać: `TEAM`, `ALL` (każdy) albo `OFF` |
| `HELP_SPEED` | `0.6` | o ile szybciej idzie praca z pomocnikiem (0.6 = 60%) |
| `SHOW_OTHERS` | `1` | `1` = inni widzą i słyszą naprawę |
| `CHAT` | `1` | `1` = podsumowanie naprawy na czacie |
| `RECORDS` | `1` | `1` = tabela najszybszych napraw |
| `RECORDS_SEASON` | `2` | zmień numer, żeby zacząć tabelę od zera |
| `RECORDS_URL` | adres strony | strona z tabelą, puste = tabela tylko w grze |
| `SOUNDS` | `1` | `1` = dźwięki |
| `TEST_MODE` | `0` | `1` = przyciski „Rozbij przód” i inne na górze okna sterowania oraz osobne okno „FR Pit Repair: test uszkodzeń” ze wszystkimi awariami włączonymi w `FAULTS` |

## Lista do sprawdzenia w grze

Bez rozbijania auta: stań w swoim boksie i użyj przycisków testowych w panelu sterowania.

- [ ] W Lua Debug jest „Server Script” z wpisem `[FRPR] v0.19.0 loaded`, a pod nim `settings: TEST_MODE 1, FAULTS ...`.
- [ ] Po „Rozbij przód” w boksie pojawia się „Przytrzymaj SPACJA”.
- [ ] Kamera wychodzi z auta, a punkty leżą na kole i na zderzaku.
- [ ] Podnośnik wjeżdża pod auto, przy pompowaniu auto się unosi, wisi spokojnie i miękko opada.
- [ ] Zdjęte koło kładzie się obok auta, a przy zakładaniu wraca na piastę.
- [ ] Tarcza hamulcowa i zawieszenie zostają na aucie.
- [ ] Krzywy wahacz zjeżdża na ziemię, a nowy wchodzi na jego miejsce.
- [ ] Zderzak odjeżdża na bok i wraca, a lakier na nim i na aucie wygląda normalnie.
- [ ] Po naprawie paliwo i zużycie pozostałych opon są takie jak przed nią.
- [ ] Lista prac otwiera się w boksie, strzałki i spacja działają, pominięte uszkodzenie zostaje.
- [ ] Nowe koło ma wybraną mieszankę, a stare zachowuje zużycie.
- [ ] Pęknięta przednia szyba jest na liście i po wymianie jest cała.
- [ ] Spojler schodzi po „Rozbij tył” i wraca.
- [ ] Tankowanie dolewa wybraną liczbę litrów, a mechanicy gry nie tankują.
- [ ] Słychać klucz, podnośnik i tankowanie, głośność jest dobra.
- [ ] Drugi gracz widzi napis nad autem i słyszy naprawę, a zdjęte koło u niego znika.
- [ ] Kolega z zespołu może wziąć osobną pracę, obaj widzicie zdjęte koła, a auto stoi spokojnie na dwóch podnośnikach.
- [ ] Gdy nie ma wolnych prac, trzymanie SPACJI przyspiesza naprawę.
- [ ] Rekord pojawia się na stronie internetowej.
- [ ] Rekord pojawia się w tabeli u obu graczy i zostaje po ponownym wejściu na serwer.
- [ ] Rysy na szybie wyglądają dobrze z kabiny.
- [ ] Prawdziwa kraksa: zawieszenie jest naprawione, auto jedzie prosto.
- [ ] Zwykły pit stop (paliwo, opony) nie naprawia nadwozia.
- [ ] Podpowiedź zmienia się po użyciu pada, kierownicy i myszy.
- [ ] VR: panel jest czytelny, wzrok wybiera śrubę, spust działa, wysokość kamery jest dobra.

Gdy coś nie działa, przydadzą się `Dokumenty\Assetto Corsa\logs\custom_shaders_patch.log` (wpisy `[FRPR]`) i zrzut ekranu.
- [ ] Mechanik klęka przy kole, a klucz kręci się na wybranej śrubie.
- [ ] Auta V8 mają jedną centralną śrubę, MX-5 cztery.
- [ ] Na trzech monitorach widać punkty na kole i podgląd śrub obok panelu.
- [ ] Podnośnik unosi oba koła jednej strony i auto stoi spokojnie, także z obiema stronami w górze.
- [ ] W bolidzie nos schodzi razem ze skrzydłem, a tylne skrzydło w całości.
- [ ] `DIFFICULTY = TRUDNY`: po każdej śrubie trzeba wybrać następną, a koło dokręca się na krzyż.
- [ ] `DIFFICULTY = EKSPERT`: przy dokręcaniu widać tylko liczbę Nm.
- [ ] `TEST_MODE = 1` i `FAULTS = WSZYSTKO`: w oknie „test uszkodzeń” (ikona żarówki w czacie) przyciskiem wywołujesz każdą awarię po kolei.
- [ ] Cewka: silnik naprawdę przerywa, a turbo i filtr odbierają odczuwalnie dużo mocy.
- [ ] Maska się otwiera, a pod nią widać silnik.
- [ ] Wydech: auto wysoko w górze (4 pompnięcia), mechanik leży pod autem, na torze jest głośno także u innych.
- [ ] Skrzynia: zacięcie, bieg, który nie wchodzi, i wyskakujący bieg; czy okrążenie zostaje ważne.
- [ ] Wyciek: plamy widać na asfalcie, a auto z tyłu się na nich ślizga.

- [ ] `MANUAL_SETUP = 1`: po zmianie w menu gry lista otwiera się sama, auto stoi do końca pracy, a potem jedzie.
- [ ] `MANUAL_SETUP = 1`: późne wczytanie pliku jest wolne dokładnie raz (w logu `setup file loaded`).

## Znane ograniczenia

- Ręczny setup: gra pozwala skryptowi tylko czytać wartości, dlatego wybiera się je w menu gry, a przy aucie wykonuje pracę. Ciśnienia i skrzydła ustawione w oknie pit stopu gry może nadal zmienić obsługa z gry.
- Awarie silnika i skrzyni używają tylko funkcji, które według opisu CSP nie unieważniają okrążenia. W grze trzeba to jeszcze potwierdzić, tak samo jak siłę przerywania (w logu jest wpis `power cut`).
- Wahacz jest dorobiony przez skrypt (prosty kształt), bo większość modeli nie ma go osobno.
- Drzwi i boki mają jeden krok „Wymień uszkodzoną część” i nie schodzą z auta.
- Inni widzą zdjęte koła, zderzaki, spojler, szybę i maskę, ale tylko z bliska i gdy sami stoją albo są w alei serwisowej (wycinanie części z modelu na chwilę zatrzymuje obraz). Drobnych części z silnika nie widzą.
- Funkcje gry od awarii (strata mocy, przerywanie, blokada biegów, światła, DRS) są sprawdzone tylko na symulacji. Siła straty mocy może wymagać poprawki.
- Wydech, miska olejowa, drążek, tarcza hamulcowa i części silnika to proste kształty rysowane przez skrypt.
- Zawieszenie naprawiane jest osobno dla każdego koła. Gdy gra tego nie przyjmie, skrypt przywraca całe auto, a potem oddaje paliwo, zużycie opon i nienaprawione uszkodzenia.
- Szybę można wymienić tylko w autach, których model ma pęknięcia przedniej szyby (np. MX-5, AMG GT3, RSS Shadow V8; Supercars Gen3 i stock cary ich nie mają).
- Opis CSP mówi, że położenie dłoni w VR jest dokładne tylko na sprzęcie Oculus. Na innych goglach wybieraj śruby wzrokiem.

## Zmiany

- **0.19.0**: opcjonalny ręczny setup (`MANUAL_SETUP`, `SETUP_FREE`); kilka zmian listy z rzędu w trakcie pracy nie każe już odkręcać koła, które leży obok auta; krótkie komunikaty widać także przy panelu w boksie.
- **0.18.0**: zerwany gwint nakrętki koła można wymienić od razu (odkręcenie nakrętki, wybicie szpilki, nowa szpilka, dokręcenie) albo zostawić i jechać z ryzykiem; napisy w VR (i napis nad naprawianym autem) nie są już do góry nogami; po zjeździe uszkodzonym autem lista prac otwiera się sama, okno pit stopu gry jest w boksie schowane, a mechanicy gry nie blokują rozpoczęcia pracy.
- **0.17.0**: tankowanie z kanistra wyścigowego prosto do wlewu; skrypt sam znajduje okrągły wlew w modelu auta (np. Supercars Gen3, AMG GT3), a gdy go nie ma, dokłada gniazdo na boku; mechanik stawia kanister na ziemi przed laniem i po nim; kamera pokazuje wlew.
- **0.16.0**: listę prac można zmienić w trakcie naprawy i ułożyć już w alei serwisowej; awarie silnika i skrzyni nie używają już funkcji, które unieważniają okrążenie; z daleka mechanik ma lekki model (ok. 6 tys. trójkątów zamiast 60 tys.).
- **0.15.3**: mechanik jest przy aucie od pierwszej chwili (wcześniej startował z początku układu toru i biegł do boksu); kółko myszy przewija listę prac.
- **0.15.1**: mechanik jest widoczny od początku naprawy; głowa i tułów nie wchodzą w nadwozie, a do głęboko schowanych śrub mechanik używa przedłużki.
- **0.15.0**: nowy mechanik (własny model z logo FR Mods, pobierany raz, ok. 3,6 MB); opony i paliwo zaznaczone w oknie pit stopu gry przechodzą na listę prac, a gra nie zakłada opon za kierowcę.
- **0.14.3**: na dole listy prac zawsze widać, czym zatwierdzić (klawisz `T`, na padzie `X`, myszą zielony przycisk) i czym zamknąć; po ESC w grze online auto zostaje na podnośniku.
- **0.14.2**: mechanik z gry zamiast prostej postaci (skrypt podawał grze ścieżkę, której nie przyjmowała); auto na podnośniku idzie w górę od razu po pompnięciu.
- **0.14.1**: osobne okno „test uszkodzeń”, przyciski kraksy na górze okna sterowania, napis czy tryb testowy jest włączony, ustawienia w logu; naprawiona odwrócona blokada DRS przy awarii DRS i położenie wskaźników w VR.
- **0.14.0**: częstotliwość awarii w okrążeniach (`FAULT_LAPS`) albo minutach; sprawiedliwe awarie (`FAULT_FAIR`) i limit łącznej naprawy; błąd przy jednym mechaniku nie wyłącza pozostałych, skrypt próbuje ponownie, a gdy modelu z gry nie da się użyć, rysuje prostą postać; powód widać w oknie sterowania; ponawianie prób przejęcia kamery.
- **0.13.0**: trzy usterki skrzyni zamiast losowej blokady: zacięcie na jednym biegu, bieg, który nie wchodzi, i wyskakujący bieg; każda narasta i ma osobną nazwę w `FAULTS`.
- **0.12.0**: 17 nowych awarii wybieranych przez administratora (`FAULTS`), diagnostyka, otwierana maska i silnik, praca pod autem, wyciek oleju ze śliskimi plamami, głośny wydech, wskaźniki i okna do przesuwania; szyba na klej zamiast momentu; centralna nakrętka pistoletem ok. 500 Nm; sworzeń wahacza; drążek i zbieżność; podnośnik 2 pompnięcia do kół, 4 do pracy od spodu; inni widzą zdjęty zderzak, spojler, szybę i otwartą maskę; listy po przecinku w ustawieniach działają (gra oddawała tylko pierwszą pozycję).
- **0.11.0**: cztery poziomy trudności wybierane przez administratora (`DIFFICULTY`), każdy z osobną tabelą najszybszych napraw.
- **0.10.0**: bolidy: nos schodzi w całości razem z przednim skrzydłem, śruby są na łączeniu nosa z kadłubem; tylne skrzydło z płytami bocznymi wymienia się osobno (sprawdzone na modelach sześciu bolidów).
- **0.9.0**: podnośnik unosi całą stronę auta, więc przy dwóch kołach po tej samej stronie podnosi się raz, a przy czterech dwa razy; kolega bierze drugie koło podniesionej strony bez pompowania; po przerwaniu między kołami skrypt każe opuścić auto; do tabeli liczy się czas pracy przy kole, bez podnoszenia i opuszczania.
- **0.8.0**: przy aucie pracuje widoczny mechanik (model z gry): kręci kluczem albo pistoletem, zdejmuje i przenosi koło, zderzak, spojler i szybę, pompuje podnośnik; liczba i miejsce śrub odczytane z modelu koła, więc auta z centralną śrubą mają jedną; na trzech monitorach punkty rysowane na ekranie i dodatkowy podgląd śrub obok panelu.
- **0.7.0**: kolega z zespołu może robić osobną pracę przy Twoim aucie; tabela najszybszych napraw na stronie internetowej.
- **0.6.0**: skutki uszkodzeń, które zostawisz; czas przy każdej pracy; dźwięki; inni widzą i słyszą naprawę; pomoc kolegi z zespołu; tabela najszybszych napraw z kopiowaniem na Discorda.
- **0.5.0**: lista prac z wyborem, co naprawić, a co zostawić; nowe koła z wybraną mieszanką albo stare; wymiana pękniętej przedniej szyby i spojlera; ręczne tankowanie; skrypt sam rozpoznaje zderzaki i dobiera cięcie do auta (sprawdzone na modelach 11 aut).
- **0.4.1**: skrypt znajduje zderzak w modelu auta (0.3.0 odrzucał wszystkie części po nazwach); luźne koło można dokręcić w boksie, zanim odpadnie.
- **0.4.0**: działający podnośnik, obowiązkowy przed zdjęciem koła; nowy, pewniejszy sposób zdejmowania zderzaka (w 0.3.0 zostawał na aucie).
- **0.3.0**: przedni i tylny zderzak odjeżdżają na bok (także wtopione w karoserię); krzywy wahacz wychodzi, a nowy wchodzi na jego miejsce.
- **0.2.0**: zdjęte koło naprawdę schodzi z auta i leży obok (wcześniej zostawało na miejscu); osobny krok dla aut ze zderzakiem wtopionym w karoserię; w logu nazwy znalezionych części.
- **0.1.0**: pierwsza wersja testowa.

(c) 2026 Maciej Szczepaniak. Wszelkie prawa zastrzeżone.
