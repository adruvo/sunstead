# Marketing and store page

The store text, the media order, the launch plan, the press list and the price plan for
Sunstead. Market data and the reasons behind the price: [decision.md](decision.md) and
[research.md](research.md). Store art and the trailer are made from the game by
`tools\capsules.cmd` and `tools\trailer.cmd` ([trailer.md](trailer.md)).

Items marked **OWNER DECISION** need the owner (money, dates that bind, accounts). Everything
else is a recommendation the developer can carry out once the Steamworks app exists.

## Store text

### Short description (Steam allows 300 characters)

EN (231 characters):

> A calm island builder where sunlight is the score. Every building casts a real shadow and
> wants its own share of sun or shade over the day. Read the shadows, place each house, and
> watch the sun sink lower as the seasons turn.

SK (222 characters):

> Pokojná budovateľská hra na ostrovoch, v ktorej body dáva slnko. Každá stavba vrhá
> skutočný tieň a chce svoj diel slnka alebo tieňa. Čítaj tiene, stavaj dom po dome a sleduj,
> ako slnko s ročnými obdobiami klesá.

### Long description, EN

**Sunlight is the score.**

Sunstead is a small, calm island builder with one rule you can see: the sun. It crosses the
sky over every island, every building throws a real shadow, and every building wants its own
share of light. A cottage wants the morning sun on its door. A vineyard wants the whole
afternoon. A cellar and a mushroom shed want to sit in the shade of something taller.

Before you place anything, the game shows you its shadow fan across the whole day and the
sun clock of the spot it would stand on. Read the picture, turn the building, move it a cell,
and watch the score change before you commit. No timers, no upkeep, no resources: one calm
decision at a time.

**Four seasons, twelve islands.** In spring the sun climbs every week and the shadows
shorten. In summer it stands high and shade is rare. In autumn long golden shadows grow
across the island, and in winter the sun barely clears the hills. Each island has its own
shape and its own lesson: a rock spine with golden south slopes, a tall fell where windmills
want the top and shade lovers hide behind it, a frozen lagoon inside a ring of land.

**Endless islands and a daily island.** When the campaign is done, generated islands turn
through the seasons for as long as you like, and a new island every day gives everyone the
same seed and one try for the leaderboard.

Features:

- A builder where light and shadow are the scoring rule, computed from the real geometry of
  every building: what you see is exactly what is scored.
- A shadow fan for the whole day and a sun clock before every placement, so you decide from
  the picture, not from tables.
- 12 hand-shaped islands across four seasons, about 5 to 8 hours to light them all, and
  three suns on every island for those who want more.
- 15 buildings, each modelled, lit and voiced: cottages, windmills, a lighthouse, glasshouses,
  beehives, an ice house and more.
- Endless generated islands and a daily island with a Steam leaderboard.
- Undo, a free time scrub of the day, no fail screens: a run ends in a calm summary.
- Full controller support and Steam Deck presets, key rebinding, colour-safe shadow colours,
  text size, reduced motion, English and Slovak.

### Long description, SK

**Body dáva slnko.**

Sunstead je malá pokojná budovateľská hra s jedným pravidlom, ktoré vidíš: slnkom. Prechádza
oblohou nad každým ostrovom, každá stavba vrhá skutočný tieň a každá chce svoj diel svetla.
Chalupa chce ranné slnko na dverách. Vinica chce celé popoludnie. Pivnica a hubáreň chcú
stáť v tieni niečoho vyššieho.

Skôr než niečo postavíš, hra ti ukáže vejár jej tieňa počas celého dňa a slnečné hodiny
miesta, kde by stála. Prečítaj si obraz, otoč stavbu, posuň ju o políčko a sleduj, ako sa
skóre mení, ešte kým sa rozhodneš. Žiadny časový tlak, žiadna údržba, žiadne suroviny: vždy
len jedno pokojné rozhodnutie.

**Štyri ročné obdobia, dvanásť ostrovov.** Na jar slnko každý týždeň stúpa a tiene sa
skracujú. V lete stojí vysoko a tieňa je málo. Na jeseň sa po ostrove naťahujú dlhé zlaté
tiene a v zime sa slnko sotva vyšplhá nad kopce. Každý ostrov má svoj tvar a svoju lekciu:
skalný hrebeň so zlatými južnými svahmi, vysoký kopec, kde veterné mlyny chcú vrchol a
milovníci tieňa sa skrývajú za ním, zamrznutá lagúna v prstenci pevniny.

**Nekonečné ostrovy a ostrov dňa.** Po kampani sa vygenerované ostrovy otáčajú ročnými
obdobiami, koľko len chceš, a každý deň nový ostrov dňa dá všetkým rovnaké semienko a jeden
pokus do rebríčka.

Čo v hre nájdeš:

- Budovanie, v ktorom sú svetlo a tieň pravidlom bodovania, počítané zo skutočného tvaru
  každej stavby: čo vidíš, presne to sa boduje.
- Vejár tieňa na celý deň a slnečné hodiny pred každým položením, takže sa rozhoduješ podľa
  obrazu, nie podľa tabuliek.
- 12 ručne tvarovaných ostrovov v štyroch ročných obdobiach, asi 5 až 8 hodín, kým rozsvietiš
  všetky, a tri slnká na každom ostrove pre tých, čo chcú viac.
- 15 stavieb, každá vymodelovaná, nasvietená a ozvučená: chalupy, veterné mlyny, maják,
  skleníky, úle, ľadovňa a ďalšie.
- Nekonečné generované ostrovy a ostrov dňa s rebríčkom na Steame.
- Krok späť, voľné posúvanie času dňa, žiadne obrazovky prehry: hra sa končí pokojným
  zhrnutím.
- Plná podpora ovládača a nastavenia pre Steam Deck, zmena kláves, farby tieňa bezpečné pre
  farbosleposť, veľkosť textu, menej pohybu, angličtina a slovenčina.

## Media on the store page

### Trailer and loop

| File | Use |
| --- | --- |
| `out/trailer/sunstead_trailer_en.mp4` | First trailer on the page (Steam builds the 6 s micro trailer from its opening, so it opens on gameplay with the HUD) |
| `out/trailer/sunstead_trailer_sk.mp4` | The same cut with Slovak lines; upload as a second trailer and set its language to Slovak |
| `out/trailer/sunstead_loop.webm` (616 px) and `.gif` (480 px) | The 8 s loop of a day over a village, at the top of the long description; the WebM fills the description column, the GIF is the fallback for sites that take only images |

The trailer files are build output (`out/` is not in git); `tools\trailer.cmd` makes them
again from the game. How they are made and checked: [trailer.md](trailer.md).

### Screenshots, in this order

Steam shows the first four next to the capsule on hover and in search, so the order is chosen
for a buyer who sees only those.

| # | File (in `store/`) | Why here |
| --- | --- | --- |
| 1 | `screenshot_emberhollow_20_1920x1080.png` | The hook in one picture: a building in hand, its shadow fan across the day, the +5 it would score, an autumn village in warm light |
| 2 | `screenshot_saltmeadow_60_1920x1080.png` | Summer: bright sea, a dense village and the wreck; shows the scale of a finished island |
| 3 | `screenshot_willow_holm_60_1920x1080.png` | Spring: the great willow, glasshouses and blossom; the calm, green side of the game |
| 4 | `screenshot_longnight_60_1920x1080.png` | Winter dusk: snow, lit windows, the long low fan; the season change is the second hook |
| 5 | `screenshot_emberhollow_75_1920x1080.png` | The same village later in the day: the shadows have turned, which is the game's rule seen in two pictures |

## Tags

Steam weighs the first tags most. Chosen against the comparables in research.md (ISLANDERS,
Townscaper, Dorfromantik, Tiny Glade, Kingdoms and Castles) and the measured odds: City
Builder has a 10.5 % reach to 1,000 reviews with calm release growth, while Cozy grew 143 %
in 2026 and is crowded, so Cozy is a supporting tag, not a lead one.

1. City Builder
2. Building
3. Puzzle
4. Strategy
5. Relaxing
6. Casual
7. Cozy
8. Singleplayer
9. Minimalist
10. Procedural Generation
11. Beautiful
12. Atmospheric
13. Turn-Based Strategy
14. Simulation
15. Colorful
16. Stylized
17. 3D
18. Indie
19. Replay Value
20. Controller

## Launch plan

Dates assume the owner creates the Steamworks app in January 2027 (release-checklist.md).
Steam Next Fest June 2027 runs June 14 to 21, registration closes April 25, 2027 (Steamworks
"Steam Next Fest: June 2027", checked 2026-12-23).

| When | What | Who |
| --- | --- | --- |
| January 2027 | Steamworks app and demo app, app ids in the game, store page draft with every asset from `store/` and this text | **OWNER DECISION** (app fee, tax and bank data) |
| By 2027-02-15 | Coming-soon page public. Steam asks for the page to be live at least two weeks before release; four months before Next Fest gives the page time to collect wishlists | **OWNER DECISION** (the date it goes public) |
| February to April | Press and creator mail-out wave 1 (the list below): trailer, a key request form, no embargo. Devlog posts on the Steam page every two weeks | developer, sent from the owner's address |
| By 2027-04-25 | Register for Steam Next Fest June 2027 | **OWNER DECISION** |
| By 2027-05-10 | Demo build and demo store page submitted for review (Valve's target, so the demo is live for the press preview) | developer prepares, owner submits |
| By 2027-05-24 | Every Next Fest item complete (Valve's deadline) | owner |
| 2027-06-03 | Next Fest press preview: wave 2 to the creators who answered, with the demo | developer |
| 2027-06-14 to 06-21 | Next Fest: demo live, one livestream on the page, daily posts | owner and developer |
| Late August 2027 | Release, a Thursday, outside the Summer Sale window once Valve announces it | **OWNER DECISION** (date; moved if the wishlist gate below is missed) |

### Wishlist targets (from decision.md)

| Checkpoint | Target | If missed |
| --- | --- | --- |
| Store page live 3 months | 2,000 wishlists | Rework capsule, trailer and hook before more content (decision.md kill criterion) |
| After Next Fest | 7,000 wishlists | Keep the date only if this is reached |
| One month before launch | 7,000 or more | Move the date, not the scope (decision.md) |
| Demo | Median playtime 20 min or more, 40 % finish the first island | Fix onboarding before launch (decision.md) |

The genre median case in decision.md (1,500 reviews) is a breakout; the weak case (300
reviews) is the likely one without a strong Next Fest. The targets above are the gates that
tell which one is coming.

### Social posting cadence

| Channel | Cadence | Content |
| --- | --- | --- |
| Steam page events | Every two weeks from the coming-soon page | Devlog: one island, one building, one season change, with a GIF |
| Bluesky and X | Three posts a week | Short loops from the game (a day passing, a shadow sweeping a house, a season turning); the loop file is the template |
| Reddit (r/CityBuilders, r/cozygames, r/IndieGaming, r/godot) | At most one post a month per community, following each one's self-promotion rules | A loop with one sentence; the Godot community gets a technical post (shadow scoring on the CPU) |
| YouTube Shorts and TikTok | Two a week from Next Fest registration to launch | Vertical cuts of the trailer shots (9:16 crop of the same Movie Maker recording) |

## Press and creator list

Every link was opened on 2026-12-23. "Covered" names a comparable game the outlet or channel
has covered, found on that site or channel. Pitch through the route given; personal
addresses are not stored here.

| # | Name | Type | Link | Audience | Covered | Pitch via |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Nookrium | YouTube | https://www.youtube.com/@Nookrium | 192K | Tiny Glade, ISLANDERS, Dorfromantik, Townscaper, Laysara, Kingdoms and Castles | channel About page |
| 2 | Aliensrock | YouTube | https://www.youtube.com/@Aliensrock | 813K | ISLANDERS: New Shores (high-score focus) | channel About page |
| 3 | Wanderbots | YouTube | https://www.youtube.com/@Wanderbots | 522K | Dorfromantik, ISLANDERS, Townscaper, Laysara, Kingdoms and Castles | channel About page (he does not cover games made with generative AI: pitch only with the AI disclosure from release.md stated plainly, and expect a no) |
| 4 | Real Civil Engineer | YouTube | https://www.youtube.com/@RealCivilEngineerGaming | 2.91M | Dorfromantik, ISLANDERS | channel About page |
| 5 | Olexa | YouTube | https://www.youtube.com/@OlexaYT | 300K | Dorfromantik, ISLANDERS | channel About page |
| 6 | Splattercatgaming | YouTube | https://www.youtube.com/@Splattercatgaming | 997K | ISLANDERS, Kingdoms and Castles, Laysara | business address on the About page |
| 7 | City Planner Plays | YouTube | https://www.youtube.com/@CityPlannerPlays | 945K | Tiny Glade | business address on the About page |
| 8 | Retromation | YouTube | https://www.youtube.com/@Retromation | 292K | Dorfromantik | business address on the About page |
| 9 | Northernlion | YouTube | https://www.youtube.com/@Northernlion | 1.4M | ISLANDERS: New Shores (paid), Kingdoms and Castles | business address on the About page |
| 10 | ImKibitz | YouTube and Twitch | https://www.youtube.com/@ImKibitz | 649K | Kingdoms and Castles | business address on the About page |
| 11 | Biffa Plays Indie Games | YouTube | https://www.youtube.com/@biffaplayscitiesskylines | 748K | Kingdoms and Castles | channel About page |
| 12 | Pixelated Apollo | YouTube | https://www.youtube.com/@PixelatedApollo | 1M | ISLANDERS, Kingdoms and Castles (now mostly Total War: lower priority) | channel About page |
| 13 | PC Gamer, city builder section | Outlet | https://www.pcgamer.com/games/city-builder/ | large | Tiny Glade review, cozy city builder features | no pitch page found |
| 14 | Rock Paper Shotgun | Outlet | https://www.rockpapershotgun.com/ | large | Tiny Glade and Dorfromantik reviews | no pitch page found |
| 15 | PCGamesN | Outlet | https://www.pcgamesn.com/ | large | ISLANDERS: New Shores, Dorfromantik pages | no pitch page found |
| 16 | GamesRadar+ | Outlet | https://www.gamesradar.com/ | large | Dorfromantik feature | no pitch page found |
| 17 | Shacknews | Outlet | https://www.shacknews.com/ | - | Tiny Glade review | no pitch page found |
| 18 | Thinky Games | Outlet and database | https://thinkygames.com/ | - | ISLANDERS: New Shores news, ISLANDERS and Dorfromantik pages | "Submit your own game" form on https://thinkygames.com/about/ |
| 19 | Wholesome Games | Curator, newsletter, showcases | https://wholesomegames.com/ | - | Cozy building games in Wholesome Snack | press and creator form on the site; Wholesome Direct submissions open to its mailing list |
| 20 | Adventures in Indie Gaming | Newsletter | https://indiegames.substack.com/ | - | Tiny Glade | Substack |

Order of the first wave: 1 to 7 first (all covered ISLANDERS, Dorfromantik or Tiny Glade),
then the outlets with the trailer and the press kit, then the rest. A key tool (Keymailer,
Woovit or Lurkit) is optional; none of the creators above names one.

## Price and discounts

| Item | Plan | Why |
| --- | --- | --- |
| Base price | 9.99 USD, Valve's recommended regional prices | decision.md: more depth than the 4.99 comparables (ISLANDERS, Townscaper), below Dorfromantik (13.99) and Tiny Glade (14.99). **OWNER DECISION**: release.md once named 11.99; 9.99 is the decided price |
| Launch discount | 10 % for the first week | Steam's launch discount; a small one keeps the full price credible |
| First seasonal sale after launch | 20 % | Lets launch-week wishlisters who waited buy |
| After 6 months | 25 to 33 % in seasonal sales | Comparable compact builders sit at 30 to 50 % in sales |
| After 12 months | Up to 40 %, bundles with similar compact builders | decision.md "launch discount and bundles later" |
| Demo | Free, separate app, three islands, saves carry into the full game | release.md |

Steam's discount rules (cool-down between discounts, no discount right after a price change)
are checked in Steamworks before each discount is set. Every number in this table is an
**OWNER DECISION** at the time it is set.
