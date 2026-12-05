# Planet Merge

Drop celestial bodies into a containment field. Two of the same kind merge into
the next one up, from an Asteroid to a Sun, and two Suns collapse into a black
hole. Built in Godot 4 with GDScript for [pasqualetto.tech](https://pasqualetto.tech),
where it will live at `/games/planet-merge/`.

## Open it

1. Install **Godot 4.7.2 stable**, the standard build (not .NET: C# can't export to the web).
2. Open this folder in Godot. The first import takes a moment.
3. Press **F5**. Drop with the mouse, touch, Space or Enter; move with A/D or the arrows; pause with Esc or P.

For a browser test, install the export templates (Editor → Manage Export Templates)
and use **Run in Browser** at the top right.

## Layout

| Folder | What's in it |
| --- | --- |
| `autoload/` | Settings, Highscores, Audio, Router, SiteBridge |
| `data/` | `planet_ladder.tres` (the 11 tiers: radius, points, drop chance, colour) and `ui_theme.tres` |
| `game/` | The play screen and one folder per scene (planet, field, dropper, danger line, HUD, pause, game over, effects) |
| `i18n/` | `translations.csv` with every visible word in EN-US and PT-BR |
| `tests/` | Headless gameplay checks, run in CI |
| `tools/` | Scripts that regenerate the input map, tier ladder and theme |

Tune the game in the Inspector on `data/planet_ladder.tres`; the code reads everything from there.

## Tests

```sh
godot --headless --path . res://tests/test_game.tscn
```

It checks that twins merge exactly once, that a crowded pile never loses or
duplicates a body, that two Suns make a black hole, and that the danger line
ends the run only after its countdown.

## Build and deploy

`.github/workflows/build.yml` imports the project, runs the tests and exports the
single-threaded web build on every push and pull request. The build is attached
to each run as an artifact. The export goes to `build/web/`, which is never committed.

**Preview on GitHub Pages (optional):** set Settings → Pages → Source to
*GitHub Actions*, then add a repository variable `PAGES_PREVIEW` = `true`.
Each push to `main` then publishes a playable copy.

The AWS deploy (game S3 bucket behind the portfolio's CloudFront, game CSP,
OIDC role) comes with the launch milestone.
