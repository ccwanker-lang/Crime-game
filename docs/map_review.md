# Map review (2026-12-23, user: "the city is too big and doesn't fit the villages")

Tools: `-- --map-dump` (headless) writes every footprint (4793 owners: buildings, road tiles, trees, paving...),
the 16 traffic routes, 13 properties and 450 markers to `screenshots/map_dump.json`; `python tools/map_plan.py`
draws it top-down (`docs/map_before_top.png`; border mountains = everything outside gen_border LAND, hatched).
`-- --map-review` (window, via `tools/bg_godot.py` only) adds aerial grid shots, an oblique shot per zone and
eye-height shots along every traffic route (`screenshots/map_review/`).

Part 1 below is the top-down analysis (done headless). Part 2 (eye height) is queued: the user was playing CS2,
so no window may open (CLAUDE.md "Never disturb the user"); it is filled in when the pc is free.

## Part 1: top-down (docs/map_before_top.png)

### Scale: city vs village
- The village is 2-3 floor row houses (heights 8-15 m), plots 5-7 m wide. The city directly south of it is a 3x3
  grid of 48 m blocks filled edge to edge with towers of 17-44 m (6-11 floors + antennas), plus a column of towers
  east of the highway (x 110..138) and five stand-alone "skyline" towers (24-44 m) in the grass south of the last
  avenue (z 345..375). There is no step in between: Garden Row's 2-floor houses (z 92..104) look straight at a
  30 m grass strip and then a wall of towers (z 150).
- The towers south of z 330 stand in the middle of nothing (grass on all sides, no street in front of them).
- The two multi-storey car parks take two of the nine blocks (a fifth of the city's footprint) on the edges.

### Links (roads)
- Village <-> city: ONE road (the highway x 102, z 0..144). The coast promenade (x -66) and the city's west avenue
  stop at z 144; Garden Row (z 84) and the side road x 30 stop at the village edge. A trip from the docks to the city
  goes all the way round over the highway.
- No ring: you can not drive a round village -> city -> back by another road.
- Dead ends kept on purpose: the army base road (allowed), the bunker side road (it is the bunker's own driveway).
- Prison: only over the pass (story: "behind the mountain") - fine. Farm: Country Lane joins Main Road and the pass
  foot (2 links). Docks: Quay Road, Dock Road, South Street bend (3). Slums: the loop off North Road + Estate Lane
  (2). Rosehill Estate: Estate Lane + x 66 (2).

### Empty / odd places
- East strip x 103..140 along the highway (z -140..100): 240 m of grass with a few tree clumps between the village
  and the border mountains: the biggest empty place in the playable land.
- The plaza strip z 104..140 between Garden Row and the city: grass + a row of trees + the city gas station.
- East of the city (x 110..140): towers on grass with no street on their east side.
- South of the city (z 330..400): grass + the five skyline towers; the land ends at z 400 in the border mountains.
- The city's west edge: a promenade with benches between the avenue x -54 and the sea - good, keep.
- Inside the village: the big paved blocks (warehouses / hospital) are busy enough; the farm fields are fields
  (green on purpose); the mountain pass zone is terrain, not empty.

### What is right and stays
- Zones follow the blueprint: prison behind the pass, army base + airfield, slums north, farm + docks west, centre,
  city south with the sea west of it, bunker on the ridge, snowy border all round.
- Properties (13, all in the village / slums / docks / farm / bunker) and B's markers inside the city buildings
  (ShopTower*/ShopkeeperSpot, TerraceSeat, DinerSeat, ApartmentBlock1-3/RoofSpot, BuildingSite1-3/BuilderSpot,
  CityBench*) move with their buildings when the buildings keep their names.

## Plan (docs/map_plan.png)
1. Keep the city's road grid (traffic routes 6-8, lights, B's sidewalk graph all follow it) but change what stands
   in the blocks so the height steps up gradually from the village:
   - A Southgate (new, z 106..138): row houses back to back with Garden Row, fronts on the city's first avenue.
   - B north-west + north-east blocks: row houses + corner shops (2-3 floors).
   - C ring round the middle: apartment blocks 4-6 floors with shops below (ApartmentBlock1-3, ShopTowers,
     one building site).
   - D the middle block: the only high block, 7-10 floors (the compact core).
   - E south-west block: a city park (green on purpose). F south-east block: the one car park left.
   - G east of the highway: semis + small blocks (3-4 floors), a lane on their east side.
   - The five skyline towers go.
2. Links + ring: a coast road x -66 from Garden Row down to the city's west avenue, Market Street x 30 from the
   village side road down to the city (shops + houses along it), the highway stays. New traffic loops use them,
   so you can drive village -> highway -> city -> Bayview -> coast road -> Garden Row -> village.
3. H Eastside: houses along the highway's east side (ribbon), with driveways, a corner shop and a pocket park.
4. I Bayview (rich): land extended to z 440 (the sea already reaches it): a loop lane (x -54 along the water,
   z 396, x 102) + Bay Avenue x 6 lined with trees; big villas (2-3 floors, modern + classic) on 28 x 40 m lots with
   pools, high hedges, sliding gates on the driveway, expensive cars; the southern row backs onto the mountain foot.
5. Re-run the review (top-down headless now, eye height when the pc is free) and fix what still looks empty or odd.

## Part 2: eye height + oblique (2026-12-23, after revisions 105-108)
Run: `python tools/bg_godot.py --timeout 1800 --path . --resolution 1280x720 -- --map-review --port=7790`
(minimized, no focus: `tools/focus_watch.py` confirmed the foreground never left the terminal). 13 oblique zone shots,
29 aerial cells, 44 eye-height shots along the 20 traffic routes (screenshots/map_review/, git-ignored).

### Findings
- Village -> city now reads as one town: Southgate's row houses continue Garden Row, Market Street runs straight from
  the village into the city, the height steps up row houses -> 4-6 floor apartments -> one 7-10 floor core block.
  No towers stand in the grass any more (before: docs/map_compare/before_7_city.png, after: after_7_city.png).
- East of the highway: East Lane with houses on both sides; the ribbon faces the highway (after_east_highway.png).
- Bayview: hedged villas with gates, cobbled drives, cars, pools, verge trees, townhouses on the city side
  (after_7b_city_south.png). The promenade + jetty close the west end at the water.
- Eye height: streets have pavements, lamps, trees and fronts on both sides almost everywhere. The one odd thing:
  blank brick gables where a row ends on a corner (eye_r6_09). Fixed: every row's end houses get side windows.
- Mountain pass / army base / farm / docks unchanged and fine (green there is terrain or fields on purpose).
- Aerial: every zone has at least two road links except the army base (dead end on purpose) and the prison (behind
  the pass, story); the ring village - highway - city - Bayview - x -54 - coast road - Garden Row is drivable.

### Before / after
docs/map_before_top.png -> docs/map_after_top.png (top-down), docs/map_compare/before_*.png -> after_*.png
(oblique: 7_city, 7b_city_south, east_highway, 6c_southfield). The before shots were rendered from commit 40dceca's
world (its border heightmap is in LFS and did not load there, so the before shots have no border mountains).
