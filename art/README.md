# Card art

Real card art goes here, one folder per game id from `data/games.json`:

```
art/pocket/bmn_012.png        the illustration for art id bmn_012
art/pocket/bmn_012_mask.png   optional subject mask (white subject on black)
```

Any card whose art file exists uses it; every other card keeps its procedural
placeholder. Art is cropped to fill the art window (or the whole card for full-art
and alt-art variants), so generate at roughly 440 x 320 for normal cards and
512 x 716 for full arts.
