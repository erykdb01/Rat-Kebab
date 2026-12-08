# Rat Kebab – plan projektu

Mała, humorystyczna gra FPP (Godot 4.7): prowadzisz nocną budkę z kebabem, a mięso zdobywasz
w kanałach. Świat low-poly, postacie to pikselowe zdjęcia. Jak grać: `README.md`.

> **Dla Claude:** przeczytaj ten plik przed pracą (zasady: `CLAUDE.md`). Po etapie powiedz, co
> zrobione i jak to sprawdzić, potem krótko zaktualizuj ten plik.

## 1. Pętla gry

1. **Przygotowania** (4 min) – kanały pod altaną, walka ze szczurami, maszynka, otwarcie lokalu.
2. **Noc** – rozmowa, zamówienie i imię do notatnika, kebab, wydanie przy ladzie lub po zawołaniu.
3. **Między nocami** – podsumowanie z opiniami, hurtownia (kurier następnej nocy), zapis.
4. **Koniec** – czynsz po każdej nocy; gra trwa do pierwszego niezapłaconego (Endless, jedyny tryb).

## 2. Stan

Wersja **`v4.1`**. Historia w tagach `v1.0`–`v4.1`; usunięte tryb fabularny i Pimpek są w gicie
do commita `0fc3a78`.

Działa: kanały-labirynt 5×5 (co noc inny), walka na refleks (zapowiedź → unik → ogłuszenie →
cięcia), hurtownia z kurierem, ukryty sanepid, ocena w gwiazdkach, kebab w 3 rozmiarach, zasady
nocy, Kaseko, radio, zapis między nocami i rekord.

Po `v4.1` (nie sprawdzone w grze): szyby prawie niewidoczne, bez szarego nalotu; większe miasto
(druga linia kamienic na wschodzie, róg za podwórkiem, dalszy pierścień wieżowców, grunt 160×160).
Branch `dev/eryk` scalony z `main` i usunięty; `Diagramy/` z `main`, rozpakowane i posortowane
do podfolderów (wyjątek od zakazu zmian, na prośbę właściciela); README w stylu strony sklepu.

## 3. Do zrobienia

- [ ] Sprawdzić w grze porządki z `v4.0` i balans mięsa po zmniejszeniu porcji.
- [ ] Ustawić liczby walki (czasy zapowiedzi, okna uników, obrażenia) po grze.
- [ ] Rozbudować kanały – *czeka na wybór pomysłów*.
- [ ] Nowe składniki i sposoby zdobycia – *czeka na wybór*.
- [ ] Tropy sanepidu i fałszywe tropy – *czeka na akceptację*.
- [ ] Losowe zdarzenia nocne niosące fabułę – *czeka na wybór*.
- [ ] Wydać `.exe` (`build/`, poza gitem) w GitHub Release. Pod Wine tylko z `--rendering-driver opengl3`
  (D3D12 się wysypuje); na Windowsie zostaje D3D12 – decyzja właściciela.
- [ ] Właściciel: poprawki dialogów; opcjonalnie zdjęcia w `Textures/clients/extra/female`
  (bez nich nie ma zwykłych klientek).

## 4. Decyzje właściciela (trwałe)

**Styl i treść**
- Pikselowo, ciemno, low-poly – także interfejsy minigier.
- Zdjęcia klientów losowane według płci, także postaciom charakterystycznym – **nie zmieniać**.
- Gra prywatna: prawami do zdjęć się nie zajmujemy (wróci, jeśli gra trafi do innych).
- Fabuła i Pimpek usunięte „na razie”; jeśli fabuła wróci, to głównie przez **losowe** zdarzenia.
- Nowe składniki równie „obrzydliwe” jak szczur, każdy z własnym sposobem zdobycia.

**Mechanika**
- Przygotowania 4 min; w gnieździe 1–3 szczury; niezużyte mięso przechodzi na kolejną noc.
- Obce szczury na górze tylko jako intruzi, da się je złapać. Wielkiego nie da się złapać do worka.
- Zamiast awarii prądu – zacinająca się maszynka.
- Sanepid to klient bez oznak; mandat, gdy szczur jest w lokalu lub trafi żywy w kebabie
  (niesiony w kuchni lub w worku się nie liczy).
- Klienci nie dyktują kolejności warstw.
- Spirala w dół przy słabej ocenie jest zamierzona – **nie łagodzić**.
- **Nie robić:** rozbudowanej ekonomii, zapisu w środku nocy, ekwipunku poza licznikami i workiem.

## 5. Mapa projektu

Bez autoloadów i managerów: sygnały w górę, wywołania w dół. Start `Scenes/menu.tscn`,
gra `Scenes/game.tscn`.

| Obszar | Pliki (`Scripts/`) |
|---|---|
| Przebieg nocy, koniec gry, stan między nocami (`static var save`) | `game.gd` |
| Zapis i rekord (`user://`), trudność, zasady nocy | `save_file.gd`, `endless.gd`, `rules.gd` |
| Gracz i interakcje [E] (`get_prompt`, `interact`, warstwa 2) | `player.gd`, `hotspot.gd`, `item.gd` |
| Klienci (`TYPES`, stany, ocena kebaba) | `customer.gd` |
| Rozmowy, dymki, notatnik | `dialog_box.gd`, `dialogs.gd`, `speech.gd`, `notebook.gd` |
| Kuchnia | `prep_board.gd`, `ingredient_source.gd`, `kebab.gd`, `grinder.gd`, `trash.gd` |
| Kanały, walka, minigry | `sewer.gd`, `battle.gd`, `qte.gd`, `pixel_ui.gd` |
| Ocena, gwiazdki, kropki postępu, przejścia | `rating.gd`, `stars.gd`, `work_dots.gd`, `fade.gd` |
| Żywe szczury na górze | `rat.gd` |
| Ekrany | `menu.gd`, `hud.gd`, `overlay.gd`, `letter.gd`, `shop.gd`, `settings.gd` |
| Świat budowany w kodzie | `build.gd`, `decor.gd`, `outdoors.gd`, `backyard.gd`, `dumpster.gd` |
| Drobne | `radio.gd`, `radio_knob.gd`, `open_sign.gd`, `night.gd`, `sfx.gd` |

- **Teksty:** `Data/dialogs.json` – edytuje go też właściciel, nie nadpisywać jego zmian.
- **Nazwy plików** po angielsku (wyjątek: `Textures/world/`, `Diagramy/`).
- **Zdjęcia:** `Textures/clients/client_N` (lista w `customer.gd`), dodatkowe w `extra/male|female`;
  ruchome to pasek klatek `client_N_anim.png` z opcjonalnym `.ogg`.
- **Układ świata:** kuchnia x −3.95..−2.3; lada x ≈ −1.35 (blat dolny y 0.827); sala x > −0.9;
  podwórko x −7..−1.2, z 5..13; kanały przy x = 80.
- **Generatory** grafik i dźwięków: `.godot/claude_test/gen_assets.py`, `gen_world.py` – tylko
  lokalnie, poza gitem (skasowanie `.godot/` usunie je na zawsze).

## 6. Liczby

**Klienci i ceny**
- Co noc Kaseko (1–2 razy) poza listą; jego muzyka raz na wizytę. W lokalu najwyżej 5 osób.
- Samoczynne otwarcie: tłum i 2 dodatkowych klientów.
- Kebab mały 16 / średni 20 / duży 26 zł; +5 za dodatkowe mięso; −8 za błąd (też zły rozmiar);
  bez mięsa 0; napiwek za szybki i bezbłędny. Gigant 35 zł. Szczur na zamówienie – cena ×2.
- Zamówienie: rozmiar losowo; mięso podwójne 15%; surówka i sos: bez 20%, podwójne 15%.
- Ocena: start 5 opinii po 4★, średnia z 20 ostatnich. Klienci ×0,55 (1★) / ×1 (4★) / ×1,15 (5★),
  min. 5; przerwy ×1,6 / ×1 / ×0,9. Wygonieni i bez kebaba dają 1★.
- Mandat 90 zł. Czynsz z tej samej kasy co zakupy.
- Zasady nocy (od 2. nocy, `rules.gd`): surówka wszędzie, sos na wierzchu, mięso na spodzie,
  napiwki ×2 przy mniejszej cierpliwości, drożyzna (+5 zł, błąd ×2). Kaseko ich nie dotyczy.

**Kanały i walka**
- Gniazda: na start 1–3 szczury; po 40 s 1–2 tłuste albo wielki (35%); złoty może się trafić.
- Maszynka: zwykły i tłusty szczur 1 porcja, wielki 3.
- Zdrowie 50 na noc; po przegranej 3 i utrata połowy truchł z zejścia. Bandaż +30, kebab z mięsem +5.
- Hurtownia: bandaż 20, prawdziwe mięso 60 (porcja), ostrzejszy nóż 80 (obrażenia ×1,35),
  szybsza maszynka 60 zł.

**Endless** (`endless.gd`, noc *n*) – policzone na papierze, nie sprawdzone w grze:

| | Wartość | Granica |
|---|---|---|
| Czynsz po nocy | 150 + 40·(n−1) zł | – |
| Klienci | 8 + 2·(n−1) | 20 (od 7. nocy) |
| Przerwy między klientami | −5% na noc | 60% |
| Cierpliwość | −3% na noc | 70% |
| Zdrowie / ugryzienia szczurów | +6% / +5% na noc | ×2 / ×1,8 |
| Cena bandaża | 20 + 5·(n−1) zł | – |
| Leczenie na noc | 3 bandaże, 4 kebaby | |
| Sanepid | od 2. nocy, dwóch od 8. | |

## 7. Repozytorium

Pracujemy na `main` (jedyny branch). Tagi `v1.0`–`v4.1`.
