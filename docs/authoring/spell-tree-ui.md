# Spell tree knowledge map

The spell tree reads the existing `CourseData`, `subjectData`, and `SpellData` Resources. It does not own progression. Subject IDs, prerequisites, costs, spell definitions, and Save V1 data retain their existing meaning.

## Navigation

- Select any subject, including a locked subject, to inspect it on the right.
- Use the arrow keys or controller D-pad to move between subjects. Press the focused subject to select it.
- Drag empty map space to pan. Scroll over the map to zoom. **Fit** shows the full course; **1:1** restores actual size. The toolbar also has zoom buttons.
- Cyan marks the selected subject and its prerequisite connections. Gold marks completed subjects. Locked and unaffordable subjects have separate labels and colors.
- In the inspector, select a spell card to expand it. Selecting it again closes it; expanding another card closes the previous one. The card header is a focusable button for keyboard and controller use.

## Enrollment and data

The inspector shows missing subject and academic requirements, XP cost, available XP, and the reason enrollment is unavailable. Enrollment calls `Player_Global_Data.purchase_subject(subject_data, course_data)` once. The existing progression code owns XP spending and spell grants. Completed subjects remain inspectable and cannot be bought again.

The map positions subjects by prerequisite depth and orders each layer around its parents. No subject has a stored screen position. The spell cards summarize authored values, including typed `SpellEffectDefinition` effects; omitted or zero optional values do not generate filler rows. Missing icons and descriptions have readable fallbacks.

Presentation timing is controlled by `SpellTreeView.animation_duration` and `SpellTreeView.reduced_motion`. These settings do not affect game rules.

## Verification

Run `res://tests/spell-tree-redesign.tscn` for scene and interaction checks, `res://tests/physics-curriculum.tscn` for progression, and `res://tests/spell-regression.tscn` for spells. The graphical preview fixture `res://tests/spell-tree-preview.tscn` captures the scene at 1280×720 and 1920×1080 into `docs/previews/spell-tree-redesign/` when launched with `--spell-tree-preview`.
