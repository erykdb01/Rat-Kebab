# 🐀 Rat Kebab

> *Najtańszy kebab w mieście. Nie pytaj, skąd mięso.*

**Rat Kebab** to mała, mroczno-komiczna gra z widokiem z pierwszej osoby. Przejmujesz nocną budkę
z kebabem na zapomnianym osiedlu. Kierownik zostawił list, klucze i czynsz do zapłacenia. Mięsa nie
zostawił. Na szczęście pod altaną śmietnikową jest właz do kanałów, a w kanałach mieszkają szczury.

Schodzisz pod ziemię, walczysz z gryzoniami, mielisz je w zacinającej się maszynce i otwierasz lokal.
Potem obsługujesz nocnych klientów tak, żeby nikt się nie zorientował. Zwłaszcza ten jeden, który
pyta trochę za dużo.

---

## O grze

- **Polowanie w kanałach.** Co noc inny labirynt pełen gniazd, kropli, świecących oczu i zapomnianych
  znalezisk. Szczury bywają tłuste, wielkie albo złote.
- **Walka na refleks.** Szczur zdradza atak zmianą pozy. Uskocz, schyl się albo sparuj nożem we właściwej
  chwili, a potem tnij serią cięć. Albo wrzuć ogłuszonego szczura żywcem do worka.
- **Kebab na zamówienie.** Mały, średni czy duży? Bez sosu, z podwójnym mięsem? Zapisz zamówienie
  i imię w notatniku, złóż kebaba warstwa po warstwie i zawołaj klienta.
- **Sanepid wśród gości.** Kontroler wygląda jak każdy inny klient. Zdradza go tylko jedno pytanie
  za dużo. Jeśli szczur biega po sali albo trafi żywy do kebaba, czeka cię mandat.
- **Gwiazdki lokalu.** Każdy klient zostawia opinię. Dobre noce przyciągają tłumy, a po złych sala
  pustoszeje, i to bez litości.
- **Zasady kierownika.** Od drugiej nocy kierownik narzuca nowe reguły: surówka w każdym kebabie,
  sos na wierzchu, drożyzna…
- **Hurtownia i kurier.** Między nocami kupujesz bandaże, prawdziwe mięso (dla ostrożnych), ostrzejszy
  nóż albo szybszą maszynkę. Paczkę przywiezie kurier następnej nocy.
- **Ile nocy przetrwasz?** Czynsz rośnie co noc, klientów przybywa, a szczury gryzą mocniej. Gra trwa
  do pierwszego niezapłaconego czynszu. Twój rekord to liczba opłaconych nocy.
- **Nocny klimat.** Low-poly osiedle w ciemnościach, auta z zapalonymi światłami, radio z czterema
  stacjami i klienci jak z wyblakłych zdjęć.

---

## Jak grać

1. **Przygotowania (4 minuty).** Zejdź do kanałów, upoluj szczury i zmiel je w maszynce. Otwórz lokal
   tabliczką przy drzwiach. Jeśli się spóźnisz, lokal otworzy się sam i wpadnie tłum.
2. **Obsługa.** Kebab ma domyślnie mięso, surówkę i sos. Klienci mówią tylko o zmianach. Wydaj kebaba
   przy ladzie albo zawołaj klienta po imieniu.
3. **Uważaj.** Szczur w lokalu płoszy gości. Niektórzy klienci po cichu proszą o żywego szczura
   i płacą za to podwójnie.
4. **Po nocy.** Opinie, czynsz, hurtownia. Gra zapisuje się sama po zakupach.

### Walka

| Szczur… | Ty… |
|---|---|
| rzuca się w lewo / w prawo | uskakujesz w drugą stronę (D / A) |
| szykuje skok | schylasz się (S) |
| szczerzy zęby | parujesz nożem (W, krótkie okno) |

Udany unik ogłusza szczura. Wtedy tnij go (Spacja / klik) albo łap do worka (R). Unik w ostatniej
chwili ogłusza dłużej. Zdrowie masz jedno na całą noc, a leczą je tylko bandaże i kebab z mięsem.

### Sterowanie

| Klawisz | Działanie |
|---|---|
| WASD, Ctrl | chodzenie, kucanie |
| E / lewy przycisk myszy | użyj, weź, porozmawiaj |
| Tab | notatnik |
| Q | zawołaj po imieniu |
| R | wyjmij lub schowaj szczura z worka |
| H / G | bandaż / zjedz kebaba z mięsem |
| F | latarka |
| 1–5 | odpowiedzi w rozmowie |
| A, D, S, W, Spacja, R, X | walka (X = ucieczka) |
| WASD / strzałki | minigry na refleks |
| Esc | pauza i ustawienia |

---

## Wymagania

- Windows 10/11 64-bit (plik `.exe` z zakładki *Releases*) albo dowolny system z Godot 4.7.
- Karta graficzna z obsługą Vulkan.
- Mysz i klawiatura.

## Dla twórców

- Uruchomienie: otwórz `project.godot` w Godot 4.7.
- Dialogi i imiona: `Data/dialogs.json`.
- Zdjęcia klientów: `Textures/clients/` (nowe w `extra/male` i `extra/female`).
- Stan prac i opis kodu: `PLAN.md`. Diagramy UML: `Diagramy/`.
