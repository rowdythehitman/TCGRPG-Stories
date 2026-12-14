#!/usr/bin/env python3
"""Generate placeholder set CSVs for TCGRPG Stories.

Each parody TCG has its own name generator built from game-specific word
lists. The output is deterministic (seeded per set), so re-running it gives
the same cards. The CSVs are meant to be hand-edited afterwards for jokes:
once a set has been edited by hand, stop regenerating it (pass --only to
regenerate a single set).

Usage:
    python3 tools/generate_sets.py            # regenerate every set listed below
    python3 tools/generate_sets.py --only pocket_base

Set structure (per the design brief):
    80 common, 40 uncommon, 20 rare, 8 holo, 4 ultra (full art),
    2 secret (alt art), 4 promo  -> 158 cards
"""
from __future__ import annotations

import argparse
import csv
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "sets"

COLUMNS = [
    "id", "number", "name", "game", "set", "rarity", "variant", "art_id",
    "card_type", "cost", "power", "toughness", "keywords", "stat",
    "rules", "flavour", "desirability", "tags",
]

LAYOUT = [
    ("common", 80), ("uncommon", 40), ("rare", 20), ("holo", 8),
    ("ultra", 4), ("secret", 2), ("promo", 4),
]

THEME_TAGS = ["dragon", "cat", "goblin", "tea", "bird", "fish", "plant", "robot", "ghost", "frog", "knight", "wizard"]


# --------------------------------------------------------------------------
# Arcana the Collecting
# --------------------------------------------------------------------------
ARCANA = {
    "first": ["Goblin", "Elder", "Arcane", "Solemn", "Dawnbound", "Petty", "Sworn", "Ancient",
              "Overdue", "Grim", "Hallowed", "Notarised", "Pious", "Ember", "Frostbitten",
              "Wandering", "Bureaucratic", "Radiant", "Somewhat", "Thrice-Filed"],
    "second": ["Accountant", "Archivist", "Paladin", "Wyrm", "Notary", "Lich", "Clerk", "Pikeman",
               "Auditor", "Oracle", "Drake", "Tax Collector", "Squire", "Seer", "Golem", "Griffin",
               "Middle Manager", "Hedge Wizard", "Familiar", "Dragon"],
    "spells": ["Form 27-B", "Sudden Audit", "Fireball (Small)", "Counterspell, Probably", "Mass Paperwork",
               "Dawn Breaks", "Unreasonable Delay", "Wrath of the Ombudsman", "Lightning Memo",
               "Polite Refusal", "Healing Light", "Sundering Stamp"],
    "relics": ["Ledger of Ages", "Quill of Endless Ink", "Crown of Dawn", "Rubber Stamp of Power",
               "Lantern of the Night Shift", "Filing Cabinet of Holding", "Amulet of Mild Warding"],
    "types": ["Goblin Clerk", "Human Knight", "Elf Wizard", "Dragon", "Spirit", "Golem", "Bird", "Cat Familiar"],
    "keywords": ["Flying", "Guard", "Haste", "Double Strike", "Lifelink"],
    "clauses": [
        "When {name} enters the battlefield, if it is your second main phase and an opponent controls more relics than you, you may file a complaint.",
        "If you do, each player who has not filed their own complaint this turn loses 1 life, unless that player controls a Goblin, in which case they gain 1 life instead.",
        "This ability can't be activated during an opponent's turn, a full moon, or any bank holiday.",
        "At the beginning of your upkeep, look at the top card of your library. You may put it on the bottom of your library, or back on top in triplicate.",
        "{name} can't block creatures with power greater than its own unless you pay 1 mana and apologise.",
        "Whenever another creature you control dies, put a paperwork counter on {name}. When it has seven or more paperwork counters, nothing happens, but it feels good.",
        "Activate only as a sorcery, and only if you have read this card in full.",
        "Creatures your opponents control with Flying lose Flying until end of turn, then regain it, then lose it again.",
        "Draw a card, then discard a card, then draw that card again if it was this card.",
        "Prevent the next 1 damage that would be dealt to you this turn. Then prevent the paperwork.",
    ],
    "flavour": [
        "\"The dawn rises for all. Please take a ticket.\"",
        "It took three wizards and a notary to cast.",
        "Ancient, powerful, and running eleven minutes late.",
        "\"Have you tried filing it under 'Doom'?\"",
        "The goblins unionised in the Second Age. Nobody has been fired since.",
        "Legend says the rules text was once even longer.",
        "\"By the light of the dawn, I claim this parking space.\"",
        "Every scroll in the library is a receipt.",
    ],
}

# --------------------------------------------------------------------------
# No-Gi-Oh!
# --------------------------------------------------------------------------
NOGI = {
    "first": ["Blue Belt", "Berimbolo", "Armbar", "Kimura", "Triangle", "Guard-Pulling", "Heel Hook",
              "Rear-Naked", "Full Mount", "Leg Lock", "Sweeping", "Toreando", "Half-Guard", "Rubber Guard",
              "Scramble", "Takedown", "Lapel", "Omoplata", "Double Leg", "Purple Belt"],
    "second": ["Dragon", "Warrior", "Magician", "Golem", "Sensei", "Kraken", "Beast", "Knight", "Wyvern",
               "Titan", "Ninja", "Gorilla", "Serpent", "Samurai", "Mantis", "Bear"],
    "suffix": ["", "", "", " of the Mat", " MAX", " Ultimate", " of the Open Guard", ""],
    "effects": [
        "Once per roll: you may PULL GUARD. Your opponent must now play on their knees.",
        "When this card is tapped out, both players reset to standing and touch hands.",
        "FLIP: Inflict a pun on your opponent. They may not tap until they groan.",
        "Cannot be destroyed by battle, only by a referee's decision.",
        "If this card scores an advantage point, draw 1 card. If it scores two, draw 2 and stretch.",
        "This card's ATK doubles while your opponent is stalling in closed guard.",
        "When summoned: SHRIMP to any open zone on your side of the mat.",
        "Your opponent cannot activate effects while this card is in a scramble.",
    ],
    "flavour": [
        "\"{shout}!!\" it yells, entering the mat.",
        "\"{shout}!!\" it yells again, for no reason.",
        "\"{shout}!!\" it yells, mid-roll.",
        "Ten years on the mat. Still a blue belt. Still yelling.",
        "\"It's not a stall, it's a STRATEGY!\"",
        "It tapped the Dragon. The Dragon tapped back.",
    ],
}

# --------------------------------------------------------------------------
# Pocket Moans
# --------------------------------------------------------------------------
POCKET = {
    "first": ["Grum", "Sulk", "Mope", "Huff", "Pout", "Grizz", "Whin", "Glum", "Snitt", "Crank",
              "Fuss", "Bah", "Meh", "Tut", "Sigh", "Groan", "Scowl", "Bleh", "Hmph", "Drear"],
    "second": ["achu", "asaur", "mander", "tle", "ling", "pup", "ditto", "eon", "bat", "puff",
               "mite", "owl", "chomp", "bun", "quil", "sprout", "toad", "fin", "kit", "moth"],
    "types": ["Damp", "Grass (Overgrown)", "Sparky", "Sulk", "Psychic (Smug)", "Rock (Stubborn)", "Fire (Mild)", "Colourless"],
    "attacks": ["Disgruntled Tackle", "Passive Aggression", "Loud Sigh", "Withering Look", "Complain to Management",
                "Refuse to Evolve", "Eye Roll", "Grumble", "Sulky Splash", "Huffy Headbutt", "Moan Beam", "Tantrum"],
    "effects": ["", "Flip a coin. If heads, your opponent feels bad about it.",
                "This Moan is now Asleep, which is what it wanted all along.",
                "Discard an Energy card. It didn't want to be here either.",
                "Your opponent's Active Moan is now Confused about why it bothered."],
    "flavour": [
        "\"It's too early for this.\"", "\"Nobody asked me if I wanted to be caught.\"",
        "\"The ball is cramped and smells of feet.\"", "\"I evolve when I'm READY, thank you.\"",
        "\"Why is it always raining in the tall grass?\"", "\"I didn't choose to be the starter.\"",
        "\"Fine. I'll battle. But I won't enjoy it.\"", "\"Every Moan-Centre nurse looks the same. It's unsettling.\"",
        "\"Seven badges and not one thank-you.\"", "\"You named me after a FOOD?\"",
        "\"The pokédex entry is wrong. I'm much grumpier than that.\"", "\"Can we go home now?\"",
    ],
}

# --------------------------------------------------------------------------
# One Peace
# --------------------------------------------------------------------------
ONEPEACE = {
    "first": ["Captain", "First Mate", "Cabin Boy", "Navigator", "Cook", "Admiral", "Quartermaster",
              "Lookout", "Bosun", "Ship's Cat", "Commodore", "Deckhand", "Stowaway", "Sea Auntie"],
    "second": ["Earl Grey", "Biscuit", "Darjeeling", "Crumpet", "Scone", "Chamomile", "Rooibos", "Lapsang",
               "Custard", "Teacake", "Bourbon", "Hobnob", "Jammy", "Oolong", "Assam", "Kipper"],
    "items": ["The Steady Kettle", "The Lukewarm Dawn", "Treaty of the Teapot", "Second Helping",
              "Biscuit Barrel of Plenty", "Sugar Lump Cannon", "The Polite Jolly Roger", "Doily of Truce"],
    "effects": [
        "[On Play] Offer your opponent a biscuit. If they accept, neither player may attack this turn.",
        "[Activate: Main] Put the kettle on. Draw 1 card when it boils (at the start of your next turn).",
        "[When Attacking] Cancel the attack and apologise. Gain 1 DON!! for being so reasonable.",
        "[Blocker] Instead of blocking, pour your opponent a cup. They must rest a character to drink it.",
        "[On K.O.] Leave a strongly worded note. Your opponent trashes 1 card from hand, out of guilt.",
        "[Your Turn] All your characters get +1000 power while sipping.",
    ],
    "flavour": [
        "\"We sail at dawn. After elevenses.\"", "No treasure is worth spilling the tea.",
        "\"The One Peace is real... it's a really nice sit down.\"", "\"Milk first? On MY ship?\"",
        "The fiercest crew on the Calm Waters. Fiercely polite.", "\"Biscuits at the ready, lads!\"",
    ],
}

# --------------------------------------------------------------------------
# Flesh and Bud
# --------------------------------------------------------------------------
FLESHBUD = {
    "first": ["Thornlord", "Mulchborn", "Blight", "Compost", "Root", "Bramble", "Weed", "Hedge", "Slug",
              "Trowel", "Pruning", "Greenfly", "Bindweed", "Nettle", "Manure", "Frost"],
    "second": ["Reaper", "Warden", "Harbinger", "Knight", "Witch", "Butcher", "Champion", "Revenant",
               "Duchess", "Executioner", "Seer", "Brute"],
    "place": ["the Allotment", "the Greenhouse", "the Compost Heap", "the Rose Bed", "the Shed",
              "the Potting Bench", "the Raised Bed", "the Cold Frame", "the Herbaceous Border"],
    "classes": ["Guardian", "Brute", "Runeblade", "Ranger", "Warrior", "Wizard", "Generic"],
    "effects": [
        "Go again. When this attacks, prune target hedge. It will grow back stronger, as is the way of all things.",
        "If this hits, your opponent's next card costs 1 more. The weeds always return.",
        "Dominate. All shall kneel before the marrow of champions.",
        "Blood Debt (Water your plants at the start of your turn or lose 1 life.)",
        "When this is defended by a card with 3 or more defence, repot it.",
        "Banish the top card of your graveyard. Compost is just death with ambition.",
    ],
    "flavour": [
        "\"The soil hungers. Also it needs more nitrogen.\"", "In the grim darkness of the allotment, there are only slugs.",
        "\"I have seen the end of all things. It was a hosepipe ban.\"", "Blood for the Blood God. Bone meal for the roses.",
        "Every thorn a promise. Every promise a hanging basket.", "\"Kneel, and deadhead.\"",
    ],
}


def tag_for(rng: random.Random, name: str, game: str) -> str:
    tags = []
    lowered = name.lower()
    for t in THEME_TAGS:
        if t in lowered:
            tags.append(t)
    if game == "onepeace":
        tags.append("tea")
    if game == "pocket" and rng.random() < 0.2:
        tags.append("cat")
    if rng.random() < 0.3:
        tags.append(rng.choice(THEME_TAGS))
    tags.append("artist_" + rng.choice(["ana", "bo", "cy", "dee", "eli", "fen"]))
    return "|".join(dict.fromkeys(tags))


def unique_name(rng: random.Random, used: set, make) -> str:
    for _ in range(200):
        n = make()
        if n not in used:
            used.add(n)
            return n
    n = make() + " II"
    used.add(n)
    return n


def make_card(game: str, rng: random.Random, used: set, rarity: str) -> dict:
    """Return a dict of name/card_type/stats/rules/flavour for one card."""
    big = rarity in ("rare", "holo", "ultra", "secret", "promo")
    if game == "arcana":
        roll = rng.random()
        if roll < 0.7 or big:
            name = unique_name(rng, used, lambda: f"{rng.choice(ARCANA['first'])} {rng.choice(ARCANA['second'])}")
            cost = rng.randint(1, 6)
            power = max(0, cost + rng.randint(-1, 2))
            tough = max(1, cost + rng.randint(-1, 1))
            kws = rng.sample(ARCANA["keywords"], k=rng.choice([0, 1, 1, 2]))
            n_clauses = rng.randint(2, 4) if big else rng.randint(1, 3)
            rules = " ".join(rng.sample(ARCANA["clauses"], k=n_clauses)).replace("{name}", name)
            if kws:
                rules = ", ".join(kws) + ". " + rules
            return dict(name=name, card_type="Creature — " + rng.choice(ARCANA["types"]), cost=cost,
                        power=power, toughness=tough, keywords="|".join(kws), stat=f"{power}/{tough}",
                        rules=rules, flavour=rng.choice(ARCANA["flavour"]))
        elif roll < 0.88:
            name = unique_name(rng, used, lambda: rng.choice(ARCANA["spells"]) + rng.choice(["", "", " Again", " II"]))
            cost = rng.randint(1, 5)
            rules = " ".join(rng.sample(ARCANA["clauses"], k=rng.randint(1, 3))).replace("{name}", name)
            return dict(name=name, card_type="Spell", cost=cost, power="", toughness="", keywords="",
                        stat="", rules=f"Deal {rng.randint(1, 4)} damage to any target. " + rules,
                        flavour=rng.choice(ARCANA["flavour"]))
        else:
            name = unique_name(rng, used, lambda: rng.choice(ARCANA["relics"]) + rng.choice(["", "", " (Used)"]))
            cost = rng.randint(1, 4)
            rules = " ".join(rng.sample(ARCANA["clauses"], k=rng.randint(1, 2))).replace("{name}", name)
            return dict(name=name, card_type="Relic", cost=cost, power="", toughness="", keywords="",
                        stat="", rules=rules, flavour=rng.choice(ARCANA["flavour"]))

    if game == "nogi":
        name = unique_name(rng, used, lambda: f"{rng.choice(NOGI['first'])} {rng.choice(NOGI['second'])}{rng.choice(NOGI['suffix'])}")
        level = rng.randint(2, 8) + (2 if big else 0)
        atk = level * 300 + rng.randint(-2, 3) * 100
        dfn = level * 250 + rng.randint(-2, 3) * 100
        flav = rng.choice(NOGI["flavour"]).replace("{shout}", name.upper())
        return dict(name=name, card_type=rng.choice(["Effect Monster", "Normal Monster", "Grapple Monster"]),
                    cost=level, power=atk, toughness=dfn, keywords="", stat=f"LV {level}  ATK {atk} / DEF {dfn}",
                    rules=rng.choice(NOGI["effects"]), flavour=flav)

    if game == "pocket":
        name = unique_name(rng, used, lambda: rng.choice(POCKET["first"]) + rng.choice(POCKET["second"]))
        hp = rng.randint(4, 12) * 10 + (40 if big else 0)
        attacks = rng.sample(POCKET["attacks"], k=2 if big else rng.choice([1, 2]))
        lines = []
        for a in attacks:
            dmg = rng.randint(1, 9) * 10 + (30 if big else 0)
            eff = rng.choice(POCKET["effects"])
            lines.append(f"{a} {dmg}. {eff}".strip())
        return dict(name=name, card_type=rng.choice(POCKET["types"]) + " Moan", cost="", power=hp,
                    toughness="", keywords="", stat=f"HP {hp}", rules="  ".join(lines),
                    flavour=rng.choice(POCKET["flavour"]))

    if game == "onepeace":
        if rng.random() < 0.8 or big:
            name = unique_name(rng, used, lambda: f"{rng.choice(ONEPEACE['first'])} {rng.choice(ONEPEACE['second'])}")
            ctype = "Character — Tea Pirate"
        else:
            name = unique_name(rng, used, lambda: rng.choice(ONEPEACE["items"]) + rng.choice(["", "", " (Refill)"]))
            ctype = "Event"
        cost = rng.randint(1, 8)
        power = cost * 1000 + rng.randint(-1, 2) * 1000
        return dict(name=name, card_type=ctype, cost=cost, power=power, toughness="", keywords="",
                    stat=f"Cost {cost}  Power {power}", rules=rng.choice(ONEPEACE["effects"]),
                    flavour=rng.choice(ONEPEACE["flavour"]))

    if game == "fleshbud":
        name = unique_name(rng, used, lambda: f"{rng.choice(FLESHBUD['first'])} {rng.choice(FLESHBUD['second'])}"
                           + (f" of {rng.choice(FLESHBUD['place'])}" if rng.random() < 0.45 else ""))
        pitch = rng.randint(1, 3)
        power = rng.randint(2, 7) + (1 if big else 0)
        dfn = rng.randint(1, 3)
        return dict(name=name, card_type=rng.choice(FLESHBUD["classes"]) + " Action — Attack", cost=pitch,
                    power=power, toughness=dfn, keywords="", stat=f"Pitch {pitch}  Power {power}  Def {dfn}",
                    rules=rng.choice(FLESHBUD["effects"]), flavour=rng.choice(FLESHBUD["flavour"]))

    raise ValueError(game)


def generate_set(game: str, set_id: str, code: str, seed: int) -> list[dict]:
    rng = random.Random(seed)
    used: set[str] = set()
    rows: list[dict] = []
    number = 0
    art = 0
    holo_rows: list[dict] = []
    for rarity, count in LAYOUT:
        for i in range(count):
            if rarity == "promo":
                card_id = f"{code}-P{i + 1:02d}"
                num_str = f"P{i + 1:02d}"
            else:
                number += 1
                card_id = f"{code}-{number:03d}"
                num_str = str(number)
            variant = "normal"
            if rarity in ("ultra", "secret") and holo_rows:
                # Art reuse is deliberate: full-art and alt-art versions of holo rares.
                base = holo_rows[i % len(holo_rows)] if rarity == "ultra" else holo_rows[-(i + 1)]
                info = {k: base[k] for k in ("name", "card_type", "cost", "power", "toughness", "keywords", "stat", "rules", "flavour")}
                art_id = base["art_id"]
                variant = "full_art" if rarity == "ultra" else "alt_art"
                tags = base["tags"]
            else:
                info = make_card(game, rng, used, rarity)
                art += 1
                art_id = f"{code.lower()}_{art:03d}"
                tags = tag_for(rng, info["name"], game)
                if rarity == "promo":
                    variant = "promo"
            desir = {
                "common": rng.uniform(0.6, 1.3), "uncommon": rng.uniform(0.7, 1.4), "rare": rng.uniform(0.7, 1.6),
                "holo": rng.uniform(0.8, 1.8), "ultra": rng.uniform(0.9, 2.0), "secret": rng.uniform(1.0, 2.0),
                "promo": rng.uniform(0.8, 1.6),
            }[rarity]
            row = dict(id=card_id, number=num_str, game=game, set=set_id, rarity=rarity, variant=variant,
                       art_id=art_id, desirability=f"{desir:.2f}", tags=tags, **info)
            rows.append(row)
            if rarity == "holo":
                holo_rows.append(row)
    return rows


SETS = [
    # game, set id, code, seed
    ("arcana", "arcana_dawn", "DOA", 1001),
    ("nogi", "nogi_blue", "LOB", 2001),
    ("pocket", "pocket_base", "BMN", 3001),
    ("onepeace", "onepeace_calm", "CWT", 4001),
    ("fleshbud", "fleshbud_thorns", "TOR", 5001),
]


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--only", help="regenerate only this set id")
    args = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    for game, set_id, code, seed in SETS:
        if args.only and args.only != set_id:
            continue
        rows = generate_set(game, set_id, code, seed)
        path = OUT / f"{set_id}.csv"
        with path.open("w", newline="", encoding="utf-8") as f:
            w = csv.DictWriter(f, fieldnames=COLUMNS, lineterminator="\n")
            w.writeheader()
            for r in rows:
                w.writerow({k: r.get(k, "") for k in COLUMNS})
        # Godot imports .csv files as translations by default; keep them as plain data files.
        path.with_suffix(".csv.import").write_text('[remap]\n\nimporter="keep"\n', encoding="utf-8")
        print(f"wrote {path.relative_to(ROOT)} ({len(rows)} cards)")


if __name__ == "__main__":
    main()
