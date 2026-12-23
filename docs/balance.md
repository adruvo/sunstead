# Balance

The M7 balance pass, from bot data. The bot (`tools\bot.cmd`, testing.md "Bot") plays each
campaign island with a greedy policy: it takes the best preview result among sampled spots
and the better of the two offered packs. It plays better than a first-time player (the
autoplay, which moves like a person but does not think, scored 93 and 112 on Firstlight
Skerry where the bot scores 137 to 181), so the targets leave room below the bot.

## Targets

| Measure | Target | Why |
| --- | --- | --- |
| Seeds that win one sun | at least 7 of 8 (14 of 16) | One sun completes an island; a stall must be the player's choice, not the island's |
| Seeds with three suns | 1 to 4 of 16 (Firstlight Skerry may be higher) | Three suns are a very good run |
| Bot score of the median seed | between the first and the third goal | Most runs earn a sun and leave a goal to chase |
| Minutes to one sun | 15 to 35 per island, 5 to 8 hours for the campaign | gdd.md, testing.md "Campaign length" |
| Early stall | no seed ends in week 1 or 2 because its hand ran out | The lesson of Frostmere (gdd.md): shade lovers on an empty island have no shade |

## Changes in M7

**Willow Holm** (second island, the first after the tutorial). Before, 16 seeds: 12 won a
sun, scores 32 to 245, four seeds ran out of buildings in weeks 3 to 5 after taking the
Apiary pack (2 beehives, an orchard and one cottage: too little to reach the threshold), six
seeds took three suns. The Apiary pack on Willow Holm now brings two cottages and the first
week asks 16. Then all 16 won a sun but 11 took three, so the goals went from 110 / 165 /
215 to 110 / 195 / 250. After, 16 seeds: 16 won, three suns 4 of 16, scores 119 to 280.

**Hightide Isle**. Before, 16 seeds: 11 won. Every loss had the Larder pack (2 cellars, 2
mushroom sheds) in an early hand: under the summer sun an open island has no shade, the shade
lovers scored almost nothing and the hand ran out in week 3 (scores 48 to 53). A gentler
curve (first 16, step 16, growth 5) lifted it to 14 of 16; the Larder pack on Hightide Isle
now brings a chapel instead of its cottage, so the shade comes with the pack (the Frostmere
fix again). After, 16 seeds: 16 won, three suns 3 of 16, scores 183 to 353.

## Results after the pass

`tools\bot.cmd 8`, 2026-12-23:

| Island | Won a sun | 0/1/2/3 suns | Scores min / median / max | Goals | Min to a sun |
| --- | --- | --- | --- | --- | --- |
| Firstlight Skerry | 8 of 8 | 0 / 0 / 5 / 3 | 137 / 163 / 181 | 90 / 135 / 165 | 16 |
| Willow Holm | 8 of 8 | 0 / 3 / 3 / 2 | 119 / 205 / 262 | 110 / 195 / 250 | 22 |
| Bellrock | 7 of 8 | 1 / 1 / 4 / 2 | 50 / 290 / 336 | 160 / 250 / 310 | 31 |
| Saltmeadow | 7 of 8 | 1 / 2 / 4 / 1 | 116 / 212 / 270 | 140 / 205 / 260 | 24 |
| Hightide Isle | 8 of 8 | 0 / 1 / 6 / 1 | 183 / 270 / 301 | 160 / 240 / 300 | 25 |
| Lark Fell | 7 of 8 | 1 / 1 / 5 / 1 | 35 / 285 / 338 | 170 / 260 / 330 | 29 |
| Emberhollow | 7 of 8 | 1 / 2 / 4 / 1 | 127 / 277 / 323 | 150 / 230 / 300 | 32 |
| Cider Point | 6 of 8 | 2 / 2 / 4 / 0 | 32 / 216 / 266 | 140 / 210 / 270 | 28 |
| Rookstack | 8 of 8 | 0 / 2 / 4 / 2 | 259 / 285 / 307 | 200 / 270 / 300 | 30 |
| Frostmere | 8 of 8 | 0 / 3 / 5 / 0 | 240 / 293 / 310 | 235 / 290 / 320 | 28 |
| Lantern Key | 8 of 8 | 0 / 3 / 3 / 2 | 276 / 312 / 345 | 240 / 295 / 335 | 31 |
| Longnight | 7 of 8 | 1 / 4 / 3 / 0 | 118 / 277 / 300 | 220 / 280 / 330 | 32 |

Campaign length to one sun everywhere: 5.6 hours (target 5 to 8).

Cider Point is 6 of 8 on these seeds and 14 of 16 on 16 seeds (both losses take the Larder
pack early on the narrow orchard spit); that meets the target, so it was left alone.
Bellrock, Lark Fell and Cider Point each keep one seed that stalls early (scores 32 to 50):
the greedy bot spends its whole first hand on a single slope. A person who reads the fan
does not, but this is a guess until outside playtests (owner gate) show where people stall.

## Not measured

- Human players: the targets above are bot targets. The outside playtests decide whether
  the first sun on Willow Holm and the summer islands feels fair.
- Endless and daily: the generated islands are checked by `tools\bot.cmd 100 generated`
  (testing.md); they have no goals to balance, only a survey and a minimum of week 3.
