# Playing with friends

A page for one decision: how two to twelve friends would share a realm, what it costs, and what somebody who wants to
cheat could do. Nothing here is deployed, bought or signed up for. Today the game is one town on one device against
computer neighbours.

## How it would work

One **realm server** holds the world and is the only one that changes it. A phone, Mac or browser sends orders ("train
a spearman", "march there") and is sent back what its player may see. Time passes on the server, so nobody's device has
to be open. The rules are the ones the game already plays by (`realm/rules`), built for the server.

- **Joining:** the one who starts a realm sends each friend a link. Opening it claims a seat: the app keeps a secret key.
  No name, mail or password. A second device joins by a code shown on the first.
- **Being told:** an army coming, a battle, an offer, and one summary a day, as push messages.

## Where it runs

| | Cloudflare Worker with one Durable Object a realm | Our own program on a small server |
|---|---|---|
| What we write | a little JavaScript round the rules built as WebAssembly | all Blood, and our own HTTPS and web sockets, which Blood does not have yet |
| What we look after | nothing | certificates, updates, restarts, backups |
| What it costs | nothing on the free plan by the estimate below; else $5 a month for all realms | about $5 a month, or nothing on a server you already rent |

**Recommended: Cloudflare.** The rules stay free of it, so moving later remains possible.

### What one realm of twelve would use

Estimated, not measured on Cloudflare: 12 players looking 6 times a day for 30 days is about 2,000 looks and under
50,000 messages a month. A saved world is tens of kilobytes.

| | Used a day | Free plan allows a day | Paid plan includes a month |
|---|---|---|---|
| Requests | under 3,000 | 100,000 | 1 million |
| Running time, if awake 10 s for every message | about 2,000 GB-s | 13,000 GB-s | 400,000 GB-s |
| Rows written | about 1,000 | 100,000 | 50 million |
| Stored | under 1 MB | 5 GB in all | 5 GB |

Figures from Cloudflare's pricing and limits pages, December 2026.

### Other costs

- **Join links:** a free `workers.dev` address should serve them (not tried); a domain of your own is about $10 a year.
- **Push:** free from Apple, Google and browsers. Apple's needs the developer membership.
- **Stores:** testing with friends goes through TestFlight and Google's testing tracks, or the web page.

### Not proven

One push to Apple from a deployed Worker (it needs HTTP/2), and how long a realm takes to wake and answer. Both need a
free account and an hour. They are the first thing to do after a yes.

## What a cheat could do

The player's machine is theirs: assume they can send anything and read everything they are sent.

| They try | What stops it | State |
|---|---|---|
| Order what they cannot pay for, or in a place they may not | the server runs the same refusals the app shows | done |
| Send a number so large that the sums overflow and the realm stops | orders are bounded before anything is added up | done |
| Send one order many times | each order has a number and counts once | done for the last 64; the server must keep the last number of each seat instead |
| Give orders for another's town | the server takes the town from the seat's key, never from the message | **to do with the server** |
| Read the whole map and every army from what is sent | the server sends each player only what they may see | **to do with the server** |
| Foretell the dice and attack when they fall well | the dice need a seed of their own that never leaves the server; today they use the map's | **to do with the server** |
| Change their clock | only the server's time counts | by design |
| Cart goods to and fro with a friend for renown | trade renown stops at 300 | done |
| Two friends agree to feed one another, or a third | nothing: that is an alliance, or a quarrel to have | by choice |
| Take a seat with a forwarded link | a link claims a seat once; the starter sees who is seated and can free one | **to do with the server** |

A cheat can gain a game among friends; they cannot reach anything else. A realm holds no personal data beyond the names
people give their towns.

## To decide

1. **Cloudflare or our own?** If Cloudflare: may the realm run in your account, on the free plan to begin?
2. **How long is a season?** The preview's is 10 days, an evening at the preview's speed. At the pace of life, two weeks
   or four?
3. **How does a friend get the app?** A web page is the quickest; TestFlight and Google's testing need their accounts.
