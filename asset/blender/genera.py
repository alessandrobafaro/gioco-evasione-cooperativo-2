# Costruisce gli asset: per ciascuno salva il .blend, esporta il .glb (e l'.fbx se serve) e fa le anteprime.
# Ogni oggetto è un file <lettera><numero>_<nome>.py in questa cartella: il codice (B1, A3, ...) viene dal nome.
#
#   python asset/blender/genera.py            tutti, più la tavola d'insieme e le tavole per categoria
#   python asset/blender/genera.py B1 L1      solo quelli indicati
#   python asset/blender/genera.py C          tutti quelli di una categoria
#   python asset/blender/genera.py B1 --veloce   anteprime piccole, per provare
#   python asset/blender/genera.py TAVOLE     rifà solo l'insieme e le tavole, dalle anteprime che ci sono
# Le anteprime dei singoli oggetti restano sul computer (.gitignore): nel repository ci sono solo le tavole e l'insieme.
# Una tavola si rifà solo se ci sono le anteprime di tutta la sua categoria: genera.py C (o tutto), poi TAVOLE.
#   blender -b -P asset/blender/genera.py -- B1   la stessa cosa con Blender installato
# Serve il modulo bpy (pip install bpy, Python 3.13) oppure Blender.
import sys, os, re, importlib

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import comune as C


def _chiave(codice):
    return codice[0], int(codice[1:])


OGGETTI = {}
for f in os.listdir(QUI):
    m = re.match(r'^([a-z])(\d+)_\w+\.py$', f)
    if m:
        OGGETTI[m.group(1).upper() + m.group(2)] = f[:-3]
OGGETTI = dict(sorted(OGGETTI.items(), key=lambda kv: _chiave(kv[0])))

arg = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
veloce = '--veloce' in arg
richiesti = [a.upper() for a in arg if not a.startswith('--')]
tutto = not richiesti
tavole = tutto or 'TAVOLE' in richiesti
scelti = []
for r in richiesti:
    if r in OGGETTI:
        scelti.append(r)
    elif len(r) == 1 and r.isalpha():
        scelti += [k for k in OGGETTI if k[0] == r]
    elif r != 'TAVOLE':
        sys.exit(f'codice sconosciuto: {r}')
if tutto:
    scelti = list(OGGETTI)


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


for codice in scelti:
    mod = importlib.import_module(OGGETTI[codice])
    C.nuova_scena()
    info = mod.costruisci()
    C.salva_blend(info['nome'])
    C.esporta_glb(info['nome'], info['radici'])
    if info.get('fbx'):
        C.esporta_fbx(info['nome'], info['radici'])
    anteprime(info)
    print(f'== {codice} fatto: {info["nome"]}', flush=True)

if tavole:
    import insieme as I
    C.nuova_scena()
    anteprime(I.costruisci({k: importlib.import_module(OGGETTI[k]) for k in ('A3', 'B1', 'I1', 'L1')}))
    print('== insieme fatto')
    # una tavola per categoria, con le anteprime che ci sono
    png = sorted(f for f in os.listdir(C.DIR_ANTEPRIME) if f.endswith('.png') and not f.startswith(('tavola', 'insieme')))
    for lettera in sorted({f[0] for f in png if re.match(r'^[A-Z]\d', f)}):
        fs = sorted((f for f in png if re.match(rf'^{lettera}\d+-', f)), key=lambda f: int(re.match(r'^[A-Z](\d+)', f).group(1)))
        mancano = [k for k in OGGETTI if k[0] == lettera and not any(f.startswith(k + '-') for f in fs)]
        if mancano:
            print(f'== tavola {lettera} NON rifatta, mancano le anteprime di {" ".join(mancano)} (genera.py {lettera})')
            continue
        C.tavola([os.path.join(C.DIR_ANTEPRIME, f) for f in fs], os.path.join(C.DIR_ANTEPRIME, f'tavola-{lettera}.png'),
                 colonne=5 if len(fs) > 12 else 4 if len(fs) > 6 else 3, lato=440)
        print(f'== tavola {lettera}: {len(fs)} immagini')
