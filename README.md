# Rat Kebab

Mała, humorystyczna gra z widokiem z pierwszej osoby (Godot 4.7): prowadzisz nocną budkę z kebabem,
a mięso zdobywasz w kanałach pod altaną śmietnikową. Świat jest low-poly, postacie to pikselowe obrazki.

## Jak grać
1. **Przygotowania (4 minuty).** Zejdź włazem do kanałów, pokonaj szczury w turowej walce i zmiel
   truchła w maszynce. Otwórz lokal tabliczką przy drzwiach – inaczej otworzy się sam i wpadnie tłum.
2. **Obsługa.** Zapytaj klienta o zamówienie i imię, zapisz je w notatniku, złóż kebaba i zanieś go
   albo zawołaj klienta po imieniu. Klienci czekają dłużej w kolejce, ale łatwo ich zdenerwować.
3. **Uważaj.** Szczur w lokalu płoszy gości, a sanepid zdradza się tylko jednym dodatkowym pytaniem
   w rozmowie i pozna szczurze mięso po smaku. Niektórzy po cichu proszą o żywego szczura. Pani od
   Pimpka szuka swojego pupila.
4. **Zakupy.** Po nocy zamów w hurtowni bandaże, prawdziwe mięso lub ulepszenia. Kurier przyniesie
   je w trakcie następnej nocy – odbierz od niego paczkę.
5. **Zasada nocy.** Od drugiej nocy kierownik narzuca zasadę (np. surówka w każdym kebabie). Klienci
   o niej nie mówią; masz ją na ekranie.

## Tryby i zapis
- **Fabuła:** trzy noce i czynsz do zapłacenia na koniec (z tej samej kasy co zakupy). Finałów jest kilka.
- **Endless:** czynsz po każdej nocy, coraz wyższy; coraz więcej klientów i groźniejsze szczury.
  Na noc działają najwyżej 3 bandaże i 4 kebaby na rany. Rekord to liczba opłaconych nocy.

Gra zapisuje się sama po zakupach między nocami, osobno dla każdego trybu.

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
| 1–5 | odpowiedzi w rozmowie i akcje w walce |
| WASD / strzałki | minigry na refleks |
| Esc | pauza i ustawienia |

## Walka w kanałach
Szczur zapowiada ruch: przed skokiem się zasłoń, skulonego przebij pchnięciem. Pchnięcie kosztuje siły,
które odzyskujesz cięciem i zasłoną. Zwykły szczur daje dwie porcje, wielki sześć, ale nie mieści się w worku.

Zdrowie masz jedno na całą noc i samo nie wraca. Po pogryzieniu zostaje go ledwie odrobina. Bandaż
leczy dużo, zjedzony kebab z mięsem tylko trochę. Kanały to mały labirynt, co noc inny; w zaułkach
czasem coś leży.

## Dla autorów
- Uruchomienie: otwórz `project.godot` w Godot 4.7.
- Dialogi i imiona: `Data/dialogi.json`.
- Zdjęcia klientów: `Textures/zdjecia/`.
- Stan prac i opis kodu: `PLAN.md`.
