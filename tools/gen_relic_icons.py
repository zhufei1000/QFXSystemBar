"""npm install --prefix .release/relic @iconify-json/game-icons@1.2.4 @resvg/resvg-js@2.6.2
Run python tools/gen_relic_icons.py to build the Relic textures.
"""
import json
import os
from pathlib import Path
import tempfile

from PIL import Image
from gen_micromenu_icons import MEDIA, render_svgs
from menu_icon_hd import write_menu_icon

ICONS = {
    "Character": "overlord-helm",
    "Social": "minions",
    "Profession": "sword-smithing",
    "PlayerSpells": "book-aura",
    "Achievement": "laurel-crown",
    "QuestLog": "scroll-quill",
    "Housing": "mushroom-house",
    "Guild": "winged-shield",
    "LFD": "dungeon-gate",
    "Collections": "open-treasure-chest",
    "EJ": "evil-book",
    "Store": "shop",
    "Bags": "pouch-with-beads",
    "Volume": "hunting-horn",
    "MainMenu": "gears",
    "Macro": "tied-scroll",
    "Legacy": "sword-in-stone",
    "Hearthstone": "rune-stone",
}


def main():
    modules = Path(MEDIA).parents[2] / ".release/relic/node_modules"
    source = modules / "@iconify-json/game-icons/icons.json"
    catalog = json.loads(source.read_text(encoding="utf8"))["icons"]
    dest = Path(MEDIA) / "Relic"
    os.environ["RESVG_PATH"] = str(modules / "@resvg/resvg-js")
    with tempfile.TemporaryDirectory() as tmp:
        sources = {}
        for key, name in ICONS.items():
            body = catalog[name]["body"]
            sources[key] = Path(tmp, key + ".svg")
            sources[key].write_text(
                '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" '
                'width="512" height="512">' + body + '</svg>', encoding="utf8")
        render_svgs([dict(svg=str(svg), out=str(Path(tmp, key + ".png")), size=1536)
                     for key, svg in sources.items()])
        dest.mkdir(exist_ok=True)
        for key in sources:
            alpha = Image.open(Path(tmp, key + ".png")).getchannel("A")
            write_menu_icon(dest / (key + ".blp"), alpha)


if __name__ == "__main__":
    main()
