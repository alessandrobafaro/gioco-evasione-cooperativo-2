# F3 · Bacheca delle chiavi numerate della sala controllo: armadietto a muro con l'anta a vetri, dodici ganci
# su due file, ciascuno con la sua targhetta numerata e la sua chiave (una per reparto, con la medaglietta colorata).
# Misure: 1,10 × 0,80 m, profonda 11 cm; si appende con il centro a circa 1,55 m da terra.
#
# Oggetti per il gioco:
#   F3_Bacheca           origine sul muro (piano y = 0) al centro del retro; sporge verso -Y
#   F3_Anta              figlia della bacheca, perno sull'asse delle cerniere (spigolo sinistro);
#                        si apre ruotando su Z da 0 a -110°
#   F3_Chiave_01…12      figlie della bacheca, origine nel punto in cui la chiave è appesa al gancio (si possono
#                        togliere, o far dondolare su X e Y). Numerate da sinistra a destra, fila alta poi fila bassa.
import math
import bpy
import comune as C

NOME = 'F3-bacheca-chiavi'
W, H, D = 1.10, 0.80, 0.11
YF = -D + 0.02              # faccia davanti del mobile (dove batte l'anta)
YB = -0.018                 # fondo interno
PERNO = (-W / 2 - 0.005, -D - 0.005)
COLONNE, PASSO = 6, 0.165
FILE = (0.21, -0.165)        # quota dei ganci, fila alta e fila bassa
MEDAGLIETTE = ['rosso_etichetta', 'plastica_blu', 'plastica_verde', 'plastica_gialla', 'plastica_arancio', 'plastica_bianca']


def scritta(nome, s, alto, loc, rot, mat, res=2):
    """Scritta piatta (una faccia sola, pochi triangoli): va staccata di un paio di millimetri dalla superficie."""
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.align_x = 'CENTER'
    cu.align_y = 'CENTER'
    cu.resolution_u = res
    tmp = bpy.data.objects.new(nome + '_t', cu)
    C._coll.objects.link(tmp)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
    bpy.data.objects.remove(tmp)
    bpy.data.curves.remove(cu)
    me.materials.clear()
    me.materials.append(C.materiale(mat))
    ob = bpy.data.objects.new(nome, me)
    C._coll.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = rot
    return ob


def anello(nome, R, r, loc, mat, rot=(0, 0, 0)):
    """Toro leggero (pochi segmenti) per gli anelli piccoli."""
    return C._oggetto(nome, C._toro(R, r, 12, 6), mat, loc, rot, 0, 1)


DAVANTI = (math.pi / 2, 0, 0)


def _chiave(i, x, z, colore):
    """Chiave appesa al gancio in (x, z): occhio ad anello, canna, mappa a due denti e medaglietta colorata."""
    p = []
    yk = -0.05
    zc = z - 0.024                      # centro dell'occhio: il gancio passa nel foro, in alto
    p.append(anello(f'occhio{i}', 0.025, 0.0075, (x, yk, zc), 'ottone', rot=DAVANTI))
    p.append(C.cil(f'collare{i}', 0.012, 0.012, (x, yk, zc - 0.035), 'ottone', seg=8))
    p.append(C.cil(f'canna{i}', 0.0075, 0.11, (x, yk, zc - 0.09), 'ottone', seg=8))
    p.append(C.box_da(f'mappa{i}', (x, yk - 0.004, zc - 0.142), (x + 0.032, yk + 0.004, zc - 0.115), 'ottone', smussa=0.003, seg=1))
    p.append(C.box_da(f'dente{i}', (x + 0.016, yk - 0.004, zc - 0.115), (x + 0.032, yk + 0.004, zc - 0.102), 'ottone', smussa=0.003, seg=1))
    # medaglietta appesa dietro la chiave, un po' di lato
    p.append(C.box(f'medaglietta{i}', (0.042, 0.006, 0.065), (x - 0.024, yk + 0.016, z - 0.06), colore, smussa=0.008, seg=1, rot=(0, math.radians(-16), 0)))
    return C.unisci(f'F3_Chiave_{i:02d}', p, (x, yk, z))


def costruisci(contorno=True):
    C.collezione('F3 Bacheca chiavi')
    p = []
    a, h = W / 2, H / 2
    # cassa: fondo e quattro fianchi, con il fondo interno scuro
    p.append(C.box_da('retro', (-a, YB, -h), (a, 0, h), 'grigio_armadio', smussa=0.008))
    p.append(C.box_da('fondo_interno', (-a + 0.02, YB - 0.004, -h + 0.02), (a - 0.02, YB, h - 0.02), 'ferro_scuro', smussa=0.003))
    for nome, q0, q1 in (('fianco_sx', (-a, YF, -h), (-a + 0.02, 0, h)), ('fianco_dx', (a - 0.02, YF, -h), (a, 0, h)),
                         ('cielo', (-a, YF, h - 0.02), (a, 0, h)), ('fondo', (-a, YF, -h), (a, 0, -h + 0.02))):
        p.append(C.box_da(nome, q0, q1, 'grigio_armadio', smussa=0.008))
    # ganci con la targhetta numerata sopra
    chiavi = []
    for r, z in enumerate(FILE):
        for c in range(COLONNE):
            i = r * COLONNE + c + 1
            x = -PASSO * (COLONNE - 1) / 2 + c * PASSO
            p.append(C.box(f'targa{i}', (0.08, 0.006, 0.05), (x, YB - 0.007, z + 0.075), 'targhetta', smussa=0.005, seg=1))
            p.append(scritta(f'num{i}', str(i), 0.04, (x, YB - 0.0115, z + 0.075), DAVANTI, 'inchiostro'))
            p.append(C.cil(f'gancio{i}', 0.006, 0.05, (x, YB - 0.025, z), 'ferro_medio', asse='Y', seg=8))
            p.append(C.sfera(f'punta{i}', 0.009, (x, YB - 0.05, z + 0.003), 'ferro_medio', seg=6))
            chiavi.append(_chiave(i, x, z, MEDAGLIETTE[c]))
    # cerniere fisse
    for z in (-h + 0.12, h - 0.12):
        p.append(C.box_da(f'aletta{z}', (-a - 0.012, YF - 0.01, z - 0.035), (-a + 0.004, YF + 0.02, z + 0.035), 'ferro_medio', smussa=0.004))
    bacheca = C.unisci('F3_Bacheca', p, (0, 0, 0))

    # anta: cornice in lamiera, vetro, maniglietta con la serratura, targa CHIAVI e cerniere
    q = []
    y0, y1 = -D, YF
    b = 0.06
    for nome, u0, v0, u1, v1 in (('sx', -a, -h, -a + b, h), ('dx', a - b, -h, a, h), ('basso', -a + b, -h, a - b, -h + b), ('alto', -a + b, h - b - 0.02, a - b, h)):
        q.append(C.box_da(f'cornice_{nome}', (u0, y0, v0), (u1, y1, v1), 'grigio_armadio', smussa=0.007))
    q.append(C.box_da('vetro', (-a + b - 0.01, y0 + 0.006, -h + b - 0.01), (a - b + 0.01, y1 - 0.006, h - b - 0.01), 'vetro', smussa=0))
    q.append(C.box_da('targa_chiavi', (-0.12, y0 - 0.004, h - 0.07), (0.12, y0, h - 0.015), 'targhetta', smussa=0.005))
    q.append(scritta('scritta_chiavi', 'CHIAVI', 0.04, (0, y0 - 0.0065, h - 0.0425), DAVANTI, 'inchiostro'))
    q.append(C.box_da('pomolo_base', (a - 0.05, y0 - 0.012, -0.06), (a - 0.016, y0, 0.06), 'ferro_medio', smussa=0.006))
    q.append(C.cil('serratura', 0.011, 0.012, (a - 0.033, y0 - 0.017, 0.025), 'ottone', asse='Y', seg=10))
    q.append(C.box_da('presa', (a - 0.042, y0 - 0.035, -0.045), (a - 0.024, y0 - 0.012, -0.005), 'ferro_scuro', smussa=0.005))
    for z in (-h + 0.12, h - 0.12):
        q.append(C.cil(f'cerniera{z}', 0.009, 0.07, (PERNO[0], PERNO[1], z), 'ferro_medio', seg=8))
    anta = C.unisci('F3_Anta', q, (PERNO[0], PERNO[1], 0))
    C.figlio(anta, bacheca)
    for k in chiavi:
        C.figlio(k, bacheca)

    cont = []
    if contorno:
        cont = C.parete(-1.7, 1.0, 0.75, 2.35)

    def posa():
        bacheca.location.z = 1.55
        anta.rotation_euler.z = math.radians(-105)
        chiavi[8].rotation_euler.x = math.radians(12)       # una chiave appena toccata che dondola

    return {
        'nome': NOME, 'radici': [bacheca], 'contorno': cont, 'pezzi': {'anta': anta, **{f'chiave_{i + 1:02d}': k for i, k in enumerate(chiavi)}},
        'viste': [dict(nome='', azimut=28, quota=8, lente=50, posa=posa, inquadra=[bacheca, anta], margine=0.86, lato=(1200, 1000))],
    }
