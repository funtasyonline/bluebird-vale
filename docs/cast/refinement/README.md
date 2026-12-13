# Fairyland cast review

[Open the local comparison viewer](index.html) or open the two stills at equal widths. [Before](00-matched.png) uses the unmodified cast. [After](08-fairyland.png) uses the same camera, courtyard, frame and lighting. The [original illustration](target.webp) is 400 × 297. The 24.5° elevation was estimated from the faces, feet and visible ground. The floating name label belongs to the illustration and is left out of the models.

| Reference | Original models | Refined models |
| --- | --- | --- |
| ![Illustration](target.webp) | ![Before](00-matched.png) | ![After](08-fairyland.png) |

## Review log

An independent reviewer inspected the Cycles passes against the illustration. The five observations in each row guided the next render. The neutral portraits isolate Rowan for inspection. The lane renders show the spacing of the group.

| Render | Five main discrepancies | Decision after comparison |
| --- | --- | --- |
| [00 · Baseline](00-baseline.png) | Long waist and legs, low jewel, wide staring eyes, sharp hair plates, smooth clothing | Shorten the stance, raise the jewel, shape the lids, round the locks and add tailored edges. The companions stay unchanged during Rowan’s studies. |
| [01 · Rowan](01-rowan.png) | Wide cape flare, staff touching the boot, angular forelocks, segmented shoulder, obscured far eye | Keep the smaller eyes, cheek color and raised jewel. Pull the cape back in, shorten the lower shaft and revise the stance and gaze. |
| [02 · Courtyard](02-rowan.png) | Pale shoulder through collar, sharp temple, rigid hem, orange boot gloss, chunky grass | Keep the new staff clearance. Tuck the shoulder into the collar, fill the temple, curve the hem, darken the leather and break up the grass. |
| [03 · Portrait](03-portrait.png) | Bright hair chips, hem kinks, stiff glove, raised chevron folds, strong gem reflection | The shoulder clears the collar. Soften the glints, folds and hand contours, smooth the hem and reduce glare. |
| [04 · Rowan master](04-rowan-master.png) | Flat cloth, hard hair highlights, glove dimple, loose edging, bright hardware | Lock the face, proportions and stance before refining the companions. Add cloth grain, blend the glove, seat the edging and age the hardware. |
| [05 · Companions](05-companions.png) | High pet chins, balloon-shaped brush, separate pale knee, hard droplet join, heavy grout | Keep the rounder bibs and softer eyes. Lower the muzzles, narrow the tail, soften the haunch, blend the droplet base and revise the paving. |
| [06 · Lane](06-lane.png) | Cream sliver on the brush, thin fox cheek, pale haunch patch, large clean stones, weak contact shadows | Remove the sliver and leg patch, round the muzzle, vary the stones and strengthen the contact shadows. |
| [07 · Daylight](07-daylight.png) | Gap in the game smile, dark grout, straight tail edge, broad hair, plain hem | Recess the smile into the face, lighten the mortar, smooth the brush, narrow the temple curl and add hem stitching. Reimport and inspect the actual Godot captures. |
| [08 · Final](08-fairyland.png) | Broader curl groups, cleaner brush outline, wider cape collar, wider ear spread, more regular paving than the painting | Keep the corrected smile and tail, finer hair accents and stitched hem. The reviewer found no remaining clipping or change worth rolling back. |

## Final checks

- [Rowan close-up](08-rowan.png) and [hand study](../palm.png) show the collar, staff clearance and finger contact.
- The [turntable](../turntable.mp4) uses the original 192-frame animation. Near frame 107 the hopping slime briefly crosses the fox’s tail in projection.
- [Game distance](../market.png), [zoomed game camera](../meadow.png), [eight headings](../poses.png) and [equipment](../grips.png) show the shipped GLBs in Godot. The game uses baked contact and a lightweight highlight model. Blender renders the translucent materials with Cycles.
- [Original project](00-original.blend) is a byte-for-byte backup. The numbered Blender versions preserve the major steps. [Project notes](../README.md) explain reproduction and rig verification.
