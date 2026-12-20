# ui

Main screen, theme and UI kit (#6, docs/EDITOR_UI.md).

- `sf_main_screen.tscn` / `.gd`: the Stickframe main screen. One top bar (Pose / Weapon / Direct / Bake switch + the tools of the workspace shown) over the workspace. Builds the theme.
- `sf_ui_style.gd` (`SFUiStyle`): every colour, size and spacing of the editor, plus the ultrawide threshold. Sizes are multiplied by `ui_scale` (the editor's display scale).
- `sf_ui_kit.gd` (`SFUiKit`): builds the `Theme` and the common controls (icon buttons, segmented switches, tiles, sections, menus, slider rows). Use it instead of styling controls by hand, so every screen looks the same.
- `sf_icons.gd` (`SFIcons`): line icons as SVG text, rendered and cached at the asked size; no import step.
- `sf_library.gd` (`SFLibrary`): Clips / Poses lists with a character tag, search and character filter.
- `sf_pin_figure.gd` (`SFPinFigure`): the clickable figure for hand and foot pins.
- `sf_bar.gd` (`SFBar`): meter bar, or a split bar with labelled shares (feet load).
- `sf_fold_card.gd` (`SFFoldCard`): a section that folds, with a summary and actions on the right (#196); made with `SFUiKit.fold()`.
- `sf_part_figure.gd` (`SFPartFigure`): a small front figure whose body parts can be picked (per-part inbetween modes, #196).
- `sf_problems_list.gd` (`SFProblemsList`): every problem of the clip, grouped, each row jumping to its frame (#106, #113).

Screenshots: `tests/manual/render_editor_layout.gd` (1920×1080 and 3440×1440).

Layout and rules: [docs/ARCHITECTURE.md](../../../../docs/ARCHITECTURE.md).
