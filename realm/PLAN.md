# Realm (working name): the plan

## The game

Two to twelve friends share one map of woods, hills and rivers. Each has a town. Villagers gather wood, food, stone
and gold; you build, grow, send carts to trade and armies to fight, and make or break pacts. Nothing you send arrives
at once: a cart takes five hours to a neighbour, an army three. A season lasts four weeks and then the map is new. You
look in for two minutes a few times a day, on a phone, a Mac or in a browser, and are told when something needs you.

### A day in it

- **07:30, on the bus.** Overnight a house finished and 140 wood came in. A report says Ana's riders passed your woods.
  You queue a spearman and send 200 wood to Ben for stone.
- **12:40.** "Ben's cart arrives in 3 h. Cara asks for a pact." You say yes, and raise your wall.
- **18:00.** "Dan's army is 2 h from your town." You see how many, what you have, and the likely result of standing.
  Cara can get riders to you in 2 h 10. You ask her.
- **20:10.** The battle report: who came, the dice, what was lost, what was taken. The public chronicle says "Dan
  marched on Eastford and went home with 60 food." Everyone talks about it.

### Why it is fun with friends

Orders take hours, so what matters is what you decide and whom you trust, not how often you tap. Fog hides what you
have not scouted; the chronicle leaks just enough to start rumours. There is nothing to buy, no energy bar, no timer
that shouts at you. Messages come only for what needs you (an army sighted, an offer, a pact) and one summary a day.
Sleeping cannot ruin you (below), and a beaten town is never gone.

## The first version, in numbers

**Map.** Square, from a seed: 96 tiles a side for up to 4 players, 128 up to 8, 160 up to 12. Towns at least 36 tiles
apart. Water, shore, grass, forest, hills, gold, stone. A villager works a site within 8 tiles of the town.

**Start.** Town hall, 6 villagers, 200 wood, 200 food, 100 stone, 50 gold, 1 scout. 48 hours in which nobody can attack.

**Gathering** (per villager per hour): wood 3, food 3, stone 2, gold 1. A villager walking to work is decoration; the
rate is what counts.

| Building | Cost | Takes | Gives |
|---|---|---|---|
| Town hall, levels 2–4 | 500/250, 1500/750, 4000/2000 wood/stone | 8, 24, 48 h | 12 buildings and 10 people a level |
| House | 50 wood | 1 h | +5 people |
| Farm | 60 wood | 2 h | 5 villagers gather food at full rate |
| Lumber camp | 80 wood | 2 h | wood +25% |
| Quarry | 100 wood | 3 h | stone and gold +25% |
| Storehouse | 120 wood, 60 stone | 3 h | 400 of each kept safe from raiders, not 100 |
| Barracks / Stable | 200 wood, 100 stone / 300 wood, 200 stone | 4 h / 8 h | spearmen and archers / riders |
| Wall: a palisade, then stone | 300 wood; 100 wood, 600 stone | 4 h; 12 h | has to be broken first (250; 1200) |

| Unit | Cost | Trains | Carries | Beats |
|---|---|---|---|---|
| Villager | 50 food | 20 min | – | |
| Spearman | 60 food, 20 wood | 40 min | 20 | riders |
| Archer | 30 food, 40 wood | 45 min | 10 | spearmen |
| Rider | 80 food, 40 gold | 90 min | 40 | archers |
| Scout | 40 food | 20 min | – | |
| Cart | 80 wood | 1 h | 200 | |

Every soldier eats 1 food an hour; with no food they go home one by one. That is what stops a runaway army.

**Travel** takes ten minutes a tile on foot; riders alone go in half, carts take half as long again. Carts carry 200.
A trade is taken when what is brought is worth a tenth more than what is asked (gold 3, stone 1.5, wood and food 1)
and the other town can spare it. Whoever is away still eats.

**Ground taken.** The hall covers 4 by 4 tiles; a farm, barracks or stable 3 by 3; a house, camp, quarry or storehouse
2 by 2. A building that is walked round keeps a tile free all round it, so that there are streets and every door can be
reached; a field is walked over and may touch.

**Builders.** A town has two. What is ordered while both are busy waits its turn, in the order asked, eight works at
most in all; a building not yet finished can be taken back for what it cost.

**Placing.** A building chosen to be built lies on a board on the land: its lot lit in your town's colour where it may
go, red with a cross on a tile that will not take it, the tiles round it fading out, and why it will not do in words. A
finger beside the lot moves it, so that nothing is hidden under the finger; a finger that starts on it draws a row, a
street between, or a patch of fields, with what is left of the stores counted down. A tap takes it elsewhere; a tap on
it, or Build, puts it down (where nothing will go it shakes its head), and for eight seconds Undo takes it back. A mouse carries it and clicks; arrows, Return and
Escape do the same from the keys. Nothing turns: every building has one face. The board and the building seen through
are sprites under the map's camera that walk from tile to tile, so nothing is drawn anew while they glide or the map
moves (`placing.blood`; the board's pieces are `art/board.py`).

**The wall** runs eleven tiles out from the middle of the town, with a gate in each side; towns build inside it and
villagers walk through the gates.

**Battle** is worked out the moment an army arrives, in up to 16 rounds, both sides striking at once, each round's dice
×0.8 to ×1.2. A spearman stands 40 blows and deals 10, an archer 28 and 10, a rider 56 and 14; two and a half times as
much goes to what each beats. While the wall stands it takes the spears' and horses' blows and halves the
arrows; the defenders' bows shoot a quarter better from it, their spears and horses deal half; what was knocked off it is made good at 40 an hour. Attackers who have lost two in three go home.
The attacker wins with the wall down and nobody left behind it, and takes up to a third of each resource, as much as
the survivors carry, never what is kept safe (100 of each, 400 with a storehouse). Buildings are never destroyed and
villagers never die. Every round is kept, so the fight can be watched hours later.

**Not being ruined while asleep** (not yet in the rules). Each player sets 8 quiet hours. An army that arrives then
waits outside, in plain sight, and strikes when they end. A town can be raided once in 12 hours.

**Pacts** of two: shared sight, stationing soldiers in each other's town, and a shared win.

**Season's end.** Renown = 100 per hall level + 5 per villager + 1 per 10 goods traded (to both sides, 300 at most) +
5 per hour holding one of three shrines. A shrine is taken by sending soldiers to it; they stay and hold it until they
are called home or beaten. At the end the world stands still and the most renowned wins; then there is a new map. The
preview's season is 10 days, an evening at its speed. Not yet: a Crown hill that opens in the last quarter, held 24
hours in all to win at once.

**While you were away.** After a night or more, the first thing shown is three lines of what happened, the weightiest
first; each leads to its place on the map, and a fight to its replay.

## How it stays right

All rules are one Blood package, `realm/rules`, with no screen, clock or network:

- **Events with times, no ticks.** The world holds a queue: a building finishes, an army arrives, a unit is trained.
  `advance(world, until)` works through it. Stores are computed when read (amount + rate × time), so a world nobody
  looks at costs nothing, and a test runs a month in milliseconds.
- **Whole numbers and seeded dice.** A battle's dice come from the world's seed and the battle's number, so a replay
  gives the same result on every machine.
- **One set of rules, three users.** The app shows what will happen and runs a world of its own against simple computer
  players, offline; the server alone decides; tests play thousands of seasons. An order carries an id, so one sent
  twice after a lost connection counts once. A client whose rules differ from the server's is told to update.
- **Fog on the server.** `view(world, player)` in the rules gives what that player may know; only that is sent.

**Tests, and when.** With the first rules (step 2): a seeded random-play test in Blood: 12 players give random legal
orders for 30 days; after each event no store is negative, no unit is in two places, and the same seed gives the same
fingerprint natively and as WebAssembly. With the server (step 4): [tear](https://github.com/anomalyco/tear) (MIT) to
try the orderings of real requests against the Durable Object: two friends attack each other in the same second, a
trade is taken while its cart is being robbed, a phone sends an order twice.

## The server

| | (a) Cloudflare Worker + one Durable Object per world | (b) Blood program on our own server |
|---|---|---|
| Runs the rules | as WebAssembly inside the object; ~200 lines of JavaScript around it | natively; all Blood |
| Wakes for events | one alarm, set to the next event due | our own timer |
| Connections | web sockets that sleep while idle and bill nothing | ours to write: Blood 0.0.22 has TCP, no HTTP or web socket server |
| Storage | the object's own SQLite, up to 10 GB | a file we must back up |
| Push | the Worker sends | we send |
| Upkeep | none | TLS, updates, restarts, backups |
| Cost | $0 on the free plan by our estimate; $5 a month for the paid plan covers many worlds | about $5 a month for a small machine |

**Cost of one world of 12**, each looking 6 times a day: under 100,000 requests a month (the paid plan includes
1 million; the free one allows 100,000 a day), some 2,000 GB-s of running time (400,000 included), well under 1 million
rows written (50 million included), a few MB stored.

**Tried, on this Mac, with nothing deployed and no account** (wrangler 4.177): a stand-in for the rules (seeded dice,
a sorted event queue) built by Blood 0.0.22 as `wasm32-unknown-unknown` is a 22 KB module that imports nothing. In a
local Durable Object it ran, wrote to SQLite, answered over a web socket and from an alarm. It gave the same
fingerprint as the same code run natively and in Node. 100,000 events took 15 ms; a request handles a handful.

**What is not proven.** The free plan gives a request 10 ms of CPU by default, so the object must keep the world as it
is now, not replay a season. Apple's push service wants HTTP/2, which a deployed Worker's `fetch` reportedly speaks and
the local one does not: **try one real push early**. Google's and browsers' push are plain HTTPS.

**Recommendation: (a).** It has nothing to keep running. The rules stay free of it, so (b) remains possible.

**Joining.** The founder makes a world and sends each friend a link (`links` with a domain, so it opens the app or the
web page). Opening it claims a seat: the app keeps a key in `secure`; no name, mail or password. A second device joins by
a code shown on the first. Sign in with Apple or a passkey can come later to recover a lost phone. Messages go through
Vein's `push` and show with `notify`.

## What Vein lacks

| Gap | As a general part | State |
|---|---|---|
| Thousands of pictures from one sheet under a moving camera | `View.sprites` (`docs/design/sprites.md`) | built for this |
| A camera over something larger than the screen | `View.zoom_by_fingers` takes `least`, `wide`, `high` | built for this |
| Where in such a world a finger tapped | `View.sprites` answers it | built for this |
| Mouse wheel and keys for that camera on Mac and web | in `zoom_by_fingers` | open |
| Rules as a server module: events in, effects out, typed | a build of a package without a screen (`vein server`), with the byte bridge generated | open; by hand today |
| Sending a push from a server | a sender beside the `push` plugin (Apple, Google, browser) | open |
| Pictures drawn at build time | the art film here is realm's own; if a second app wants it, a `vein` step | wait |
| Drawn lines that grow with a zoomed camera | under a follow's scale `View.canvas` moves and does not grow; the board is sprites for that | open |
| Two sheets in one world | so the board lies over trees and roofs, which step back, and not under them | open |

## Steps, each something friends can play

1. **The map** (done): look around a land made from a seed, tap things, watch day turn to night.
2. **One town, offline** (done): gather, build, train, against the clock speeded up.
3. **You against computer neighbours, offline** (now): scouts, armies, carts, battle reports, the odds screen. This is
   where the numbers get tuned.
4. **Friends, one world:** the server, the join link, orders and fog; tear tests; no push yet, you look in.
5. **It tells you:** push messages, quiet hours, the daily summary.
6. **A full season** (shrines, renown, the end and a new map are in): the Crown hill, pacts, the chronicle.

**What it has.** `realm/rules` holds the land, one town a player and five computer neighbours, gathering, building,
training, hunger, walls, paths round water and walls, soldiers and carts on the road, trade, battles, shrines, renown
and the season's end; a month of random orders is one of its tests. The app plays it on the device, saves it, draws the villagers at their work, the
guard, the walls and whoever is marching, and shows a fight again round by round. Not yet: scouting, the odds before
sending, quiet hours, pacts. The preview's town has been run for two days by the neighbours' habits; time goes an hour
to a minute.

## Art

A carved and painted tabletop: flat facets, warm sun, soft shadows. Every tile, tree, building and person is a small
Blood function, rendered by [bloodshot](https://github.com/anomalyco/bloodshot) at the game's angle and packed into one
sheet (`art/`). Player colours are a separate grey layer tinted when drawn; night is a tint plus lit windows.


How friends would share a realm, what it would cost and what a cheat could do: [FRIENDS.md](FRIENDS.md).

## Questions only you can answer

1. **How long should things take?** As written, an army takes hours and a season four weeks. A "quick" world (everything
   ten times faster, over a weekend) costs little more to build: do you want it?
2. **How harsh may it be?** As written you never lose your town. Should a season be able to knock somebody out?
3. **Cloudflare:** may we use your account (free plan first), and do you have a domain for the join links?
4. **The name and the look:** is "carved tabletop" right, and what is the game called?
