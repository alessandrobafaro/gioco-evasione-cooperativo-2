# L23 · Borsa del ghiaccio dell'infermeria (via di fuga 1): il medico la va a prendere in degenza e la mette in testa a D,
# steso sul lettino dopo il pugno alle docce. Quei secondi bastano a D per prendere il lassativo (L21).
# La borsa del ghiaccio di una volta: sacca tonda di tela gommata a quadretti azzurri e bianchi, schiacciata come un
# cuscino, con il tappo d'alluminio a vite in mezzo.
# Oggetto da raccogliere (lo tiene in mano il medico; si può anche prendere). SCALA: grandezza vera, Ø 24 cm.
#
# Oggetti per il gioco (uno, nessuna parte mobile: il tappo è fuso):
#   L23_BorsaGhiaccio  appoggiata sul piano XY con il tappo in alto; origine al centro della base (z = 0 è dove poggia).
#                      In testa a un personaggio sdraiato va con la base sulla fronte.
import math
import bmesh
import comune as C

NOME = 'L23-borsa-ghiaccio'
RB = 0.12                      # raggio della sacca
HB = 0.11                      # altezza della sacca

C.colori({
    'l23_azzurro': ('#4C86C8', 0.70, 0),
    'l23_bianco':  ('#F3F2EC', 0.70, 0),
})


def _sacca(nome):
    """Sfera schiacciata con le facce a scacchi azzurri e bianchi (18 spicchi × 12 anelli)."""
    seg, anelli = 18, 12
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=anelli, radius=1.0)
    for v in bm.verts:
        x, y, z = v.co
        z = z * 0.5 + 0.5                                  # da 0 a 1
        z = z ** 1.15                                      # il fondo più piatto, appoggiato
        v.co = (x * RB, y * RB, z * HB)
    bm.normal_update()
    ob = C._oggetto(nome, bm, 'l23_azzurro', (0, 0, 0), (0, 0, 0), 0, 1)
    me = ob.data
    me.materials.append(C.materiale('l23_bianco'))
    for f in me.polygons:
        c = f.center
        i = int((math.atan2(c.y, c.x) + math.pi) / (2 * math.pi) * seg) % seg
        j = int(c.z / HB * anelli)
        f.material_index = (i + j) % 2
    return ob


def costruisci(contorno=True):
    C.collezione('L23 Borsa del ghiaccio')
    p = [_sacca('sacca')]
    # collo arricciato e tappo a vite d'alluminio
    p.append(C.toro('collo', 0.042, 0.014, (0, 0, HB - 0.004), 'l23_azzurro', schiaccia=0.8, seg=16))
    p.append(C.cil('ghiera', 0.046, 0.016, (0, 0, HB + 0.012), 'alluminio', smussa=0.004, seg=20))
    p.append(C.cil('tappo', 0.04, 0.022, (0, 0, HB + 0.03), 'alluminio', smussa=0.006, seg=20))
    for k in range(10):
        a = 2 * math.pi * k / 10
        p.append(C.box(f'zigrino{k}', (0.006, 0.01, 0.018), (0.041 * math.cos(a), 0.041 * math.sin(a), HB + 0.03), 'acciaio_anello', smussa=0,
                       rot=(0, 0, a)))
    borsa = C.unisci('L23_BorsaGhiaccio', p, (0, 0, 0), angolo_liscio=75)      # la tela è morbida: niente spigoli

    def posa():
        borsa.rotation_euler.z = math.radians(10)

    return {
        'nome': NOME, 'radici': [borsa], 'contorno': [],
        'viste': [dict(nome='', azimut=18, quota=30, lente=60, posa=posa, inquadra=[borsa], margine=0.8, lato=(1000, 900))],
    }
