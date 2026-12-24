# FR Pit Repair 0.11.0 (wersja testowa)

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
TEST_MODE = 1
```

   Adres z `main` zawsze wczytuje najnowszą wersję (po zmianie może to potrwać kilka minut). Na wyścig wpisz zamiast `main` identyfikator zapisu (commit), wtedy skrypt się nie zmieni.

3. Ustaw na serwerze uszkodzenia (Damage) powyżej 0%.
4. Na prawdziwy wyścig ustaw `TEST_MODE = 0`.

## Lista prac

W swoim boksie przytrzymaj „Pracę”, a otworzy się lista. Działa także w sprawnym aucie (opony, paliwo). Uszkodzenia są od razu zaznaczone do naprawy, więc drugie naciśnięcie zaczyna pracę. Każdą pozycję można zmienić na „zostaw”, wtedy uszkodzenie zostaje w aucie.

- **Koła**: stare, nowe z wybraną mieszanką albo samo dokręcenie luźnego; każde osobno lub wszystkie naraz.
- **Wahacze, zderzaki, boki, spojler, przednia szyba, silnik**: wymień albo zostaw.
- **Paliwo**: wybierasz litry (strzałki po 1 L, spacja po 5 L), a potem tankujesz, trzymając „Pracę”.

Strzałki góra/dół wybierają wiersz, lewo/prawo zmieniają wartość. Na kierownicy wiersz wybierają „Poprzednia” i „Następna”, a wartość zmienia „Akcja”. W VR patrzysz na wiersz albo używasz gałki.

Przy każdej pozycji jest szacowany czas, a przy „Zacznij” suma. Gdy zostawiasz uszkodzenie, lista mówi, jaki będzie skutek.

## Poziomy trudności

Poziom wybiera administrator w `DIFFICULTY`, więc na całym serwerze jest taki sam.

| | `LATWY` | `NORMALNY` | `TRUDNY` | `EKSPERT` |
|---|---|---|---|---|
| Dobry moment | 90-135 Nm, klucz sam puszcza | 100-130 Nm | 104-122 Nm | 105-121 Nm |
| Zielone pole i „PUŚĆ” | tak | tak | tak | nie, widać tylko liczbę Nm |
| Pompnięcia podnośnika | 4 | 6 | 8 | 11 |
| Wybór następnej śruby | sam przeskakuje | sam przeskakuje | wybiera kierowca | wybiera kierowca |
| Koło dokręcane na krzyż | nie | nie | tak, z podpowiedzią | tak, bez podpowiedzi |
| Śruby zderzaka, wahacza, spojlera i mocowanie szyby | przytrzymanie | przytrzymanie | z momentem, zła do poprawy | z momentem, zła do poprawy |

Śruba koła dokręcona obok poprzedniej, a nie po drugiej stronie, liczy się jak źle dokręcona. Dotyczy to kół z co najmniej czterema śrubami. Każdy poziom ma osobną tabelę najszybszych napraw.

## Mechanik i śruby

Mechanik to postać z gry (`content/objects3D/pitcrewtyre.kn5`), którą skrypt ustawia przy aktualnej śrubie. Widać go też przy autach innych graczy. Kierowca może go wyłączyć w panelu „FR Pit Repair: sterowanie”. W VR widać tylko narzędzie, bo mechanikiem jest sam kierowca.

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
| Przerwanie (przytrzymaj) | Backspace | B | „Przerwij” | Backspace | Backspace |

Przyciski kierownicy przypisuje się w grze: nowy czat CSP, ikona żarówki, **FR Pit Repair: sterowanie**. W VR można używać także klawiatury, pada i kierownicy.

Podnośnik: przed zdjęciem koła wsuń go pod próg i pompuj kolejnymi naciśnięciami „Pracy”. Po dokręceniu koła opuść auto, przytrzymując ten sam przycisk.

Dokręcanie nakrętek koła: trzymaj i puść na zielonym (100-130 Nm na poziomie normalnym). Jedna źle dokręcona nakrętka daje drgania kierownicy. Dwie lub więcej: koło odpada po 1500 m. Zanim odpadnie, można zjechać do boksu i je dokręcić (zerwane nakrętki trzeba najpierw wymienić).

## Ustawienia `[FR_PIT_REPAIR]`

| Klucz | Domyślnie | Opis |
|---|---|---|
| `LANGUAGE` | `EN` | `EN` albo `PL` |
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
| `JACK_PUMPS` | `6` | ile razy trzeba pompnąć na poziomie normalnym (łatwy 4, trudny 8, ekspert 11) |
| `JACK_LIFT_M` | `0.1` | na ile metrów unosi się auto |
| `CUT_BUMPERS` | `1` | `1` = zderzak wtopiony w karoserię jest wycinany z modelu |
| `FRONT_CUT_M` | `0` | wysokość cięcia przodu w metrach od ziemi, `0` = skrypt dobiera ją do auta |
| `REAR_CUT_M` | `0` | to samo dla tyłu |
| `WING_PART` | lista nazw | nazwy spojlera w modelu auta |
| `WING_MIN` | `40` | od jakiego uszkodzenia tyłu do wymiany jest też spojler |
| `GLASS_MIN` | `40` | od jakiego uszkodzenia przodu pęka szyba, gdy gra nie podaje jej stanu |
| `MANUAL_PIT` | `1` | `1` = mechanicy gry nie tankują, a szybkie menu pit stopu jest wyłączone |
| `FUEL_LPS` | `3` | litry na sekundę przy tankowaniu |
| `FUEL_SIDE` | `R` | strona wlewu: `L` albo `R` |
| `EFFECTS` | `1` | `1` = nienaprawione uszkodzenia przeszkadzają w jeździe |
| `HELP` | `TEAM` | kto może pomagać: `TEAM`, `ALL` (każdy) albo `OFF` |
| `HELP_SPEED` | `0.6` | o ile szybciej idzie praca z pomocnikiem (0.6 = 60%) |
| `SHOW_OTHERS` | `1` | `1` = inni widzą i słyszą naprawę |
| `CHAT` | `1` | `1` = podsumowanie naprawy na czacie |
| `RECORDS` | `1` | `1` = tabela najszybszych napraw |
| `RECORDS_SEASON` | `1` | zmień numer, żeby zacząć tabelę od zera |
| `RECORDS_URL` | adres strony | strona z tabelą, puste = tabela tylko w grze |
| `SOUNDS` | `1` | `1` = dźwięki |
| `TEST_MODE` | `0` | `1` = przyciski „Rozbij przód” i inne w panelu sterowania |

## Lista do sprawdzenia w grze

Bez rozbijania auta: stań w swoim boksie i użyj przycisków testowych w panelu sterowania.

- [ ] W Lua Debug jest „Server Script” z wpisem `[FRPR] v0.11.0 loaded`.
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

## Znane ograniczenia

- Wahacz jest dorobiony przez skrypt (prosty kształt), bo większość modeli nie ma go osobno.
- Drzwi i boki mają jeden krok „Wymień uszkodzoną część” i nie schodzą z auta.
- Inni kierowcy widzą brak koła, ale nie widzą zdjętych zderzaków ani części leżących obok auta.
- Zawieszenie naprawiane jest osobno dla każdego koła. Gdy gra tego nie przyjmie, skrypt przywraca całe auto, a potem oddaje paliwo, zużycie opon i nienaprawione uszkodzenia.
- Szybę można wymienić tylko w autach, których model ma pęknięcia przedniej szyby (np. MX-5, AMG GT3, RSS Shadow V8; Supercars Gen3 i stock cary ich nie mają).
- Opis CSP mówi, że położenie dłoni w VR jest dokładne tylko na sprzęcie Oculus. Na innych goglach wybieraj śruby wzrokiem.

## Zmiany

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
