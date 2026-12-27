"""npm install --prefix .release/solar @iconify-json/solar@1.2.18 @resvg/resvg-js@2.6.2
Run python tools/gen_solar_icons.py to build the Solar Duo textures.
"""
import json
import os
from pathlib import Path
import tempfile

from PIL import Image
from gen_micromenu_icons import MEDIA, render_svgs
from menu_icon_hd import write_menu_icon

ICONS = {
    "Character": "user-rounded", "Social": "users-group-rounded", "Profession": "wrench",
    "PlayerSpells": "magic-stick", "Achievement": "cup-star", "QuestLog": "clipboard-list",
    "Housing": "home-2", "Guild": "crown", "LFD": "magnifier", "Collections": "diamond",
    "EJ": "book-bookmark", "Store": "shop", "Bags": "backpack", "Volume": "volume-loud",
    "MainMenu": "settings", "Macro": "code-square", "Legacy": "shield-star",
}


def main():
    modules = Path(MEDIA).parents[2] / ".release/solar/node_modules"
    source = modules / "@iconify-json/solar/icons.json"
    catalog = json.loads(source.read_text(encoding="utf8"))["icons"]
    dest = Path(MEDIA) / "SolarDuo"
    os.environ["RESVG_PATH"] = str(modules / "@resvg/resvg-js")
    with tempfile.TemporaryDirectory() as tmp:
        sources = {"Hearthstone": Path(__file__).parent / "source_svg/SolarHearthstone.svg"}
        for key, name in ICONS.items():
            body = catalog[name + "-bold-duotone"]["body"]
            # Raise secondary opacity before rasterizing to preserve edge smoothing.
            body = body.replace('opacity=".5"', 'opacity=".66"')
            sources[key] = Path(tmp, key + ".svg")
            sources[key].write_text(
                '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" '
                'width="24" height="24">' + body + '</svg>', encoding="utf8")
        render_svgs([dict(svg=str(svg), out=str(Path(tmp, key + ".png")), size=1536)
                     for key, svg in sources.items()])
        dest.mkdir(exist_ok=True)
        for key in sources:
            alpha = Image.open(Path(tmp, key + ".png")).getchannel("A")
            write_menu_icon(dest / (key + ".blp"), alpha)


if __name__ == "__main__":
    main()
