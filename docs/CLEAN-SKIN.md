# Clean Forever skin

Theme key `clean`, label "Clean Forever". The same look as BindCards' Clean
Forever theme (`..\BindCards\docs\CLEAN-SKIN.md` has the full token table):
smooth warm dark gradients, rounded surfaces, a soft gold rim and glow on the
picked thing.

## Tokens used here

| Token | Value | Use |
|---|---|---|
| window | `#261910` -> `#17100A` | editor window, popovers (art `window`) |
| panel | `#1C130C` | Frames / rules / side columns, rule cards |
| header | `#231710` | title bar card |
| well | `#0F0A06` -> `#150E09` | edit boxes, Otherwise, panels inside popovers |
| raised / hover | `#2A1D11` / `#4F3614` | buttons; tall cards hover `#3A2815` |
| bronze | `#4A3415` | switch on, selected fill |
| line / line strong | `#4A3620` / `#7A5C2E` | card rims / control rims |
| gold | `#F2CC6B` | picked, focused, live rule, primary rim |
| gold ink | `#FFE7A6` | primary and picked labels |

Primary buttons (Add reaction, Done, picked frame) are the bronze
`tab_selected` art with a gold rim and gold ink, never a bright gold fill.

## Files

- `CleanSkin.lua`: paints per role (window, header, card, well, button, edit,
  close, row, switch, slider, scroll bar). Options calls it beside
  `LegacySkin.lua`; the skin that is on paints last. On only while the theme
  is `clean`; `SetActive(false)` gives every surface back first.
- `Assets\Clean\Skin\`: 9-slice PNGs. The shared ones are byte-identical to
  BindCards'; `pill`, `pill_rim` and `knob` are Frame Gambit's own.
- `tools\clean_art.py`: generates the PNGs with PIL (`--preview X.png` also
  draws a mock editor). Its SPEC must match `ART` in `CleanSkin.lua`.
- `tests\CleanSkin.lua`: theme, picker row, roles, anchored slices, restore.

## Rules learned in BindCards

- Slices are pinned by two anchors to the frame's edges, never sized (no
  1 px seams at odd UI scales).
- The close button hides the old X outright; fading it let a second X back.
- New texture files need a full game restart, not /reload.
