# Frame Gambit on the pad

Follows `PAD-NAV.md`. Out of combat only (the editor is already). The frames Frame Gambit
fades are never in the ring: only its own editor windows are.

## The editor (`FrameGambitOptions`): header, Targets, Gambits, Inspector
- **D-pad** across header buttons, target rows, gambit row buttons, inspector cards.
- **L1 / R1** the previous / next target in the rail (each target is a page of gambits);
  the focus lands on its first gambit row. **L2 / R2** pass on (no groups).
- **A** clicks. **B** closes the top popup, else the editor.
- Gambit row: **R3** its On/Off (`row.enabled`). Its +, opacity, duration, up / down and x
  stay D-pad stops; up / down are the pad's way to reorder (drag stays the mouse's).
- `padSkip`: drag handles, the resizer, the selection outline, popup blockers, filter box.
- The rail scrolls the focused row into view (library ScrollFrame handling; the gambit
  list too).

## Popups (all children of the editor, each with a `.blocker`)
`popup()` returns the highest shown of: Profiles, Profile transfer, Delete profile,
Add a gambit / requirement palette, Percentage, Chat text, Form, Spec, Connections,
Opacity, Size, Position, Duration, Timing, Settings and Appearance pickers.
- **B** closes it (back to the editor, focus on the control that opened it).
- Palette: **L2 / R2** step its categories (`ShowReactionCategory`), legend "Groups".
- Sliders are value rows while enabled (`padNudge`, left / right about 1/20 of the range): Opacity 5 %,
  Size 0.1, Duration 1.5 s, Timing's fade in / fade out 0.1 s and wait 0.75 s, and in the
  Cinematic header FOV 3 and Letterbox 0.01. Presets stay A stops.
- Key captures (Cinematic Mode / Camera, Settings > Set): `busy()` while listening, as today.
- Search / name / transfer text boxes: not in the ring (they need a keyboard).

## Other windows
- **Pick on screen** (`FrameGambitPicker`): attached. `controls()` = the dock's buttons only
  (the full-screen catcher is skipped). **L2 / R2** Previous / Next frame (`CyclePicker`),
  **X** "Choose" (`SelectPickerCandidate`), then A on Use / Choose again. **B** on that
  step chooses again, else cancels. Legend: Frames, Choose. The candidates are the
  frames under the cursor, as with the mouse.
- **Preview** bar (`FrameGambitPeekBar`): attached; A or B returns to the editor, L1 / R1 step the targets.
- **Help** (`FrameGambitHelpCenter`): D-pad topics and buttons; **L2 / R2** step topics ("Topics").
- **Tutorial card**: not attached (it would steal the pad from the editor it teaches);
  its Back / Next join the editor's controls while it shows.
- Esc > Options > AddOns page: Blizzard's panel, not ours. Minimap button: mouse only.

## Built
`Pad.lua` (last in the .toc) attaches each window when it is made: `CreateOptions` (editor
and Preview bar), `CreatePicker`, `OpenHelp`. Legends: the editor's in the empty band under the gambit
list (never over a control; the header's subtitle stays), the picker's inside its dock
above the buttons, Help's above its buttons. Tests: `tests/Pad.lua`.
