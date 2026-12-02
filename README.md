# Rat Kebab

Mała, humorystyczna gra z widokiem z pierwszej osoby (Godot 4.7): prowadzisz nocną budkę z kebabem,
a mięso zdobywasz w kanałach pod altaną śmietnikową. Świat jest low-poly, postacie to pikselowe obrazki.

## Jak grać
1. **Przygotowania (4 minuty).** Zejdź włazem do kanałów, pokonaj szczury w walce na refleks i zmiel
   truchła w maszynce. Otwórz lokal tabliczką przy drzwiach – inaczej otworzy się sam i wpadnie tłum.
2. **Obsługa.** Zapytaj klienta o zamówienie i imię, zapisz je w notatniku, złóż kebaba i zanieś go
   albo zawołaj klienta po imieniu. Klienci czekają dłużej w kolejce, ale łatwo ich zdenerwować.
   Kebab jest mały, średni albo duży (trzy tortille) i domyślnie ma mięso, surówkę i sos po jednej
   porcji – klienci mówią tylko o zmianach („bez sosu”, „z podwójnym mięsem”). Gwiazdki lokalu to
   średnia z ostatnich opinii; im ich mniej, tym mniej i rzadziej przychodzą goście.
3. **Uważaj.** Szczur w lokalu płoszy gości, a sanepid zdradza się tylko jednym dodatkowym pytaniem
   w rozmowie i pozna szczurze mięso po smaku. Niektórzy po cichu proszą o żywego szczura.
4. **Zakupy.** Po nocy zamów w hurtowni bandaże, prawdziwe mięso lub ulepszenia. Kurier przyniesie
   je w trakcie następnej nocy – odbierz od niego paczkę.
5. **Zasada nocy.** Od drugiej nocy kierownik narzuca zasadę (np. surówka w każdym kebabie). Klienci
   o niej nie mówią; masz ją na ekranie.

## Czynsz i zapis
Gra trwa do pierwszego niezapłaconego czynszu. Czynsz płacisz po każdej nocy (z tej samej kasy co
zakupy) i co noc rośnie; przybywa klientów, a szczury są groźniejsze. Na noc działają najwyżej
3 bandaże i 4 kebaby na rany. Rekord to liczba opłaconych nocy.

Gra zapisuje się sama po zakupach między nocami.

## Sterowanie
| Klawisz | Działanie |
|---|---|
| WASD, Ctrl | chodzenie, kucanie |
| E / lewy przycisk myszy | użyj, weź, porozmawiaj |
| Tab | notatnik |
| Q | zawołaj po imieniu |
| R | wyjmij lub schowaj szczura z worka |
| H | bandaż |
| G | zjedz kebaba z mięsem |
| F | latarka |
| 1–5 | odpowiedzi w rozmowie |
| A/D, S, W, Spacja, R, X | walka (patrz niżej) |
| WASD / strzałki | minigry na refleks |
| Esc | pauza i ustawienia |

## Walka w kanałach
Walka toczy się w czasie rzeczywistym (jak Punch-Out!!). Szczur zapowiada atak zmianą pozy, a ty musisz
zrobić właściwy unik tuż przed uderzeniem:

| Zapowiedź | Odpowiedź |
|---|---|
| rzuca się w lewo / w prawo | uskok w przeciwną stronę: D / A |
| szykuje skok | schylenie: S |
| szczerzy zęby | parowanie nożem: W (krótkie okno) |

Udany unik ogłusza szczura: tnij go Spacją lub klikiem (kolejne cięcia z rzędu bolą mocniej) albo wrzuć
do worka klawiszem R. Unik w ostatniej chwili ogłusza dłużej. Cięcie w powietrze i klepanie uników
blokuje cię na chwilę. Złoty szczur potrafi zwodzić. X to ucieczka. W pierwszej nocy gra podpowiada
właściwy unik. Zwykły szczur daje jedną porcję, wielki trzy, ale nie mieści się w worku.

Wybite gniazdo po chwili zapełnia się znowu, ale już bez małych szczurów: tylko tłuste i wielkie.

Zdrowie masz jedno na całą noc i samo nie wraca. Po pogryzieniu zostaje go ledwie odrobina. Bandaż
leczy dużo, zjedzony kebab z mięsem tylko trochę. Kanały to mały labirynt, co noc inny; w zaułkach
czasem coś leży.

## Dla autorów
- Uruchomienie: otwórz `project.godot` w Godot 4.7.
- Dialogi i imiona: `Data/dialogs.json`.
- Zdjęcia klientów: `Textures/clients/` (nowe dorzucaj do `extra/male` i `extra/female`).
- Stan prac i opis kodu: `PLAN.md`.
