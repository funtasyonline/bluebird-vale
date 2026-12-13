# Spring Lane

[Explore the crossing](../../scenes/SpringLane.tscn) with Rowan, the hare, fox and slime. On Windows, double-click **Play Spring Lane.cmd**. In Godot 4.8, open the scene and press F6. The first launch builds the landscape from fixed seeds. The scene runs separately from the campaign and never opens a traveler save.

![Spring Lane at 1600 by 900, 35 degrees](field-35.png)

| Control | Action |
| --- | --- |
| Click, WASD or arrows | Walk the paths and cross the bridge. Clicks beyond the paths snap to the nearest accessible point. |
| Q / E | Turn the group 45° |
| 1 / 2 / 3 | Select 35°, 40° or 45° elevation |
| Mouse wheel / Z | Zoom gradually or switch between field and inspection views |
| R / F1 | Restore the opening shot or toggle help |

[Inspection view](detail-35.png) · [Bridge crossing](crossing-detail.png) · [Existing village with the updated cast](05-market.png)

## Camera and scale

The supplied Rowan close-up is the benchmark for the junction, with the full village image setting the field scale. Each test holds the start positions, pose and orthographic size constant. Heights below are projected mesh extents at 1600 × 900, rounded to pixels. They include ears, hair and carried equipment and exclude contact shadows.

| Elevation | Rowan | Hare | Fox | Slime | Observation |
| --- | ---: | ---: | ---: | ---: | --- |
| 35° | 119 | 56 | 56 | 46 | Best view of the eyes, cheek and hand. The default. |
| 40° | 116 | 56 | 55 | 45 | More space between the near rail and paws. |
| 45° | 112 | 55 | 54 | 44 | Clearer path edges. More hair obscures the face. |

At 35°, Rowan occupies 95 px at 1280 × 720 and 101 px at 1024 × 768. All eight headings were captured at field size at all three resolutions. The 4∶3 frame trims the landscape horizontally. The main village retains its existing camera.

The party uses the same per-model scales as the production actors and the comparison scene in Blender. Rowan’s nominal 1.62 m stands slightly below the 1.95 m paper lantern and level with the 1.60 m sign. The low fence is 0.90 m high. All four character GLBs matched their original SHA-256 hashes.

## Review passes

Each pass used rendered Godot frames. The market pair isolates the shared shading changes. The other comparisons use the new scene with the party at the junction or on the same westbound route.

| Starting frame | Three discrepancies against the reference | Targeted changes and result in the next capture |
| --- | --- | --- |
| Existing market | Mirrored paving, hard silhouette shadows, similar highlight response across materials | Built a separate lane with individual stones. The final market pair confirms softer ground contact and distinct material highlights without changing that map. |
| First paving | Uniform verge, sparse ground cover, no human-scale landmarks | Added grit and low vegetation, clustered flowering plants and placed lanterns, fences and an orchard. The junction now has a readable scale. |
| Orchard | Dry gap in the stream, fence across the north path, weak grounding under the pets | Regraded the bed, moved the fence and added per-paw and body occlusion. The water is continuous and the route reads clearly. |
| Daylight | Flat bridge boards, stiff grass tips, rigid traveling formation | Beveled the cedar planks, arched the blades and added pet following. Walking exposed two sightline problems. |
| First crossing | Front rail hid paws, blossoms covered Rowan, the far grass stopped abruptly | Straightened the approach, moved the nearest trees and extended the ground cover. All four travelers remain visible at the far bank. |
| Revised crossing | Hair crests too uniform, pale paving lacked mineral flecks, diffuse halos under the pets were faint | Broke the copper sheen across the locks, added chalk and wear to the stone and strengthened broad falloff. Verified the final junction and crossing at field size and inspection zoom. |

The shared [cast shader](../../assets/cast/miniature.gdshader) uses the existing vertex occlusion and tint. Broad highlights distinguish hair and skin from matte cloth, worn leather and small brass accents. The original equipment, silhouettes and rig remain intact.

The project uses GL Compatibility. Screen-space AO and real-time global illumination are unavailable in this renderer. The lane combines baked character occlusion, warm ground fill, cooler sky fill, a soft terrain shade mask and live shadows beneath boots and paws. The stylized bounce is an approximation. The map is a bounded visual test with decorative props and path navigation. Quest NPCs, combat and saves remain in the campaign.

## Reproduce the review

Run these from the project root with Godot 4.8 on PATH. The screenshot tests need a graphical display. Omit the screenshot argument for headless runs.

```powershell
godot --headless --import
godot --resolution 1600x900 --fixed-fps 60 --script res://tests/spring_lane.gd -- "--shots=$PWD/.godot/lane-review"
godot --resolution 1600x900 --fixed-fps 60 --script res://tests/cast.gd -- "--shots=$PWD/.godot/market-review"
godot --resolution 1280x720 --fixed-fps 60 --script res://tests/playtest.gd -- "--shots=$PWD/.godot/quest-review"
```

The lane test checks feet on terrain, scale, camera bounds, headings, movement across the deck and back, follower separation and reset. The graphical runs passed 323 checks per resolution. The market and rig presentation test passed 335 checks. The campaign playtest passed 1,172 checks through the quest, combat and collection. The graphical playtest uses its own test traveler.

The four static props ship in [props.glb](../../assets/lane/props.glb). To rebuild just these props, use `blender -b --factory-startup -P docs/lane/props.py` from the project root. Landscape, tree and bridge meshes are generated by [the lane scripts](../../scripts/lane/).
