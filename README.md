# Option Pins (World of Warcraft: Forever)

Turn any setting in the game's Options window into a one-click control on your screen.

Open Esc > Options. Every setting there now has two small tick boxes at the left of its
row. Tick one and that setting gets a quick control:

| Setting type | First box | Second box (blue) |
|---|---|---|
| On/off (checkbox) | a **floating button**: yellow name, green check when on, red X when off | a **minimap button**: round, initials in yellow, red X over it when off |
| Dropdown (Low / Medium / High...) | a **floating button** showing the setting and its current choice: click for the next, shift-click to go back | a **minimap button** showing the current choice, shortened: click for the next |
| Slider | a **floating slider**: its own small block you can put anywhere | a row in the **shared slider panel**, with your other sliders |

On a dropdown's minimap button the current choice is shortened to fit: short labels stay as
they are, several words become their initials ("High Definition" shows **HD**, "Standard
Definition" shows **SD**), and one long word shows its first letter. On/off minimap buttons
show the setting's initials with the red X while off.

**Character Models** (Options > Graphics) is the SD / HD switch: tick its blue box for a
minimap button that reads HD or SD and switches every character model on a click.

Rows that combine a checkbox with a slider or dropdown get a second pair of boxes at the
row's right edge for the slider or dropdown part. Hover any box to see what it does.

On a checkbox-plus-slider row such as **Max Foreground FPS**, the floating slider and the
panel row you get from the right-edge boxes carry the row's checkbox too:

    [x] Max Foreground FPS  [=====o=====]  200 FPS  (undo)

Untick it and the cap is off: the slider greys out and the value reads "Off", the way the
Options window greys its own slider. Undo puts back both the tick and the value. The left
boxes still give you a button or minimap button that only flips the checkbox.

So it's clear these boxes come from an add-on, each section's boxes hang off a yellow bracket:
**Option Pins** in the game's small label font, underlined, with a bar running down from the
underline to the bottom of the section and a short branch out to each row's boxes. Rows
without boxes are passed by. There's no box around it: no top, right or bottom edge. The
bracket follows the list as you scroll, and the right-edge pairs on combined rows get a short
bar of their own. `docs/bracket-mockup.png` shows the look.

Every slider, floating or in the panel, has an **undo** button that puts the setting back
where it was before you first moved the slider. Every control follows the game: change the
setting in Options and the control updates.

The hand-made controls from earlier versions are still here and plug into the same boxes:

- **Music** minimap button: a yellow note with a red X over it while music is off. It is what
  the Music row's minimap box in Options > Audio controls.
- **Brightness, Contrast and Gamma** rows in the shared slider panel. They are what those rows'
  panel boxes in Options > Graphics control.

Targets the live Forever client (interface `16001`, build 1.60.1). Everything was checked
against Blizzard's UI source for that build (the `forever` branch of `Gethe/wow-ui-source`,
commit for 1.60.1.70862, Nov 7 2026).

## Install

1. Copy the `Option_Pins` folder into
   `World of Warcraft\_forever_\Interface\AddOns\Option_Pins`
   (the folder must be named `Option_Pins`, the same as the `.toc` file). From the GitHub zip
   (`wow_pin-main.zip`), copy only the `Option_Pins` folder inside it.
2. Restart the game or `/reload`.

Option Pins used to be called Quick Toggle. If you have the old `QuickToggle` (or `Option_Pin`)
folder, delete it. The game keeps add-on settings per folder name, so to keep your buttons,
sliders and undo points, close the game and rename
`WTF\Account\<account>\SavedVariables\QuickToggle.lua` (or `Option_Pin.lua`) to
`Option_Pins.lua` before starting it again; Option Pins reads the old settings from it.
Otherwise everything starts fresh. Key bindings from the old version need setting again. If you had the old SD/HD
minimap button, it becomes the Character Models minimap button at the same spot.

## Use

| Action | What it does |
|---|---|
| Esc > Options, tick a box beside any setting | add a floating button, minimap button, floating slider or slider-panel row for it |
| Untick it | remove that control |
| Left-click a button | flip the setting, or go to the next choice for a dropdown |
| Shift-click a dropdown's button | go to the previous choice |
| Tick "Stack minimap buttons into one" (menu, Options > AddOns, or `/pins stack`) | fold all your Option Pins minimap buttons into one dot with three dots in it; click it to fan them out in an arc just outside the minimap ring, click again to fold them back; drag it around the ring like any other (`docs/stack-mockup.png` shows it) |
| Alt-click a minimap or floating button | remove it (the setting is left as it is); add it back from the menu or the Options window |
| Drag a slider, click along it, or roll the mouse wheel over it | change that setting |
| Click a slider's undo button | put the setting back where it was before you moved the slider |
| Click the minus / plus button on the slider panel's header | collapse the panel to just its header ("Sliders (3)"), or expand it to show every slider; remembered across reloads |
| Drag a button, block or the panel | move it (minimap buttons slide around the ring) |
| Right-click any control, or `/pins` | the menu: every control you've added, by kind, with a tick to show or hide each; lock; reset positions; allow settings that run Blizzard code; a button to open Options and add more |

Your pins and where you put them are shared by all characters on the account. To give each
character its own, tick **Separate layout for each character** in Options > AddOns > Option Pins.
Each character then starts from a copy of the shared layout, and what you change on one stays on
that one: pins, positions, and Option Pins's own switches. Untick it and everyone is back on the
shared layout; each character's own is kept for next time. The shared layout is saved in
`WTF\Account\<account>\SavedVariables\Option_Pins.lua`, a character's own in the
`SavedVariables` folder inside that character's folder. Undo points belong to the game setting,
so they are always shared.

Options > AddOns > Option Pins has the same main switches: show everything, lock, stack the
minimap buttons, **Fan spacing** and **Fan distance** sliders (20 to 80 px, default 34) for the
stacked dot's fan, and allow settings that run Blizzard code.

Chat commands:

| Command | What it does |
|---|---|
| `/pins` | open the menu |
| `/pins options` | open the Options window at Option Pins's page |
| `/pins music`, `/pins <key>` | flip a button's setting from chat; `/pins list` shows every key |
| `/pins music on\|off` | set it to a specific value |
| `/pins brightness 60`, `/pins gamma 1.2`, `/pins <slider key> <value>` | set a slider (undoable) |
| `/pins brightness undo`, `/pins <slider key> undo` | undo |
| `/pins <slider key> on\|off` | tick or untick the checkbox of a checkbox-plus-slider control (`/pins maxFPS@block off`) |
| `/pins enable <key>`, `/pins disable <key>` | show or hide one control |
| `/pins list` | every control, its kind, whether it is on, the current value and any undo point |
| `/pins show`, `/pins hide` | everything at once |
| `/pins stack on\|off` | stack the minimap buttons into one dot, or unstack them (`/pins stack` toggles) |
| `/pins fan <spacing> [distance]` | tune the fan: px between fanned dots (centre to centre) and px out from the ring, each 20 to 80; default 34 and 34. `/pins fan` shows the current numbers, `/pins fan reset` restores the defaults; the same two numbers are sliders on Options > AddOns > Option Pins |
| `/pins percharacter on\|off` | a separate layout for each character, or one shared by all (off by default) |
| `/pins collapse`, `/pins expand` | fold the shared slider panel down to its header, or open it again |
| `/pins lock`, `/pins unlock`, `/pins reset` | lock, unlock, or put everything back at its default spot |
| `/pins blizzard on\|off` | allow settings that run Blizzard code (see below) |
| `/pins sound on\|off`, `/pins announce on\|off` | the click sound and the chat line on each change |
| `/pins key <toggle> <KEY>` | bind a key, e.g. `/pins key music F11` |

Keys for controls added from Options are the setting's name in the game plus the kind, for
example `autoLootDefault@float` or `maxFPS@block`. Case doesn't matter.

## Which settings work, and why some are greyed out

About 300 settings in Forever's Options window are candidates for a pin:

- **About two thirds are console variables** (CVars). Option Pins changes them with `SetCVar`,
  the exact call Blizzard's own Options code makes for them (`CVarSettingMixin` in
  `Blizzard_Setting.lua`), so the result is identical. These work out of the box.
- **About a third are "proxy" settings** that apply by running Blizzard functions: graphics
  quality presets, action bars, nameplates, voice chat and others. When an addon runs that code,
  the game can later refuse protected actions with "Interface action blocked by an AddOn",
  usually in combat. So their boxes are greyed out until you tick **Allow settings that run
  Blizzard code** (right-click menu, Options > AddOns > Option Pins, or `/pins blizzard on`).
  Even then they are never changed in combat; the control says so and does nothing.
- **Character Models is the exception**: it is a proxy setting, but its Blizzard setter only
  calls `C_GameRules.SetSDHDToggleValue`, so Option Pins makes that call itself (the same one
  the Barbershop checkbox makes) and it works without the switch.
- **The Graphics Quality block** (Options > Graphics: Base Game Quality, Shadow Quality, Liquid
  Detail, Particle Density, SSAO, Depth Effects, Compute Effects, Texture Resolution, Spell
  Density, Projected Textures, View Distance and the rest, on both the Base and the Raid and
  Battleground tab) has boxes just left of each row's label. Blizzard builds that block as one
  element with its own tabs, so it gets no yellow bracket. Each row is a plain console variable
  (`graphicsShadowQuality`, `raidGraphicsShadowQuality`...) that Option Pins sets with `SetCVar`,
  so these work without the Blizzard-code switch. A dropdown's pin skips choices your machine
  doesn't support; pins for the Raid tab say "Raid" in their name. The Base Game Quality slider
  is a preset: moving its pin also moves every row to that level, as it does in Options.
- **Settings that only apply after a restart** (display mode, resolution, anything Blizzard
  marks `ClientRestart`, `GxRestart`, `UIReload` or `UpdateWindow`) have greyed boxes. A quick
  toggle can't apply them.
- Key bindings, color pickers and plain buttons in Options aren't settings with a value, so
  they get no boxes.

If the game ever refuses a change, the control says "the game did not accept the change" once
and snaps back to the real value.

## How the Options window boxes stay safe

Blizzard's UI add-on policy allows addons that add their own frames to Blizzard's interface
through the normal Lua API, which is all this does. The technical risk with touching Blizzard's
Options window is "taint": if addon code writes to Blizzard's own tables, Blizzard code that
later reads them can be blocked. Option Pins avoids that:

- Every Options row runs `SettingsListElementMixin.Init`. Option Pins attaches with
  `hooksecurefunc`, Blizzard's approved way to run code after one of its functions without
  tainting it.
- The boxes are Option Pins's own child frames. Nothing is stored on Blizzard's row frames or
  setting objects; the row-to-boxes map lives in Option Pins's own weak table.
- Setting objects are only read (name, type, current value, slider range, dropdown choices).
  CVar settings are written with `SetCVar`, not through Blizzard's setting object.
- The boxes sit above the row's invisible hover area so a click on a box never also clicks
  Blizzard's checkbox.
- The section brackets live on Option Pins's own overlay frames on top of the list. They read
  the list's visible rows and the current page's layout to know where sections start and end,
  and change nothing of Blizzard's.

## Adding a hand-made toggle

For a control with custom art, write a small file in `Option_Pins/Toggles/` (minimap button,
`OptionPins:Register{...}`) or `Option_Pins/Sliders/` (panel row, `OptionPins:RegisterSlider{...}`),
and list it in the `.toc`. `Toggles/Music.lua` and `Sliders/Display.lua` are the smallest
examples. `OptionPins:RegisterFloat{...}` and `OptionPins:RegisterBlock{...}` make floating
ones. To make a hand-made control the one an Options row's box drives, add its setting to the
`FEATURED` table at the top of `Options.lua`.

Files:

| File | What it holds |
|---|---|
| `Core.lua` | element registry, saved settings, minimap buttons, the menu, slash commands, events and polling |
| `Floating.lua` | floating buttons |
| `Sliders.lua` | the shared slider panel, floating slider blocks, undo |
| `Options.lua` | reading the Options window's settings, the boxes in each row, the "Blizzard code" switch, the Options > AddOns page |
| `Toggles/Music.lua`, `Sliders/Display.lua` | the hand-made controls |

**Character Models** uses `C_GameRules.IsSDHDToggleEnabled()`, `AccountHasSDEnabled()` and
`SetSDHDToggleValue(setToSD, Enum.SdToggleUsageLocationUI.OptionsMenu)`, the same calls
Blizzard's Options and Barbershop make (the `DIRECT` table in `Options.lua`). **Music** is the
`Sound_EnableMusic` CVar.
**Brightness, Contrast, Gamma** are the `Brightness`, `Contrast` (0 to 100) and `Gamma`
(0.3 to 2.8 in 0.1 steps) CVars behind Options > Graphics.

## Development

`tests/` holds a headless harness that stubs the client, including Blizzard's settings system:
categories with subcategories, row initializers, CVar-backed and proxy setting objects, commit
flags, `hooksecurefunc` and `SETTINGS_LOADED`. It drives the addon through every control kind,
the boxes on every row shape (on/off, inverted on/off, dropdown, proxy, restart-only, combined
checkbox and slider, whole and fractional sliders, non-setting rows, add-on rows, reused rows),
the hand-made controls those rows map to, shared undo points, combat refusal, the menu, slash
commands, key bindings, the Options > AddOns page, and a `/reload` that restores everything you
ticked. Run it with Lua 5.1, the game's Lua version:

```bash
python3 tests/run.py
```

It needs `lua5.1` on PATH or `pip install lupa`.

## Things to verify in game

- **Separate layout for each character.** Ticking or unticking it should change the pins at once, and
  the other switches on the Option Pins page should follow. If a switch there looks stale, reopen the page.
- **Graphics Quality pins.** A pin changes the setting at once (Options waits for Apply). If the
  Options window is open at the time, its own dropdown may keep showing the old choice until you
  reopen the page. The lists of choices are copied from Blizzard's 1.60.1 code; if a row offers
  different choices in game than its pin does, send a screenshot.
- **Box placement.** The boxes sit in the 37 px gutter Blizzard leaves left of each setting's
  label, and the second pair on combined rows at the row's right edge. The bracket sits just left
  of them, in the margin, with its label above the section's first row. If anything overlaps on your screen, send a screenshot.
- **Settings that apply differently from an addon.** A few CVar settings also have Blizzard
  code that runs only when changed from the Options window. Those change correctly from a quick
  toggle but may need a moment, or a zone change, to show. Tell me which ones and I'll look.
- **Character Models**: whether the model swap is instant. If the realm has the switch off, its
  boxes are greyed and the tooltip says so.
