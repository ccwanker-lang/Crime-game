# Kaartanalyse (2026-12-23) - eerst eerlijk kijken, nog niets bouwen

Status: **WACHT OP AKKOORD van de gebruiker.** Schets van het voorstel: `docs/map_concept.png`.

## Conclusie in het kort
1. De wereld is **niet te groot, maar heel klein: 0,25 km2**. Hij voelt slecht door de **vorm en de inhoud**.
2. **36% van het land** (gevangenis, legerbasis + vliegveld, bergpas) bevat **4% van de gebouwen**.
3. **284 van de 340 gebouwen zijn decor**: je kunt er niet in. Van de 56 die wel open zijn, zijn er 29 gewone huizen.
4. **83% van de verkeersroutes loopt kaarsrecht** noord-zuid of oost-west, en dorp en stad zijn volledig vlak.
5. Advies: een **kustplaats in een vallei** van ongeveer **0,19 km2 (24% kleiner)**, met een rivier, een ringweg en een
   bergroute. Minder gebouwen (ongeveer 200), maar minstens 90 met een functie of interieur.

De vorige kaartronde maakte het deels erger: er kwamen vooral decorhuizen bij op hetzelfde rechte raster. Dat kostte
ook snelheid (stad 99 -> 75 FPS op High).

## 1. Onze kaart gemeten
Bron: `screenshots/map_dump.json` (de voetafdruk van alles op de kaart) op een raster van 1 m. Gebouwen tellen als
rechthoek, dus de percentages zijn een benadering.

| Wat | Waarde |
|---|---|
| Speelbaar land (zonder zee en grensbergen) | 0,252 km2 |
| Omtrek van het geheel | 502 x 885 m, een langgerekte T |
| Gebouwen | 15% van het land |
| Wegen met stoep, start- en taxibaan | 23% |
| Overige verharding | 10% |
| **Samen verhard** | **48%** |
| Met bomen, velden en spullen erbij | 57% |
| Meer dan 12 m van elk gebouw, elke weg en elk plein | 20% |
| Gebouwen | 340 = 1350 per km2 |
| Gebouwen waar je in kunt | 56 = 222 per km2 |
| Interessante plekken (met functie, eigen telling) | ongeveer 47 = 185 per km2 |
| Afstand vanaf de weg tot een open gebouw | mediaan 56 m; een op de tien wegpunten meer dan 160 m |

Interessante plekken = 27 open gebouwen met een functie, ongeveer 6 winkels in torens en ongeveer 14 plekken buiten
(tankstations, parken, voetbalveld, pier van de Crows, gevangenis, basis, bunker, schietbaan, bouwplaatsen).

### Per zone
| Zone | km2 | Verhard | Leeg (>12 m) | Gebouwen |
|---|---|---|---|---|
| Bergpas | 0,048 | 12% | 55% | 0 (plus de bunker) |
| Stad | 0,044 | 81% | 0% | 82 |
| Legerbasis + vliegveld | 0,034 | 43% | 16% | 10 |
| Centrum | 0,024 | 62% | 4% | 54 |
| Bayview | 0,020 | 36% | 2% | 13 |
| Southfield / Southgate | 0,013 | 67% | 2% | 63 |
| Boerderij | 0,011 | 47% | 21% | 2 |
| Eastside | 0,011 | 59% | 17% | 44 |
| Sloppenwijk | 0,009 | 64% | 0% | 41 |
| Rosehill | 0,009 | 55% | 12% | 24 |
| Haven | 0,009 | 87% | 0% | 2 |
| Gevangenis | 0,008 | 11% | 43% | 4 |

### Reistijden over de weg
Lopen 4,2 m/s, sprinten 6,8 m/s, auto gemiddeld 11 m/s (aanname; de sedan haalt 19).

| Route | Afstand | Lopen | Sprinten | Auto |
|---|---|---|---|---|
| Centrum - sloppenwijk | 145 m | 35 s | 21 s | 13 s |
| Centrum - boerderij | 180 m | 43 s | 27 s | 16 s |
| Centrum - haven | 216 m | 52 s | 32 s | 20 s |
| Centrum - stad | 315 m | 75 s | 46 s | 29 s |
| Haven - Bayview | 435 m | 103 s | 64 s | 40 s |
| Centrum - bunker | 666 m | 159 s | 98 s | 61 s |
| Centrum - gevangenis | 927 m | 221 s | 136 s | 84 s |
| Bayview - legerbasis | 1326 m | 316 s | 195 s | 121 s |

De wijken liggen dus al dicht op elkaar. Alleen het noorden is een lange omweg over een enkele weg.

## 2. Vergelijking met andere games
Alle groottes zijn metingen van fans of gidsen, geen officiele cijfers. "Zijde" = de zijde van een vierkant met dezelfde
oppervlakte.

| Game | Grootte | Zijde | Inhoud | Spelers |
|---|---|---|---|---|
| **Onze kaart** | 0,25 km2 | 0,5 km | 340 gebouwen, 56 open, ongeveer 47 functies | 1-4 |
| Schedule I (Hyland Point) | geen maat gevonden; gidsen noemen hem klein maar compact | - | 6 wijken, 54-66 klanten, 30+ bedrijven, 243 punten op een fankaart | co-op |
| GTA V | 76 km2 land (ook 127 km2 inclusief water genoemd) | 8,7 km | 1 grote stad + platteland | 1 / online |
| GTA San Andreas | 32-38 km2 | ongeveer 6 km | 3 steden met platteland ertussen | 1 |
| GTA IV | 8-16 km2 | 3-4 km | kleiner dan San Andreas, maar dichter | 1 / online |
| Rust | 3500-kaart = 12 km2 | 3,5 km | monumenten verspreid over de kaart | ongeveer 100 |
| DayZ (Chernarus) | 225 km2 | 15 km | 218 locaties, 11.678 lootgebouwen = 52 per km2 | grote servers |
| DayZ (Livonia) | 163 km2 | 12,8 km | 60 locaties, 5.741 lootgebouwen = 35 per km2 | grote servers |
| Drug Dealer Simulator 2 | geen km2; ongeveer 6x deel 1 | - | 9 eilanden, 20 dorpen, 314 personages | 3 |
| Shadows of Doubt | instelbaar | - | enkele gebouwen tot ongeveer 600 inwoners | 1 |

Wat dit zegt:
- **Schedule I is ons beste voorbeeld.** Het telt weinig oppervlakte, maar bijna elk adres heeft een klant, winkel, pand,
  dead drop of automaat. Wijken gaan een voor een open. Westville ligt achter bruggen en de haven achter een politiepost.
- **GTA en DayZ hebben 30 tot 900 keer zoveel land.** Hun formule (rijden door leegte) werkt niet op 0,25 km2. We moeten hun
  technieken lenen, niet hun schaal.

### Hoe zij hun kaart opbouwen
Punten met een bron staan onderaan; de rest is mijn eigen kennis van deze games.

| Vraag | Wat zij doen | Wat wij nu doen |
|---|---|---|
| Zones | Elke wijk heeft een eigen silhouet, functie en grens (water, heuvel, spoor) | Wijken grenzen aan elkaar op hetzelfde raster |
| Wegen | San Andreas maakt wegen bewust bochtig, zodat de wereld groter voelt | 83% kaarsrecht: je ziet het einde al |
| Stad naar platteland | Stad, buitenwijk, losse huizen, veld, berg | De overgang is een straat breed; de hoogte loopt wel goed op |
| Kust | Baai, strand, boulevard, haven en villa's op een landtong | Een rechte waterlijn in een hoek |
| Zicht | Heuvels, bochten en mist verbergen de rand | Vlak, dus je kijkt overal doorheen |
| Ruimte vullen | Elke 40 seconden iets te zien (Witcher 3-regel) | De bergpas: ongeveer een minuut rijden zonder iets |

## 3. Advies

### Is de wereld te groot voor de inhoud?
Niet in totaal, wel in het noorden: een derde van het land heeft bijna geen inhoud. En er staan te veel gebouwen zonder functie.
**Maak de wereld 24% kleiner, van 0,25 naar 0,19 km2, en verdubbel het aantal zinvolle plekken bijna.**

### Goede maat voor 1-4 spelers (mijn ontwerpoordeel, geen gemeten norm)
| | Nu | Doel |
|---|---|---|
| Land | 0,25 km2 | 0,18-0,20 km2 |
| Buurwijk bereiken | 13-29 s rijden | 10-25 s rijden, binnen 1 minuut lopen |
| Langste rit | 121 s | ongeveer 70 s |
| Gebouwen | 340 | ongeveer 200 |
| Gebouwen met functie of interieur | 56 | minstens 90 |
| Interessante plekken | ongeveer 47 | 80-90 (ongeveer 450 per km2) |
| Rechte wegen | 83% | minder dan 40% |

Groter worden kan later met een tweede gebied, zodra dit gebied vol is.

### Structuur: een kustplaats in een vallei
| Optie | Oordeel |
|---|---|
| Eiland | Natuurlijke grens, maar de gevangenis achter de berg en de besneeuwde grensbergen uit jouw blueprint passen slecht |
| **Kustplaats in een vallei** | **Beste keuze**: zee in het zuiden, bergen eromheen, past op jouw blueprint en verhaal |
| Alleen een vallei | Haven, smokkel en villa's aan het water vallen weg |

### Het ontwerp (`docs/map_concept.png`)
De schets is op schaal: 0,192 km2, 573 x 400 m, ongeveer 4 km weg en 203 gebouwen.
- **Ringweg** (1,2 km, bochtig) langs boerderij, sloppenwijk, stad, Rosehill, Eastside, boulevard, haven.
- **Rivier** met drie bruggen: oude centrum op de westoever, stad op de oostoever. Bruggen zijn ideaal voor politieposten.
- **Bergroute** als tweede lus: boerderij - pas - gevangenis - legerbasis - oostelijke afdaling. De doodlopende noordweg verdwijnt.
- **Bunker** op de bergrug tussen boerderij en gevangenis, zoals in jouw blueprint.
- **Kust** met haven in het westen, riviermonding, strand met boulevard, en Bayview op een eigen landtong.
- **Hoogte**: kust laag, centrum en stad iets hoger, buitenwijken op de helling, gevangenis en basis op een plateau.

| Route | Nu | Nieuw |
|---|---|---|
| Centrum - stad | 315 m, 29 s | 167 m, 15 s |
| Centrum - gevangenis | 927 m, 84 s | 548 m, 50 s |
| Bayview - legerbasis | 1326 m, 121 s | 465 m, 42 s |
| Langste route | 1326 m, 121 s | 758 m, 69 s (basis - haven) |

Alle negen onderdelen van de blueprint zitten erin, plus Rosehill, Bayview, Eastside en een havenkwartier.

**Afwijkingen van jouw blueprint**
1. De stad ligt **ten oosten** van het centrum, over de rivier, in plaats van ten zuiden. Alleen zo wordt de kaart compact en
   krijgen beide de kust.
2. De startbaan gaat van 250 naar ongeveer 160 m. Straaljagers stijgen dan minder geloofwaardig op.
3. Southfield en Southgate gaan op in het centrum.

### Wat het kost en waar het risico zit
- **Bijna een nieuwe kaart.** Gebouwen, interieurs, NPC's, missies en systemen blijven; wegen, plekken en markers
  (458 stuks) verhuizen.
- **Grootste risico: bochtige wegen en hoogteverschil.** Nu bestaat alles uit rechte tegels van 12 m op een vlakke vloer. Het
  verkeer, de looproutes en de stoepen moeten dat aankunnen. Daarom eerst een klein proefstuk.
- **Saves**: panden moeten mee naar hun nieuwe plek.
- **Snelheid**: minder gebouwen en minder verre zichtlijnen helpen, maar dat moet gemeten worden.

### Volgorde na akkoord
1. Proefstuk: een bochtige straat met helling, brug, huizen, verkeer en voetgangers. Jij beoordeelt het.
2. Terrein, kust, rivier, ringweg en bergroute, zonder gebouwen: je kunt alles rijden.
3. Wijk voor wijk vullen, te beginnen met centrum en haven. Na elke wijk kijk jij mee.
4. Panden, missies en saves omzetten. De oude kaart blijft bruikbaar tot de nieuwe af is.

## Bronnen
- GTA-groottes: https://insider-gaming.com/a-list-of-every-gta-map-and-its-size/ , https://www.sportskeeda.com/gta/ranking-maps-gta-series-order-size , https://beebom.com/gta-5-map-guide
- San Andreas, wegen en mist: https://kotaku.com/gta-trilogys-san-andreas-now-feels-depressing-without-i-1848047292 , https://claritypotion.com/2022/08/15/san-andreas-feels-bigger-gta-v
- Schedule I: https://www.switchbladegaming.com/schedule-i/map-guide/ , https://wand.com/maps/schedule-i/hyland-point/checklist , https://xgamingserver.com/tools/schedule-1/map , https://schedule1-lab.com/empire/map
- Rust: https://xgamingserver.com/blog/rust-map-size-and-best-seeds/ , https://help.freakhosting.com/games/rust/changing-the-map-seed-and-size-in-rust (maat = zijde in meters)
- DayZ: https://respawnhost.com/en/wiki/games/dayz/dayz-maps/ , https://zap-hosting.com/en/tools/dayz/dayz-map
- Drug Dealer Simulator 2: https://store.steampowered.com/news/app/1708850/view/4183360901878012598 , https://drugdealersim.com/wiki/dds2/isla-sombra/version/699b91ce06ec965e7ca7742c
- Shadows of Doubt: https://pcgamer.com/games/sim/shadows-of-doubt-review
- 40-secondenregel: https://www.tweaktown.com/news/59420/witcher-3s-40-second-rule-kept-players-engaged/index.html
