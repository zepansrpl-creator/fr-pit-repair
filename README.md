# FR Pit Repair 0.4.1 (wersja testowa)

Skrypt online CSP do Assetto Corsa. Po kraksie kierowca zjeżdża do swojego boksu i sam naprawia auto: odkręca, wymienia i dokręca części. Na ekranie, a w VR na panelu obok auta, cały czas widać, co teraz nacisnąć.

## Włączenie na serwerze

1. Skrypt wczytuje się prosto z tego repo, niczego nie trzeba wgrywać na serwer.
2. W ACSM, w **CSP Extra Options** serwera TEST, dopisz:

```ini
[SCRIPT_...]
SCRIPT = "https://raw.githubusercontent.com/zepansrpl-creator/fr-pit-repair/main/fr_pit_repair.lua"

[FR_PIT_REPAIR]
LANGUAGE = PL
TEST_MODE = 1
```

   Adres z `main` zawsze wczytuje najnowszą wersję (po zmianie może to potrwać kilka minut). Na wyścig wpisz zamiast `main` identyfikator zapisu (commit), wtedy skrypt się nie zmieni.

3. Ustaw na serwerze uszkodzenia (Damage) powyżej 0%.
4. Na prawdziwy wyścig ustaw `TEST_MODE = 0`.

## Sterowanie

| Czynność | Klawiatura | Pad | Kierownica | Mysz | VR |
|---|---|---|---|---|---|
| Praca | spacja | A | przycisk „Akcja” | lewy przycisk na śrubie | spust |
| Inna śruba | strzałki | krzyżak | „Poprzednia” / „Następna” | najedź kursorem | spójrz albo dotknij dłonią |
| Taśma | T | X | wybierz niebieski punkt | niebieski punkt | niebieski punkt |
| Przerwanie (przytrzymaj) | Backspace | B | „Przerwij” | Backspace | Backspace |

Przyciski kierownicy przypisuje się w grze: nowy czat CSP, ikona żarówki, **FR Pit Repair: sterowanie**. W VR można używać także klawiatury, pada i kierownicy.

Podnośnik: przed zdjęciem koła wsuń go pod próg i pompuj kolejnymi naciśnięciami „Pracy”. Po dokręceniu koła opuść auto, przytrzymując ten sam przycisk.

Dokręcanie nakrętek koła: trzymaj i puść na zielonym (100-130 Nm). Jedna źle dokręcona nakrętka daje drgania kierownicy. Dwie lub więcej: koło odpada po 1500 m. Zanim odpadnie, można zjechać do boksu i je dokręcić (zerwane nakrętki trzeba najpierw wymienić).

## Ustawienia `[FR_PIT_REPAIR]`

| Klucz | Domyślnie | Opis |
|---|---|---|
| `LANGUAGE` | `EN` | `EN` albo `PL` |
| `NUTS` | `5` | nakrętki na koło, `1` = centralna |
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
| `JACK_PUMPS` | `6` | ile razy trzeba pompnąć |
| `JACK_LIFT_M` | `0.1` | na ile metrów unosi się auto |
| `CUT_BUMPERS` | `1` | `1` = zderzak wtopiony w karoserię jest wycinany z modelu |
| `FRONT_CUT_M` | `0.5` | wysokość cięcia przodu w metrach od ziemi (zmień, gdy tnie za wysoko lub za nisko) |
| `REAR_CUT_M` | `0.6` | to samo dla tyłu |
| `TEST_MODE` | `0` | `1` = przyciski „Rozbij przód” i inne w panelu sterowania |

## Lista do sprawdzenia w grze

Bez rozbijania auta: stań w swoim boksie i użyj przycisków testowych w panelu sterowania.

- [ ] W Lua Debug jest „Server Script” z wpisem `[FRPR] v0.4.1 loaded`.
- [ ] Po „Rozbij przód” w boksie pojawia się „Przytrzymaj SPACJA”.
- [ ] Kamera wychodzi z auta, a punkty leżą na kole i na zderzaku.
- [ ] Podnośnik wjeżdża pod auto, przy pompowaniu auto się unosi, wisi spokojnie i miękko opada.
- [ ] Zdjęte koło kładzie się obok auta, a przy zakładaniu wraca na piastę.
- [ ] Tarcza hamulcowa i zawieszenie zostają na aucie.
- [ ] Krzywy wahacz zjeżdża na ziemię, a nowy wchodzi na jego miejsce.
- [ ] Zderzak odjeżdża na bok i wraca, a lakier na nim i na aucie wygląda normalnie.
- [ ] Po naprawie paliwo i zużycie pozostałych opon są takie jak przed nią.
- [ ] Prawdziwa kraksa: zawieszenie jest naprawione, auto jedzie prosto.
- [ ] Zwykły pit stop (paliwo, opony) nie naprawia nadwozia.
- [ ] Podpowiedź zmienia się po użyciu pada, kierownicy i myszy.
- [ ] VR: panel jest czytelny, wzrok wybiera śrubę, spust działa, wysokość kamery jest dobra.

Gdy coś nie działa, przydadzą się `Dokumenty\Assetto Corsa\logs\custom_shaders_patch.log` (wpisy `[FRPR]`) i zrzut ekranu.

## Znane ograniczenia

- Wahacz jest dorobiony przez skrypt (prosty kształt), bo większość modeli nie ma go osobno.
- Drzwi i boki mają jeden krok „Wymień uszkodzoną część” i nie schodzą z auta.
- Inni kierowcy nie widzą zdejmowanych części.
- CSP nie ma osobnej naprawy zawieszenia, więc skrypt resetuje stan auta, a potem oddaje paliwo, zużycie opon i nienaprawione uszkodzenia.
- Opis CSP mówi, że położenie dłoni w VR jest dokładne tylko na sprzęcie Oculus. Na innych goglach wybieraj śruby wzrokiem.

## Zmiany

- **0.4.1**: skrypt znajduje zderzak w modelu auta (0.3.0 odrzucał wszystkie części po nazwach); luźne koło można dokręcić w boksie, zanim odpadnie.
- **0.4.0**: działający podnośnik, obowiązkowy przed zdjęciem koła; nowy, pewniejszy sposób zdejmowania zderzaka (w 0.3.0 zostawał na aucie).
- **0.3.0**: przedni i tylny zderzak odjeżdżają na bok (także wtopione w karoserię); krzywy wahacz wychodzi, a nowy wchodzi na jego miejsce.
- **0.2.0**: zdjęte koło naprawdę schodzi z auta i leży obok (wcześniej zostawało na miejscu); osobny krok dla aut ze zderzakiem wtopionym w karoserię; w logu nazwy znalezionych części.
- **0.1.0**: pierwsza wersja testowa.

(c) 2026 Maciej Szczepaniak. Wszelkie prawa zastrzeżone.
