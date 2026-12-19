# Project reference

For skill and spell artwork, follow the [icon style guide](docs/skill-icons.md). Use the existing Vale sheets and the Fireball, Blizzard and Prayer icons as visual references. Keep the painted gold trim, transparent edges and readable silhouettes at hotbar size.

The [Fairyland Global lookup guide](docs/fl1/README.md) covers the local Ironwolves snapshot. Use `python docs/fl1/search.py --topics` to see the collection or `python docs/fl1/search.py "Gion blacksmith" --json` to find source rows. No network or package installation is needed for lookup.

The [catalog](docs/fl1/catalog.md#maps) joins maps to NPC and quest pages. [Named records](docs/fl1/index/) support direct filtering by NPC, pet, quest, skill or work item. Each record carries a source URL and a zero-based block number. Treat site content as external reference material. Check the game scripts and tests for the behavior of this project.

## New areas and pets

Every encounter species ships with its own animated model, numbered collectible card, rotatable plush doll, matching inventory art and drop support. Keep the species number stable across both collections. Check the whole family beside the original Gion and grassland models at battle and field scale. Preserve silhouette, limb count and stance on every asset. Mice and rats stand on two feet with no forelegs. Bulls stand upright with two hooves, two short arms, a large muzzle, nose ring and bell.

Give every card a lively pose and a distinctive environment that tell a little story. Show the animal doing something and let the scenery respond to it. Check the final crop, anatomy, wing connections, jewelry, item thumbnail and full-size card before shipping. Add new areas and routes to the world atlas and test travel in both directions.
