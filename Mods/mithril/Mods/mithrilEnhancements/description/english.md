# Mithril Enhancements

Turn Mithril into permanent creature equipment, temporary magical protection, and a lasting kingdom bonus. The optional **Mithril Fusion** submod adds the Arcane Foundry.

## Mithril Forge

The forge offers one of three fixed assortments according to the day of the game week. Combat (days 1, 4, 7): Lanceguard, Courage, Embers, Siegebreaker, Precision. Magic (days 2, 5): Purity, Grounding, Freedom, Defiance, Vigilance. Resilience (days 3, 6): Fortitude, Antidote, Stoneward, Resolve. Revisit to purchase another item from the current assortment; revisiting on the same day does not change stock. All fourteen insignia remain available over the week.

Visit the forge with Mithril in your treasury. Inspect the item description and price before selecting an offer. Selecting an offer can commit the purchase; do not assume there will be a second confirmation. Cancel before accepting if you change your mind. One purchase per visit; revisit for more. Equip the insignia on a regular creature stack using the Stack Artifacts interface. It occupies the same slot as a Warlord's Banner and affects only that stack. Insignia effects last while equipped.

Keep a free backpack slot if another mod limits capacity: the engine may charge Mithril even if delivery fails. The forge does not buy items back.

| Insignia | Mithril | Effect |
| --- | ---: | --- |
| Lanceguard Insignia | 5 | Grants immunity to the Jousting ability. |
| Purity Insignia | 6 | Grants immunity to Curse and Forgetfulness. |
| Grounding Insignia | 6 | Grants immunity to Binding. |
| Freedom Insignia | 8 | Grants immunity to Slow. |
| Courage Insignia | 8 | Prevents the bearer from freezing in fear. |
| Fortitude Insignia | 8 | Grants immunity to Aging. |
| Defiance Insignia | 8 | Grants immunity to Weakness and Disrupting Ray. |
| Antidote Insignia | 9 | Grants immunity to Poison and Disease. |
| Vigilance Insignia | 10 | Grants immunity to Blind. |
| Embers Insignia | 10 | Reflects 15% of reflectable incoming melee damage as fire damage. The amount is capped by the bearer's pre-attack health before spell damage modifiers. Fire-immune attackers and non-contact area attacks are unaffected. |
| Siegebreaker Insignia | 10 | Removes the wall penalty for ranged attacks. Does not remove the distance penalty. |
| Stoneward Insignia | 12 | Grants immunity to Petrification and Paralyze. |
| Precision Insignia | 15 | Removes the distance penalty for ranged attacks. Does not remove the wall penalty. |
| Resolve Insignia | 25 | Grants immunity to Berserk and Hypnotize. |

## Mithril Sanctuary

For **1 Mithril**, protect the visiting hero's army from Blind and Forgetfulness for its next battle. Each hero may purchase the service once at each sanctuary. The protection expires after battle; permanent immunities from other sources remain. The sanctuary is available to map authors, not generated randomly.

## Charter Hall

For **8 Mithril**, gain **+1 Luck** for the armies of the kingdom for the rest of the game. Each kingdom can purchase the charter only once, regardless of the number of halls. Charter Hall is available to map authors, not generated randomly.

## Arcane Foundry (optional)

Enable Mithril Fusion to exchange an assembled combination artifact and Mithril for a permanent single-slot artifact. Its original powers are retained in the supported configurations. See the Mithril Fusion description for all 21 possible recipes and the required submods.

## Random maps and requirements

The Forge and, if enabled, Foundry may appear as standalone land services. Random generation allows at most two of each per map and one of each per zone. Neither placement nor access to Mithril is guaranteed. Map authors can place these services manually; the random-map caps do not apply to authored maps. Existing Mithril sources and resource rules are unchanged.

Requires VCMI 1.8, WoG Mithril, Map Decorations and Stack Artifacts. Enable Mithril Enhancements explicitly. Start with a new test map or disposable save. Do not remove active content mods from an existing save.

## Release candidate notes

Version 0.0.24 RC1 HF3. QA13 validated the fixed weekday stock schedule through native game turns 1–14 in WoG and Max21 profiles. The seven-day pattern repeats; stock is not randomly rerolled every morning. Native `.vsgm1` save/load preserved the day, Mithril balance and equipped insignia instances in both profiles. Forge purchase callbacks and stack-artifact behavior were also checked in the headless harness.

The Forge screen and purchase flow were already tested graphically before QA13; this stage did not repeat that work. The Nullkiller2 trials recorded 5 purchases in 10 games with a Forge, but no equipped stack insignia. In 4 additional games with 16 preloaded insignia, the AI still equipped none. Human players equip insignia manually. This is an observed AI limitation; the sample covers Nullkiller2, not every AI or map. See the QA13 report and evidence.

Artwork derived from the WoG Graphic Fix Defense Banner and existing artifact graphics retains its original credits and licenses. No original resource graphics are replaced by this submod.
