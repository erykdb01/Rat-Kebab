# Rat Kebab – plan projektu

Mała, humorystyczna gra z widokiem z pierwszej osoby (Godot 4.7): prowadzisz nocną budkę z kebabem,
a mięso zdobywasz w kanałach. Świat jest low-poly, postacie to pikselowe zdjęcia.

Ten plik mówi, **co jest zrobione, co zostało i jak jest zbudowany projekt**. Czyta go Claude na
początku każdej sesji i każdy, kto chce zajrzeć za kulisy.
Jak grać i sterowanie: `README.md`.

## 1. Instrukcja dla Claude

- Przed pracą przeczytaj ten plik. Zasady pracy są w `CLAUDE.md` i obowiązują zawsze.
- Po etapie powiedz, co zrobione i jak to sprawdzić, a potem krótko zaktualizuj ten plik.

## 2. Gra w skrócie

1. **Przygotowania** (4 min): kanały pod altaną, walka ze szczurami, maszynka, otwarcie lokalu.
2. **Noc:** rozmowa, zamówienie i imię do notatnika, kebab, wydanie przy ladzie lub po zawołaniu.
3. **Między nocami:** podsumowanie z opiniami, hurtownia (dostawa kurierem następnej nocy), zapis.
4. **Koniec:** czynsz po każdej nocy; gra trwa do pierwszego niezapłaconego (tryb „Endless”,
   jedyny).

## 3. Co zrobiliśmy

**Wersja 1** (tag `v1.0`): gracz, kebab, klienci, szczury i maszynka, 3 noce i finał, rozmowy,
notatnik, menu, ustawienia.

**Wersja 2** (tag `v2.0`, 2026-11-27):
- dłuższe noce, przygotowania przed otwarciem i tłum po samoczynnym otwarciu;
- ciemniejsza ulica, auta ze światłami, radio z 4 stacjami;
- dialogi i klienci od zera: dymki bez tła, kolejka, nerwy, ukryty sanepid;
- kanały i turowa walka, wielki szczur, Pimpek w kanałach, żywy szczur w worku, zacinająca się maszynka;
- czynności przy desce trwają i unieruchamiają gracza; zdrowie na całą noc;
- usunięte: „wkładka”, awaria prądu, wygenerowane rysunki postaci.

**Po `v2.0`:** klient Kaseko (gigant, własna muzyka), suwaki głośności, ruchome zdjęcia.

**Wersja 3** (przetestowana):

| | Zmiana | Gdzie |
|---|---|---|
| W1 | Nowe menu bez ramek, z rozmyciem; okno ustawień w tym samym stylu | `menu.tscn`, `menu_blur.gdshader`, `settings.gd` |
| W2 | List od kierownika przy nowej grze (zastąpił wstęp) | `letter.gd` |
| W3 | Kanały jako labirynt 5×5, co noc inny: znaleziska, oczy, krople, napisy | `sewer.gd` |
| W4 | Hurtownia i kurier; bandaż [H] | `shop.gd`, `game.gd` |
| W5 | Prawdziwe mięso dla sanepidu; zdradza go tylko dodatkowe pytanie | `customer.gd`, `dialog_box.gd` |

**2026-11-28** (nowe, jeszcze nie uruchamiane):
- porządki: usunięte dziennik, dwa martwe generatory, instrukcja edycji dialogów, nieużywany sygnał;
- naprawione: porcje z mielącej lub zaciętej maszynki nie przepadają na koniec nocy;
- zapis gry między nocami, osobno dla fabuły i Endless; „Nowa gra” przy zapisie wymaga drugiego kliknięcia;
- tryb **Endless** (wersja wstępna) z rekordem opłaconych nocy;
- zasada nocy od 2. nocy, w obu trybach.

**2026-11-29** (jeszcze nie uruchamiane):
- usunięty tryb fabularny (noce, finały, drugi zapis, przyciski w menu) – został sam Endless;
- usunięty Pimpek: pani od Pimpka, szczur w kanałach, plakat, napisy, teksty i tekstury.
  Opisy wersji wyżej są historyczne; całość jest w gicie do commita `0fc3a78`.

## 4. Do zrobienia

**Nowa walka** (branch `dev/walka`, 2026-12-01, nieuruchamiana): turowa walka zastąpiona walką na
refleks (zapowiedź ataku -> unik -> ogłuszenie -> seria cięć), bez sił. Interfejs `battle.gd` ten sam,
`sewer.gd` bez zmian. Liczby (czasy zapowiedzi, okna uników, obrażenia) do ustawienia po grze.

- [ ] Endless: rozbudować kanały (czeka na wybór pomysłów).
- [ ] Nowe składniki i sposoby ich zdobywania (czeka na wybór).
- [ ] Tropy sanepidu i fałszywe tropy (czeka na akceptację).
- [ ] Losowe zdarzenia nocne, przez które idzie fabuła (czeka na wybór).
- [ ] Nazwa w `project.godot` to „DunerKebub”, a gra to „Rat Kebab” – ujednolicić przed eksportem
  (zmiana przeniesie folder z zapisami i ustawieniami).
- [ ] Po stronie właściciela: poprawki dialogów; opcjonalnie zdjęcia w `Textures/zdjecia/zwykli/k`
  (bez nich nie ma zwykłych klientek).

## 5. Decyzje właściciela (trwałe)

- Klimat: pikselowo, ciemno, low-poly – także interfejsy minigier.
- Zdjęcia klientów są losowane według płci, również postaciom charakterystycznym – **nie zmieniać**.
- Gra jest prywatna: prawami do zdjęć się nie zajmujemy (wróci, jeśli gra trafi do innych).
- Tryb fabularny i Pimpek są usunięte „na razie”. Jeśli fabuła wróci, ma iść głównie przez
  **losowe** zdarzenia.
- Nowe składniki mają być równie „obrzydliwe” jak mięso ze szczura, każdy z własnym sposobem zdobycia.
- Przygotowania trwają 4 min; w gnieździe 1–3 szczury; niezużyte mięso przechodzi na kolejną noc.
- Obce szczury pojawiają się na górze tylko jako intruzi; da się je złapać.
- Wielkiego szczura nie da się złapać do worka.
- Zamiast awarii prądu – zacinająca się maszynka.
- Sanepid to klient bez oznak; mandat, gdy szczur jest w lokalu lub trafi żywy w kebabie.
  Szczur niesiony w kuchni lub w worku się nie liczy.
- Nie robić: rozbudowanej ekonomii, zapisu w środku nocy, ekwipunku poza licznikami i workiem.

## 6. Mapa projektu

Bez autoloadów i managerów: sygnały w górę, wywołania w dół. Start `Scenes/menu.tscn`,
gra `Scenes/game.tscn`.

| Obszar | Pliki (`Scripts/`) |
|---|---|
| Przebieg nocy, koniec gry, stan między nocami (`static var save`) | `game.gd` |
| Zapis i rekord (`user://`), liczby trudności, zasady nocy | `save_file.gd`, `endless.gd`, `rules.gd` |
| Gracz i interakcje [E] (`get_prompt`, `interact`, warstwa 2) | `player.gd`, `hotspot.gd`, `item.gd` |
| Klienci (`TYPES`, stany, ocena kebaba) | `customer.gd` |
| Rozmowy, dymki, notatnik | `dialog_box.gd`, `dialogs.gd`, `speech.gd`, `notebook.gd` |
| Kuchnia | `prep_board.gd`, `ingredient_source.gd`, `kebab.gd`, `grinder.gd`, `trash.gd` |
| Kanały, walka, minigry | `sewer.gd`, `battle.gd`, `qte.gd`, `pixel_ui.gd` |
| Żywe szczury na górze | `rat.gd` |
| Ekrany | `menu.gd`, `hud.gd`, `overlay.gd`, `letter.gd`, `shop.gd`, `settings.gd` |
| Świat budowany w kodzie | `build.gd`, `decor.gd`, `outdoors.gd`, `backyard.gd`, `dumpster.gd` |
| Drobne | `radio.gd`, `radio_knob.gd`, `open_sign.gd`, `night.gd`, `sfx.gd` |

- Teksty: `Data/dialogi.json` (edytuje go też właściciel – nie nadpisywać jego zmian).
- Zdjęcia: `Textures/zdjecia/`; zwykli w `zwykli/m|k`; ruchome to pasek klatek `nazwa_anim.png`
  z opcjonalnym `.ogg`.
- Układ świata: kuchnia x -3.95..-2.3; lada x ≈ -1.35 (blat dolny y 0.827); sala x > -0.9;
  podwórko x -7..-1.2, z 5..13; kanały osobno przy x = 80.
- Generatory grafik i dźwięków: `.godot/claude_test/gen_assets.py`, `gen_world.py` – tylko lokalnie
  (folder poza gitem; skasowanie `.godot/` usunie je na zawsze). Częściowo historyczne.

## 7. Zasady i liczby

- Co noc Kaseko (1–2 razy) poza listą klientów. W lokalu najwyżej 5 osób.
- Samoczynne otwarcie: tłum i 2 dodatkowych klientów.
- Kebab 20 zł, +5 za dodatkową porcję mięsa, −8 za błąd, bez mięsa 0; napiwek za szybkie i bezbłędne.
  Gigant 35 zł. Kebab ze szczurem na zamówienie płatny podwójnie.
- Mandat 90 zł. Czynsz z tej samej kasy co zakupy.
- Hurtownia: bandaż 20, prawdziwe mięso 60 (porcja), ostrzejszy nóż 80 (obrażenia ×1,35),
  szybsza maszynka 60 zł.
- Zdrowie 50 na noc; po przegranej 3 i utrata połowy truchł z zejścia. Bandaż +30, kebab z mięsem +5.
- Maszynka: zwykły szczur 2 porcje, wielki 6.
- Zasady nocy (`rules.gd`): surówka wszędzie, dodatkowa tortilla, sos na wierzchu, mięso na spodzie,
  napiwki ×2 przy mniejszej cierpliwości, drożyzna (+5 zł, błąd ×2). Kaseko ich nie dotyczy.

**Endless** (`endless.gd`, noc n):

| | Wartość | Granica |
|---|---|---|
| Czynsz po nocy | 150 + 40·(n−1) zł | brak |
| Klienci | 8 + 2·(n−1) | 20 (od 7. nocy) |
| Przerwy między klientami | −5% na noc | 60% |
| Cierpliwość | −3% na noc | 70% |
| Zdrowie / ugryzienia szczurów | +6% / +5% na noc | ×2 / ×1,8 |
| Cena bandaża po nocy | 20 + 5·(n−1) zł | brak |
| Leczenie na noc | 3 bandaże, 4 kebaby | |

Sanepid od 2. nocy, dwóch od 8. Liczby są policzone na papierze, nie sprawdzone w grze.

## 8. Repozytorium

Pracujemy na `dev/eryk` (`main` jest stary). Tagi `v1.0` i `v2.0`; agent niczego nie wypychał na
GitHub. W `v1.0` jest przesunięty węzeł `rest` (naprawione później).
