"""Shared 256px alpha-mask pipeline for tintable micro menu themes."""
from PIL import Image
from gen_white_icon import MIP_SIZES, write_dxt5_blp


def write_menu_icon(path, alpha):
    art = alpha.crop(alpha.getbbox())
    # Center the visible artwork. Limit aspect correction to narrow and
    # wide silhouettes so the 30px bar has a consistent cap height.
    width = max(196, min(248, round(240 * art.width / art.height)))
    canvas = Image.new("L", (1536, 1536))
    canvas.paste(art.resize((width * 6, 1440), Image.LANCZOS),
                 ((256 - width) * 3, 48))
    # Resample each level independently, avoiding repeated box blur.
    levels = []
    for size in MIP_SIZES:
        img = Image.new("RGBA", (size, size), "white")
        img.putalpha(canvas.resize((size, size), Image.LANCZOS))
        levels.append(img)
    write_dxt5_blp(path, levels)
