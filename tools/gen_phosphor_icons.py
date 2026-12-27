"""Install with npm install --prefix .release/phosphor @phosphor-icons/core@2.1.1 @resvg/resvg-js
then run python tools/gen_phosphor_icons.py to rebuild the filled theme.
"""
import os
from pathlib import Path
import shutil
import tempfile

from PIL import Image, ImageOps
from gen_micromenu_icons import MEDIA, render_svgs, write_blp

ICONS = {
    "Character": "user", "Social": "users", "Profession": "hammer",
    "PlayerSpells": "magic-wand", "Achievement": "trophy", "QuestLog": "scroll",
    "Housing": "house", "Guild": "castle-turret", "LFD": "magnifying-glass",
    "Collections": "treasure-chest", "EJ": "book-open-text", "Store": "shopping-bag",
    "Bags": "backpack", "Volume": "speaker-high", "MainMenu": "gear",
    "Macro": "terminal-window", "Legacy": "shield-star",
}


def main():
    modules = Path(MEDIA).parents[2] / ".release/phosphor/node_modules"
    source = modules / "@phosphor-icons/core"
    dest = Path(MEDIA) / "Phosphor"
    os.environ["RESVG_PATH"] = str(modules / "@resvg/resvg-js")
    with tempfile.TemporaryDirectory() as tmp:
        render_svgs([dict(svg=str(source / "assets/fill" / (svg + "-fill.svg")),
                          out=str(Path(tmp, key + ".png")), size=1024)
                     for key, svg in ICONS.items()])
        dest.mkdir(exist_ok=True)
        shutil.copyfile(source / "LICENSE", dest / "LICENSE.txt")
        for key in ICONS:
            alpha = Image.open(Path(tmp, key + ".png")).getchannel("A")
            # Fit without stretching, leaving four transparent pixels per side.
            mask = ImageOps.pad(alpha.crop(alpha.getbbox()), (120, 120), Image.LANCZOS)
            img = Image.new("RGBA", (128, 128), "white")
            img.putalpha(ImageOps.expand(mask, 4))
            write_blp(dest / (key + ".blp"), img, (255, 255, 255))


if __name__ == "__main__":
    main()
