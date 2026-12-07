# Kratt - low-fi prototype

A low-fi prototype of the core gameplay loop of Kratt, made in Godot 4. Parts of it are still simple shapes and text, for testing how the loop plays rather than how the game looks.

## Playing

- A run is 5 days and then the ladder night. Day 1 is a quiet day: no pastor, and a long idle fuse that gets shorter every day after.
- The first day, the first pastor visit and the first night market have a short tutorial. "Skip tutorial" turns all of it off, and TUTORIAL: ON/OFF on the title screen turns it back on. What has been seen is saved in `user://settings.cfg`.
- Hold Shift to run the day 3 times faster (not while the pastor is waiting for an answer).
- Click the barn on the farmstead to go in and the barn door to go out, or use the tabs at the top.

## Look

The night market, the ladder night, the end screen and the top part of the day screen use a folk-horror style: burnt parchment, sepia backdrops and the IM Fell English typeface. The art in `art/folk/` is generated, and the font is under the SIL Open Font License (`art/folk/IM_FELL_OFL.txt`). The shared look is in `ui/folk_theme.tres`.

The work spots, the barn interior, the props, the wooden buttons and the night market's tavern come from the hand-drawn asset pack, recoloured toward the same sepia palette, in `art/handdrawn/`. The well and the forest edge are drawn in the pack's style (the trees are taken from the pack's style board), and the tavern backdrop comes from the night market mockup. The task cards and the kratt panel at the bottom keep the plain prototype look.
