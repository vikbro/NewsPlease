# NewsPlease – Godot 4.7.2 port

A port of the Python/pygame NewsPlease prototype, inspired by *Papers, Please* and *The Republia Times*.
You are the editor of **THE DAILY TRUTH**: stories arrive in envelopes, you choose how big to print each one, and you fit them onto a **Dredge-style grid canvas**. Size changes the impact, and the impact shapes loyalty, money and readership, which decides which branch of the story you end up on.

## Run it

1. Open `godot/project.godot` in Godot **4.7.2**.
2. Press **F5** (main scene: `scenes/main/main.tscn`).

Controls: **left click** chooses a size and places or picks up a story. **Right click** or **R** rotates a Medium story. **Esc** puts the held story back in the tray, or opens the menu when your hand is empty.

## Core loop

| Step | What happens |
|---|---|
| Briefing | Ministry orders for the day (e.g. “Get loyalty above 10”), plus your current equipment |
| Desk | Envelopes and memos arrive over time. Choose S / M / L on an envelope, then place it on the page |
| Memos | APPROVE or REJECT Ministry offers (meters, clock, break, bigger sizes, colour, bigger paper) |
| Send to print | Or the shift ends (`work_hours` × 10 s). The page is scored |
| Report | Shows each story’s size, multiplier and headline, plus blank-space penalty and Ministry costs |
| Branch | The day tree from `dayTree.py` picks the next day, ending at END1–END4 |

### The grid canvas: why size matters

These are the agreed design choices (all numbers are constants in `scripts/core/layout_scorer.gd`):

- **Sizes:** S = 1×1, M = 2×1 (rotatable), L = 2×2. M and L must be unlocked through Ministry memos.
- **Size multiplier:** S ×1.0, M ×1.6, L ×2.5. Bigger is stronger, but each cell is worth less. **Negative values grow too**, so a huge "GOLDSTEIN WAS RIGHT!" costs a lot of loyalty.
- **Headline:** the biggest story gets an extra ×1.5. If sizes tie, the story highest on the page wins (“above the fold”).
- **Blank space:** every 2 empty cells cost 1 readership.
- **Day modifiers:** `size_matters` raises the multipliers to M ×2.2 and L ×3.5. `encourage_<topic>` adds +2 to each stat of that topic.
- **Colour print** (upgrade): Large stories get ×1.5 readership.
- **Bigger paper** (upgrade): the page grows by +1 column and +1 row. Cells shrink to fit.

## Project layout (type-based, Best Practices Ch. 3)

```
godot/
  assets/        raw art & fonts – EVERY placeholder has "_PH" in its file name
  data/          news.json, decisions.json, days.json, notes.json  (all game content)
  scenes/        main/, ui/, desk/, tests/   (.tscn)
  scripts/
    autoload/    event_bus.gd, persistence_manager.gd   (services only)
    data/        NewsData, DecisionData, DayData, NoteData   (Resources)
    core/        PlayerState, GridModel, LayoutScorer, DayController, ContentDB, Effects ...  (pure logic)
    ui/          screens & widgets (presentation)
    main/        main.gd – the gameplay context / screen router
    tests/       run_tests.gd (unit), playtest_driver.gd (automated play + screenshots)
```

## Best practices used (from *Godot 4 Best Practices*)

| Practice | Book reference | Where |
|---|---|---|
| Type-based folders, snake_case files, PascalCase class_name matching the file | Ch. 3 “Naming conventions for teams”, “Project folder organization” | whole project |
| Load and free scenes dynamically to avoid Scene Tree bloat | Ch. 3 “Strategies to prevent bloat” | `main.gd` keeps only one screen alive |
| Instancing for reuse | Ch. 3 “Rule number 2” | envelope_card, memo_card, article_piece, news_grid |
| Custom Resources for data | Ch. 4 “Using Resources for data” | `scripts/data/*` |
| Autoloads as services, not state (avoid the God Object) | Ch. 5 “Avoiding Global State pitfalls” | only EventBus + PersistenceManager are global |
| Dependency injection | Ch. 5 / Ch. 12 | `Desk.setup(player, content)`, `DayController.new(player, content)` |
| Static functions for stateless logic | Ch. 5 “The stateless alternative” | `LayoutScorer`, `ArticleSize`, `Effects` |
| Call Down, Signal Up, Event Out + typed Event Bus | Ch. 6 | screens emit signals; `EventBus.toast_requested` etc. |
| Static typing everywhere | Ch. 6 / Ch. 12 | all scripts |
| External JSON + Zero-Trust validation | Ch. 11 “Externalizing data with JSON” | `ContentDB`, `PlayerState.from_dict` |
| Pure Data / Domain / Presentation layers, plus a Persistence Manager | Ch. 12 “Structuring Gameplay Logic” | PlayerState / DayController / ui/*, PersistenceManager |

## Placeholder (PH) convention

- **Files:** every placeholder art or font file has `_PH` in its name. To list them: `find godot/assets -name "*_PH*"`.
- **Nodes:** every node that shows placeholder art is named `*_PH` (e.g. `Background_PH`, `Envelope_PH`, `TopicIcon_PH`) and is in the **`placeholder_art`** group. Select the group in the editor to find them all.
- **Corner stamp:** the art has a magenta “PH” corner stamp, so placeholders stand out in-game.
- **Regenerating:** `python3 tools/make_ph_assets.py` rebuilds the placeholder art.
- **Font:** `assets/fonts/serif_712_PH.ttf` is the 7:12 Serif font from the Python game (CC BY-SA 3.0, license file next to it).

## Tests

```bash
# Domain unit tests (44 checks)
godot --headless --path godot -s res://scripts/tests/run_tests.gd
# Full automated playthrough with real mouse input + screenshots (needs a display)
godot --path godot res://scenes/tests/playtest.tscn
```

## Changes from the Python version

- Fixed `has_changed_regime`, which set the rebellion flag instead of its own.
- Content now lives in JSON files, not in Python functions. Conditions, modifiers and effects are referenced by id.
- Memos can be offered only once per playthrough. This was already the Python behaviour, but it is now saved too.
- `STORY` decisions and the empty `LEASURE` / `WAR` / `SPORT` topics are not ported, because they were unfinished in Python.
