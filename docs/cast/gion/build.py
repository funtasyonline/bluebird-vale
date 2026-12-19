"""Run with Python 3 and NumPy from anywhere in the checkout."""
import importlib
import sys

PETS = ("wood_rat", "metal_slug", "water_spider", "fire_beetle", "earth_slime",
        "light_bull", "dark_sheep", "metal_rat", "earth_hedgehog",
        "metal_spider", "earth_butterfly", "metal_wolf", "earth_lion",
        "fire_bull", "earth_poli", "fire_crab", "mud_eagle",
        "dark_beetle", "angel_butterfly", "light_mouse", "black_bull",
        "night_monkey", "wisp", "evil_vulture", "light_beetle",
        "light_sheep", "night_eagle")

if __name__ == "__main__":
    sys.dont_write_bytecode = True
    for pet in sys.argv[1:] or PETS:
        if pet not in PETS:
            raise SystemExit("Unknown species " + pet)
        sculpt = importlib.import_module(pet).build()
        assert sculpt.id == pet
        sculpt.export()
