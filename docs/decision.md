# Decision: why Sunstead

Date: 2026-12-22. Market data and method: [research.md](research.md).

## Decision

Build Sunstead, a compact island builder where sunlight is the score: every building casts a
real shadow, every building wants a certain amount of sun or shade over the day, and the sun
moves lower as the seasons turn. Steam only (Windows, Linux, Steam Deck), single player,
9.99 USD, free demo before launch.

## Reasons, from the data

1. **City and score builders have good odds with calm growth.** City Builder: 10.5 % of the
   2024-mid 2025 cohort reached 1,000 reviews (all of Steam 4.2 %), release growth +27 % against
   +45 % for Steam (Steam Page Analyzer). Own measurement: 56 recent games with 1,000+ reviews,
   median of recent 300+ games 1,482 reviews.
2. **Compact builders sell for years at low prices.** ISLANDERS 16,148 reviews (94 %),
   Townscaper 20,160 (95 %), Dorfromantik 27,643 (96 %), Tiny Glade 23,384 (97 %).
3. **The hook is free.** No builder on Steam makes sunlight and shadow its scoring rule.
4. **The hook reads in five seconds.** A time-lapse of one day over a tiny island: shadows of a
   tower and a windmill sweep across houses, the score ticks with the light. That is the
   trailer's first shot and the capsule.
5. **A premium look is reachable for a tiny team.** The beauty is real light: a moving sun,
   soft shadows, warm evening glow, water. The building set is small and modular, made by code
   and Blender scripts, and every piece can be polished.
6. **Not crowded by the 2026 flood.** It is not cozy shop, automation or idle, the three niches
   that grew fastest in 2026.
7. **Controller and Steam Deck fit.** Turn-based placement with a cursor, no time pressure,
   short sessions (a run is 20 to 40 minutes).

## Scope chosen to be finished at 100 %

A campaign of hand-shaped islands across four seasons, endless runs, a daily seed with a Steam
leaderboard. Length: 5 to 8 hours for the campaign, open-ended after. No multiplayer, no editor,
no mod tools at 1.0. The exact list lives in `docs/gdd.md` and `docs/plan.md`.

## Revenue scenarios

Net to the developer = copies x 9.99 x 0.40 (method in research.md). The famous comparables are
survivors; most builders sell far less, so the middle case uses the genre median, not the hits.

| Scenario | Reviews | Copies (x30) | Net |
|---|---|---|---|
| Weak launch | 300 | 9,000 | about 36,000 USD |
| Genre median of recent breakouts (City Builder, own measurement) | 1,500 | 45,000 | about 180,000 USD |
| Breakout (ISLANDERS level) | 16,000 | 480,000 | about 1.9M USD |

## Risks and what we do about them

| Risk | Answer |
|---|---|
| Shadow scoring feels like arithmetic instead of beauty. | The preview shows the shadow fan of a building across the whole day before placing, and the score is read from that picture, not from numbers. Playtests decide; numbers stay secondary in the UI. |
| Real shadows and a moving sun are heavy on Steam Deck. | Scoring is computed on the CPU from geometry (deterministic, testable), so rendering quality can drop on Deck without changing the game. Frame budget measured in CI. |
| Low price ceiling of the genre. | 9.99 with more depth than the 4.99 comparables (seasons, campaign, daily seed); launch discount and bundles later. |
| A copy appears once the trailer is out. | Ship fast after the store page shows traction; the polish and the light are hard to copy. |

## Kill and pivot criteria

- Store page live 3 months with under 2,000 wishlists: rework capsule, trailer and hook before
  more content.
- Demo median playtime under 20 minutes or under 40 % finishing the first island: fix onboarding.
- Under 7,000 wishlists one month before launch: move the date, not the scope.
