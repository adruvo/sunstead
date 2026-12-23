# Release checklist

What stands between the release candidate (M7) and a public 1.0 on Steam. Everything a
developer can do without the owner's accounts, a Steam Deck or outside players is done and
recorded in plan.md, testing.md and release.md. The items below need the owner.

## Owner gates

| Gate | What to do | Where it is prepared |
| --- | --- | --- |
| Steamworks apps | Create the full game app and the demo app (app fee per game, tax and bank data), note both app ids | release.md "Needs the owner" |
| App id in the game | Set `GameConfig.STEAM_APP_ID`, export again, start with Steam running: the log line must say `Platform: steam` | release.md "GodotSteam" |
| Steamworks data | Enter the 16 achievements (EN and SK names in steam-integration.md), the stats, the leaderboards, upload `ci/steam/rich_presence.vdf` and `ci/steam/game_actions.vdf` | steam-integration.md |
| Steam check | `tools\steam_check.cmd` against the own app id must end with 0 failed | steam-integration.md |
| Store page | Upload every image in `store/` (capsules, header, library art, screenshots in the order of marketing.md), the trailers and the loop from `tools\trailer.cmd`, paste the EN and SK text from marketing.md, set the tags, fill in the AI disclosure from release.md and the age rating survey | marketing.md, trailer.md, release.md "Store art" |
| Launch decisions | Coming-soon date, Next Fest registration (by 2027-04-25), release date, price and every discount (marked OWNER DECISION in marketing.md) | marketing.md |
| SteamPipe | Log in SteamCMD on the build machine (Steam Guard code once), upload with `ci/steam/app_build.vdf` and `app_build_demo.vdf` | release.md "SteamPipe upload" |
| Steam Deck | Play the Linux build on a real Deck: frame time on the Deck preset, glyphs, suspend and resume, text size; then ask for Deck review | release.md "Steam Deck" |
| Slovak review | A native speaker reads every SK string in `locale/strings.csv`, in the game at 1280x800, and the SK achievement texts in steam-integration.md | this file, "Localisation" |
| Outside playtests | At least five players who have never seen the game play Firstlight Skerry and one more island; note where they stall, what they do not understand, how long the first sun takes | gdd.md "Onboarding", balance.md |
| Valve review | Submit the store page and the build; allow days to weeks | release.md |

## Done by the developer for M7

- Release exports for Windows and Linux built with `tools\export.cmd` and started; demo
  export built with `tools\export.cmd demo` and started windowed (testing.md, M7).
- Every campaign island, endless and daily played by the autoplay (real input events) at
  1920x1080 and 1280x800, plus the campaign bot for 8 seeds per island (balance.md).
- The 1.0 list in gdd.md checked line by line against the code; every difference was either
  fixed in the code or the document now says what the game does (plan.md, M7).
- Store capsules recomposed and regenerated with `tools\capsules.cmd`, with a 120 px search
  list check (`store/small_check_120x45.png`).

## Localisation

The Slovak strings were reviewed by the developer (an AI model) for grammar, diacritics,
consistent terms and length at 1280x800. Terms used throughout: "stavba" for a building in
play text, "budova" in action names, "políčko" for a cell, "rekord" for a best score,
"ostrov dňa" for the daily island, "slnko / slnká" for the suns. The native speaker check
stays an owner gate.

## Before upload

Run the list in release.md "Before every release": lint, tests, coverage, screenshots at
three sizes, a save from the previous version, version numbers, `tools/check_exe.py`, and
start each exported build once by hand.
