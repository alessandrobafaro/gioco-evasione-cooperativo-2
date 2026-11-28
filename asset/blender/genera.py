# Costruisce gli asset: per ciascuno salva il .blend, esporta il .glb e fa le anteprime.
#
#   python asset/blender/genera.py            tutti (serve il modulo bpy: pip install bpy)
#   python asset/blender/genera.py B1 L1      solo quelli indicati
#   python asset/blender/genera.py --veloce   anteprime piccole, per provare
#   blender -b -P asset/blender/genera.py -- B1   la stessa cosa con Blender installato
import sys, os, importlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import comune as C

OGGETTI = {
    'B1': 'b1_letto_a_castello',
    'A3': 'a3_porta_cella',
    'I1': 'i1_telecamera',
    'L1': 'l1_chiave',
}

arg = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
veloce = '--veloce' in arg
scelti = [a.upper() for a in arg if not a.startswith('--')] or list(OGGETTI)
insieme = 'INSIEME' in scelti or len(scelti) == len(OGGETTI)
scelti = [s for s in scelti if s in OGGETTI]


def anteprime(info):
    for v in info['viste']:
        w, h = v.get('lato', (1200, 1200))
        if veloce:
            w, h = w // 3, h // 3
        C.prepara_render(w, h)
        C.stile_cartoon()
        if v.get('posa'):
            v['posa']()
        C.inquadra(v['inquadra'], v['azimut'], v['quota'], v.get('lente', 60), v.get('margine', 0.86))
        suff = '-' + v['nome'] if v['nome'] else ''
        C.rendi(os.path.join(C.DIR_ANTEPRIME, info['nome'] + suff + '.png'))


fatti = []
for codice in scelti:
    mod = importlib.import_module(OGGETTI[codice])
    C.nuova_scena()
    info = mod.costruisci()
    C.salva_blend(info['nome'])
    C.esporta_glb(info['nome'], info['radici'])
    anteprime(info)
    print(f'== {codice} fatto: {info["nome"]}')

if insieme:
    import insieme as I
    C.nuova_scena()
    anteprime(I.costruisci({k: importlib.import_module(m) for k, m in OGGETTI.items()}))
    print('== insieme fatto')
    # tavola riassuntiva con tutte le anteprime
    tutte = sorted(f for f in os.listdir(C.DIR_ANTEPRIME) if f.endswith('.png') and f != 'tavola.png')
    tutte.sort(key=lambda f: f == 'insieme.png')
    C.tavola([os.path.join(C.DIR_ANTEPRIME, f) for f in tutte], os.path.join(C.DIR_ANTEPRIME, 'tavola.png'), colonne=3, lato=700)
