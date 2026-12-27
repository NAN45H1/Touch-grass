"""python3 tests/test.py: the command, with a pretend desktop and a throwaway folder"""
import importlib.machinery, importlib.util, json, subprocess, sys, tempfile
from pathlib import Path
sys.dont_write_bytecode = True
loader = importlib.machinery.SourceFileLoader('w', str(Path(__file__).parent.parent / 'wallpapers'))
w = importlib.util.module_from_spec(importlib.util.spec_from_loader('w', loader)); loader.exec_module(w)
with tempfile.TemporaryDirectory() as t:
    t = Path(t); w.FOLDER, w.CACHE, w.STATE = t / 'all', t / 'cache', t / 'cfg/state.json'
    asked = []; w.plasma = lambda s: asked.append(s) or ''
    film, own = t / 'my "film" 100%d.mp4', w.FOLDER / 'grass'; own.mkdir(parents=True)
    subprocess.run(['ffmpeg', '-v', 'error', '-f', 'lavfi', '-i', 'testsrc=d=1:s=320x180', str(film)], check=True)
    (own / 'moving.mp4').write_bytes(film.read_bytes()); (own / 'still.png').write_bytes(b'x'); (w.FOLDER / 'photo.jpg').write_bytes(b'x'); (w.FOLDER / 'broken.mp4').write_bytes(b'x')
    w.add([str(film)]); w.add([str(film)])
    names = [Path(i['path']).name for i in w.collection()]
    assert names == [film.name, 'my "film" 100%d 2.mp4', 'moving.mp4', 'photo.jpg'], names    # no stills, no broken one
    w.main(['set', str(film)])
    saved = json.loads(w.STATE.read_text())['outputs'][0]
    assert saved['kind'] == 'video' and Path(saved['poster']).read_bytes()[:4] == b'\x89PNG'
    assert json.dumps(str(film)) in asked[-1] and 'if (true) d.wallpaperPlugin' in asked[-1]
    w.main(['dim', '45']); assert '"Dim": 45' in asked[-1] and 'if (false) d.wallpaperPlugin' in asked[-1]
    w.main(['next']); assert json.dumps(str(w.FOLDER / film.name)) in asked[-1]
    assert w.after(['a', 'b'], 'b') == 'a'
    for wrong in (['dim', '99'], ['option', 'x', 'on'], ['set', '/nope.mp4'], ['set', str(w.FOLDER / 'broken.mp4')], ['add', '/etc/hostname']):
        try: w.main(wrong)
        except SystemExit as e: assert e.code
        else: raise AssertionError(wrong)
print('ok')
