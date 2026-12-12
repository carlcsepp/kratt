# Kratt - low-fi prototype

A low-fi prototype of the core gameplay loop of Kratt, made in Godot 4. Parts of it are still simple shapes and text, for testing how the loop plays rather than how the game looks.

## Playing

- A run is 5 days and then the ladder night. Day 1 is a quiet day: no pastor, and a long idle fuse that gets shorter every day after. From day 2 the pastor comes once a day.
- Every day opens with a short dawn: the moon sets, the sun comes up over the farm and the day's number shows. Before day 1 the view first comes down onto the farm out of the dark. A click, Space, Enter or Esc skips it.
- When the idle fuse runs out, the kratt smashes the work spot it is standing at (or the nearest one, if it can't). The spot stays dark until the next day.
- The tutorial explains each thing when it first comes up, not all at once. Day 1 opens with the kratt, the two ways to lose it (the burst in the top bar counts rampages, the eye is suspicion) and one card to play. After that, a short tip appears the first time something happens: the clock starts, the orders are full, the kratt learns a job, its fuse burns, a rampage, suspicion, bread, the pastor coming and asking for an answer. The game is paused while a tip is on screen and goes on after OK. The first night market has a short tour. The tutorial is on every time the game starts: "Skip tutorial" turns all of it off until the game is closed. Within one session each tip is shown once, and a tip that never came up waits for its moment in the next run.
- Hold Shift to run the day 3 times faster (not while the pastor is waiting for an answer).
- F11 switches between full screen and a window, anywhere in the game. It is saved in `user://settings.cfg`.
- Click the barn on the farmstead to go in and the barn door to go out, or use the tabs at the top. When you pick up a card whose work spot is on the other screen, the way there glows: the barn door or the barn, with a tag saying where it leads, and the tab. Hover either one with the card to switch screens.

## Look

The title screen is plain black and white, with the logo in `art/title/kratt_logo.png`. The night market, the ladder night, the end screen and the top part of the day screen use a folk-horror style: burnt parchment, sepia backdrops and the IM Fell English typeface. The art in `art/folk/` is generated, and the font is under the SIL Open Font License (`art/folk/IM_FELL_OFL.txt`). The shared look is in `ui/folk_theme.tres`. The dawn's pictures (`dawn_night.png`, `dawn_morning.png`, `moon.png`) are made from the ladder night's backdrop, and `ui/dawn.gdshader` turns one into the other.

The work spots, the barn interior, the props and the wooden buttons come from the hand-drawn asset pack, recoloured toward the same sepia palette, in `art/assets/`. The well and the forest edge are drawn in the pack's style (the trees are taken from the pack's style board). The night market's backdrop (`art/folk/night_market.png`) is generated in the folk style, with the pack's lanterns, barrels, crates and sack at the two booths; the old tavern picture is still in `art/assets/tavern_backdrop.png`. The top-bar icons (coin, bread, an eye for suspicion, a burst for rampages) are plain white SVGs in `art/icons/`, tinted to the text colour in the scenes, and the bread is turned 45 degrees there. The task cards and the kratt panel at the bottom keep the plain prototype look.
