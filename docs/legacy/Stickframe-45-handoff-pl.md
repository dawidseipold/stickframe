# Stickframe 45 → Godot · dokument przekazania projektu dla Claude’a

**Najważniejsza zasada dla Claude’a**  
Nowsze ustalenia przekazane Ci bezpośrednio przez Dawida mają pierwszeństwo przed tym dokumentem, starszym czatem, nazwami w interfejsie i zachowaniem wersji 45. Jeżeli Dawid zmienił koncepcję, wdrażaj nowszą. Nie każ mu drugi raz uzasadniać tej samej decyzji. Nie znam Waszych osobnych rozmów. Poniżej opisuję stan do momentu przekazania projektu.

**Stan odniesienia** — samodzielna aplikacja przeglądarkowa Stickframe 45, kod generatorów, ostatnie podglądy i wcześniejsze uwagi Dawida. Zmiany wprowadzone po jego ocenie wersji 44 czekają na ocenę. Przejście do Godota to kolejny etap. Ten dokument nie poświadcza wykonania portu.

## 1. Projekt w pięć minut

Dawid robi bijatykę z kolorowymi stickmanami. Potrzebuje narzędzia, w którym może sam ustawić pozę, chwycić kończynę, sprawdzić ruch w czasie, ocenić konkretną klatkę, połączyć ataki i poprawić efekt. Docelowo ten sam materiał ma pracować w grze, gdzie wysokość skoku, długość lotu, kierunek, wejście w kolejny ruch i moment kontaktu z podłożem mogą się zmieniać.

**Najważniejsze dla odbioru** są czytelna sylwetka, charakter, masa i ciągłość ruchu. Jeśli wyłączysz ogień, kamerę i smugi, nadal powinno być widać, co postać zamierza, kiedy się wybija, co ją rozpędza, kiedy trafia i czym hamuje. Gdy włączysz efekty, mają wzmacniać dokładnie te momenty.

Pierwszy etap był przeglądarką gotowych arkuszy Żółtego z komentarzami. Z tego wyrósł edytor podobny w obsłudze do Pivot, z proceduralnym szkieletem, fizyką pomocniczą, podglądem różnic, warstwami, krzywymi, biblioteką ruchów i testerem przejść. Kolejny cel Dawida to **natywny plugin Godota integrujący modele 3D**, przy zachowaniu czytelnego, uproszczonego stylu 2D i możliwości szybkiego iterowania. Wcześniej rozważano dynamiczne generowanie sprite’ów. Ostateczny sposób renderowania ustal zgodnie z najnowszym briefem Dawida.

### Co traktować jako wiążące

| Status | Znaczenie |
|---|---|
| Wybrane | Dawid wskazał konkretny wariant lub zasadę. To punkt wyjścia, dopóki sam go nie zmieni. |
| Kierunek | Wiadomo, jaki efekt chce osiągnąć. Konkretna implementacja pozostaje do zmiany. |
| V45 | Fakt dotyczący ostatniego prototypu. Może zawierać niedoskonałości, obejścia i starsze decyzje. |
| Próba | Wersja przygotowana do porównania. Brak końcowej akceptacji. |
| Propozycja portu | Sugestia techniczna autora dokumentu. Nie przedstawiaj jej jako polecenia Dawida. |

### Pierwsza sesja z materiałem

1. Otwórz **Stickframe-45.html** lokalnie w przeglądarce. Zachowaj oryginalną wersję do porównań. Wybierz Żara.
2. Obejrzyj Postawę, Bieg, Start biegu, Zwrot w biegu, Skok z biegu i S10. Potem Z1, J03, J07 i J10. Dopiero wtedy oceń skomplikowane sekwencje.
3. Porównaj stronę prawą i lewą, z włączonym i wyłączonym szkieletem. Obejrzyj to samo w czasie rzeczywistym i klatka po klatce. W ultach sprawdź odtwarzanie z efektami ekranu. Zatrzymany edytor może pokazywać szerszy plan roboczy.
4. W testerze ustaw trzy powtórzenia biegu i jedno chodu. Zmień liczbę klatek przejścia. Porównaj też bieg → skok z biegu i zwis → spojrzenie → inne spojrzenie.
5. Otwórz kopię ruchu w edytorze, przesuń biodra przy przyklejonych stopach, zmień warstwę i chwyt, dodaj uwagę. Wyeksportuj projekt JSON, potem arkusz i jego timing. To różne dane. Opis różnic jest w sekcji 11.

## 2. Materiały i zakres

| Materiał | Co zawiera | Jak używać |
|---|---|---|
| Stickframe-45.html | Kod, UI, generatory, osadzone oryginalne grafiki Yellow. | Wykonywalna referencja i źródło algorytmów. |
| Zar-45.zip | 18 par PNG + JSON, w tym 7 J, 5 E, 5 U i U10-clean. Razem 2868 klatek z dodatkowym wariantem. | Podzbiór ostatniej iteracji. Pełny katalog Żaru jest w aplikacji. |
| Wyrok-45.mp4 | E01, E02, E04, E07, E09. | Porównanie sekwencji. Materiał ma neutralne tło i podpisy. |
| Ultimate-45.mp4 | U01, U03, U04, U08, U10. | Montaż z rozdziałami. Oceniaj też kadry i przejścia w edytorze. |
| Zar-45-J.gif | J03, J07 i J10 w pionowym zestawieniu. | Wybór kandydatów do odskoku. |
| Zasady-ruchu.md | Skrót reguł wynikających z wcześniejszych recenzji. | Szybka kontrola przed kolejną iteracją. |
| Indeks-klipow-45.csv | Spis wygenerowanych klipów czterech kolorowych postaci z numerami, czasem i markerami. | Dokumentacja odczytana z generatora. Nie zawiera współrzędnych kości. |

Oryginalny lokalny folder użytkownika to `/Users/dawidseipold/Downloads/Stickman Yellow`. Nie zakładaj, że istnieje na maszynie Claude’a. Arkusze używane w prototypie są też w HTML. W katalogu roboczym tej iteracji były foldery `work/` i `outputs/`. Nie są częścią założeń co do nowego repozytorium.

**Granica danych** — katalog bazowy nie zawiera automatycznie prywatnych edycji z przeglądarki Dawida. Jeżeli przekazuje zapis projektu, zachowaj go osobno i importuj bez nadpisywania. Plik HTML i paczka graficzna nie zastąpią jego zapisu. Nie zakładaj istnienia gotowych modeli 3D, pełnych danych głębi, assetów audio, systemu obrażeń ani ostatecznej mapy.

## 3. Styl i obsada

**Żółty jest odniesieniem stylistycznym.** Łączy prostotę stickmana z czytelną, prawie ludzką masą i proporcjami. Okrągła głowa, silna bryła tułowia, stopy, ręce i wyraźne podziały planów. Ograniczona paleta, mocny kolor lokalny, ciemniejsza dalsza kończyna, wyraźna sylwetka wyposażenia. Bez zbędnych ozdób. Na małej postaci detal łatwo zmienia się w szum. Nie pogrubiaj szyi, zwłaszcza u czerwonego i fioletowego.

Dawid odszedł od koncepcji, w której wszyscy mieliby ten sam zestaw animacji Żółtego. Wspólny jest język wizualny. Postawa, rytm, wyposażenie, środek ciężkości, aura, zdolności przemieszczania i dystans zależą od bohatera. Przeniesienie ruchu pomiędzy postaciami jest narzędziem startowym. Wymaga późniejszego dopasowania.

| Bohater | Kolor v45 | Życie | Siła | Mobilność | Techniki | Zasięg | Wyposażenie prototypu |
|---|---|---:|---:|---:|---:|---:|---|
| Yellow | #fbf236 | 2 | 2 | 5 | 4 | 4 | Kosa |
| Żar | #ff394b | 4 | 4 | 3 | 2 | 4 | Duży czarny miecz, w UI „Tasak” |
| Impuls | #46caff | 3 | 2 | 4 | 4 | 5 | Włócznia |
| Zaćmienie | #bc75ff | 5 | 5 | 1 | 2 | 2 | Młot |
| Wir | #50fba4 | 3 | 1 | 5 | 5 | 1 | Dwa półksiężyce |

Liczby są podane w skali 1–5, w kolejności Dawida. Nie wyprowadzaj z nich automatycznie obrażeń, cooldownów ani dokładnej liczby klatek. Nazwy i kolory opisują v45.

- **Żar / czerwony** jest wysoki, umięśniony, arogancki. Uwielbia walczyć i sprawia mu przyjemność cierpienie rywala. Prowokuje, droczy się, bywa demonstracyjnie nonszalancki. Ciężar miecza wpływa na biodra i barki. Pokaż to także w chodzie, biegu, starcie, lądowaniu i po trafieniu. Odrobina za długiego spojrzenia po minięciu celu dobrze go charakteryzuje. To najdokładniej rozwijany bohater.
- **Impuls / niebieski** jest najwyższy i szczupły. Zrównoważony jak spokojna woda, cichy i precyzyjny, szanuje przeciwnika. Oszczędne ruchy, kontrola dystansu, jasna linia gestu. Dawid krytykował jego wcześniejszą aurę. Traktuj ją jako materiał do rewizji.
- **Zaćmienie / fioletowy** jest średniego wzrostu, masywny i wyluzowany. Lubi walkę. Największa siła i odporność, mała mobilność. Ciężka praca podstawy i swobodny rytm odróżniają go od agresywnego czerwonego.
- **Wir / zielony** jest niski i szczupły. Skupiony, niechętny ludziom, wyczekuje i błyskawicznie skraca dystans. Ruch ma oddawać kontrast między bezruchem a gwałtownym wejściem. Dla niego przewidziano odbicie od ściany.
- **Yellow** zachowuje własne oryginalne sprite’y, rytm, efekty i specjalne klatki zbliżeniowe. W aplikacji jest 18 osadzonych arkuszy źródłowych. Edytowalna rekonstrukcja nie jest identyczna z oryginalnymi pikselami.

## 4. Decyzje, których nie warto otwierać ponownie bez nowej uwagi

| Obszar | Punkt odniesienia | Co pozostało otwarte |
|---|---|---|
| Bieg Żaru | Dawny wariant 11, obecnie Bieg. Usunięto pozostałe próby. | Drobna praca głowy, kontakt stóp i zależne animacje przy zmianie riggu. |
| Skok w bok i skok z chodu | Wybrane B3 oraz C3. W katalogu pozostają zwykłe nazwy. | Rozbicie na fazy sterowane przez grę. |
| Zwis | Z1, jedna dłoń na krawędzi, miecz w drugiej, obie stopy mają ścianę. | Połączenie z ruchem w grze, wysokości i grubości platform. |
| Wspinanie | Wybrane W2. W katalogu jako sekwencja skoku, Z1 i wejścia. | Wycięcie samego wejścia do użycia bez powtarzania skoku. |
| Skill 2 | Z orbity, S10 „Piekło”. | Przeniesienie wybranego wyglądu do nowego renderera. |
| Broń Żaru | Prawa dłoń i prawy bark dominują w obu kierunkach. | Indywidualna korekta każdego ruchu z lewej i prawej strony. |
| Wall jump | Żar ma odskok ze zwisu. Odbicie od dowolnej ściany przewidziano dla zielonego. | Ostateczna macierz zdolności innych bohaterów. |
| Opadanie | Dawid usunął osobne klipy zwykłego opadania z katalogu. | Wydzielić fazy ze skoków. Szybki spadek jest osobną akcją. |
| Pracownia ruchu | Dawny moduł setek prób na szarym stickmanie został wycofany. | Nie przywracaj go jako domyślnej części portu. |
| Numeracja | Zachowuj numery ocalałych propozycji po usunięciu innych. | Nowe warianty powinny dostać nowe identyfikatory. |

„Spoko”, „prawie dobrze”, „na razie zostaje” albo brak dalszych uwag nie oznaczają zamknięcia całej kategorii. Szczególnie dotyczy to ultów, Wyroku, odskoków i kierunków.

## 5. Język ruchu i najczęstsze przyczyny odrzucenia

### Timing i ciężar

Dawid oczekuje wyczucia animacji 2D inspirowanej anime. Ważne są czas ekspozycji pozy i odległość między kolejnymi pozami. Dłuższy zamach i krótki transfer energii dają inne wrażenie niż równy rozkład czasu. Pięć niemal równych klatek szybkiego gestu potrafi go optycznie spowolnić. Dodawaj klatki tam, gdzie brakuje czytelności, zwłaszcza przy przejściu od ugięcia do wyprostu. Zostaw możliwość szybkiego przeskoku przez środek łuku.

Przydatna kolejność pracy dla animatora to czytelna poza wejścia, zebranie ciężaru, napięcie, gwałtowna zmiana, minięcie punktu kontaktu, reakcja reszty ciała i odzyskanie równowagi. Nie wciskaj wszystkich etapów do każdego klipu. W sekwencji kolejny gest może przejąć energię jeszcze przed powrotem do postawy.

| Co Dawid widzi | Co najpierw sprawdzić |
|---|---|
| „Stoi i macha” | Porównaj tor bioder, kroki, skręt barków i pracę pleców z torem dłoni. Obejrzyj samą sylwetkę. |
| „Dotyka i zabiera” | Czy ruch kończy się dokładnie na kontakcie? Czy ręka i tułów kontynuują gest przez następne klatki? |
| „Macha wachlarzem” | Czy kierunek zmienia się bez przygotowania, przeniesienia ciężaru i opóźnienia ciężkiego przedmiotu? |
| „Lata” albo „ślizga się” | Zaznacz nieruchomy punkt na ziemi, usuń ruch kamery, porównaj stopę podporową i root. Odseparuj celowy ślizg. |
| „Nagle się przerzuca” | Sprawdź zmianę strony IK, warstwę rękojeści, przejście przez profil oraz normalizację kąta w okolicy ±180°. |
| „Wszystko jest takie samo” | Porównaj klipy bez FX. Czy zmieniają się kroki, oś, rozkład ciężaru, przebieg zdarzeń i zakończenie? |
| „Nic nie widać” | Wyłącz błysk, smugi, kamerę, ogień. Włączaj je pojedynczo. Szczyt jasności nie powinien zakrywać całej akcji. |
| „Za krótkie” i zarazem „za wolne” | Rozbuduj sekwencję o czytelne zdarzenia i pauzy. Zachowaj szybkie odcinki ruchu. Nie rozciągaj liniowo całego czasu. |

### Szkielet, praca pleców i wyposażenie

- Biodra prowadzą ciężar. Tułów ma pracować przy oddychaniu, starcie, zamachu, hamowaniu i lądowaniu. Stałe plecy w ruchu są tak samo podejrzane jak nadmierny łuk automatycznej korekcji.
- Przy pełnym zamachu Żar wykorzystuje wyprost ramienia. Krótszy zasięg na ekranie jest uzasadniony perspektywą. Odróżnij skrót od skalowania kończyny lub miecza. Nie zmieniaj fizycznej długości przedmiotu po to, żeby zmieścić go w kadrze.
- Prawa strona jest anatomiczna, niezależna od kierunku kamery. Przy ruchu w lewo miecz może zniknąć za głową. Podczas obrotu kolejność zależy od fazy. Widoczna w złej chwili rękojeść potrafi zamienić obrót w optyczny przeskok.
- Zmiana chwytu jest jawna. Dłoń prowadząca, pomocnicza, przedmiot swobodny oraz zmiana przypięcia wymagają ciągłości pozycji. W trakcie wspinania Żar zachowuje przedmiot.
- Przy małej skali kierunek patrzenia najlepiej czytać z cienia głowy. W zbliżeniu oczy i usta mają wynikać z cienia. Unikaj obrysu realistycznej twarzy, nosa i detalu zmieniającego charakter postaci.

### Reguła skoku, do której trzeba wracać

1. **Stan początkowy.** Skok z chodu zaczyna się w chodzie, z biegu w biegu, ze zwisu w Z1. Nie resetuj prędkości i nie wstawiaj postawy pomiędzy nimi.
2. **Kompresja.** Przy biegu wydłuż przedostatni krok, obniż biodra, przygotuj nogę podporową. Przed skokiem kończyny nie mogą nagle zamienić się miejscami.
3. **Wyprost.** Zapisz miejsce kontaktu stopy w świecie. Do oderwania kostka pozostaje w punkcie podparcia, a biodra odchodzą. Jeśli zaczynała na drugiej kratce, nie może przed oderwaniem znaleźć się na czwartej. Przy ścianie obowiązuje ta sama reguła w lokalnym układzie podpory.
4. **Wznoszenie.** Tylna noga zostaje po stronie wybicia. Pozwól jej przez chwilę pozostać długa. Późniejsze podciągnięcie może przygotować obrót lub zmianę ułożenia. Unikaj powtarzalnej, symetrycznie zygzakowatej pozy nóg przez cały lot.
5. **Linia ciała.** W ostatniej referencji Dawida ważna była przekątna od wydłużonej nogi przez biodro i klatkę do wyciągniętej dłoni. Druga noga pracuje niezależnie. Obrazek nie narzuca czerwonej postaci kosy ani dokładnej pozy w każdej klatce.
6. **Lot.** Zachowaj pęd poziomy. Miecz może pozostać z tyłu, obciążać obrót albo przejąć opóźniony ruch w zależności od konkretnego skoku. Bez przyczyny nie ciągnie całej sylwetki jak magnes. Przyspieszenie magiczne ma widoczne źródło.
7. **Przygotowanie kontaktu.** Prowadź przednią stopę najpierw przed biodro w kierunku lotu. Następnie sprowadź ją do ziemi. Tylna noga zostaje z tyłu. Przy lądowaniu rozstaw podstawę odpowiednio do prędkości.
8. **Amortyzacja.** Dalszy ruch tułowia, obniżenie bioder, ugięcie kolan i opóźnione dojście miecza sprzedają ciężar. Przy szybkim ruchu zachowaj wybieg lub ślizg z malejącymi odstępami. Nie zatrzymuj całej postaci w jednej klatce.
9. **Test.** Porównaj stopę przed wyprostem, ostatnią klatkę podparcia, pierwsze trzy po oderwaniu, szczyt, dwie przed kontaktem i pierwsze klatki amortyzacji. Dopiero potem oceniaj z kamerą i FX.

## 6. Repertuar Żaru

### Lokomocja i teren

- **Postawa.** Ciężki miecz na prawym barku, pewność siebie, nogi niezbyt szeroko. Traktuj ją jako domyślną pozycję wejścia i powrotu tam, gdzie ruch nie ma bardziej szczegółowego kontekstu.
- **Chód.** Cwaniak idący swobodnie naprzód. Naturalny wyprost nogi, niskie przełożenie stopy, miękkie stawianie. Nie maszeruje, nie tupie, nie odchyla się stale do tyłu. Sprawdź przenikanie lewej stopy przez prawą nogę oraz miecza przez korpus.
- **Bieg.** Nisko, z długimi ruchami nóg, mocnym wyprowadzeniem przedniej nogi i mieczem ciągniętym za ciałem. Drobna praca głowy oraz pleców. Rozpoznawalna agresja zamiast skradania się. Najlepszym źródłem szczegółów chwytu i rytmu jest wybrana animacja 11, a nie każdy z wcześniejszych eksperymentów.
- **Start i zwrot.** Start coraz dłuższymi krokami. Zwrot w biegu wytraca prędkość wślizgiem, przechodzi przez widoczny skrót perspektywiczny, następnie wychodzi w przeciwny bieg. Zwrot w chodzie ma być szybki. Złożone akcje pokazuj jako combo.
- **Dash.** Dalekie, agresywne przemieszczenie. Zachowuje czytelną fazę lotu i hamowania. Bez domyślnego ataku i bez automatycznego zwrotu na końcu. Zwrot ma być możliwy przez połączenie stanów.
- **Skoki.** W górę, w bok, z chodu i z biegu. Skok z biegu leci wyżej niż dash i zachowuje poziomy pęd. Skok w bok ma korzystać z pracy miecza. Nie ustawiaj obu nóg pionowo pod tułowiem przy każdym lądowaniu.
- **Szybki spadek.** Krótka chwila na wysokości, zapłon i bardzo szybkie zejście, mocny kontakt i opóźnienie przed wstaniem. To ruch bez obrażeń. Zachowaj jego odrębność od ataku ↓ w powietrzu.
- **Ściana.** Dojście, dobieg, stanie przy ścianie. Podejścia są sekwencjami. Z1 to pozycja wiszenia. W2 to wejście na półkę. Przy wspinaniu ciężar przemieszcza się do ściany. Nogi pomagają, a przedmiot pozostaje przy postaci.
- **Spojrzenia.** Osiem kierunków na zwisie. Szybka decyzja i czytelna pozycja docelowa. Potrzebne przejście z dowolnego kierunku w inny bez wymuszonego patrzenia najpierw przed siebie. Powrót ma oddzielny znacznik.
- **Zjazd.** Powolne opuszczanie w pozie pochodzącej od Z1, dłoń i stopy przy ścianie. Miecz częściowo zasłonięty ścianą, zostawia gasnącą rysę. Ślad pozostaje na powierzchni. W porcie sprawdź zachowanie przy przerwaniu ruchu.
- **Pozostałe ruchy.** Kucanie, krok w tył, niski unik, zmęczenie i utrata równowagi są w katalogu. Nie przesądzają o dokładnych zasadach działania kontrolera.

### Odskoki po ocenie wersji 44

Zachowano siedem numerów. Do pierwszego porównania użyj J03, J07 i J10. Zwykłe wejście pionowo na półkę obsługuje wspinanie.

| ID | Rola w v45 | Co sprawdzić |
|---|---|---|
| J01 | Z jednej nogi | Czy przednia stopa wychodzi przed ciało, zanim opadnie. |
| J02 | Wysoki odskok | Czy barki i nogi nie zmieniają strony nagle po oderwaniu. |
| J03 | Główny kandydat w bok | Szybki niski lot, potem 47 px zaprojektowanego ślizgu. Wartość dotyczy skali v45. |
| J04 | Szerokie lądowanie | Rozstaw i ciągłość obu kontaktów. |
| J06 | Późne puszczenie | Moment zwolnienia dłoni i ciągłość ułożenia kolana. |
| J07 | Kandydat góra–bok | Mocniejszy zamach i przekątna ciała. |
| J10 | Drugi kandydat góra–bok | Długi wyprost, wyraźny impuls, przedmiot z tyłu i wykrok do lądowania. |

### Ataki, reakcje i aury

**Z ziemi** są trzy kierunki i po dwa podstawowe pomysły do oceny. W przód — Wypad i Przebicie. Bok–góra — Podcięcie i Skos. Góra — Wybicie i Pion. Wypad i Przebicie mają pokazać wcześniejsze cofnięcie, przeniesienie tułowia i wyprost. Skos idzie od dołu. Pion ma czytelnie przytrzymać pozycję w górze. Łączenie ma być możliwe przed zakończeniem pełnego powrotu.

| W powietrzu | Intencja |
|---|---|
| ↗ Bok–góra | Bardziej w przód, około 30° w górę. Duży jednoręczny zamach. Pęd przekręca postać wokół osi pionowej. To obrót w poziomie, odrębny od salta. |
| ↑ Góra | Pionowy gest ku górze z dodatkowym uniesieniem i chwilą na szczycie. Nogi wyprostowane bliżej siebie. |
| → Bok | Czytelny impuls przesuwający postać w bok. |
| ↘ Bok–dół | Zebranie w powietrzu, dopalacz na całej tylnej stronie sylwetki. Strugi przeciwne do ruchu. Po kontakcie ciężar idzie jeszcze dalej. |
| ↓ Dół | Wysoki skok, krótki zawis, narastająca prędkość, pionowe zejście, niska kompresja i mocny efekt ziemi. Bez dodatkowego przypadkowego podskoku. |

**Bloki** obejmują 5 kierunków na ziemi i 8 w locie. Wykorzystując symetrię kierunkową, można projektować 3 rodziny naziemne i 5 powietrznych. Najpierw szybkie zajęcie pozycji, potem czytelne zaparcie i wyjście. W locie zachowaj ciągłość ruchu. Lustrzane odwzorowanie wymaga korekty dominującej dłoni.

**Poise break** ma własny czas. Na ziemi po utracie równowagi postać rzeczywiście osuwa się na ziemię, z kolanami, podparciem i opóźnionym wstawaniem. W locie traci kontrolę, zachowuje poziomą prędkość i przechodzi do bezwładnego upadku. W v45 jest to animowany efekt. Brak dowodu na pełną symulację ragdolla w runtime.

**Aura i gesty** budują osobowość. „No chodź” jest najbardziej obiecującym kierunkiem. Miecz pozostaje w dominującej dłoni, lewa wykonuje niewielki prowokacyjny gest. Dawny młynek nie jest preferowany. Reszta katalogu obejmuje śmiech, wyzwanie, wskazanie miejsca i rozpalanie. Nie kopiuj jednej cząstki unoszącej się pionowo na wszystkie postacie.

### Trzy skille

1. **Jeszcze nie spadaj.** Cofnięcie, oczekiwanie na spadającego przeciwnika, mocny ruch z dołu wysoko w górę. Oczekiwanie jest częścią charakteru i rytmu.
2. **Z orbity · S10 Piekło.** Wyskok i dwa salta. Smuga narasta podczas drugiego. Przyspieszenie przed uderzeniem. Dłonie trafiają nisko, szeroka część miecza przy ziemi, efekt rozchodzi się od kontaktu. Nie przywracaj dawnego pionowego zejścia ze skilla 2 — to stało się inspiracją osobnego ataku ↓ w locie.
3. **Wyrok.** Kilka powiązanych cięć, ślady wiszą w miejscu, przygotowują detonację i reagują na dalszy ruch. Dawid wybiera osobno choreografię i wybuch. E01 jako wybuch był długo faworytem, E09 też dostał dobrą ocenę. To nie jest ostateczny wybór pary. Usunięcie ruchu nie unieważnia automatycznie przypisanego kiedyś do niego wyglądu wybuchu.

W Wyroku najważniejszy jest związek przyczynowy. Jeśli rzeczywisty tor ma 33°, nie rysuj idealnej gwiazdy z gotowych odcinków pod kątem 45°. Każdy łuk ma własną długość, przesunięcie i rytm. Zamroź ślad w układzie świata. Wygaszaj od najstarszej części. Ostateczny kierunek wizualny to ogień, wcześniejsza magma została odrzucona. Finał ma mieć charakter obszarowy i rozchodzić się dookoła.

| Wyrok | Zmiana w v45 | Kryterium następnej oceny |
|---|---|---|
| E01 · Łuk wstecz | Wyższy niż w v44 łuk, odlot w tył, hamowanie mieczem. | Czy pęd przed kontaktem uzasadnia ślizg. Czy widać obrót ciała i właściwy plan rękojeści. |
| E02 · Sierp z wyskoku | Wyższe wybicie i dwa łuki. Drugi wychodzi z gestu znad głowy. | Czy pierwszy ruch jest ukośny, czy emisja zaczyna się przy ostrzu w trakcie gestu. |
| E04 · Ognisty oddech | Zamiast poprzedniej fali po ziemi wydech skierowany od głowy do celu. | Czy reakcja tułowia i odrzut są zsynchronizowane z zapłonem. |
| E07 · Dwa horyzonty | Wyżej, obrót poziomy i salto. Druga emisja trzy klatki przed kontaktem. Mocne lądowanie bez hamowania wbitym mieczem. | Czy oba obroty są rozróżnialne, a ostatni cios nie ginie w efekcie. |
| E09 · Dwutakt | Eksperyment z dwoma impulsami. | Zachować tylko jeśli kolejna ocena wykaże, że ma osobny sens. |

Ruchy E03 i E06 odpadły wcześniej, E05, E08 i E10 po recenzji 44. Zachowaj różnicę między numerem ruchu a numerem wybuchu. W prototypie wybór dotyczy głównej eksplozji, nie wszystkich zdarzeń towarzyszących.

## 7. Ulty jako osobne sekwencje filmowe

Dawid wyraźnie oddzielił umiejętności od ultimate. Ult ma działać na tle rzeczywistej mapy, może mieć własną kamerę, skróty perspektywiczne, specjalne klatki twarzy i autorskie FX. Nie zakładaj obowiązku spłaszczania go do arkusza w finalnej grze. Podgląd PNG to wygodny zapis wyniku prototypu.

Najpierw napisz zdanie opisujące sens sceny. Potem ułóż storyboard. Każde ujęcie musi wynikać z poprzedniego. Żar może zmienić stronę, jeśli widz zobaczy kierunek lub dostanie punkt odniesienia. Unikaj losowego montażu biegu, stania, lewitacji i ciosu. Zbliżenie jest narzędziem narracji. Sam zoom nie stanowi finału.

| ID i czas v45 | Przebieg | Co wciąż wymaga oceny |
|---|---|---|
| U01 · Piąty takt · 6,994 s | Prowokacja, kolejne zamachy, piąte wybicie, powrót z góry, eksplozja. | Poprzednio tempo i natłok FX zasłaniały działanie. Sprawdź czytelność pięciu akcentów i końcowy ciężar. |
| U03 · Koło zamachowe · 5,773 s | Narastająca rotacja, ognisty wir, przejście przez cel, hamowanie, końcowy gest i reakcja twarzy. | Czy wzrost częstotliwości jest widoczny, a ostatnia akcja daje jeszcze jeden mocny akcent. |
| U04 · Za późno · 6,028 s | Minięcie celu, nawrót, przejście z dołu w górę, pikowanie, opóźnione zapłony i wyjście. | Śledź sylwetkę przy zmianach kierunku. Sprawdź, czy ślady należą do jednego zdarzenia. |
| U08 · Spadająca gwiazda · 5,218 s | Wybicie, wysokość ponad atmosferą, uśmiech, skrót w stronę obiektywu, ogniste zejście i rozszerzający się pierścień. | Czy przeskok skali i perspektywy jest przekonujący. Motyw kosmiczny jest chwilową warstwą ujęcia. |
| U10 · Ostatni żar · 5,956 s | Trzy coraz wyższe podbicia, ukośny przelot, lądowanie, spojrzenie przez ramię, wybuch z tyłu. | Rywal w podglądzie jest umowną sylwetką. Docelowo potrzebne są kotwice dwóch aktorów. Sprawdź skalę, położenie stóp i ostatnie ujęcie. |

U09 odpadł wcześniej. U02, U05, U06 i U07 usunięto po ocenie 44. Sam podrzut miecza był ciekawy, lecz wykonanie i laserowy promień zostały odrzucone. „Kowadło” zbyt blisko powtarzało zwykły skill. Dawne 20 ultów również nie jest listą do automatycznego odtworzenia.

Inspiracje Dawida obejmują japońską animację akcji, sakugę, pracę kamery w Genshin Impact i Wuthering Waves oraz ograniczoną paletę wybuchów kojarzoną z Little Fighter 2. Interesują go tempo, perspektywa, odczyt gestu i rozwój kształtu ognia. Projekt ma własnych bohaterów i własne sceny.

## 8. Efekty i fizyka pomocnicza

**Własność efektu** jest ważniejsza niż liczba cząstek. Rozróżnij następujące układy.

| Warstwa | Kotwica i czas życia |
|---|---|
| Smuga ciała | Tylne krawędzie aktualnie poruszających się części. Zmienna szerokość i długość, wiele krótkich przerw. |
| Ślad materiału przedmiotu | Próbki ruchu tego samego obiektu. Gładki łuk z zachowaniem pikselowej krawędzi. |
| Ogień i moc | Źródło związane z postacią lub przedmiotem. Po emisji bezwładność, wygasanie i niezależna zmiana kształtu. |
| Nacięcie, rysa, ślad podłoża | Po kontakcie w świecie lub lokalnie na ruchomej powierzchni. Nie jedzie za aktorem. |
| Półksiężyc | W momencie uwolnienia wyrasta z aktualnego położenia ostrza. Dalej ma własny tor. |
| Impact postaci | Osobny wybór sylwetki. Otrzymanie trafienia nie ma samoczynnie uruchamiać FX własnego przedmiotu. |
| Impact przedmiotu i kontaktu | Oddzielne ustawienia oraz kotwica kontaktu. |
| Ekran i kamera | Błysk, negatyw, wstrząs, zoom i kadr. Dane czasowe przechowuj osobno od grafiki transparentnej. |

Smugi mają korzystać z historii ruchu do bieżącej chwili. Próg prędkości, czas życia, krzywizna, grubość, puls, wiatr, unoszenie i ilość ognia są kontrolami twórczymi. Ogranicz ile pikseli można wciąć w sylwetkę i ile można dodać poza nią. Długie, równe włosy, stale powtarzalne kreski i rozmycie całej postaci zostały odrzucone. Na cięciu kamery lub teleportacji zresetuj historię. Odróżnij ciągły ruch w pętli od skoku czasu po przewinięciu.

Wybuch powinien mieć źródło, gwałtowny narost, czytelne masy ognia, falę, rozpad na kilka form i wolniejszy dym. Dym może sięgnąć dalej niż jasna część. Za realistyczny, losowy pożar i natychmiast znikająca kulka dostały złą ocenę. Zostaw czytelny obrys postaci także przy jasnym tle. Rozmiar kadru wylicz z całej trajektorii i dalszego ruchu cząstek. Osobno oznacz intencjonalny ciasny kadr filmu.

**Fizyka w v45** jest korektą animacji opartą na masie, położeniu, przybliżonym środku ciężkości i opóźnieniu wybranych punktów. Przetwarza kopię. Nie jest pełną trójwymiarową symulacją ciała. Dawid zauważał, że wcześniejsze warianty zmieniały głównie kręgosłup i smugi. Przy porcie oceniaj wpływ na rozkład podparcia, położenie miednicy, opóźnienie barku, lot i hamowanie. Porównuj tę samą fazę i czas. Zero wpływu musi odtwarzać wzorzec.

## 9. Edytor, którego funkcji Dawid będzie oczekiwał

### Przepływ pracy

Po lewej obsada, przejrzyste sekcje, kategorie, ikony, wyszukiwanie i oznaczenie combo. Na środku główny odtwarzacz. Oś czasu i pasek klatek mają być z nim zintegrowane. Narzędzia pogrupowane w Ruch, Poza, FX i Uwagi. Dawid nie chce wracać do długiej, nieuporządkowanej listy przycisków. Zmiana kierunku ma zajmować mało miejsca.

| Funkcja | Zachowanie do zachowania |
|---|---|
| Biblioteka i edytor | Wzór oraz własna kopia. Wybór klipu, nowa animacja z bieżącej pozy, przenoszenie ruchu pomiędzy bohaterami. |
| Nowa postać | Nazwa, kolor i wyposażenie, podgląd od razu. Prosty punkt startu, bez konieczności ręcznego modelowania każdego wariantu koloru. |
| Odtwarzacz | Tempo podglądu, pętla, krok, siatka, zmiana tła, dopasowanie, widoczność kości, cebula 1–12 poprzednich warstw, podgląd toru. |
| Oś | Miniatury, czas pojedynczej klatki, fazy, części combo, wejście, wyjście, szczyt, powrót, okna przerwania i różnice A/B. |
| Poza | Przeciąganie punktów i całej postaci przez biodra, długości kości, zgięcie pleców, wybór podparcia obu stóp, jednej lub żadnej. |
| Warstwy | Osobno przednia ręka i noga, odwrócenie cieni, kierunek spojrzenia, kolejność przedmiotu. Zmiana jednej klatki albo całego klipu. |
| Przedmiot | Punkt A prowadzący, opcjonalna druga dłoń na B, przyciąganie, przełożenie, odpięcie, obrót, skala, warstwa i drugi niezależny kąt tam, gdzie występuje. |
| A/B | Główny player. A jako oryginał, B po korekcie, obok siebie, różnice, licznik zmienionych pikseli, poprzednia/następna zmiana. Możliwość zachowania B jako kopii. Oddzielnie porównanie stron. |
| Fizyka | Wpływ 0–200%, niestabilność i przerysowanie 0–100, parametry masy i bezwładności, zapamiętanie dla bohatera. |
| Krzywe | X/Y bioder, wyliczana prędkość, kąt przedmiotu, plecy, czas. Przejście do klatki i wygładzanie. Przy kącie uwzględnij zawijanie. |
| FX | Izolacja smug ciała, stali i ognia, zerwanie historii, ręczne korekty, oddzielne impacty, wstrząs i błysk ekranowy. |
| Uwagi | Przypisanie do bohatera, ruchu i konkretnej klatki, rozróżnienie oryginału i edycji, zbiorczy raport tekstowy. |
| Zapis | Projekt do ponownej edycji, eksport pojedynczej klatki, arkusza, czasu i warstw FX. Zachowaj cofanie i ponawianie. |

Skróty v45 obejmują spację do odtwarzania, strzałki do klatek, D do powielenia, Cmd/Ctrl+C i V do pozy, Cmd/Ctrl+Z oraz Shift+Cmd/Ctrl+Z do cofania i ponawiania. Shift przy przeciąganiu obraca końcowy odcinek. Nie przechwytuj skrótów podczas pisania uwagi.

### Przejścia, okna przerwania i root motion

Dawid chce móc wybrać A i B, określić liczbę ich powtórzeń i długość przejścia, obejrzeć wynik, odwrócić kolejność, przeskoczyć do łączenia i dopiero wtedy zapisać rezultat. Nie zaśmiecaj katalogu kombinacją każdej pary. Dłuższy ruch może być złożoną receptą niezależnie od tego, czy w interfejsie nosi nazwę skilla, skoku, dojścia czy zwrotu.

- **IN i OUT** wyznaczają użyteczny kawałek do składania. Widoczny pełny klip może mieć jeszcze dojście oraz powrót.
- **Air cut** pozwala przejść ze skoku w akcję powietrzną przed rozegraniem lądowania. Marker szczytu sprawdź względem rzeczywistej trajektorii.
- **Cancel window** to zbiór dopuszczonych zakresów wyjścia. Zielone pasy w v45 pokazują miejsca próby. Reguły gry, np. zależność od trafienia, nie zostały tu ostatecznie rozstrzygnięte.
- **Return** to początek powrotu do bazy. Umożliwia odcięcie końcówki, zatrzymanie pozy, przejście w inny gest lub podział klipu. Przy spojrzeniach ma działać również połączenie bez neutralnego punktu pośredniego.
- **Root motion** opisuje ruch w czasie. Podgląd w miejscu może zablokować X lub obie osie. Zachowaj oryginalną krzywą dla odbiorcy. Oddziel przemieszczenie świata od kołysania ciała i ruchu kamery.
- **Ograniczenia v45** — 1–99 powtórzeń na klip, 1–2000 klatek przejścia i limit 4096 w kalkulacji próby. Arkusz ma osobny limit 255 klatek. To ograniczenia prototypu. Dawid chciał swobodnego wpisywania długości większej niż dziesięć.

Przykłady do testów obejmują bieg ×3 → chód, postawa → start → bieg, bieg → wyhamowanie → zwrot → start → bieg, bieg → skok z biegu → akcja powietrzna, chód → skok z chodu, Z1 → W2, Z1 → J03 oraz Z1 → spojrzenie w górę → spojrzenie za siebie. Sprawdź również przechodzenie między klipami ze zmienioną stroną i z innym chwytem.

## 10. Mapa kodu wersji 45

Otwórz HTML jako tekst. Wyszukuj **nazwy funkcji**, ponieważ pozycje wierszy w pliku z osadzonymi PNG mogą być niewygodne. Numery przy funkcjach to historia iteracji. Funkcja z niższym numerem może nadal działać lub zostać nadpisana kolejnym etapem. Nie traktuj każdego starego generatora jako używanej funkcji produktu.

| Obszar | Punkty wejścia w kodzie | Co sprawdzić |
|---|---|---|
| Budowanie HTML | build.cjs, main.html, sources | Składanie jednego HTML z osadzonymi grafikami i JS. Wystarczający do uruchomienia plik jest w outputs. |
| Szkielet | motion.js, mechanics.js, parent, order, placeEnd, footDrag, spine | Hierarchia i dwusegmentowe IK. |
| Obsada | heroes.js, rig.js, profiles, forms, cast, weapons, auras, animateCast | Profile, paleta, proporcje i wybór katalogu. |
| Generatory | red.js, chain.js, travel.js, dynamics.js, library22, revise33, revise34, revise39, revise40 | Kolejne przekształcenia katalogu Żaru. Wcześniejszy stan banku może nie odpowiadać wynikowi. |
| Warianty 45 | wall45, judge45, cinema45 | Wywołują lub przetwarzają materiał starszych wersji. Szukaj też verdict43, finish44, movie43, film44. |
| Odtwarzanie i obraz | dynamicPixels, raw40, pixels, art44, frame43, camera40, screen36 | Różnica pomiędzy renderem postaci, kadrem filmowym i nakładką ekranu. Kod 45 nadal używa nazw z 43/44. |
| Ślady | physics.js, settings, emitter, deltaPath, curve18, scarPath42 | Wektor ruchu i historia. Ślad Wyroku wykorzystuje fragment krzywej, nie tylko bieżący kąt. |
| Fizyka | bary14, balance19, posePass21, variant19 | Przybliżenia masy, podpory i sprężystego opóźnienia. |
| Kierunki | flip33, leftCatalog33, other33, compareDraw36 | Pierwotna transformacja i późniejsze osobne kopie. |
| Łączenie | pair23, join22, bridge22, chain35, gaze36 | Powtórzenia, pozycjonowanie końców, warianty spojrzeń, recepty combo. |
| Znaczniki | annotate36, windows36, return36, root36, still36 | Automatyczne propozycje, zakresy, ruch i wyrównanie. |
| Dane i UI | app.js, character, valid, upgrade, local36, getNote, entries, timingFile, output43 | Zapis, walidacja, autouzupełnienie historycznych katalogów i różne ścieżki eksportu. |

Kolejność łączenia skryptów w build.cjs to motion, heroes, mechanics, red, chain, kinetic, physics, rig, dynamics, travel i app. W roboczym katalogu v45 część źródeł powstawała przez gen45.py na bazie v44 i fragmentów wall45, judge45, cinema45, face45, effects45 i fx45. Uruchomienie generatora nad zmienionymi ręcznie plikami może je zastąpić. Dla analizy wystarczy ostatni wygenerowany HTML. Nie przenoś do pluginu całej historii skryptów budujących.

### Pułapki wykryte w trakcie przekazania

1. **Gotowe combo nie musi wskazywać najnowszego wariantu.** catalog35 składa recepty z fragmentów banku wcześniej niż końcowa podmiana Wyroku. Przykładowo „Kontra z opóźnieniem” korzysta ze skopiowanej sekwencji. Sprawdź końcowe pozy, gdy zmieniłeś źródło.
2. **Część markerów jest heurystyczna.** annotate36 dla wielu klipów proponuje kilka klatek po kontakcie, a przy braku kontaktu korzysta z innych znaczników. Nie wszystkie później regenerowane sekwencje przechodzą tę samą ścieżkę. Pustego okna nie interpretuj automatycznie jako zakazu w grze.
3. **Poziom gruntu nie zawsze wynosi H−4.** W Wyroku 45 jest ustawiony na 216 przy wysokości 256, a w części ultów na 177 przy wysokości 200. balance19 używa H−4 jako przybliżenia, więc wynik „Lot” może być mylący. Dla ściany potrzebna jest inna płaszczyzna podparcia.
4. **Ruch kamery i kierunek mogą zmieniać odbiór.** Przed porównaniem współrzędnych sprawdź przesunięcia kadru, padding i wariant w miejscu. Nie odbijaj po raz drugi już odbitej pozy.
5. **Klatka filmowa może być już wykadrowana.** output43 potrafi wykonać frame43 przed zapisem PNG przy aktywnym podglądzie ekranowym. W paczce U kadr kamery jest już w obrazie. Powtórne zastosowanie tej samej kamery przy imporcie podwoi zoom.
6. **Przesuwanie czasu i historia.** Zdarzenie oparte wyłącznie na numerze klatki może przesunąć się po wstawieniu inbetweenów. Zachowaj powiązanie ze zdarzeniem i czasem. Sprawdź render po bezpośrednim skoku do wybranej klatki.
7. **Starsze indeksy są lokalne.** W katalogu 45 U01 ma source ult401, U10 ma ult4010, J03 to ledgeAway2. Podobieństwo liczby do ID nie jest regułą. Po odrzuceniu klipu indeksy pozycyjne kolejnych ruchów się zmieniają.

## 11. Dane do przeniesienia

### Cztery różne zapisy

| Dane | Jak rozpoznać | Co można odzyskać |
|---|---|---|
| Projekt edytora | Pobierz projekt JSON. Na najwyższym poziomie tablica postaci. | Pozy, obiekty, parametry, uwagi, markery, własne klipy i ewentualne kopie stron. Najlepszy punkt wyjścia do importu edytowalnego. |
| Automatyczny zapis | localStorage pod kluczem stickframe-v45. Niektóre klipy mają wyłącznie base36. | Odtwarzaj z dokładnym katalogiem tej samej wersji przez local36. Bez katalogu sam indeks nie zawiera pozy. |
| Timing z UI | Obiekt z name, character, width, height, rootMode, cancelWindows, columns, rows, fps i frames. | Lokalizacja kafli i czasy durationMS, rootMotion, zdarzenia, fazy, kamera i flagi. Nie jest pełnym projektem. |
| JSON z Zar-45.zip | Obiekt z name, w, h, cols i timeline. | Zapis demonstracyjny. Klatka używa ms, root, part, phase, x, y, opcjonalnie camera, shot, face, screen, takeoff oraz flag cancel i return. Nie ma całej struktury szkieletu. |

Uwagi z biblioteki są w mapie notes z kluczem złożonym ze źródła i indeksu, np. run:3. Uwagi do kopii edytowanej są w polu note klatki. Raport Uwagi.txt jest do czytania. Przy migracji zachowaj relację uwagi ze źródłem, kopią, stroną, wariantem i właściwym momentem. Historyczny import upgrade może uzupełnić dane starszego projektu o nowe wpisy. Zachowaj oryginalny plik przed migracją.

### Szkielet i układ współrzędnych

Klatka ma tablicę p z 11 parami [x,y] w pikselach kadru. Początek w lewym górnym rogu, X rośnie w prawo, Y w dół. Pozycje robocze są ułamkowe. Kąt a jest w stopniach, 0 w prawo, +90 w dół. Przy przejściu do 3D rozdziel kierunek rzutowania, lokalne osie modelu i płaszczyznę ruchu.

| Indeks | Znaczenie w v45 | Rodzic |
|---:|---|---:|
| 0 | głowa | 1 |
| 1 | wspólna góra tułowia, podstawa szyi i ramion | 2 |
| 2 | biodra, korzeń pozy | brak |
| 3 | lewy łokieć | 1 |
| 4 | lewa dłoń | 3 |
| 5 | prawy łokieć | 1 |
| 6 | prawa dłoń | 5 |
| 7 | kolano toru kończącego się w 8 | 2 |
| 8 | stopa, którą rozwiązuje tryb prawego podparcia w footDrag | 7 |
| 9 | kolano toru kończącego się w 10 | 2 |
| 10 | stopa, którą rozwiązuje tryb lewego podparcia w footDrag | 9 |

Nie wyprowadzaj anatomii z jasności koloru, kolejności odrysowania ani tego, która stopa jest dalej w kierunku ruchu. Historyczne generatory używają też określeń front/rear i lead/trailing. Przy mapowaniu sprawdź obie nogi w ruchu i w jednoznacznej pozie testowej. Wspólny punkt barków i miednicy oraz parametr bend nie kodują pełnej rotacji kręgosłupa ani szerokości obręczy barkowej. Nie ma jednoznacznego rozwiązania głębi z pojedynczego rzutu.

### Słownik ważniejszych pól

| Pola | Interpretacja |
|---|---|
| style, hex, gear, clips, other33, left33 | Profil i kolor, wyposażenie, aktywny katalog, opcjonalna kopia drugiej strony, aktualna strona. |
| source, name, frames, fps, physics | Klucz w danym katalogu, etykieta dla człowieka, klatki, tempo bazowe, parametry efektów. Własny klip może nie mieć source. |
| W, H, pad33, worldX, cameraX, step | Kadr, marginesy, pozycja w przestrzeni sekwencji, kamera i składowa kroku. W i H mogą być pominięte dla domyślnego 128 × 64. |
| rate, phase, part35, block22, pass23 | Mnożnik ekspozycji, faza, część, blok sekwencji, numer powtórzenia. |
| cutIn, cutOut, airCut, cancel36, return36 | Znaczniki cięcia, przejścia w powietrze, dozwolonego przerwania i rozpoczęcia powrotu. |
| arm, leg, reverse, gaze, lookY33, turnDepth, bend | Kolejność planów, cienie, spojrzenie, przybliżenie głębi i krzywizna. |
| w, a, size, second | Typ przedmiotu, obrót, skala i kąt drugiego obiektu. w od 0 do 5 oznacza brak, kosę, tasak, włócznię, młot, półksiężyce. |
| lock, free, both, grip, socket | 0 oznacza odpięty, 4 lewą dłoń, 6 prawą. free to pozycja swobodna. both aktywuje drugi chwyt. grip i socket to odległości A/B na lokalnej osi obiektu. |
| behind24, frontProp, head35 | Warstwa obiektu względem postaci i moment rysowania głowy. |
| air, pin22, toes, wall31, lip31 | Flagi i informacje pomocnicze. pin22 jest też sygnałem dla korektora fizyki. Nie wyprowadzaj z niego samodzielnie stanu kontaktów obu nóg. |
| impact, body32, prop32, contact32, anchor32, screen36 | Warstwy efektu, punkt trafienia i dane efektu ekranu. |
| cutMotion, fire, fx, mark, flare41, cut45 | Zerwanie historii, emisja, efekt, akcent sekwencji, wariant eksplozji i parametry Wyroku. mark nie jest automatycznie zdarzeniem zadania obrażeń. |
| cinema40, shot42, face43, front45 | Parametry kamery, ID i czas roboczy ujęcia, udział detalu twarzy oraz flaga frontu. tick bywa ułamkowy po dodaniu klatek. |

### Czas, arkusz i root motion

W prototypie podstawowa zależność jest następująca.

```text
czas_klatki_ms = max(12, round((rate lub 1) × 1000 / fps))
start_klatki_i = suma czasów klatek poprzedzających i
czas_klipu = suma czasów wszystkich klatek
```

Przy imporcie gotowego timingu preferuj zapisane durationMS lub ms. Przykład kontrolny to Bieg Żaru z 16 klatkami, fps 20 i łącznym czasem 368 ms. Użycie stałego odstępu 50 ms dałoby 800 ms i zepsułoby rytm. Odróżniaj tempo odtwarzacza od czasu źródła. Nie uzależniaj emisji od FPS monitora.

W UI kolumny arkusza to mniejsza z liczb klatek i całkowitej części 8192 / szerokość klatki. Wiersze są dopełniane. x i y w danych kafla to współrzędne lewego górnego rogu wycinka PNG. Nie są współrzędnymi aktora. Korzystaj z listy klatek, żeby puste komórki ostatniego wiersza nie stały się dodatkowymi pozami.

root36 kumuluje step poprzednich klatek. Do sumy dodaje różnicę worldX względem początku, jeśli obie wartości są dostępne, a w innym przypadku różnicę X bioder. Y pochodzi z różnicy wysokości bioder. dx i dy są przyrostami względem poprzedniej próbki. W porcie jawnie ustal, kto w danej osi przesuwa aktora. Jeżeli kontroler już wykonał ruch, nie dodawaj ponownie całego przesunięcia animacji.

Indeksy tablic, zakresy windows36 i indeksy w załączonym CSV liczą od zera. Końce przedziałów są włączne. Użytkownik zwykle mówi o numerze klatki widocznym od jedynki. Zapisuj obok siebie ID ruchu, indeks danych, numer UI i czas w ms.

## 12. Jak przełożyć intencję na Godota i modele 3D

**Propozycja portu.** Poniższe rozwiązania można zastąpić architekturą już uzgodnioną z Dawidem. Najważniejsza jest zgodność podglądu z grą. Jeżeli autor poprawi lądowanie w edytorze, powinien widzieć tę samą fazę ugięcia w grze na tej samej wysokości i przy tej samej prędkości.

### Co zachować jako dane

| Obiekt | Co powinno być jawne | Po co |
|---|---|---|
| Bohater | Stałe ID, proporcje, kolor i cień, strona dominująca, ekwipunek, obsługiwane akcje | Zielony może mieć inne możliwości poruszania się. |
| Powiązanie ze szkieletem | Nazwy kości, poza bazowa, osie, skala, punkty dłoni, podeszwy, barków i spojrzenia | Wymiana modelu bez przepisywania każdej animacji. |
| Ruch | Własne ID i rewizja, dawny klucz, czas, fazy, pozy, trajektoria, kontakty, momenty zdarzeń i okna przejść | Da się wydłużyć lot i zachować czas samego uderzenia. |
| Przedmiot | Lokalny układ, punkty A/B, posiadacz, chwyt prowadzący i pomocniczy, przedziały przyczepienia, kolejność rysowania | Zmiana chwytu bez przeskoku obiektu i bez podwójnego sterowania. |
| Sekwencja | Odnośniki do ruchów, powtórzenia, warunki wyjścia, punkt docelowy, reguła łączenia, nadpisania | Po poprawce Biegu łatwo sprawdzić wszystkie złożone akcje, które z niego korzystają. |
| Efekt | Źródło, przestrzeń odniesienia, historia próbek, próg, krzywa zaniku i ziarno losowania | Przewijanie wraca do tej samej smugi i tej samej fazy ognia. |
| Scena ulta | Role aktorów, punkty na mapie, ujęcia i ich czas, tor kamery, efekty ekranowe, wyjście do gry | Reżyseria może zmieniać perspektywę niezależnie od kierunku sterowania. |
| Uwagi | ID postaci, klipu, wariantu i rewizji, czas, klatka, strona, ustawienia podglądu, treść, status | „Przy 11 przeskakuje” zachowuje sens po wstawieniu dwóch międzyklatek. |

Zachowaj oryginalny plik wejściowy i mapowanie starych ID. Przy migracji pokazuj brakujące odwołania. Nie podstawiaj po cichu klipu pod tym samym numerem na liście. Osobno wersjonuj ruch i wygląd efektu. Dawid może chcieć gestu z jednej próby i wybuchu z innej.

### Pierwsza kalibracja modelu

1. Ustaw podłoże, płaszczyznę ruchu, oś skierowaną w stronę przeciwnika, skalę oraz punkt odniesienia przy stopach. Zapisz jednostki, osie i wszystkie przesunięcia względem pozy bazowej. Ruch bioder w pionie podczas chodu nie musi przesuwać obiektu kolizji.
2. Ustaw obok siebie projekcję modelu i klatkę 2D w tej samej skali. Dopasuj kolejno wysokość, obrys głowy i szyi, linię barków, miednicę, długości kończyn oraz zasięg sylwetki z przedmiotem. Oceniaj też jednolitą czarną sylwetkę.
3. Z jednego rzutu nie wynika jednoznaczna głębokość. Zapisz własne klucze głębokości dla obrotów, krzyżowania kończyn i zbliżeń. Krótszy rzut segmentu podczas obrotu może wymagać skierowania go ku kamerze. Zachowaj jego długość w modelu.
4. Najpierw odtwórz tor środka postaci i skręt tułowia, potem kontakty. Podczas podporu trzymaj punkt podeszwy w świecie albo względem ruchomej platformy. Przy przetaczaniu stopy zmień punkt obrotu. Nadaj kolanom i łokciom stabilny kierunek zgięcia, zwłaszcza w pobliżu wyprostu.
5. Przy chwycie oburącz wybierz jedno źródło transformacji przedmiotu. Drugą dłoń dopasuj do jej uchwytu. Przy przekazaniu wylicz nowy lokalny offset z bieżącej pozy świata. Konflikt z zasięgiem sygnalizuj w edytorze. Sprawdź kontakt po nałożeniu dodatkowej fizyki.
6. Osobno skontroluj stronę kamery i anatomiczną stronę ciała. Porównaj obie strony tej samej pozy przy tej samej fazie. Potem porównaj cały zwrot, szczególnie moment mijania głowy i zmianę widoczności dłoni.
7. Do klasycznej rozgrywki warto sprawdzić kamerę ortograficzną, render w małej rozdzielczości i ograniczoną paletę. Porównuj w skali docelowej. Zaokrąglanie każdej kości przed rozwiązaniem pozy powoduje drgania. Dla ultów zostaw osobny wybór projekcji i rozdzielczości.

### Podgląd, gra i czas

Edytor może zapisywać zasoby, historię zmian i ustawienia podglądu i uwagi. Wspólna funkcja powinna umieć otrzymać klip, czas, stan wejściowy, kierunek, podłoże i cel, a oddać pozę, przyrost ruchu, kontakty i zdarzenia. W grze prędkość odświeżania może być inna niż w edytorze. Zdarzenia odczytuj z całego przekroczonego przedziału czasu, żeby krótki błysk nie znikał przy spadku FPS. Cofnięcie suwaka nie powinno ponownie wywoływać logiki gry.

Przykład skoku z biegu. Wejście dziedziczy prędkość i nogę podporową. Przygotowanie przechodzi w wyprost, potem następuje utrata kontaktu. Prędkość pionowa i odległość od podłoża wybierają fazę lotu. Kontakt uruchamia ugięcie i odzyskanie równowagi. Jeżeli podłoże jest piętro niżej, wydłuż fazę spadania. Nie rozciągaj na cały ten czas wybicia, błysku i powrotu do biegu.

Dla efektów zależnych od historii przy skoku na klatkę odbuduj potrzebny kawałek wcześniejszego ruchu albo skorzystaj z zapisanego stanu. Po cięciu kamery wyczyść historię ekranową, zachowując istniejące ślady w świecie. Obliczaj granice obrazu razem z maksymalnym zasięgiem efektów. Zachowaj punkt odniesienia po dodaniu marginesu. Przygotowane wcześniej tekstury ognia można łączyć z wyliczanym w czasie rzeczywistym torem ruchu.

## 13. Proponowana kolejność prac i kontrola jakości

| Etap | Minimalna demonstracja | Co sprawdzić przed rozszerzeniem |
|---|---|---|
| 1. Sylwetka i narzędzia | Postawa Żaru, widok obu stron, manipulacja ręką i biodrami, zapis i ponowne otwarcie | Tożsamość prawego barku, grubość szyi, brak przeskoku chwytu, zgodność po odczycie. |
| 2. Ciężar i przemieszczanie | Start → Bieg ×3 → Chód → Zwrot | Rosnący krok, brak pełzania stopy, wyhamowanie przed zwrotem, ciągłość świata przy zapętleniu. |
| 3. Zmienna wysokość | Skok z biegu na dwa poziomy i Z1 → odskok | Podpór przed wybiciem, kolejność wyprostu, pozycja nogi zakrocznej, opóźnienie przygotowania lądowania. |
| 4. Przejścia | Dwa ataki połączone w różnych momentach i przerwanie blokiem tam, gdzie jest to dozwolone | Sprawdzić klatkę przed oknem, pierwszą, ostatnią i pierwszą po nim. Bez podwójnych zdarzeń. |
| 5. Efekty | S10 oraz jeden wariant Wyroku | Tor, chwila emisji, kontakt, wygasanie, czytelność bez tła, brak obcięcia w obu kierunkach. |
| 6. Kamera i reżyseria | Jedna kompletna sekwencja, np. U08 | Przestrzeń przed i po zmianie planu, czytelność twarzy, powrót kamery i gracza do właściwego miejsca. |
| 7. Drugi model | Inna budowa ciała i inny zestaw akcji | Po zmianie proporcji podpory i chwyty nadal działają. Zachowana indywidualność ruchu. |

### Próby, które najłatwiej ujawniają regresje

- **J03, J07, J10** — zaznacz na obrazie punkty oparcia obu stóp. Przewiń od ostatniej klatki kontaktu przez szczyt do trzech klatek po lądowaniu. Narysuj tor bioder i pięt. Sprawdź, czy J03 ma drogę hamowania i czy w J07/J10 nie wróciło natychmiastowe podkurczenie nogi.
- **E02 i E07** — wyłącz cząstki, zostaw samą sylwetkę i tor końca przedmiotu. Włącz osobno półksiężyc. Obejrzyj ostatnią klatkę przed jego narodzinami i pierwszą po nich. W E07 sprawdź relację drugiego zdarzenia do ziemi.
- **S10 i E01** — zatrzymaj na kontakcie, maksimum rozmiaru ognia, końcu jasnego rdzenia i ostatnim dymie. Czy po zasłonięciu postaci wciąż wiadomo, skąd pochodzi efekt? Czy ślad zostaje na mapie, gdy bohater odjeżdża?
- **U08 i U10** — obejrzyj bez nakładek, potem z pełną kamerą. Zestaw U10 z U10-clean. Czy widać kierunek akcji i konsekwencję poprzedniego ujęcia? Czy twarz działa w cieniu i czy wybuch w głębi nie połyka pierwszego planu?
- **Fizyka** — nagraj tę samą fazę przy 0%, ustawieniu domyślnym i skrajnym. Zaznacz różnice na głównej osi. Jeżeli ruszył się tylko kręgosłup lub płomień, wróć do rozkładu ciężaru. Sprawdź, czy przy 0% można odzyskać pozę bazową.
- **Powtarzalność** — porównaj tę samą chwilę po odtworzeniu od zera, wejściu suwakiem od końca i ponownym otwarciu projektu. Sprawdź też eksport na jasnym i ciemnym podkładzie oraz z wyłączonymi efektami ekranu.

Dla 88 ruchów Żaru istnieją 7744 uporządkowane pary z powtórzeniami. Test automatyczny może sprawdzić granice tablic, skończoność liczb, czas i brak wyjątków. O tym, które przejścia są legalne w grze, decydują reguły gry. Jakość poz i tempo nadal trzeba ocenić w ruchu.

## 14. Jak współpracować z Dawidem

Dawid często ogląda kilka wariantów po kolei i dyktuje uwagi na żywo. Potrafi zmienić decyzję w następnym zdaniu. Czytaj całą wypowiedź, zapisz ostatnią korektę przy właściwym ID i rozdziel opinię o ruchu od opinii o efektach. „Jest okej” w trakcie recenzji może poprzedzać konkretną listę poprawek. „Zostaje” jest znacznie mocniejszą decyzją.

- Przy kolejnej prezentacji zachowaj numerację. Pokaż, który fragment zmieniłeś, co zostało bez zmian i gdzie potrzebujesz wyboru. Nie przenumerowuj E07 na E04 po wyrzuceniu innych prób.
- Gdy do wyboru jest kilka ruchów, różnicuj ich mechanikę, rytm i sylwetkę. Przy ocenie efektu utrzymaj ten sam ruch i kadr. Pozwala to odróżnić poprawę animacji od atrakcyjniejszego montażu.
- Najpierw pokaż przebieg w docelowym tempie. Dodaj możliwość zatrzymania, warstwy cebuli, porównanie bez efektów i bezpośrednie przejście do omawianej klatki. Odrzucone próby trzymaj poza codziennym menu.
- Przy ulcie opisz przed animowaniem miniaturowy storyboard. Dla każdego ujęcia podaj, czego widz się dowiaduje, skąd bierze się ruch, gdzie znajduje się cel i co łączy kadr z następnym.
- Zachowaj historię decyzji w repozytorium. Przydatny wpis zawiera datę, wersję, ID, czas lub klatkę, objaw, oczekiwany ruch, poprawkę i wynik oceny Dawida. Zapisuj również wybrane połączenia gestu z efektem.

### Co pozostaje do ustalenia, jeśli nie ma tego w nowszych wiadomościach

Wersja Godota i język wtyczki, istniejące repozytorium, modele i ich szkielety, konwencja osi i skali, podział odpowiedzialności za ruch i kolizje, zasady przerywania akcji, sposób osadzania przeciwnika w ulcie, sterowanie kamerą na konkretnej mapie, wymagana rozdzielczość i wydajność, docelowy format zapisu oraz zakres importu starszych projektów. Nie trzeba rozstrzygać całej listy przed pierwszą demonstracją. Najpierw sprawdź, co Dawid już ustalił z Tobą.

**Najważniejszy sprawdzian** — po wyłączeniu ognia, smug i kamery nadal powinno być widać charakter Żaru, skąd bierze rozpęd, kiedy traci kontakt z podłożem, co go obraca i jak odzyskuje równowagę.

## Aneks A. Pełny katalog Żaru w V45

Kolejność z generatora przed pogrupowaniem w menu. Numer n jest pozycją w tej konkretnej wersji. Czas wynika z sumy czasów klatek przy zwykłym odtwarzaniu. Rozmiar dotyczy pierwszej klatki. Obecność w tabeli nie oznacza zatwierdzenia.

| n | source | Nazwa | Klatki | ms | px |
|---:|---|---|---:|---:|---:|
| 0 | `idle` | Postawa | 23 | 1750 | 128×112 |
| 1 | `run` | Bieg | 16 | 368 | 240×96 |
| 2 | `dash` | Dash | 22 | 523 | 288×96 |
| 3 | `jump` | Skok w górę | 71 | 1373 | 128×168 |
| 4 | `sideJump` | Skok w bok | 44 | 1286 | 256×160 |
| 5 | `runJump` | Skok z biegu | 49 | 1430 | 336×160 |
| 6 | `groundBlockU1` | Ziemia · ↑ Góra | 30 | 987 | 224×160 |
| 7 | `attack1` | → Wypad | 13 | 886 | 224×128 |
| 8 | `attack2` | ↗ Podcięcie | 13 | 871 | 160×128 |
| 9 | `attack3` | ↑ Wybicie | 13 | 888 | 160×144 |
| 10 | `attack4` | Combo · → ↗ ↑ | 32 | 1694 | 224×144 |
| 11 | `groundBlockU2` | Ziemia · ↗ Prawo–góra | 30 | 987 | 224×160 |
| 12 | `groundBlockL2` | Ziemia · ↖ Lewo–góra | 30 | 987 | 224×160 |
| 13 | `skill1` | 1 · Jeszcze nie spadaj | 35 | 2553 | 224×136 |
| 14 | `skill2` | S10 · Piekło | 74 | 3280 | 512×256 |
| 15 | `skill3` | E01 · Łuk wstecz | 187 | 4625 | 464×256 |
| 16 | `aura` | No chodź | 25 | 1425 | 144×112 |
| 17 | `variant3` | → Przebicie | 15 | 1056 | 160×128 |
| 18 | `variant4` | ↗ Skos | 13 | 951 | 192×136 |
| 19 | `variant5` | ↑ Pion | 13 | 1004 | 160×144 |
| 20 | `walk` | Chód | 24 | 1056 | 128×96 |
| 21 | `air0` | ↗ Bok–góra | 56 | 1730 | 256×184 |
| 22 | `air1` | ↑ Góra | 35 | 1608 | 256×208 |
| 23 | `air2` | → Bok | 33 | 1445 | 256×184 |
| 24 | `air3` | ↘ Bok–dół | 53 | 2024 | 336×176 |
| 25 | `air4` | ↓ Dół | 62 | 2113 | 304×184 |
| 26 | `walkJump` | Skok z chodu | 50 | 1529 | 272×160 |
| 27 | `walkTurn` | Zwrot w chodzie | 27 | 842 | 128×112 |
| 28 | `runTurn` | Zwrot w biegu | 53 | 1211 | 240×96 |
| 29 | `aura1` | Kpiący śmiech | 25 | 1587 | 144×112 |
| 30 | `aura2` | Uderz tutaj | 23 | 1338 | 144×112 |
| 31 | `aura3` | Linia wyzwania | 28 | 1617 | 176×112 |
| 32 | `aura4` | Rozpalony do czerwoności | 29 | 1864 | 176×112 |
| 33 | `groundBlock` | Ziemia · → Prawo | 30 | 987 | 224×160 |
| 34 | `airBlock` | Lot · → Prawo | 48 | 1469 | 224×176 |
| 35 | `groundBreak` | Przełamanie równowagi · ziemia | 79 | 2902 | 224×160 |
| 36 | `airBreak` | Przełamanie równowagi · lot | 99 | 3384 | 224×168 |
| 37 | `groundBlockL3` | Ziemia · ← Lewo | 30 | 987 | 224×160 |
| 38 | `airBlockU1` | Lot · ↑ Góra | 48 | 1469 | 224×176 |
| 39 | `airBlockU2` | Lot · ↗ Prawo–góra | 48 | 1469 | 224×184 |
| 40 | `airBlockL2` | Lot · ↖ Lewo–góra | 48 | 1469 | 224×184 |
| 41 | `airBlockL3` | Lot · ← Lewo | 48 | 1469 | 224×176 |
| 42 | `airBlockU4` | Lot · ↘ Prawo–dół | 48 | 1469 | 224×160 |
| 43 | `airBlockL4` | Lot · ↙ Lewo–dół | 48 | 1469 | 224×160 |
| 44 | `airBlockU5` | Lot · ↓ Dół | 48 | 1469 | 224×160 |
| 45 | `runStart` | Start biegu | 39 | 1136 | 240×112 |
| 46 | `wallClimb` | Skok · zwis Z1 · wejście W2 | 101 | 2306 | 224×160 |
| 47 | `wallRun` | Dobieg do ściany | 30 | 1090 | 224×160 |
| 48 | `wallWalk` | Dojście do ściany | 57 | 2606 | 224×160 |
| 49 | `wallIdle` | Przy ścianie | 24 | 1584 | 224×160 |
| 50 | `wallHang` | Zwis · Z1 | 40 | 1680 | 224×160 |
| 51 | `wallLookUp` | Zwis · w górę | 15 | 695 | 224×160 |
| 52 | `wallLookDown` | Zwis · w dół | 15 | 695 | 224×160 |
| 53 | `wallLookBack` | Zwis · za siebie | 15 | 695 | 224×160 |
| 54 | `wallLookAhead` | Zwis · przed siebie | 15 | 695 | 224×160 |
| 55 | `wallLookHigh` | Zwis · w przód i w górę | 15 | 695 | 224×160 |
| 56 | `wallLookLow` | Zwis · w przód i w dół | 15 | 695 | 224×160 |
| 57 | `wallBackHigh` | Zwis · w tył i w górę | 15 | 695 | 224×160 |
| 58 | `wallBackLow` | Zwis · w tył i w dół | 15 | 695 | 224×160 |
| 59 | `chain35_0` | 01 · Ognista drabina | 104 | 4216 | 376×208 |
| 60 | `chain35_1` | 02 · Pogoń za cieniem | 141 | 4044 | 512×184 |
| 61 | `chain35_2` | 03 · Wyrok z orbity | 108 | 5734 | 480×256 |
| 62 | `chain35_3` | 04 · Kontra z opóźnieniem | 225 | 5891 | 464×256 |
| 63 | `chain35_4` | 05 · Dwa nieba | 124 | 4035 | 400×208 |
| 64 | `chain35_5` | 06 · Zerwanie dystansu | 94 | 4509 | 464×160 |
| 65 | `ledgeAway` | J01 · Z jednej nogi | 78 | 1864 | 336×224 |
| 66 | `fastDrop` | Szybki spadek · ognisty zryw | 29 | 873 | 160×256 |
| 67 | `skill3v2` | E02 · Sierp z wyskoku | 203 | 4925 | 464×256 |
| 68 | `skill3v4` | E04 · Ognisty oddech | 187 | 4625 | 464×256 |
| 69 | `skill3v7` | E07 · Dwa horyzonty | 203 | 5138 | 464×256 |
| 70 | `skill3v9` | E09 · Dwutakt | 180 | 4495 | 464×256 |
| 71 | `ult401` | U01 · Piąty takt | 231 | 6994 | 352×200 |
| 72 | `ult403` | U03 · Koło zamachowe | 223 | 5773 | 352×200 |
| 73 | `ult404` | U04 · Za późno | 235 | 6028 | 352×200 |
| 74 | `ult408` | U08 · Spadająca gwiazda | 171 | 5218 | 352×200 |
| 75 | `ult4010` | U10 · Ostatni żar | 238 | 5956 | 352×200 |
| 76 | `ledgeAway1` | J02 · Wysoko | 89 | 2182 | 336×224 |
| 77 | `ledgeAway2` | J03 · Bok z poślizgiem | 75 | 1712 | 336×224 |
| 78 | `ledgeAway3` | J04 · Szerokie lądowanie | 81 | 1962 | 336×224 |
| 79 | `ledgeAway5` | J06 · Puszczenie w ostatniej chwili | 82 | 2036 | 336×224 |
| 80 | `ledgeAway6` | J07 · Skos z zamachem | 79 | 1867 | 336×224 |
| 81 | `ledgeAway9` | J10 · Długi skos | 88 | 2024 | 336×224 |
| 82 | `crouch40` | Kucanie | 36 | 1152 | 208×160 |
| 83 | `wallSlide40` | Zjazd po ścianie | 144 | 6447 | 208×256 |
| 84 | `misc402` | Krok w tył | 27 | 675 | 208×160 |
| 85 | `misc403` | Niski unik | 30 | 750 | 208×160 |
| 86 | `misc404` | Zmęczenie | 59 | 3186 | 208×160 |
| 87 | `misc405` | Utrata równowagi | 34 | 850 | 208×160 |

## Aneks B. Pozostałe postacie i opis CSV

**Impuls** (19) — idle, run, dash, start_jump, jump, jump_peak, fall, attack1, attack2, attack3, attack4, hit1, hit2, hit3, skill1, skill2, start_skill3, skill3, aura.

**Zaćmienie** (19) — idle, run, dash, start_jump, jump, jump_peak, fall, attack1, attack2, attack3, attack4, hit1, hit2, hit3, skill1, skill2, start_skill3, skill3, aura.

**Wir** (19) — idle, run, dash, start_jump, jump, jump_peak, fall, attack1, attack2, attack3, attack4, hit1, hit2, hit3, skill1, skill2, start_skill3, skill3, aura.

W pliku Indeks-klipow-45.csv każdy wiersz odpowiada jednemu klipowi. Do wyszukiwania użyj pary style i source. character i title są nazwami widocznymi dla człowieka. frames to liczba próbek, fps to tempo bazowe, duration_ms to czas po uwzględnieniu indywidualnego timingu. W i H są wymiarami pierwszej próbki. Kolumny cutIn, cutOut, airCut, return36, mark, impact i screen36 zawierają listy indeksów, na których dane pole ma aktywną wartość. cancel zawiera pary początku i końca. Listy zapisano jako JSON w komórce CSV. Pusta lista oznacza brak takiego oznaczenia w odczytanych danych. story pochodzi z pola story43, jeśli występuje.

### Yellow · osobne arkusze wzorcowe

Poniżej liczba pól w siatce 128 × 64 px, łącznie z ewentualnymi pustymi polami i powtórzeniami. Te pliki nie należą do 145 wierszy CSV.

| Plik | Arkusz w px | Pola |
|---|---:|---:|
| idle.png | 512×64 | 4 |
| run.png | 1280×64 | 10 |
| dash.png | 1408×64 | 11 |
| start_jump.png | 384×64 | 3 |
| jump.png | 384×64 | 3 |
| jump_peak.png | 384×64 | 3 |
| fall.png | 512×64 | 4 |
| attack1.png | 1280×64 | 10 |
| attack2.png | 1024×64 | 8 |
| attack3.png | 1280×64 | 10 |
| attack4.png | 2048×64 | 16 |
| hit1.png | 384×64 | 3 |
| hit2.png | 384×64 | 3 |
| hit3.png | 384×64 | 3 |
| skill1.png | 1152×64 | 9 |
| skill2.png | 2432×64 | 19 |
| start_skill3.png | 384×64 | 3 |
| skill3.png | 3200×64 | 25 |
