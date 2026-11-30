# Icone dell'inventario: per ogni oggetto che un giocatore può avere addosso, un PNG 256 × 256 con il fondo trasparente in
# gioco/icone/<nome>.png, reso dal modello con lo stesso stile delle anteprime (bande e contorno nero), ma più grasso di
# contorno e inquadrato stretto, perché si legga anche a 64 pixel.
#
#   python asset/blender/icone.py                  tutte
#   python asset/blender/icone.py fermaporta ...   solo quelle indicate
# Serve il modulo bpy (Python 3.13) e Pillow. Le icone della via di fuga 1 sono nell'elenco ICONE qui sotto.
import sys, os, importlib, math, tempfile
import bpy
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import comune as C

USCITA = os.path.join(os.path.dirname(os.path.dirname(QUI)), 'gioco', 'icone')
LATO = 256
SOVRA = 2                      # si rende al doppio e si rimpicciolisce: bordi puliti
CONTORNO = 5.0                 # spessore del contorno nel render al doppio (2,5 pixel nell'icona)

# nome dell'icona: (modulo, oggetto, rotazione su Z in gradi, rotazione su X, azimut, quota, lente)
ICONE = {
    'piede_di_porco':   ('l19_piede_di_porco', 'L19_PiedeDiPorco', -38, 0, 0, 62, 60),
    'lenzuola_sporche': ('l18_biancheria', 'L18_LenzuoloSporco', -15, 0, 20, 34, 60),
    'fermaporta':       ('l20_fermaporta', 'L20_Fermaporta', -32, 0, 18, 32, 60),
    'chiavi_tecnico':   ('l15_mazzo_chiavi', 'L15_MazzoTecnico', -10, 0, 0, 58, 60),
    'lassativo':        ('l21_lassativo', 'L21_Lassativo', -22, 0, 14, 40, 60),
}


def icona(nome):
    modulo, ogg, rz, rx, az, quota, lente = ICONE[nome]
    mod = importlib.import_module(modulo)
    C.nuova_scena()
    mod.costruisci(contorno=False)
    ob = bpy.data.objects[ogg]
    tieni = {ob} | set(ob.children_recursive)
    for o in bpy.context.scene.objects:
        o.hide_render = o not in tieni
    ob.location = (0, 0, 0)
    ob.rotation_euler = (math.radians(rx), 0, math.radians(rz))
    C.prepara_render(LATO * SOVRA, LATO * SOVRA)
    bpy.data.objects['Terra'].hide_render = True          # niente terra e niente ombra: fondo trasparente
    sc = bpy.context.scene
    sc.view_layers[0].freestyle_settings.linesets[0].linestyle.thickness = CONTORNO
    C.stile_cartoon()
    C.inquadra([o for o in tieni if o.type == 'MESH'], az, quota, lente, margine=0.93)
    tmp = os.path.join(tempfile.gettempdir(), f'icona_{nome}.png')
    sc.render.filepath = tmp
    bpy.ops.render.render(write_still=True)
    from PIL import Image
    im = Image.open(tmp).convert('RGBA')
    a = np.array(im)
    a[a[..., 3] < 10] = 0                                  # via gli aloni del filtro antirumore
    im = Image.fromarray(a).resize((LATO, LATO), Image.LANCZOS)
    os.makedirs(USCITA, exist_ok=True)
    im.save(os.path.join(USCITA, nome + '.png'))
    os.remove(tmp)
    print(f'== icona {nome}', flush=True)


if __name__ == '__main__':
    scelte = [a for a in sys.argv[1:] if not a.startswith('-')] or list(ICONE)
    for n in scelte:
        icona(n)
