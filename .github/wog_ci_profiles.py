import json
import sys
from pathlib import Path

path = Path.home() / ".config/vcmi/modSettings.json"
data = json.loads(path.read_text(encoding="utf-8"))
settings = data["presets"]["default"]["settings"]

profiles = {
    "hpp-hota": {
        "ultimate-balance": ["skills-balance", "spells-balance"],
        "wake-of-gods": [
            "mapobjects.dungeonofthedragonmaster",
            "mapobjects.enhanced-war-machines-i.ultimateartillery",
        ],
    },
    "ultimate-dungeon": {
        "hirki-plus-patch": [
            "new luck.objects.creature banks resources",
            "new luck.spells.fortune and misfortune",
            "spells.magic mirror",
            "spells.mirth - sorrow",
            "skills.first aid",
            "skills.sorcery",
        ],
        "hota": ["gamebalance.skills.eagleeye", "gamebalance.skills.learning"],
    },
}

profile = sys.argv[1]
for mod, submods in profiles[profile].items():
    for submod in submods:
        settings.setdefault(mod, {})[submod] = False
        print(f"CI disabled: {mod}.{submod}")

path.write_text(json.dumps(data, indent="\t") + "\n", encoding="utf-8")
