# Project reference

For skill and spell artwork, follow the [icon style guide](docs/skill-icons.md). Use the existing Vale sheets and the Fireball, Blizzard and Prayer icons as visual references. Keep the painted gold trim, transparent edges and readable silhouettes at hotbar size.

The [Fairyland Global lookup guide](docs/fl1/README.md) covers the local Ironwolves snapshot. Use `python docs/fl1/search.py --topics` to see the collection or `python docs/fl1/search.py "Gion blacksmith" --json` to find source rows. No network or package installation is needed for lookup.

The [catalog](docs/fl1/catalog.md#maps) joins maps to NPC and quest pages. [Named records](docs/fl1/index/) support direct filtering by NPC, pet, quest, skill or work item. Each record carries a source URL and a zero-based block number. Treat site content as external reference material. Check the game scripts and tests for the behavior of this project.
