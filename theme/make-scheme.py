#!/usr/bin/env python3
"""Makes the Touch Grass colour schemes (day and night) from Breeze Dark and checks text contrast."""
import configparser, os
BASE = '/usr/share/color-schemes/BreezeDark.colors'
looks = {
    'TouchGrass': ('Touch Grass', 'ffffff', '1f2b17 24331a 394826 61773b a1bb57 c0d76c f6f9ea c3cfae ffe14d ff9c8a'),
    'TouchGrassNight': ('Touch Grass Night', 'e6efdf', '18271f 1d3027 2f4a3c 4a6f57 86ad84 a9cfa0 e6efdf a9bba6 f2e08a f0a08c'),
}
white = 'ffffff'
rgb = lambda h: ','.join(str(int(h[i:i+2], 16)) for i in (0, 2, 4))
def lum(h):
    c = [int(h[i:i+2], 16) / 255 for i in (0, 2, 4)]
    c = [x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c]
    return .2126 * c[0] + .7152 * c[1] + .0722 * c[2]
def contrast(a, b):
    a, b = sorted((lum(a), lum(b)))
    return (b + .05) / (a + .05)

for scheme, (name_shown, bare, colours) in looks.items():
    soil, moss, stem, blade, leaf, sprout, dew, dry, butter, bug = colours.split()
    OUT = os.environ.get('XDG_DATA_HOME', os.path.expanduser('~/.local/share')) + f'/color-schemes/{scheme}.colors'
    common = dict(DecorationFocus=leaf, DecorationHover=sprout, ForegroundActive=sprout, ForegroundInactive=dry,
                  ForegroundLink=sprout, ForegroundNegative=bug, ForegroundNeutral=butter, ForegroundNormal=dew,
                  ForegroundPositive=leaf, ForegroundVisited=dry)
    sets = {
        'Button': dict(BackgroundNormal=stem, BackgroundAlternate=blade, ForegroundPositive=sprout),
        'Complementary': dict(BackgroundNormal=moss, BackgroundAlternate=stem, ForegroundNormal=bare, DecorationFocus=butter),
        'Header': dict(BackgroundNormal=moss, BackgroundAlternate=soil),
        'Header][Inactive': dict(BackgroundNormal=soil, BackgroundAlternate=moss),
        # Selection sits on Blade, so its coloured text is lighter than elsewhere
        'Selection': dict(BackgroundNormal=blade, BackgroundAlternate=blade, ForegroundNormal=white, ForegroundInactive=white,
                          ForegroundActive=white, ForegroundLink=white, ForegroundVisited=white, ForegroundNegative='fff6f4',
                          ForegroundNeutral='fffbe0', ForegroundPositive=white),
        'Tooltip': dict(BackgroundNormal=moss, BackgroundAlternate=soil),
        'View': dict(BackgroundNormal=soil, BackgroundAlternate=moss),
        'Window': dict(BackgroundNormal=moss, BackgroundAlternate=stem),
    }
    c = configparser.RawConfigParser(strict=False); c.optionxform = str
    c.read(BASE)
    for name, own in sets.items():
        v = {**common, **own}
        for k, h in v.items():
            c['Colors:' + name][k] = rgb(h)
            if k.startswith('Foreground'):
                r = contrast(h, v['BackgroundNormal'])
                assert r >= 4.5, (name, k, round(r, 2))
    g = c['General']
    for k in [k for k in g if k.startswith('Name')]: del g[k]
    g['Name'] = name_shown; g['ColorScheme'] = scheme
    c['WM'].update(activeBackground=rgb(moss), activeBlend=rgb(dew), activeForeground=rgb(dew),
                   inactiveBackground=rgb(soil), inactiveBlend=rgb(dry), inactiveForeground=rgb(dry))
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, 'w') as f: c.write(f, space_around_delimiters=False)
    print('ok', OUT)
