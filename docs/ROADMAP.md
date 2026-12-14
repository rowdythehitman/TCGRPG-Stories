# Roadmap

Milestones from the design brief, with what this first build covers.

## 1. Rip prototype — mostly done
- [x] Full 3D sequence: pick, tear, fan, flip, tease, reveal, admire, summary
- [x] Foil shaders (all eight from the brief, not just three)
- [x] Gyro tilt (gravity sensor, drag and mouse fallbacks)
- [x] Haptic patterns: tear ticks, flips, hit pulses, thumps
- [x] Hit escalation for rare, holo, ultra, secret and god packs
- [x] Rip speed toggle
- [ ] **Test on a real phone**: gyro direction, haptic strength, 60 fps on a 2021 mid-ranger
- [ ] Sealed booster-box opening with a box topper
- [ ] Replay best pulls from the binder

## 2. Collection core — mostly done
- [x] CSV set data, loaded at runtime (5 sets, 790 cards)
- [x] Set binders: pages of 9, silhouettes, drag to slot, page shimmer
- [x] Reverse-holo master set section
- [x] Pull summary screen with NEW badges and send to binder
- [ ] Themed (freeform) binders with theme bonuses
- [ ] Showcase cabinet
- [ ] Want list

## 3. Shop day
- [x] Placeholder pixel shop hub, distributor orders, lock up / day-end save, weekly rent
- [x] Customers walk in to the counter (placeholder sprites), six a day plus reputation
- [x] Selling singles and sealed product over the counter; buying bulk boxes
- [ ] Named regulars with story requests
- [ ] Glass counter and display cases (footfall and premium singles)

## 4. Trades and quests
- [ ] Split trade mat with a mood meter
- [x] Customer types from the brief (as buyers and sellers; trading comes with the mat)
- [ ] Quest corkboard: bulk bounties, rare swaps, build-a-binder, hunts

## 5. Content pipeline
- [x] Set CSV generator per game
- [x] Real-art hook: `art/<game>/<art_id>.png` (+ `_mask.png`)
- [ ] ComfyUI batch tool and review grid
- [ ] Depth maps for galaxy full-art parallax

## 6. Market and Act 1
- [x] Daily price drift capped at ±30%, trend arrows
- [ ] Headline events and the morning news board
- [ ] Uncle Ron's story to the first rent goal

## 7. Duel Night
- [ ] Arcana duel rules (CSV already carries cost, power, toughness, keywords)

## 8. Acts 2–3 and polish
- [ ] Remaining sets, PAWS Grading, Card Fair, audio pass

## Open questions from the brief
- Portrait or landscape: the build is portrait, as the brief leans that way for one-handed ripping.
- Pack pacing per day: you start with 3 packs of each set and £60; tune once the shop floor exists.
