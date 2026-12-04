# Tavola d'insieme: gli oggetti nella stessa scena, con il manichino da 1,75 m per la scala, e accanto tutti i
# personaggi (M1–M5) in quattro file, con le braccia giù. Le misure sono quelle dei modelli: nel gioco le persone sono
# Mondo.SCALA_PERSONE (0,86) e le altezze dell'ambiente Mondo.SCALA_ALTEZZE (0,845) volte tanto, quindi le proporzioni
# fra persone, porta e letto restano queste (a meno del 2%).
import math
from mathutils import Matrix, Vector
import comune as C

# dove cominciano le file dei personaggi, quanto stanno discosti e quante file
X_FILE = 4.15
PASSO = 0.68
FILE = 4
FONDO_FILE = 0.55        # la fila di dietro, dal muro
TRA_FILE = 1.0
BRACCIA_GIU = 62         # gradi sotto l'orizzontale (le pance tonde: non di più)


def _braccia_giu(ao):
    """Abbassa le braccia della T-pose ruotando le spalle dell'armatura (le mesh seguono i pesi)."""
    import bpy
    bpy.context.view_layer.update()
    for lato in ('Left', 'Right'):
        pb = ao.pose.bones[lato + 'UpperArm']
        mano = ao.pose.bones[lato + 'Hand']
        h = pb.head.copy()
        d = (mano.head - h).normalized()
        s = 1 if d.x > 0 else -1
        a = math.radians(BRACCIA_GIU)
        voluto = Vector((s * math.cos(a), 0.0, -math.sin(a)))
        r = d.rotation_difference(voluto).to_matrix().to_4x4()
        pb.matrix = Matrix.Translation(h) @ r @ Matrix.Translation(-h) @ pb.matrix
        bpy.context.view_layer.update()


def personaggi():
    """Tutti i personaggi armati, con le braccia giù, girati verso +Y; restituisce [(armatura, mesh, cima)]."""
    import scheletro as S
    import esporta_personaggi as E
    C.collezione('Personaggi (anteprima)')
    out = []
    for nome, dati in E.elenco().items():
        if nome.endswith('_SenzaBorsa'):
            continue
        ao, ob, _ = S.personaggio_animabile(nome, **dati)
        _braccia_giu(ao)
        ao.rotation_euler.z = math.pi
        out.append((ao, ob, max(v.co.z for v in ob.data.vertices)))
    return out


def costruisci(mod):
    porta = mod['A3'].costruisci(contorno=False)
    letto = mod['B1'].costruisci(contorno=False)
    tele = mod['I1'].costruisci(contorno=False)
    chiave = mod['L1'].costruisci(contorno=False)
    figure = personaggi()

    letto['radici'][0].location = (2.45, 0.53, 0)
    letto['radici'][0].rotation_euler.z = math.pi
    tele['radici'][0].location = (1.05, 0.1, 2.35)
    chiave['radici'][0].location = (0.35, 1.35, 0)
    chiave['radici'][0].rotation_euler.z = math.radians(25)

    # i più alti dietro; in ogni fila in ordine di statura, sfalsati di mezzo passo fra una fila e l'altra
    figure.sort(key=lambda f: -f[2])
    per_fila = math.ceil(len(figure) / FILE)
    fine = X_FILE
    for r in range(FILE):
        fila = figure[r * per_fila:(r + 1) * per_fila]
        for i, (ao, ob, _) in enumerate(fila):
            ao.location = (X_FILE + PASSO * (i + 0.5 * (r % 2)), FONDO_FILE + TRA_FILE * r, 0)
            fine = max(fine, ao.location.x)
    fine += 0.8

    C.collezione('Anteprima (non si esporta)')
    a = 0.53
    cont = [
        C.box_da('pavimento', (-1.6, -0.6, -0.08), (fine, max(2.2, FONDO_FILE + TRA_FILE * (FILE - 1) + 0.7), 0), 'pavimento', smussa=0.02),
        C.box_da('muro', (-1.6, -0.1, 0), (fine, 0.1, 2.75), 'intonaco', smussa=0.01),
        C.box_da('zoccolo_sx', (-1.6, 0.1, 0), (-a - 0.04, 0.106, 1.2), 'zoccolo', smussa=0),
        C.box_da('zoccolo_dx', (a + 0.04, 0.1, 0), (fine, 0.106, 1.2), 'zoccolo', smussa=0),
        C.manichino((0.95, 0.85, 0)),
    ]
    C.buca(cont[1], 'vano', (2 * a, 0.4, 2.18), (0, 0, 1.09))

    def posa():
        chiave['radici'][0].location.z = 0.017
        porta['pezzi']['blindo'].rotation_euler.z = math.radians(100)
        tele['pezzi']['testa'].rotation_euler = (math.radians(-25), 0, math.radians(18))

    return {
        'nome': 'insieme', 'radici': [],
        'viste': [dict(nome='', azimut=172, quota=27, lente=45, posa=posa, inquadra=cont, margine=0.96, lato=(3200, 1100))],
    }
