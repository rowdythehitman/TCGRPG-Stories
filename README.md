# TCGRPG Stories

A cosy, story-lite trading card shop sim for Android (portrait), built in **Godot 4.8**.
Save your late Uncle Ron's failing card shop by ripping packs, filling binders and
selling to the locals. The full design is in [docs/DESIGN_BRIEF.md](docs/DESIGN_BRIEF.md).

> Personal, non-commercial project. The five TCGs are affectionate parodies with
> original frames and logos. All card art and sound in this repo is **placeholder**.

## What's playable now

This is the first slice of **Milestone 1 (rip prototype)** and **Milestone 2 (collection
core)**, plus a bare-bones shop hub so there is a loop to play:

- **3D pack opening** (`scenes/pack_opening`): pick a pack from the velvet mat, swipe along
  the crimp to tear it (wrapper curl, crinkle sounds, a haptic tick per centimetre), the
  stack slides out and fans, flip each card (the pace slows towards the rare slot), then
  a tease and reveal scaled to the hit:

  | Tier | Tease | Reveal |
  | --- | --- | --- |
  | Rare | faint silver edge glow | shine sweep, chime |
  | Holo | rainbow edge leak, camera push-in | bloom flash, sparkle burst, backdrop swap, haptic pulse |
  | Ultra / full art | card trembles, lights dim | camera orbit, choir, heavy haptic |
  | Secret / alt art | the **pack itself glows** before tearing | slow flip, shockwave, foil confetti, fanfare |
  | God pack (1 in 300) | black-and-gold wrapper | every card foil, plus a shop-wide cheer |

  Then admire: tilt the phone (gravity sensor) or drag to play the foil, pinch to zoom,
  flick up to keep. A summary grid shows values and NEW badges. A **Fast** toggle
  auto-flips commons and stops on rares.
- **Eight foil shaders** in one shared include (`shaders/foil_common.gdshaderinc`): rainbow
  holo, cosmos, cracked ice, etched, textured gold, prism/reverse holo, galaxy (with
  depth-parallax pop-out) and sparkle dust. Each TCG has its signature foil.
- **Five launch sets**, one per game, 158 cards each (790 cards), from CSV.
- **Pack odds from the brief**: 7 commons, 2 uncommons, rare slot 70 / 22 / 6.5 / 1.5 %,
  a reverse holo in about 1 pack in 4, and the hidden **collector's instinct** pity meter
  (after 8 packs with no new rare-slot card, the next one is guaranteed a card you're missing).
- **Set binders**: pages of 9 in set order, greyed silhouettes for missing cards, a
  reverse-holo master-set section, drag new cards from the tray into their pockets
  (sleeve sound, snap), a shimmer pass when a page is complete, binder value, inspect
  view with tilt.
- **Shop hub**: a placeholder pixel-art shop (180 x 320, integer-scaled) with distributor
  orders, a bulk buyer for spare commons, weekly rent (never a fail state) and lock up to
  end the day.
- **Customers** (`scripts/shop/customer.gd`): during shop hours, walk-ins come to the
  counter one at a time, six a day (more with reputation). Kids buy packs or want a shiny,
  set completers overpay for one card, meta chasers want strong Arcana cards, investors
  buy sealed packs, nostalgic adults pay for holos, and bulk dumpers sell you a shoebox
  that sometimes hides a rare. Each visit is one choice: deal or "no thanks". Nobody
  waits on a timer.
- **Saving**: three slots, auto-save at lock-up, and every pack is written to the save
  the moment it's opened, so a crash never costs a pull and closing the app can't re-roll one.

## Running it

1. Install [Godot 4.8](https://godotengine.org/download) (standard build, no .NET needed).
2. Open `project.godot`. The first import takes a minute.
3. Press **F5**. The desktop window is 450 x 800; on PC the mouse stands in for the gyro.

You can also run any scene on its own with **F6** (for example the pack opening);
a fresh save with 3 packs of every set is created in memory.

### Tests

```sh
godot --headless --import
godot --headless res://tests/test_runner.tscn   # exit code 0 = pass
```

The tests check the card data, pack structure, the rare-slot odds over 20,000 packs,
the pity meter, market price caps, save/load, and that every scene loads and runs.

## Android builds on GitHub

Every push runs `.github/workflows/android.yml`: it downloads Godot 4.8 and the Android
export templates (cached), runs the tests, and exports a **debug APK** signed with a
throwaway debug key. Download it from the workflow run's **Artifacts** section and
sideload it (enable "Install unknown apps" on the phone).

To also get a **signed release APK**, add these repository secrets:

| Secret | Value |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | `base64 -w0 release.keystore` |
| `ANDROID_KEY_ALIAS` | the key alias |
| `ANDROID_KEYSTORE_PASSWORD` | the keystore password |

Make a keystore with `keytool -genkeypair -v -keystore release.keystore -alias tcgrpg -keyalg RSA -keysize 2048 -validity 10000`.
Never commit it; `*.keystore` is git-ignored.

To export locally instead: Editor → Manage Export Templates → download, set the Android
SDK and JDK 17 paths in Editor Settings → Export → Android, then Project → Export.

## Project layout

```
data/games.json            the five TCGs: colours, signature foils, sets
data/sets/*.csv            one CSV per set (generated, then hand-edit for jokes)
scripts/autoload/          CardDB, Market, GameState (save), Sfx, Haptics, CardFaces
scripts/cards/             card face layout, placeholder art, card backs, pack art
scripts/pack/              pack generator, 3D pack + card, rip-mat controller, summary
scripts/binder/            binder pages and pockets
scripts/shop/              shop hub and the placeholder pixel shop
shaders/                   foil include + card, wrapper, glow, backdrop, shockwave shaders
scenes/                    main menu, shop, pack opening, binder
audio/sfx/                 placeholder sounds (synthesised)
tools/                     set CSV generator, placeholder audio generator
tests/                     headless test runner
```

## Placeholders, and how to replace them

**Card art.** Faces are assembled at runtime from layers: art, frame, text and foil. Until
real art exists, `PlaceholderArt` draws a seeded grumpy creature per `art_id`, plus a
subject mask for full-art foils. To use a real image, drop a PNG at
`art/<game id>/<art_id>.png` (for example `art/pocket/bmn_012.png`), optionally with a
subject mask at `art/<game id>/<art_id>_mask.png` (white subject on black, from
segmentation). The ComfyUI batch pipeline from the brief writes straight into that folder.

**Sound.** `tools/generate_placeholder_audio.py` synthesises every effect and the music
bed. Replace any file in `audio/sfx/` with a real recording of the same name.

**Card data.** `tools/generate_sets.py` builds each set CSV from per-game word lists
(`Goblin` + `Accountant`). Columns: `id, number, name, game, set, rarity, variant, art_id,
card_type, cost, power, toughness, keywords, stat, rules, flavour, desirability, tags`.
Once you hand-edit a CSV, regenerate only other sets with `--only <set id>`. Each CSV has
a `.csv.import` file with `importer="keep"`, which stops Godot importing it as a
translation table.

**Pixel art.** `scripts/shop/pixel_shop.gd` draws the shop with rectangles; swap in
sprites and a TileMap when the art exists.

## Device notes to check on a real phone

- **Gyro direction.** `TiltInput` reads `Input.get_gravity()`; if the foil moves the
  wrong way, flip the signs in `scripts/pack/tilt_input.gd`.
- **Haptics** use `Input.vibrate_handheld` and need the VIBRATE permission (on in the preset).
- **Renderer.** Mobile renderer, falling back to Compatibility on devices without Vulkan.

## Roadmap

See [docs/ROADMAP.md](docs/ROADMAP.md).
