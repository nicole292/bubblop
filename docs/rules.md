# Project POP вЂ” Gameplay Rules (v0.3)

Status: draft spec for the first prototype. Every number here lives in
`RulesConfig` (packages/pop_core) so it can be tuned without code changes.

## Board
- 6 columns Г— 11 rows, portrait. Row 0 is the bottom.
- **A round starts with 1 row of shells at the bottom and 2 rows of ordinary balls on
  top**, coloured so that no group is already complete (v0.3). Early drops can complete
  groups that crack the shells below.
- Each cell is empty, an **orb** (colour), or a **shell** (colour, encased).

## Input
- Drag in the lower half to aim a column; release to drop. Tapping a column also drops.
- A ghost orb shows the exact landing cell.
- Dropping into a full column is rejected (no state change, column shakes).

## Queue and randomness
- The current orb plus the next 2 are visible.
- Colours come from a shuffled **bag** (each active colour Г—2 per bag).
- All randomness comes from a single seeded RNG, so the same seed always produces the same game.
- Start with 4 colours; the 5th joins at level 5.

## Resolving a move (deterministic)
1. The orb lands in the lowest empty cell of the chosen column.
2. Set chain step k = 1.
3. Find every group of **в‰Ґ 4** same-colour orbs connected orthogonally (no diagonals). Shells never join groups.
4. If there are none, the move ends.
5. Pop all of those groups at once.
6. Every shell orthogonally adjacent to a popped orb cracks and becomes a normal orb of its colour.
7. Every **bomb** orthogonally adjacent to a popped orb goes off: it clears every cell in
   the 3Г—3 square around it (orbs, shells and stones alike). A bomb caught in a blast goes
   off in turn.
8. Apply gravity: everything falls straight down.
9. k = k + 1 and go back to step 3.

## Bombs
- **Rising bombs:** with `bombEvery` = n, every nth rising row carries one bomb in place
  of a shell (Classic: every 5th row; the *Bomb rows* and *Bomb wall* levels). Off, the
  rows are dealt exactly as before (the generator is not touched).
- **The player's bomb** (app): the bomb button at the top charges as balls pop (or are
  blasted): 30 in a round fills it. Then tap it and a column: the bomb goes off where it
  would land (on the top cell of a full column), clearing that 3Г—3 square, then everything
  falls and chains as usual (`Game.dropBomb`). It counts as a drop but leaves the ball
  queue alone, and the charge starts again from empty. Its own blast is chain step 1 with
  no groups; pops it causes are steps 2, 3вЂ¦, and only steps with pops count as a chain.

## Pressure (shells)
- A countdown starts at 9 pips. Every drop ticks it by 1.
- At 0, **after the move has fully resolved**, a row of 6 shells rises from the bottom
  and pushes everything up by one. The countdown resets to the current level's interval.
- If a column is full when the row would rise, the round ends, unless that drop popped
  something: then the row waits one more drop, a last chance to make room.
- Interval: 9 at level 1, down 1 every **2** levels, minimum 4 (9, 9, 8, 8, 7, 7, 6, 6, 5вЂ¦).
- **The next row is visible** before it rises, so its shell colours can be planned for.
  Rows are generated one rise ahead; a level-up affects the row after the previewed one.
- Optional `chainRelief` (off by default): a 2+ step chain adds drops back to the
  countdown, capped at the interval.
- Shell colours come from a second generator derived from the same seed, so rising rows
  never change which orbs you are dealt. They are visible faintly through the glass.

## Scoring
- Group of n orbs: `10n + 15(nв€’4)(nв€’3)` в†’ 4 = 40, 5 = 80, 6 = 150, 7 = 250.
- Chain step k multiplies everything popped in that step by **kВІ**.
- Several colours popping in the same step: +50% for each extra colour (applied before kВІ).
- Cracked shell: 5 Г— kВІ.
- Each cell a bomb clears (not the bomb itself): 10 Г— kВІ.
- Board fully cleared after a move: +1000 Г— level.

## Levels (in-round difficulty)
- Level up every 30 orbs cleared.
- Colour 5 is introduced at level 5.
- In the campaign the same thing happens, but the banner says "Speed up!" so it is not
  confused with the campaign level number.

## Campaign (1500 levels)
Levels 1-60 are hand-made (`Campaign.handmade`). Levels 61-1500 come from a recipe in
`packages/pop_core/lib/src/generated_levels.dart`: harder every 50 levels, a boss with three
goals every 10th, a one-goal breather every 5th. `tool/generate_levels.dart` tunes each one's
deal and target size until the greedy bot can win it, and records a winning line in
`test/generated_solutions.dart`. From level 1001 four more boards join in (mountain,
stone steps, arch, layered); `--from=1001` tunes only the new levels.

Defined in `packages/pop_core/lib/src/levels.dart`; same rules as Endless, but every level
plays its own way, unlike Classic's endless rising rows:
- **Hand-built starting boards** (`Layouts`): pyramid, stairs, towers, valley, zigzag,
  checker, centre tower, wide base, shell pyramid, shell vault, bomb nest, bomb tower and
  stone wall. `o` is a ball and `s` a shell in a dealt colour (re-dealt so no group starts
  complete), `#` a stone, `*` a bomb. The level card shows a small picture of the board.
- **Puzzles** (`still`): rows never rise; a fixed board and a number of drops, e.g. crack
  every shell in the vault (levels 6, 13, 23).
- Each level has a **fixed deal** (seed): every attempt gets the same balls and rows.
- Goals, all of which must be met before the round ends:
  - **Score** N points (the round's score),
  - **Pop** N balls (balls popped in groups; cracked shells don't count),
  - **Chain** Г—N (a chain of N steps from one drop),
  - **Crack** N shells (shells cracked open next to a pop, or blasted),
  - **Blast** N bombs (bombs that rose with the rows going off; the player's own bombs
    don't count). Blasted balls also count towards **Pop**.
- Some levels have a **drop limit** ("in 45 drops"): the round ends when it is used up
  (levels 6, 12, 16, 17, 18, 29).
- Some levels have a **setup** twist, shown on the level card:
  - **Shell wall**: starts with 3 rows of shells and 1 open row (levels 8, 13, 19, 22, 23, 27),
  - **Three colours**: only 3 colours all round, for long chains (levels 10, 17, 25),
  - **Fast rows**: the row countdown starts at 6 instead of 9 (levels 14, 20, 26, 30),
  - **Bomb rows**: every other rising row carries a bomb (levels 31, 32, 35, 37, 40),
  - **Bomb wall**: 3 rows to start, each with a bomb, and a bomb in every row after
    (levels 33, 36, 39),
  - **Stone rows**: grey stones rise instead of shells (levels 34, 38).
- The level is **won the moment its goals are met** (after that move plays out), even if
  the same move would also have ended the round. A round that ends first is a loss and
  records nothing.
- Levels 1вЂ“20 have one goal (score, pop, chain and crack are each introduced alone, small
  targets first); 21вЂ“30 raise the targets and combine two familiar goals; 31вЂ“40 bring
  bombs (Blast is introduced alone in level 31) and stones.
- Targets and seeds were set with `dart run tool/levels.dart` (a greedy bot that never plans
  chains): early levels are won by the bot ~95вЂ“100% of the time, later ones 15вЂ“85%. A
  winning move list for every level is in `test/level_solutions.dart`, and
  `levels_test.dart` replays it, so every level is proven winnable.
- Level 1 plays on the tutorial board for a player who hasn't done the tutorial.

## Rewards (app, cosmetic only)
- First clear of a level: 10 coins (levels 1вЂ“9), 15 (10вЂ“19), 20 (20вЂ“29), 25 (30вЂ“40). Replays pay
  nothing more and only keep the best score.
- Gift box after every third level (3, 6 вЂ¦ 39, except the special ones): 30вЂ“120 coins
  (fixed, shown).
- Special gift after 10, 20, 30, 40: 100 coins plus Kitties / Donuts / Planets / Cherries.
- Achievements (each once): First win 20, Chain reaction 20, Complete 5 levels 40,
  Complete 10 levels 60, Personal best (Classic) 30, All 1,500 levels 1500 coins.
- After 40: 35 coins a level (41-60), then 40, 45, 50; gift boxes keep coming every third
  level, and every 50th level (and 60) is a special gift of 300+ coins.
- Power-ups, bought in the shop (any number, kept until used, `app/lib/progress/power_ups.dart`)
  and used from the bar under the board: Bomb 50 (blast without charging), Rainbow pop 80
  (pops every ball of the next colour, `Game.rainbowPop`), Freeze 40 (no new rows for 5
  drops, `Game.freezeRows`), +5 drops 30 (levels with a drop limit, `Game.addDrops`). None
  of them uses a drop. The shop opens from the bar, a level's card and the home coins.
  It has a purple header over a striped canopy on a gold rod, Special offers (gift / bag / chest packs with a SAVE
  sticker and the full price crossed out) and Power-up tiles with a count stepper
  (`app/lib/ui/shop_sheet.dart`).
- Undo (the first button in the power-up bar, and on the lost-round cards): takes back the
  last move exactly (`Game.snapshot` / `Game.restore`), up to 30 in a row, and gives back a
  power-up the move used. The first undo of each round is free, then 25 coins each. Not after
  a level is won.
- Coins unlock Fruit (200), Ocean (300), Neon (400) and Galaxy (500) balls, the Jelly (150),
  Hearts (250), Stars (300) and Flowers (350) shapes, the 3D shapes (Animals: Kitties,
  Bunnies 400, Bears, Frogs 450; Treats: Donuts, Macarons 500, Cupcakes 550; Space: Moons
  600, Planets 650, Gems 750; Fruits: Apples 400, Strawberries 450; Cherries are the
  level 40 gift), the Mint sky (200) and bombs. No real-money purchases.
- Each ball set has its own surface: Classic gloss, Candy sugar sparkles, Fruit dewdrops,
  Ocean pearl, Neon glow, Galaxy stars.
- 3D shapes are rendered in Blender (`tools/blender/make_pieces.py`, then
  `split_layers.py`) as layers the game tints with each ball colour.
- Faces (off for new players, switch in Settings or the pause menu): balls blink and watch the aim, get
  excited before popping, cheer after a chain, look scared near the top or beside an
  aimed bomb, sleep inside shells and look sad when a round is lost.
  Jewel balls were retired in 1.3.0; anyone who owned them got their 250 coins back.
- Theme: Light (new players) or Dark, in Settings (gear on the home screen) and the pause
  menu. An old saved Auto counts as Light.
- Each shape other than the plain ball brings its own five ball colours and sky
  (`ShapeThemes` in `app/lib/progress/cosmetics.dart`), and pops into its own little bits.
- Home: the big button plays the next level; the round buttons below open the level map
  (Levels), the Shapes screen and How to play. The weekly spin wheel floats at the
  left under the coins; Ranks is at the top right. Medals live in Ranks (the medal case on
  the Medals board) and also open from the trophy on the level map.
- **Character shapes** (puppy, chick, panda, piggy, fox, penguin, koala, owl, ghost, alien,
  robot, dino, dragon, unicorn; `app/lib/render/character_pieces.dart`): a shaded ball with
  the character's ears, face and so on drawn on it, each with its own colours and sky.
- Everything is saved on the device the moment it is earned (`app/lib/progress/`).

## Ads (app; phones and tablets only)
See `app/lib/services/ads.dart` and docs/ads.md. Windows, web and screenshot runs show no ads.
- Banner: bottom of the home screen and level map. Never during a round.
- Full-screen ad: when leaving a finished round, after every 3–5 finished rounds (random each
  time), never before level 11, never within 90 s of another full-screen ad, and the count starts
  again after a reward video.
- Reward videos (always the player's choice):
  - out of drops: **+5 drops, keep going** (once per round; the round then earns no "no help" credit);
  - after a win: **double coins** for that round;
  - shop: **+40 free coins**, 5 a day.
- Music pauses while a full-screen ad shows. Ads are rated G; consent comes first where the law asks.

## Game over
- A rising row would push any cell above row 9 в†’ game over.
- Every column is full в†’ game over.
- Columns at row 8 and above show a warning (presentation only).

## Animation timing (presentation only; never affects rules)
| Event | Duration |
|---|---|
| Drop fall | 90 ms + 15 ms per row fallen |
| Landing squash | 90 ms |
| Chain step: highlight в†’ pop + crack в†’ gravity | 100 + 150 + 150 ms |
| Later chain steps | в€’15% each, floor в‰€ 250 ms per step |
| Row rise | 250 ms |
| Input during animation | remaining animations play at 3Г— speed; the move is accepted immediately |

## Experiment: shells vs stones
A debug toggle switches risen rows between **Shells** (crack в†’ reveal colour) and
**Stones** (grey blocks that vanish when hit). Compare longest chain, % of chains that
involve a revealed shell, moves survived, and subjective strategy/fun ratings (1вЂ“5).
Keep shells only if they clearly win.

**Result (2026-10-15): shells win.** Playtest: shells 4/5 strategy, 4/5 fun; stones 2/5, 2/5.
Simulation (500 games, greedy bot): shells produce ~6Г— more chains than stones, and
~83% of chains are fed by a cracked shell. Shells are the default; stones stay as a
debug toggle for comparison only.

**Update (2026-10-15):** stones are removed from the playable game (user decision: less fun
and less strategic). `RisingRowKind.stones` stays in pop_core only so the simulator can
keep comparing against it. Revisit only for a genuinely different mechanic.

## Balance notes (v0.2)
Run `dart run tool/simulate.dart` in packages/pop_core to compare configurations.
- v0.1 stacked two difficulty jumps at level 4 (5th colour + interval 5); the median
  bot game ended there. v0.2 halves the pressure ramp and moves colour 5 to level 5:
  median game 85 в†’ 103 moves, with the same pop and chain rates.
- 3-match pops on ~44% of moves (vs ~28%) and keeps the board emptier; likely less
  planning. 4-match stays the default; 3-match stays a debug toggle for playtests.
- Chain relief had no measurable effect for the bot; left off to keep the rules simple.

## Balance notes (v0.3): the first 10 seconds
Starting with an empty board, **0%** of simulated games popped anything within the first
5 moves (4 matching balls are needed). Starting with shell rows alone did not help
(shells never match) and only shortened games. Starting with **1 shell row + 2 rows of
balls** gave a pop within 5 moves in **66%** of games and the most chains (2.0 per
100 moves). With the first countdown raised from 8 to 9, the median game length is
unchanged (101 moves, against 103).

## Added in 1.5.0
- **Stars:** every win is 1вЂ“3 stars by how few drops it took
  (`Campaign.starsFor`, thresholds in `packages/pop_core/lib/src/level_stars.dart`, made by
  `tool/star_thresholds.dart` from the bot's win lengths). A level keeps its best; the map
  shows them and the total.
- **Daily gift:** opens once a day on the home screen; a 7-day streak of coins and power-ups
  (`app/lib/progress/daily.dart`). Missing a day starts the streak again.
- **Fever:** chains fill the meter (Г—2 chain a third, Г—3 two thirds); full, every move scores
  double (`Game.pointsMultiplier`) for the next 6 drops.
- **Special balls** earned in a round: a Г—3 chain gives a rainbow ball (pops every ball of
  the next colour), popping 6+ at once gives a lightning ball (`Game.lightning`: pops the
  bottom row). Used from the power-up bar; undo gives them back.
- **Lucky spin:** once a week (weeks start on Monday) from the wheel at the left of the home
  screen: coins, power-ups and, sometimes, a shape not owned yet.
- **Winter** in December: snow on the board, buttons and home screen, festive ball colours
  and an icy sky, snowflake pops for plain balls (`app/lib/game/season.dart`).
- **More awards**, counted from lifetime stats (stars, balls popped, Г—3 chains, Fever, gift
  streak, wins without power-ups or undo).
- **Map:** one candy road of levels climbing up the screen, level 1 at the bottom, through
  lands of 20 levels each (candy, forest, beach, snow, space, then round again) with their
  own tint and things by the road. Finished levels are glossy balls with their stars on top;
  every 10th level is a bigger BOSS ball; the player's character waits by the next level.
- **Medals** (`app/lib/progress/medals.dart`): 11 kinds, each bronze в†’ silver в†’ gold в†’
  diamond (50/100/250/500 coins, 1вЂ“4 medal points): Hot streak (levels won in a row; a loss
  resets the streak, never the medal), Perfectionist (3-star levels), Climber (levels),
  Popper, Chain king (Г—3 chains), High scorer (Classic best), Loyal (daily gift streak),
  Champion (weeks in the top 10), No help (wins without power-ups or undo), Fever and
  Collector (shapes, frames and Blop parts owned). A toast shows each new medal.
  Every kind has its own outline, a little scene inside (embers, a night sky, mountains,
  underwater rays, spaceвЂ¦) and a full-colour picture (`MedalPainter` in
  `app/lib/ui/medal_badge.dart`), in a bronze/silver/gold/diamond rim. Higher tiers add
  trims: silver studs, a gold star banner, and a glowing diamond with sparkles. Medals not
  yet won are grey silhouettes with a lock. The Medals board in Ranks shows the player's
  medal case (all 11; tap for the Medals screen); every row shows its best 5 medals.
- **Leaderboards** (`app/lib/online/`, server in `docs/leaderboard/`): a player name (3вЂ“14
  letters, numbers or _, rude words refused) and a Blop dressed up on first launch. Three
  boards: This week (points from won levels, reset every Monday; top 10 win 500/300/200/100
  coins the next week), Stars (all stars) and Medals (medal points). The Classic best is on
  each player's card: Blop, levels, stars, Classic best and all their medals. Names can be reported (3 reports hide
  one) and deleted by their owner.
- **Blop** (`app/lib/ui/avatar_maker.dart`, `character_builder.dart`): Bubblop's own
  character, a glossy, squishy bubble creature with a curl on top, little arms and feet.
  Every player's profile picture is their own Blop, dressed up from 12 parts: colour, body
  (bubble, drop, bean, mochi, jelly, cloud, heart, ghost), top (curl, sprout, antenna, ears,
  horns, dino spikes, unicorn horn, flame, wingsвЂ¦), pattern, eyes, mouth, cheeks, brows, pose
  (wave, cheer, squish, holding a bubble, heart, lollipop or star wand), hat, extra and
  backdrop, plus a "Surprise me!" dice. Basic parts are free, fancy ones cost coins. Saved
  as `~` + 12 letters (at most 20 on the server); older saves (`@` faces, animals like
  `fox:3a102`) turn into a Blop keeping colour, ears, eyes, hat and so on.
- **App icon**: drawn by `app/tool/render_icon_test.dart` (Blop cheering as it pops out of a
  bubble in a glowing burst, game balls dropping in, ball stacks in the corners), then `dart run flutter_launcher_icons`.
- **Frames** for the character, bought with coins on the Shapes screen
  (`app/lib/progress/extras.dart`). Wins play confetti, with fireworks for 3 stars or a new
  Classic best (no shop option).
