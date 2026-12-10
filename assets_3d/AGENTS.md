# Extending Wayward assets

1. Read README.md, standards/modules.md and CONTRIBUTING.md. Inspect the closest JSON and its generator before editing. Keep unrelated games untouched.
2. Use the shared palette and socket dimensions. Keep IDs stable. Include editable source, exported GLB and sidecar. Prefer a separate generator for a new family. Do not edit generated Godot copies by hand.
3. For a new colour, change the palette source in courtyard.py and regenerate it. Avoid unrelated binary churn across Blender versions. Work in a clean checkout and review the diff.
4. Run the validation, sync and clean Godot checks in CONTRIBUTING.md. Inspect the new asset next to old pieces, at every turn, and describe visual checks separately from headless tests.
5. State origin and permission for contributions. Never assume that a downloaded model is redistributable. Exclude caches, backups and third-party content without compatible permissions.

Example request for a fork

> Add a pale limestone low wall to architecture, using the existing 0.6 m edge_200 contract. Use an original block pattern and the shared palette. Include source, GLB, JSON and synced showroom. Keep the courtyard unchanged. Check dimensions and report the Godot results.
