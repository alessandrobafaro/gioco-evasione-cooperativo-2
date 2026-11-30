# L20 · Fermaporta (via di fuga 1): il cuneo di gomma che nell'ora d'aria tiene aperta la porta del cortile dell'Ala B, e
# che poi tiene aperta la porta blindata del gruppo elettrogeno, che si chiude da sola.
# Oggetto da raccogliere. SCALA: grandezza vera, come in pianta (34 × 16 cm, alto 8,5 cm): un cuneo grosso da porte
# pesanti, di gomma gialla, con le righe nere antiscivolo sulla rampa e il foro per prenderlo in mano nella parte alta.
#
# Oggetti per il gioco (uno, nessuna parte mobile):
#   L20_Fermaporta  appoggiato sul piano XY: la punta sottile verso +X (è quella che va sotto la porta), la parte alta
#                   con il foro verso -X. Origine al centro della base (z = 0 è dove poggia), così si mette direttamente
#                   sul pavimento. Sotto una porta: la punta sotto il bordo libero dell'anta, il cuneo alto 1,2 cm in
#                   punta e 8,5 cm dietro.
import math
import bmesh
import comune as C

NOME = 'L20-fermaporta'
LX, LY = 0.34, 0.16
HA, HP = 0.085, 0.012          # altezza dietro e in punta

C.colori({
    'l20_gomma': ('#F2B22E', 0.75, 0),
})


def _quota(x):
    """Quota della rampa sopra il punto x."""
    return HA - (x + LX / 2) * (HA - HP) / LX


def _cuneo(nome):
    prof = [(-LX / 2, 0.0), (LX / 2, 0.0), (LX / 2, HP), (-LX / 2 + 0.03, _quota(-LX / 2 + 0.03)), (-LX / 2, HA - 0.012)]
    bm = bmesh.new()
    a = [bm.verts.new((x, -LY / 2, z)) for x, z in prof]
    b = [bm.verts.new((x, LY / 2, z)) for x, z in prof]
    bm.faces.new(a[::-1])
    bm.faces.new(b)
    n = len(prof)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, 'l20_gomma', (0, 0, 0), (0, 0, 0), 0.012, 3)


def costruisci(contorno=True):
    C.collezione('L20 Fermaporta')
    p = []
    corpo = _cuneo('cuneo')
    # foro per le dita nella parte alta, da parte a parte
    C.buca(corpo, 'foro', (0.065, LY + 0.1, 0.028), (-LX / 2 + 0.065, 0, 0.042))
    p.append(corpo)
    # righe nere antiscivolo sulla rampa
    ang = math.atan((HA - HP) / LX)
    for k, x in enumerate((-0.02, 0.025, 0.07, 0.115)):
        p.append(C.box(f'riga{k}', (0.016, LY - 0.035, 0.008), (x, 0, _quota(x) + 0.001), 'gomma_nera', smussa=0.003, seg=1,
                       rot=(0, ang, 0)))
    # bordino nero sul fondo (la suola di gomma)
    p.append(C.box_da('suola', (-LX / 2 + 0.006, -LY / 2 + 0.006, 0.0), (LX / 2 - 0.004, LY / 2 - 0.006, 0.008), 'gomma_nera', smussa=0.003, seg=1))
    ferma = C.unisci('L20_Fermaporta', p, (0, 0, 0))

    def posa():
        ferma.rotation_euler.z = math.radians(-28)

    return {
        'nome': NOME, 'radici': [ferma], 'contorno': [],
        'viste': [dict(nome='', azimut=20, quota=30, lente=60, posa=posa, inquadra=[ferma], margine=0.8, lato=(1100, 900))],
    }
