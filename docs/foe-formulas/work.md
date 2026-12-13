# Work skills, production and quality

These calculations use `Working/Work.cs` in `E:\FOE_LATEST`. The game fills its dictionaries from the database at startup. The exports here use the dated SQL files in the supplied directory. Line numbers in each CSV refer to the associated dump.

| Data | Export | SQL file under `Database/Scripts` |
|---|---|---|
| 1,185 work definitions, tools, recipe inputs, progress and XP | [Work jobs](work-jobs.csv) | `New modified table dumps/2025-09-18 work_skills.sql` |
| All 255 work levels | [Work XP](work-xp.csv) | `old scripts/2024-06-20 work_tnl.sql` |
| 49 special reward chances | [Rare items](work-rare.csv) | `New modified table dumps/2025-11-08 special_rare_work_items.sql` |
| Six grades for 810 equipment IDs | [Quality, stats and durability](work-quality.csv) | `New modified table dumps/2025-06-16 equipment_quality.sql` |

The rows are input data. The game can reject or alter a row while loading. `CollectAfter`, `MaxAttempts` and `ExpPerHit` are read through byte parsing. The work type labels come from `Working/Work.cs:2184–2222`. See the loader at `Working/Work.cs:61–185,250–316`.

## Success on each step

Let `d = work level − job LevelReq`. A negative value stops the job. The advanced-work check is one to three material types. Materials are taken on the first step of an advanced attempt (`Working/Work.cs:540–565,664–701`).

1. Start with `base = 30 + 3d` percentage points and `chance = min(81,base)`.
2. For a matching applied guild use its `GuildRange`. Without one, a matching working doll supplies range 6. If either is present add `2 × range`. Having both uses the guild range for this addition.
3. A matching silver title, when either guild or doll matched, changes the result to `min(97,chance + 7 + extra)`. The extra is 0 for guild only, 12 for doll only and 18 for both.
4. A matching gold title replaces that computation with `min(99,base + 27 + (matching doll ? 12 : 0))`. It can apply without a guild.
5. With active new-client base and super blessings, add 10 points and clamp to 0–100. The test is `R(1,100) ≤ chance`. See `Working/Work.cs:705–790` and `Items/BlessingBenefits.cs:9–17,31–39`.

For example, 12 levels above the recipe gives 66%. A guild of range 4 adds 8, giving 74%. With only that guild and a silver title the result is 81%. A gold title without a doll gives 93% regardless of the preceding silver calculation.

A success adds one to successes, or two with the Turbo Working Doll. A miss adds one failure and can take tool durability. The job completes when successes reach `CollectAfter`. Attempts equal successes plus failures, so Turbo contributes two to that counter as well. If the job has not completed, it fails at `MaxAttempts` or when the hits still needed exceed attempts remaining with `WORK_FAIL_IF_IMPOSSIBLE` enabled. This setting defaults to true. See `Working/Work.cs:794–880,1000–1009,1480–1499` and `Core/Settings.cs:133`.

## XP and rollover

On an ordinary successful step, start with the recipe’s `ExpPerHit`. Use `server = WorkSkillExp`, or 1 for `NoBoosts`. The doll bonus is 1 for Power, 2 for Super, 7 for hand equipment image 71031 and 0 otherwise. A Turbo doll changes the progress count only.

```text
xp = truncate(ExpPerHit × (1 + doll bonus + server))
if both blessings are active and the step succeeded
    xp = min(uint.MaxValue, xp × 120 // 100)
xp = max(1, xp)
```

The rate is **added** to the initial 1. A server setting of 2.6 gives a 3.6 multiplier without a doll. For a 10 XP recipe, that is 36, or 43 after the blessing. With `NoBoosts` the same recipe gives 20 before blessings. The three local settings snapshots in the [progression report](progression.md) give 2.6, while the missing-setting initializer uses 1. See `Working/Work.cs:794–843,984–1037,1480–1537`, `Scripts/CommonServerSettingsSetup/ServerBoosts.cs:37–45,69–78` and `Items/BlessingBenefits.cs:36–39`.

- XP is applied on completed jobs or successful progress steps. A failed attempt and a negative streak take separate branches. Ordinary misses do not pay the computed XP.
- New work skills initialize at level 1 with 2 XP remaining (`UserInfo.cs:2396`). The local maximum is 255 and rollover is disabled (`appsettings.json:6,13`, `Core.cs:1198–1205`). With rollover disabled the usual transition increments the level and discards the excess. At level 255 the code sets remaining XP to zero despite the positive table row.
- With rollover enabled, a progress step subtracts residual XP from the next threshold. The completion branch can cross multiple levels but omits the final partial subtraction. Rare rewards advance once and subtract rollover directly. See `Working/Work.cs:932–954,1011–1037,1502–1535`.

## Reconstructing work level costs

The following is an **inferred fit** to rows 1–200 of the dated `work_tnl` dump, verified against each value. The server itself reads the table (`Working/Work.cs:304–316`). For `L ≥ 2` add the increment to the previous integer value. For levels 201–255 use [the exact rows](work-xp.csv). No simple continuation was verified.

| Level | XP remaining on entry |
|---|---|
| 1 | 2 |
| 2–80 | `W(L−1) + 3L × (1 + L // 10)` |
| 81–100 | `W(L−1) + 2L²` |
| 101–129 | `W(L−1) + floor(4L² / 5)` |
| 130–179 | `W(L−1) + 2L²` |
| 180–200 | `W(L−1) + 3L²` |

## Rare results

On an eligible first counted step with `JustStartedWorking` false, a non-advanced job with related rare results can roll a replacement. The Turbo condition also permits the check when successes equal two. The level argument is the **recipe requirement** (`Working/Work.cs:884–897,1613–1651`).

```text
p = 0.015 + current LUK / 10000.0
if p > 0.4, p = 0.4 + (p - 0.4) / 2
p = min(0.21, p + 0.0016 × max(0, recipe level - 49))
```

For nonnegative inputs, the final 21% cap makes the high-luck adjustment above 40% immaterial. A recipe requiring level 60 with 100 LUK gives 4.26%. A success chooses from the related item list. Rare XP uses that item's `ExpPerHit`, doubled by the Power work doll check.

There is also a separate special fishing or harvesting roll when total counted attempts equal one. It scans matching `special_rare_work_items` entries and returns the first successful eligible reward. For sequential independent tests the chance of reaching and winning row `i` is `p_i × product(1 − p_j)` over preceding eligible rows. The loader does not specify SQL order. A special reward takes precedence over a related rare and supplies 150 XP. Both rare paths apply the work blessing helper and return before the ordinary server XP multiplier (`Working/SpecialRareWorkItems.cs:13–76,102–108`, `Working/Work.cs:884–966`).

## Crafted equipment

The quality checks use the work level **after** the completion XP step. `AchievableQuality` searches downward from Mystery and returns the first eligible tier and its required level. Let `d = work level − returned tier level`, and `z = min(25,d) × 0.01`. The same `d` is reused for lower tiers. The loader duplicates Legendary records into Mystery with the same required level (`Equipment/EquipmentData.cs:100–182,568–642`).

| Check order | Per-check probability |
|---|---|
| Mystery | `(0.001 + 0.001 × min(49,d)) × (1 + 0.02 × Create_magical_item)` |
| Legendary | `z − 0.15` |
| Masterwork | `z − 0.10` |
| Excellent | `z − 0.05` |
| Great | `z` |
| Good | `0.05 + z` |
| Normal | Fallback if no prior check succeeded |

Only eligible tiers roll. Great through Legendary also require a strictly positive rate. The first successful check wins, so each tier’s unconditional chance includes all preceding failures. For example, at the exact Legendary threshold and no gear bonus, Mystery has 0.1%, Legendary through Great are skipped and Good has `0.999 × 0.05 = 4.995%`. See `Working/Work.cs:1044–1102,1152,1200,1248,1296,1344,1395`.

The two item stats use separate inclusive rolls within the chosen row's ranges, each floored at zero. Durability rolls within its bounds with a minimum of 1. Mystery sets the displayed level to `max(1, normal level − 10)` and records the original identity in hidden attributes (`Equipment/EquipmentData.cs:197–220,277–296`).

For products routed through `BlessingBenefits.AddWorkOutput`, both active blessings enable one extra per ten units of the same product. The server keeps `total % 10` and awards `total // 10`. Changing product resets the count (`Items/BlessingBenefits.cs:53–82`, `Network/NewClientSession.cs:42–62`).

