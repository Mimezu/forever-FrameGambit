# Frame Gambit changelog

## 1.3.25 - 2026-12-06

- Profiles per character: For: This character or All characters when picking. Make my own copies the profile in use under the character's name, for that character only. Each profile shows who uses it. A character that never chose keeps following the shared profile

## 1.3.24 - 2026-12-06

- New appearance: Clean Forever (Appearance, last row), the smooth warm look of BindCards. The Appearance list no longer cuts off its last row

## 1.3.23 - 2026-12-06

- Lighter: city and meal rules read once per zone or aura change, fewer per-tick allocations, chat walked once per addon-load burst. Same fades, same timings
- Screenshot without interface: names, nameplates and minimap come back after combat if combat started during the shot

## 1.3.22 - 2026-12-03

- Screenshot without interface hides the Floating Map card too

## 1.3.21 - 2026-12-03

- Lighter: about a third of the memory churn it had (rules, health/mana rules, Details windows, minimap). Same fades, same timings

## 1.3.20 - 2026-11-29

- Floating Map: a rule fades the whole card, its opacity times the card's own (a 0% rule hides all of it)

## 1.3.19 - 2026-11-29

- Cinematic keeps Gamepad Companion's ore & herb card (each vein's haul): it was blacked out

## 1.3.18 - 2026-11-29

- Cinematic camera: an **Offset** slider (25-200% of the usual, live) beside FOV, and its side: the **Left** button beside "on entry" flips to **Right** (the character on the right of the screen). The Camera keybind toggles the offset on the side set

## 1.3.17 - 2026-11-29

- Floating Map's card is a known frame (Floating Map in the list), kept in Cinematic: a rule in Normal or Cinematic takes over, and its opacity multiplies the card's own

## 1.3.16 - 2026-11-28

- Cinematic keeps Gamepad Companion's activity cards: fishing float, catch card, flight timer, meal & fire timer, meal card
- Each is a known frame (Gamepad Companion in the list): a rule in Normal or Cinematic takes over

## 1.3.15 - 2026-11-28

- Pad navigation in the editor, its popups, Pick on screen, Preview and Help: D-pad moves, A picks, B goes back, L1 / R1 step the targets (docs/PAD.md)

## 1.3.14 - 2026-11-26

- Cinematic keeps GamepadCompanion's fishing float, and the cast bar stays dark while the float stands in for it (Fishing with Cast ring on)

## 1.3.13 - 2026-11-21

- Minimap redraws when it comes back after being faded or hidden (no more black map)
- A zoom you change during that redraw is kept

## 1.3.12 - 2026-11-21

- Clean screenshot in combat (a level-up mid-fight) no longer trips a blocked-action error: names over the world stay for that shot

## 1.3.11 - 2026-11-20

- New condition: Eating or drinking (Player)

## 1.3.10 - 2026-11-20

- Version shown in the editor and /fg audit reads the TOC (was stuck at 1.3.0)
- Removing a frame whose window never appeared lets updates sleep again
- Lighter chat, health/mana, minimap and layout checks (fewer temporary tables)
- Unused code removed
- Editor reuses its inspector widgets instead of building new ones on every change

## 1.3.9 - 2026-11-20

- Gamepad rules read Gamepad Companion's state once per update, not once per frame rule

## 1.3.8 - 2026-11-20

- Cinematic: no periodic safety sweep (no more hitch); new frames still caught within 2.5 s

## 1.3.7 - 2026-11-20

- Cinematic: safety sweep every 60 s instead of 15 s (new frames still caught within 2.5 s)

## 1.3.6 - 2026-11-20

- Lighter rule checks: frame ancestry answers reused within one update
- Party frames: border safety scan 4 times a second instead of 20 (fades still instant)

## 1.3.5 - 2026-11-20

- Cinematic: no stutter every 2.5 s (full UI rescan only when frames change, else every 15 s)
- Chat group: full chat scan every 2 s instead of 0.5 s
- Lighter frame checks

## 1.3.4 - 2026-11-18

- Clean screenshot: minimap icons hidden too
- Clean screenshot: frames outside the interface, or ignoring its opacity, hidden too

## 1.3.3 - 2026-11-16

- Clean screenshot: no Alt+Z (interface at opacity 0), camera stays put

## 1.3.2 - 2026-11-16

- Clean screenshot: enemy names over characters hidden too
- Clean screenshot: camera framing kept after the shot

## 1.3.1 - 2026-11-14

- Fix: keyboard dead in game (Options page keys caught every key)

## 1.3.0 - 2026-11-14

- Settings menu in the window: every key, minimap icon
- New key: Open window
- Minimap icon (drag to move)
- Page in Options > AddOns

## 1.2.8 - 2026-11-11

- Shorter labels, tooltips, messages, help and tutorial

## 1.2.7 - 2026-11-11

- New ready-made profile: Showcase

## 1.2.6 - 2026-11-10

- New frame: Durability

## 1.2.5 - 2026-11-09

- New frame: Loot Rolls

## 1.2.4 - 2026-11-08

- New key: Screenshot without interface

## 1.2.3 - 2026-11-05

- Internal changes

## 1.2.2 - 2026-11-02

- Blizzard Legacy close button matches other windows
- Closing the editor closes its open pickers
- Appearance picker no longer errors in combat
- Removed a duplicated line in the shortcut dialog

## 1.2.1 - 2026-11-02

- PvP flagged updates right away

## 1.2.0

New
- Rules can set a frame's size and position (experimental)
- Size can grow from any corner or edge
- Instant switch: size and position change at once

Changed
- Fade timing and wait share one button
- Yes/No choices are one button
- Smoother fades

Fixed
- Frames start in their rule state after a reload
- Quest updates no longer fire on every reload
- Minimap no longer empty after loading

## Unreleased

- Cinematic no longer breaks gamepad controls
- Cinematic leaves open windows open

## Unreleased

- Class-action button prompts fade with their button

## Unreleased

- Highlight shows the winning rule above health rules

## Unreleased

- New gamepad condition: Frame highlighted
- Selected party member highlights its group frame

## Unreleased

- New condition: At a campfire
- `/fg campfire` learns other campfire auras

## 1.1.17

- Less work per update
- Removed `/fgstorage` and `/fgrecover`

## Unreleased

- Health, mana and party percentage rules combine correctly

## 1.1.16

- No flash when leaving Cinematic
- Party selection borders fade with Party Frames
- Child frames follow their own rules

## 1.1.15

- Party health and mana rules can follow one member, 1 to 5

## Unreleased

- Containers and frames inside them can each have rules
- Health and mana rules work on protected frames

## 1.1.14

- New conditions: Health percentage, Mana percentage
- New conditions: Party member in combat, Party member loots, Loot roll won
- New conditions: In a major city, Fighting an elite

## 1.1.13

- Letters stay visible in Cinematic

## 1.1.12

- Faster login: the editor loads on first use

## 1.1.11

- Removed Binder layout

## 1.1.10

- Suite addon windows stay visible in Cinematic
- Fixed importing profiles with separate fade times

## 1.1.9

- Spell alerts stay visible in Cinematic

## 1.1.8

- Guild and group achievements count as chat messages

## Unreleased

New
- Chat conditions: Typing, Chat contains text, message types
- Friend logs on or off
- XP gained
- Blizzard Legacy appearance
- Separate fade-in and fade-out times

Changed
- Chat fades as one group, including whisper tabs
- Minimap icons and quest areas hide at low opacity
- Cinematic no longer reveals everything on Alt

## 1.1.7

- Gamepad bars switch opacity instantly

## 1.1.6

- Added profile recovery command

## 1.1.5

- New frames: Left shoulder, Right shoulder, Control hints
- Automatic profiles for gamepad and keyboard

## Unreleased

New
- Gamepad bar frames and conditions: LT, RT, Both held, Bar active
- Shoulder held conditions
- 17 appearances

Fixed
- Cinematic camera works with DialogueUI
- Chat no longer stays shown after typing in Cinematic
- Minimap no longer stays transparent in Cinematic
- Frame outlines match scaled frames

## 1.1.3

- Appearances: Ellesmere, Mimezu, Luminous

## 1.1.2

- Editor matches the Ellesmere look exactly

## 1.1.1

- Editor looks the same without EllesmereUI

## 1.1.0

- Cinematic field of view and left camera
- Cinematic chat shows while typing
- Preview outline follows hovered frame names
- New editor look

## 1.0.0

- Condition groups renamed: Events, Group & instances, System, Character
- Frame Gambit icon
- Live highlight of the winning rule

## 2.13.7

- Shorter interface text

## 2.13.6

- Switch frames during Preview

## 2.13.5

- Picker arrows show with custom fonts

## 2.13.4

- Picker guide follows the cursor

## 2.13.3

- Dragging a frame shows its row

## 2.13.2

- New frames: Player Buffs, Player Debuffs

## 2.13.1

- More Blizzard frames in the list

## 2.13.0

- Less work per update

## 2.12.0

- One install folder: FrameGambit

## 2.11.0

- Renamed to Frame Gambit
- Profile sharing works across different setups

## 2.10.9

- Profiles text no longer overlaps Import and Export

## 2.10.8

- Fixed importing copied profiles
- Missing frames are skipped on import

## 2.10.7

- One exit button for Cinematic editing
- Fixed importing some profiles

## 2.10.6

- Fixed importing profiles from the clipboard

## 2.10.5

- New import and export windows

## 2.10.4

- Fixed saving imported profiles

## 2.10.3

- One Import profile button

## 2.10.2

- Fixed moving settings from Priority Fader

## 2.10.1

- Renamed to Frame Gambit; old settings carry over

## 2.10.0

- Header button renamed: Cinematic mode edit

## 2.9.0

- New editor layout
- Cinematic editing in the main editor

## 2.8.15

- Timing names: Fade duration, Wait before fade

## 2.8.14

- New editor icons

## 2.8.13

- Peek renamed to Preview
- Remove button is red

## 2.8.12

- New arrows and editor cards
- Picking a normal profile leaves Cinematic

## 2.8.11

- Editor split into frames, rules and settings

## 2.8.10

- Fixed empty Add reaction list

## 2.8.9

- Dragged cards stay centered

## 2.8.8

- Quest events can't be combined

## 2.8.7

- Travel states that can't happen together can't be combined

## 2.8.6

- Dragging shows the whole card
- In Delve can't be combined with other places

## 2.8.4

- Search field in the frame list
- Impossible requirement pairs are blocked

## 2.8.3

- Categories mark their added requirements
- `+N` tooltip lists all requirements

## 2.8.2

- New category bar

## 2.8.1

- Frame list always shows as a tree

## 2.8.0

- Fixed the download package
- Windows opened during Cinematic stay visible

## 2.6.0

New
- Conditions: Form, Movement, Talent build, Stealthed / invisible, Fishing, In Delve
- Conditions: Class pet out, Companion out
- On/Off switch on every rule
- Help and guided tutorial
- Cinematic black bars

Changed
- `/fg` opens the editor
- Fades take exactly the set time

## 2.5.0

- Cooldown Manager viewers as frames
- Details windows as frames
- Minimap buttons fade with the Minimap
- Remove picked frames from the list
- Copy and paste rules between frames

## 2.4.2

- Cinematic adds Cast bar and Resource bars

## 2.4.1

- Managed only filter

## 2.4.0

- New condition: Casting
- Clearer Cinematic editing buttons

## 2.3.0

- Ellesmere cooldown bars as frames (experimental)

## 2.2.6

- Fixed the frame picker

## 2.2.5

- Peek: hide the editor to see the screen

## 2.2.4

- Sliders move the right way

## 2.2.3

- Selected frame shows an outline

## 2.2.2

- Faster frame picker
- Cinematic: player, target and minimap hidden until needed

## 2.2.1

- Picker no longer stops on some frames

## 2.2.0

- Cinematic fades the whole interface

## 2.1.0

- Pick any visible frame on screen

## 2.0.2

- Fixed picker and Cinematic page errors

## 2.0.1

- Removed Ellesmere cooldown bars

## 2.0.0

- Cinematic mode with its own profile and key

## 1.9.0

- Ellesmere cooldown bars as frames

## 1.8.0

- `/fg status` check

## 1.7.0

- Drag rules to reorder

## 1.6.0

- Unavailable frames stay listed with a reason

## 1.5.0

- Frame search
- Frame preview outline

## 1.4.0

- Profile export and import

## 1.3.0

- Named profiles

## 1.2.0

- More Ellesmere unit frames

## Legacy Priority Fader 1.1.0

- Frame limits shown in the picker

## 1.0.0

- Fade time and wait per frame

## 0.9.0

- Event rules have a duration

## 0.8.0

- Requirements: several conditions in one rule

## 0.7.0

- API for other addons

## 0.6.0

- More conditions: out of combat, modifier keys, War Mode, quests, loot

## 0.5.0

- Picker asks before using a frame

## 0.4.0

- Opacity presets and slider

## 0.3.0

- Hover group and linked child editor

## 0.2.0

- Condition categories
- Active rule highlight

## 0.1.0

- First build: ordered opacity rules, picker, groups, links
