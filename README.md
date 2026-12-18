# Planet Merge

Throw celestial bodies from an outer orbit into a black hole at the centre.
Everything falls toward the hole, which slowly turns and drags the pile around
with it. Two of the same kind merge into the next one up, from an Asteroid to a
Sun, and a new Sun collapses into a second black hole. Built in Godot 4 with GDScript for [pasqualetto.tech](https://pasqualetto.tech),
where it will live at `/games/planet-merge/`.

## Open it

1. Install **Godot 4.7.2 stable**, the standard build (not .NET: C# can't export to the web).
2. Open this folder in Godot. The first import takes a moment.
3. Press **F5**.

**Modes.** Pick Normal or Hard on the main menu; each keeps its own top 10.

**Controls.** Point (or press) where on the orbit to throw from, then drag along
the orbit: the farther you drag, the wider the body curves around the hole. The
dotted arc and ghost show where it will land. Release to throw. A tap or a drag
shorter than the tick on the power bar (`min_throw_power`) only moves the body:
nothing drops straight in. In **Hard** the body stays at the bottom of the orbit;
press anywhere near the orbit and drag along it to curve the throw. Keys: A/D or
Left/Right move around the orbit (Normal), W/S or Up/Down set the curve, Space
or Enter throws once the curve is strong enough, Esc or P pauses.

On phones and tablets the highscore name box is a real HTML input laid over the
game (`ui/html_text_input.gd`), because iPhones only open the keyboard for a
field focused inside the player's own tap.

The run ends when a settled body sticks out past the danger ring for 2 seconds.

**Art styles.** Two looks, switched live in Settings → Art style: **Nebula**
(soft lighting, atmosphere and clouds; the default) and **Pixel** (dithered
pixel art with pixel fonts). Every body, the black hole and the backdrop are
drawn by shaders in `art/shaders/`; each tier's colours and surface type live
in `data/planet_ladder.tres` (regenerate with `tools/make_ladder.gd`). Pixel
fonts are Pixelify Sans and Press Start 2P (SIL OFL, licences in `assets/fonts/`).

**Sound.** Each art style has its own sound set and music loop in
`assets/audio/<style>/`, and the game plays the set that matches the current
style. Landing sounds drop lower and merge notes climb a pentatonic scale as the
tiers grow (one file per tier), so a merge chain plays a short tune. Every sound is
synthesised from a recipe in `tools/sound_board.html` (open it in a browser to
listen), so there are no third-party samples. To change one, edit its recipe or
the picks in `tools/render_sounds.js`, then run
`node tools/render_sounds.js /tmp/wav` (needs Playwright) and convert to OGG with
ffmpeg as described at the top of that script.

**Languages.** EN-US and PT-BR from `i18n/translations.csv`. The game opens in
the language picked on the portfolio (localStorage `lang`), and a change made on
the site later still wins over the one saved in the game. Switching in the game
writes it back, so "Back to site" lands in the same language.

**Online leaderboard.** Highscores has a **This device / Online** switch when
the game knows an API address (Project Settings `planet_merge/leaderboard/api_url`,
filled at build time from the repository variable `LEADERBOARD_API_URL`). The
online board is a worldwide top 50 per mode; a score that could make it is sent
when the player saves their name, and the local top 10 keeps working offline.
The server side (API Gateway, one Lambda, DynamoDB) is in `backend/`, with
unit tests; setting it up in AWS is described step by step in
[docs/online-leaderboard-setup.md](docs/online-leaderboard-setup.md).

**Performance mode.** On by default for visitors who prefer reduced motion. It
draws at 720x1280 and scales up instead of at the screen's full resolution,
bakes the whole backdrop into one texture, freezes animated surfaces and drops
clouds, glow and merge particles. In both modes the nebula haze is rendered once
and only the stars are drawn live.

**Version.** `application/config/version` in `project.godot` (1.1). It shows
in the main menu's bottom-right corner; tapping it opens the "What's new"
notes (`ui/version_notes.gd`, text in `i18n/translations.csv`), which also
pop up once per new version.

**Debug tools.** Hidden: tap the black hole or the title art on the main menu
5 times in a row (nothing shows; 5 more taps hide them again). Then press
**F3** in a run or tap **DBG** in the HUD. Pick a tier to hold (every throw uses it), spawn one at the
centre, clear the pile, end the run (to try the game over screen), and tune
gravity, flight/settled drag, hole spin, max throw speed and the minimum throw
live. Values persist in `user://tuning.cfg`; **Copy values** puts
them on the clipboard so good settings can be made the defaults in
`autoload/tuning.gd`.

For a browser test, install the export templates (Editor → Manage Export Templates)
and use **Run in Browser** at the top right.

## Layout

| Folder | What's in it |
| --- | --- |
| `art/` | Art autoload (style switch), body/black hole views and shaders |
| `autoload/` | Settings, Highscores, Leaderboard (online board), Audio, Router, SiteBridge, Tuning |
| `backend/` | The online leaderboard's AWS SAM template, Lambda and its tests |
| `docs/` | Setup guides (online leaderboard on AWS) |
| `data/` | `planet_ladder.tres` (the 11 tiers: radius, points, drop chance, colour) and `ui_theme.tres` |
| `game/` | The play screen and one folder per scene (arena, thrower, planet, danger ring, HUD, pause, game over, effects) |
| `i18n/` | `translations.csv` with every visible word in EN-US and PT-BR |
| `tests/` | Headless gameplay checks, run in CI |
| `assets/` | Fonts and the rendered sound sets (`audio/nebula`, `audio/pixel`) |
| `tools/` | Scripts that regenerate the input map, tier ladder and theme; the sound board and its renderer |

Tune the game in the Inspector on `data/planet_ladder.tres`; the code reads everything from there.

## Tests

```sh
godot --headless --path . res://tests/test_game.tscn
```

It checks that twins merge exactly once, that a crowded pile never loses or
duplicates a body, that a Sun (or two) makes a black hole, that the trajectory preview
lands where the real throw does, that even a full-power throw falls in, and that
the danger ring ends the run only after its countdown.

**Balance runs.** `godot --headless --fixed-fps 60 --path . res://tests/sim_runs.tscn -- runs=12`
plays whole runs with two bots at a person's throwing pace and prints a CSV
(throws, seconds, score, biggest tier, black holes). Use it after changing the
ladder or physics.

## Build and deploy

`.github/workflows/build.yml` imports the project, runs the tests and exports the
single-threaded web build on every push and pull request. The build is attached
to each run as an artifact. The export goes to `build/web/`, which is never committed.

**GitHub Pages:** with Settings → Pages → Source set to *GitHub Actions*, each
push to `main` publishes the game to pasqualetto.tech/planet-merge/. To redeploy
without a change, use Actions → Build web → Run workflow on `main`.

The AWS deploy (game S3 bucket behind the portfolio's CloudFront, game CSP,
OIDC role) comes with the launch milestone.
