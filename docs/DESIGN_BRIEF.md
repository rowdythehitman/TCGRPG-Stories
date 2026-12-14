# TCGRPG Stories — Game Design Brief

Dec 14, 2026

## Overview

TCGRPG Stories is a cosy, story-lite shop sim where you save your late uncle's failing trading card shop by ripping packs, trading with locals and selling beautiful binders. The heart of the game is the pack opening and the binder-filling that follows; everything else feeds it.

|  |  |
| --- | --- |
| Genre | Cosy shop sim with light RPG story |
| Platform | Android first (portrait), PC later |
| Engine | Godot 4 |
| Look | Pixel art world; full 3D pack opening with premium foil shaders |
| Session | 10–20 minute in-game days, saved at day end |
| Scope | Personal, non-commercial project; no monetisation, no real-money packs |
| Content | 5 parody TCGs, 2–3 sets each at launch, roughly 2,000+ cards |

The tone is warm and tongue-in-cheek: affectionate parodies of real card culture, from bulk bins to the guy who only talks about meta decks.

## Design pillars

Every feature must serve at least one of these four pillars, or it gets cut.

1. **The rip is the reward.** Opening a pack is the best-feeling moment in the game, every time, from the first common to the last chase rare.
2. **Slot, snap, shimmer.** Filling binders is tactile and visibly rewarding. A finished page or set should feel like an achievement worth showing off.
3. **Every card has a use.** Duplicates and bulk are never junk. Quests, trades and bulk deals turn them into progress toward the rares.
4. **Cosy, not crunchy.** No timers, no punishing fail states and no stock-trading. Prices move enough to be interesting, never enough to be stressful.

## Story & setting

You inherit Uncle Ron's dusty card shop in the sleepy market town of Little Mulling, just as a slick chain megastore, **BoosterBarn**, opens on the high street. The shop is behind on rent, the shelves are full of unsorted bulk, and BoosterBarn's manager wants to buy you out.

The story runs across three acts, each with a soft goal rather than a hard fail state:

1. **Keep the lights on.** Pay off Ron's back rent by the end of the first season. Learn the basics: stock, rip, sort, sell. Meet the first regulars.
2. **Win the town back.** Rebuild the community BoosterBarn is draining. Unlock trade nights, the duel table and new distributors. Regulars' story arcs open up.
3. **The Little Mulling Card Fair.** A town-wide event where both shops compete for a feature spot. Your showcase binders, community standing and a final duel decide it.

Missing a goal never ends the game. The landlord grumbles and you get extra time, a loan or a story beat, keeping things cosy.

The world is small and walkable: the shop, the high street, BoosterBarn, the pub (trade nights), a car boot sale (rare finds) and the post office (distributor deliveries). Ron's old notebooks are a light collectible thread, hinting at a legendary card he never found.

## Core loop

One in-game day takes 10–20 minutes and always builds towards the back room, where packs are ripped and binders filled. Shop hours supply the cards; the evening turns finished binders into money for tomorrow's stock.

&#91;embedded content: daily loop · 4 phases\]

One evening a week, Duel Night replaces normal shop hours. Story beats trigger at the start or end of a day, so they never interrupt a rip.

The longer arc sits on top of the daily loop: weekly rent, seasonal story goals across the three acts, and the steady chase to complete sets.

## Pack opening

Pack opening leaves the pixel world for a fully 3D, lavishly lit stage built to feel expensive. It is the game's showpiece: every rip should build tension, and every big hit should feel like an event.

### The sequence

1. **Pick a pack.** Packs sit on a velvet mat under a soft spotlight. Each pack has a crinkled foil wrapper with a moving specular sheen and embossed logo.
2. **Tear.** Swipe along the crimp to tear it open, with real-time wrapper deformation, a crinkle sound and a haptic tick per centimetre.
3. **Fan.** The stack slides out and fans slightly, card backs up. Commons sit at the front, the rare slot at the back, like real packs.
4. **Flip.** Tap or swipe to flip each card with a satisfying snap. Commons flip fast; the pace slows as you near the rare slot.
5. **Tease.** Before a high-rarity card, coloured light leaks from its edges, the music drops out, and the camera pushes in. The leak colour hints at the tier.
6. **Reveal.** The hit flips into a hero pose: bloom flash, particle burst, background swap to the TCG's signature colour, a rising chord and a heavy haptic.
7. **Admire.** Tilt the phone (gyroscope) to play the foil across the card. Pinch to zoom on the art, then flick it to the "keep" pile.
8. **Summary.** All pulls lay out in a grid with value, "NEW" badges for set-firsts and a one-tap "send to binder".

### Hit escalation

| Tier | Tease | Reveal |
| --- | --- | --- |
| Rare | Faint silver edge glow | Short shine sweep, chime |
| Holo rare | Rainbow edge leak | Bloom flash, sparkle burst, haptic pulse |
| Ultra / full art | Card trembles, screen dims | Camera orbit, background swap, choir sting |
| Secret / alt art | Pack itself glows before tearing | Slow-motion flip, shockwave, confetti of foil shards, unique fanfare |
| God pack (rare) | Wrapper is a different colour | Every card is foil; full cinematic and a shop-wide cheer |

### Foil treatments

Each card face is built from layers: base art, frame, a foil mask, a depth map and an optional texture or emboss map. Shaders read these to decide where and how foil appears. All foils respond to gyro tilt and touch drag.

- **Rainbow holo** — thin-film iridescence driven by view angle, the classic look.
- **Cosmos** — scattered star and nebula pattern that shimmers in clusters.
- **Cracked ice** — shattered-glass facets, each catching light separately.
- **Etched foil** — metal shows only through fine engraved lines on the frame.
- **Textured gold** — normal-mapped emboss with warm specular, for the rarest tiers.
- **Prism / reverse holo** — the whole card except the art is foil.
- **Galaxy full art** — depth-map parallax pops the art forward, with foil on the background layers.
- **Sparkle dust** — animated glitter noise, used as an overlay on secret rares.

Each parody TCG gets a signature foil, so a player can identify a game from its shine alone (see The five TCGs).

### Extras

- **Rip speed toggle** for bulk sessions: auto-flip commons and stop only on rares or better.
- **Sealed box opening**: open a booster box for a longer sequence with a box-topper reveal.
- **Replay**: rewatch your best pulls from the binder.

## Collecting & binders

Binders are easy to start and hard to finish: commons fill pages within a few packs, but the last rares come from luck, quests and trades. The final 5% of a set is the long-tail chase.

### Set structure (per set, approx.)

| Rarity | Cards in set | Where it comes from |
| --- | --- | --- |
| Common | 80 | 7 per pack |
| Uncommon | 40 | 2 per pack |
| Rare | 20 | Rare slot, about 70% |
| Holo rare | 8 | Rare slot, about 22% |
| Ultra / full art | 4 | Rare slot, about 6.5% |
| Secret / alt art | 2 | Rare slot, about 1.5% |
| Promo | 4 | Quests, events and trades only |

A 10-card pack gives 7 commons, 2 uncommons and 1 rare slot. Reverse-holo variants of commons and uncommons drop in one common slot about 1 in 4 packs, adding a second "master set" goal.

### Binder mechanics

- **Pages of 9.** Drag a card into a pocket and it snaps in with a sleeve sound. Completing a page triggers a shimmer pass across all nine cards.
- **Set binders** follow a fixed order with greyed-out silhouettes for missing cards, so you can see the gaps.
- **Themed binders** are freeform. Players set a theme from a list (dragons, cats, one artist, all secret rares, one colour), and matching cards gain a bonus.
- **Binder value** = card values × page-completion bonus × set-completion bonus × theme bonus. Full sets sell for well above the sum of their cards.
- **Showcase cabinet.** Completed binders and slabbed hits can be displayed in the shop window, raising footfall and reputation instead of being sold.

### Keeping the chase fair

- **Collector's instinct.** A hidden pity meter rises with each pack that gives no new rare. When full, the next rare slot is guaranteed a card you are missing.
- **Quest-only promos** make some cards about people and story, not luck.
- **Want list.** Mark cards you need; regulars who own them are flagged when they visit, opening a trade.

### Condition and grading (optional layer)

Cards pulled from packs have hidden condition. Send hits to **PAWS Grading** (run by a cat-themed company in town) and they return in a slab with a 1–10 grade. A PAWS 10 is worth several times a raw card, extending the chase after a set is complete.

## Customers, trades & quests

Customers are the main route to rare cards that packs won't give you. Each visit is a short choice: sell, trade, take a quest or turn them away.

### Customer types

| Type | Wants | Offers |
| --- | --- | --- |
| Kid with pocket money | Cheap packs, shiny cards | Small cash, funny trades |
| Set completer | One specific card | Overpays for it, or trades a rare |
| Bulk dumper | To get rid of a shoebox | Hundreds of cards for a low price; occasional hidden gem |
| Meta chaser | The current best duel cards | Pays market rate, fast |
| Investor type | Sealed product | Buys boxes, pushes prices up briefly |
| Nostalgic adult | Old-set binders | Pays a premium for complete vintage pages |
| Regulars (named) | Story-driven requests | Quests, promos, story progress |

### Trading

Trades happen across the counter on a split mat: your offer on the left, theirs on the right. A mood meter on the customer reacts as you add or remove cards. Fair trades build reputation; lowballing a kid costs it. Some regulars bluff about card values, rewarding players who check the price guide.

### Quest types

- **Bulk bounty** — "Bring me 50 copies of Goblin Accountant" for a guaranteed rare or promo.
- **Rare swap** — trade one specific rare for another you're missing.
- **Build-a-binder** — a customer commissions a themed binder ("all the cat cards from No-Gi-Oh! Set 1"), paying a premium.
- **Deck request** — put together a duel deck for a newcomer from your stock.
- **Story quests** — named regulars' arcs, rewarded with promos, new distributors or shop upgrades.
- **Hunt** — find a card at the car boot sale, a house clearance or BoosterBarn's discount bin.

Quests sit on a corkboard behind the counter and carry over between days. There are no expiry timers except for occasional, clearly marked event quests.

## Economy & pseudo-live market

Prices drift and spike to keep shopping interesting, but swings are small and readable so the player never needs to trade like a stockbroker. The market changes once per in-game day, never in real time.

### How prices move

- **Base value** comes from rarity and a per-card "desirability" score set in data.
- **Daily drift** of a few percent up or down per card, smoothed so nothing whipsaws.
- **Headline events**, shown on the morning news board: "Dragon deck wins regional, Arcana dragons +30% this week", "New No-Gi-Oh! set announced, old set dips".
- **Supply effect**: if you flood the shop with one card, its local price softens. This nudges you towards variety.
- **Age curve**: sealed product of out-of-print sets slowly appreciates, rewarding patience without needing timing.

### Guard rails against stock-trading

- Price swings are capped at about ±30% from base, and most events last 3–5 days.
- The price guide shows a simple trend arrow, not charts.
- Profit from flipping is always lower than profit from completing and selling binders.

### Money in and out

| In | Out |
| --- | --- |
| Singles and binder sales | Distributor orders (packs, boxes) |
| Sealed product sales | Rent (weekly) |
| Quest rewards | Shop upgrades and decor |
| Duel night entry fees | Grading fees |
| Bulk sold to the bulk buyer | Buying collections from customers |

## The five TCGs

Five affectionate parodies, each with its own frame style, card back, signature foil and fanbase among the customers. Names and jokes riff on real games; frame layouts and logos stay original.

| Game | Riffs on | Theme and joke | Signature foil | Launch sets |
| --- | --- | --- | --- | --- |
| Arcana the Collecting | Magic: The Gathering | Earnest high fantasy where every card has absurdly long rules text. The only game with a playable duel mode. | Etched foil and textured gold | Dawn of Arcana; Goblin Bureaucracy; Return to Dawn |
| No-Gi-Oh! | Yu-Gi-Oh! | Martial-arts monsters and grappling duellists, every card yells its own name. Heavy jiu-jitsu puns. | Cracked ice | Legend of Blue Belts; Submission Overload |
| Pocket Moans | Pokémon | Cute creatures who are all mildly grumpy. Flavour text is their complaints. | Rainbow holo and cosmos | Base Moan; Grumbling Isles; Moan Mountain |
| One Peace | One Piece | Pirates who refuse to fight and settle everything with tea. | Prism / reverse holo | Calm Waters; The Grand Biscuit |
| Flesh and Bud | Flesh and Blood | Grimdark fantasy warriors who are, in fact, gardeners. | Sparkle dust and galaxy full art | Thorns of Ruin; Allotment of Doom |

Each game also gets a pack and box design, a fan archetype among customers (No-Gi-Oh! kids, Arcana grognards, Pocket Moans nostalgics) and a price personality: Pocket Moans spikes on nostalgia, Arcana moves with duel results, One Peace is steady.

## Duel mini-game (lite TCG)

Arcana the Collecting is the one playable game, used at the shop's weekly Duel Night to win rare packs and promos. It stays short and simple: about 5 minutes a game, learnable in one tutorial.

### Rules sketch

- **Decks** of 20 cards built from your own Arcana collection; maximum 2 copies of a card.
- **Life** starts at 10.
- **Mana** grows automatically by 1 per turn (to a cap of 6), so there are no land cards.
- **Card types**: creatures (power / toughness), spells (one-shot effects) and relics (lasting effects).
- **Combat**: creatures attack the opponent; the defender chooses blockers. Simple keywords only: Flying, Guard, Haste, Double Strike, Lifelink.
- **Win** by reducing the opponent to 0 life or when they can't draw.

### How it feeds collecting

- Each Arcana card carries duel stats alongside its collectible value, so strong duel cards are wanted by meta chasers.
- Duel Night prizes are rare packs, promos and reputation, with a seasonal trophy cabinet.
- Cards in a duel deck still count as collected for binders; they just can't be sold while in the deck.
- Opponents are named regulars with themed decks, plus BoosterBarn's in-house champion as the recurring rival.

The duel is optional. A player who only wants to collect can skip it and still finish the story, with slightly slower access to some promos.

## Progression, shop upgrades & saving

Progress comes from three tracks: money (spent on the shop), reputation (unlocks people and stock) and collection (unlocks story and prestige).

### Shop upgrades

- **Display cases** — more binders and slabs on show; better footfall.
- **Sorting station** — auto-sorts bulk by game and rarity, speeding up the back room.
- **Duel table** — unlocks Duel Night.
- **Glass counter** — sells high-value singles at a premium.
- **Decor** — cosmetic pixel-art furniture, posters and lighting; some items attract specific customer types.
- **Back room expansion** — more sealed storage and a bigger rip mat.

### Unlocks by reputation

New distributors (each carries different games and older sets), trade nights at the pub, the car boot sale, PAWS Grading and the Card Fair. Old, out-of-print sets appear through collection buys and a rare "vintage distributor".

### Saving

- The game saves automatically at the end of each day, when you lock up the shop.
- Three manual save slots, chosen from the main menu.
- No idle or offline progress: time only passes while you play.
- If the app closes mid-day, you resume at the start of that day. Pack results are written to the save the instant they are revealed, so a crash never costs a big pull and closing the app can't re-roll one.

## Art & audio direction

The world is warm, low-res pixel art; the cards are the only high-fidelity objects in the game. That contrast makes every card feel precious.

### World

- Pixel art at a low internal resolution (for example 320×180 landscape, or a portrait equivalent), integer-scaled.
- Cosy palette: warm wood, lamp light, rainy windows, autumn high street. BoosterBarn uses cold fluorescent blues and corporate red for contrast.
- Characters as chunky sprites with expressive portrait busts for dialogue.

### Cards across the two worlds

- In the pixel world, cards appear as small pixel icons with a rarity-coloured border and a 1-pixel foil twinkle.
- In binders, trades and pack opening, cards switch to full-resolution art and real foil shaders.
- Binder pages sit on a pixel-art desk, with the cards themselves at full resolution. The clash is deliberate and should feel like holding a real card.

### Audio

- Lo-fi, warm shop music that changes with time of day and weather.
- Pack opening gets its own adaptive score: a calm bed that drops out for the tease and returns as a fanfare scaled to rarity.
- Foley is a priority: foil crinkle, card snap, sleeve slide, binder ring clicks, the till drawer, the shop bell.

## Content pipeline

All cards are data-driven and assembled at runtime from layers, so the collection can be huge without hand-building each card. At launch that is roughly 5 games × 2–3 sets × about 158 cards, or around 2,000 cards.

### Card data

- One spreadsheet (CSV) per set: id, name, game, set, rarity, art id, variant, desirability, flavour text, duel stats (Arcana only), themes/tags.
- A Godot import script converts CSVs into `CardData` resources at build time.
- **Name generator** per game for filler commons, built from game-specific word lists ("Goblin" + "Accountant"), then hand-edited for jokes.
- **Art reuse is deliberate**: one artwork can appear as a common, a reverse holo and a full-art alt, multiplying collectible variety without new art.

### Art with ComfyUI (local)

1. **Style lock per game**: one LoRA or fixed style prompt plus reference images per TCG, so each game looks consistent and distinct.
2. **Batch generation** from the CSV: a script feeds each card's prompt (name + tags + game style) into a ComfyUI workflow via its API and saves by art id.
3. **Auto-derived maps**: run a depth model (for example Depth Anything) for parallax, and background removal or segmentation for a subject mask. The mask drives full-art foils and pop-out effects.
4. **Curation pass**: a quick review tool (thumbnail grid, keep/reroll per card) before anything enters the game.
5. **Export**: resize to the card face size, compress for mobile (ASTC/ETC2), and pack per-set atlases for icons.

### Card layers

| Layer | Source | Used for |
| --- | --- | --- |
| Art | ComfyUI | Card illustration |
| Frame | Hand-made per game and rarity | Layout, name and stats text |
| Foil mask | Frame template + subject mask | Where foil appears |
| Depth map | Depth model | Parallax on full arts |
| Emboss / normal | Hand-made per frame | Textured gold, etched foil |
| Text | Rendered at runtime | Name, rules, flavour, set code |

## Technical notes

The game is mostly 2D with one demanding 3D scene, so the performance budget goes almost entirely to pack opening.

- **Renderer**: Godot 4 Mobile renderer, with the Compatibility renderer as a fallback for low-end phones (simplified foil shaders).
- **Scene split**: the pixel world runs in 2D at a low internal resolution. Pack opening is its own 3D scene, loaded on demand, rendered at native resolution.
- **Foil shaders**: one shared spatial shader with a foil-type uniform and the card's layer textures. Only one or two hero cards are on screen at full quality at once, so the shaders can be rich.
- **Wrapper tear**: a pre-cut pack mesh with a vertex-shader curl along the swipe path, rather than real cloth physics.
- **Gyro tilt**: read the device gyroscope and gravity through Godot's `Input` API, smoothed, with touch-drag as a fallback for devices without one.
- **Haptics**: `Input.vibrate_handheld` patterns per event (tear ticks, flips, hit thumps), with a setting to turn them off.
- **Textures**: card art loads on demand, per binder page or per pack, never the whole collection. Thumbnails come from per-set atlases.
- **Saves**: a versioned save file in `user://`, written at day end and immediately after each pack reveal. Collection data stores card ids and counts only.
- **Target device**: a mid-range Android phone from about 2021 should hold 60 fps in pack opening at its default quality.
- **PC later**: keep input abstracted (touch, mouse, controller) and use mouse movement in place of gyro tilt.

## Milestones

Build the pack opening first: if ripping one pack isn't a joy on its own, nothing else matters.

1. **Rip prototype** — one pack from one game, the full 3D sequence, three foil shaders, gyro tilt and haptics, on a real phone.
2. **Collection core** — CSV import, one full set, binders with snap and page shimmer, the pull summary screen.
3. **Shop day** — pixel shop, stock orders, customers buying and selling, day-end save.
4. **Trades and quests** — the trade mat, customer types, the corkboard, bulk bounties.
5. **Content pipeline** — ComfyUI batch tool, review grid and the first set of all five games.
6. **Market and Act 1** — daily prices, news board, Uncle Ron's shop story to the first rent goal.
7. **Duel Night** — Arcana duel rules, AI opponents, prizes.
8. **Acts 2–3 and polish** — remaining sets, grading, Card Fair, audio pass.

## Open questions

- [ ] Portrait or landscape on Android? Portrait suits one-handed ripping; landscape suits the shop floor.
- [ ] Is Uncle Ron's missing legendary card the endgame chase?
- [ ] Does BoosterBarn close at the end, or do the shops end up coexisting?
- [ ] How many packs should a typical day give, to pace binder completion across the three acts?
- [ ] Can the player name and customise the shop sign?
- [ ] Will the duel have its own AI difficulty levels or scale with story progress?
