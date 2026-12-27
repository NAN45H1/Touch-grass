#!/usr/bin/env python3
"""Lock screen pictures, day and night: the grass still plus one line of text with a soft green halo."""
import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter
pics = os.environ.get('XDG_DATA_HOME', os.path.expanduser('~/.local/share')) + '/touch-grass/pictures/'
def make(im, out, text, ink, glow):
    W, H = im.size
    font = ImageFont.truetype('/usr/share/fonts/truetype/noto/NotoSans-SemiBold.ttf', H // 30)
    at = (W // 2, int(H * .90))
    halo = Image.new('L', im.size, 0)
    ImageDraw.Draw(halo).text(at, text, font=font, fill=255, anchor='mm', stroke_width=9, stroke_fill=255)
    halo = halo.filter(ImageFilter.GaussianBlur(9)).point(lambda v: int(v * .75))
    im.paste(Image.new('RGB', im.size, glow), mask=halo)
    ImageDraw.Draw(im).text(at, text, font=font, fill=ink, anchor='mm')
    im.save(pics + out); print(out)
day = Image.open(pics + 'grass-still.png').convert('RGB')
# the same dimming Lite Wallpaper gets at night: contrast -45
night = day.point(lambda v: int(v * .55))
make(day, 'grass-lock.png', 'Gone to touch grass', '#ffffff', '#18340a')
make(night, 'grass-lock-night.png', 'Asleep in the grass', '#e6efdf', '#0f2417')
