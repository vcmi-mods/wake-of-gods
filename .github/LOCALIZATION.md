# English localization safety (WoG)

- `content/translation/english.json` is the canonical Weblate source for common WoG strings.
- Conditional engine exports remain in the owning submod's `Content/translation/english.json` (case follows the repository).
- The 29 `runtimeEnglish.json` files are generated projections, not independent translations. Their scope and language entry are the same as the legacy files they replace; `.github/translation_scopes.json` records which canonical keys they require. Berserker Flies directly references its existing conditional English file.
- Never globally load conditional overrides in the parent mod. In particular, Dragon Fly names, Dragon Utopia name and Ammo Cart description must only apply in their respective submods.
- Edit the canonical file, not a projection. Run `python .github/localization_integrity.py sync --root .` and commit the regenerated files with the source changes.
- Additive export refresh imports new keys and logs differences/missing keys for review; existing values are authoritative. To change an existing translation, deliberately edit the canonical source. To remove an obsolete key, audit the consuming configurations and update the scope manifest as necessary. Do not delete English files before export.
- `python .github/localization_integrity.py check --root .` fails on missing translation references, missing required source keys or stale projections. The workflow runs this guard before validation and again against the committed tree before packaging. A failed startup validation does not commit generated changes.
- No language translation JSON except the English master and the generated English projections is modified by this migration.
