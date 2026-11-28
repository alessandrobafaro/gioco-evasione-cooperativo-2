# L5 · Libro scavato: un vecchio libro rilegato in tela rossa con le pagine scavate a nascondiglio, e la chiave dentro.
# Oggetto da raccogliere. SCALA: grandezza vera, 17 × 24 × 5 cm. Il titolo è "Il conte di Montecristo".
# Sta disteso sul piano XY con il dorso verso -X e la testa verso +Y.
# Oggetti per il gioco:
#   L5_Libro       piatto di sotto, dorso e blocco delle pagine con la cavità; origine al centro dell'ingombro
#   L5_Copertina   figlia del libro, perno sulla cerniera del dorso (asse Y): si apre ruotando su Y da 0 a -180°
#                  (verso negativo = il bordo libero si alza e passa sopra il dorso). Oltre -150° resterebbe
#                  sospesa all'altezza del dorso: nel gioco conviene fermarsi lì.
#   L5_Contenuto   figlia del libro: la chiave nascosta nella cavità (grandezza vera, ottone); si può togliere
#                  o sostituire con un altro oggetto, origine al centro della chiave
import math
import bmesh
import comune as C

NOME = 'L5-libro-scavato'
LX, LY, H = 0.17, 0.24, 0.05            # ingombro del libro chiuso
SPC = 0.004                             # spessore dei piatti
X0 = -LX / 2                            # lato del dorso
CERNIERA = (X0 + 0.006, 0.0, H - SPC / 2)

C.colori({
    'l5_tela': ('#8E2F2A', 0.85, 0),
    'l5_taglio': ('#DCCFAE', 0.90, 0),
})


# ---------------------------------------------------------------- attrezzi di questo file
def scritta(nome, s, alto, spessore, loc, rot, mat, grassetto=0.0006, ris=2):
    """Come C.testo, ma con le curve delle lettere più rade: la metà dei triangoli."""
    import bpy
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.extrude = spessore / 2
    cu.offset = grassetto
    cu.align_x = 'CENTER'
    cu.align_y = 'CENTER'
    cu.resolution_u = ris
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


def toro(nome, R, r, loc, mat, rot=(0, 0, 0), schiaccia=1.0, seg=24, seg_tubo=6):
    """Come C.toro, ma con meno facce attorno al tubo (gli anelli sottili non ne hanno bisogno)."""
    bm = bmesh.new()
    anelli = []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        giro = []
        for j in range(seg_tubo):
            b = 2 * math.pi * j / seg_tubo
            rr = R + r * math.cos(b)
            giro.append(bm.verts.new((rr * math.cos(a), rr * math.sin(a), r * math.sin(b) * schiaccia)))
        anelli.append(giro)
    for i in range(seg):
        A, B = anelli[i], anelli[(i + 1) % seg]
        for j in range(seg_tubo):
            bm.faces.new((A[j], B[j], B[(j + 1) % seg_tubo], A[(j + 1) % seg_tubo]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, loc, rot, 0, 1)


def _libro():
    p = []
    # piatto di sotto e dorso tondo con i nervi dorati
    p.append(C.box_da('piatto_sotto', (X0 + 0.004, -LY / 2, 0), (LX / 2, LY / 2, SPC), 'l5_tela', smussa=0.0015))
    p.append(C.box_da('dorso', (X0 - 0.003, -LY / 2, 0), (X0 + 0.01, LY / 2, H), 'l5_tela', smussa=0.009, seg=4))
    for y in (-0.09, -0.06, 0.06, 0.09):
        p.append(C.box(f'nervo{y}', (0.004, 0.0045, H - 0.02), (X0 - 0.0025, y, H / 2), 'ottone', smussa=0.0018))
    # blocco delle pagine, un po' rientrato rispetto ai piatti, con la cavità scavata
    a, b = (X0 + 0.008, -LY / 2 + 0.004, SPC), (LX / 2 - 0.004, LY / 2 - 0.004, H - SPC)
    pagine = C.box_da('pagine', a, b, 'carta', smussa=0.0015)
    C.buca(pagine, 'cavita', (0.105, 0.185, 0.07), (0.006, 0.0, H - SPC + 0.035 - 0.031))
    p.append(pagine)
    # righe sul taglio delle pagine (davanti, dietro e di lato)
    for k, z in enumerate((0.014, 0.024, 0.034)):
        p.append(C.box_da(f'taglio_dx{k}', (b[0] - 0.0004, a[1] + 0.006, z), (b[0] + 0.0004, b[1] - 0.006, z + 0.0018), 'l5_taglio', smussa=0))
        for y, s in ((a[1], -1), (b[1], 1)):
            p.append(C.box_da(f'taglio_{s}{k}', (a[0] + 0.006, y - 0.0004, z), (b[0] - 0.006, y + 0.0004, z + 0.0018), 'l5_taglio', smussa=0))
    # strisce di pagine tagliate sul fondo della cavità (lo scavo fatto col taglierino)
    for k, (x, y) in enumerate(((0.035, 0.06), (-0.02, -0.07))):
        p.append(C.box(f'ritaglio{k}', (0.018, 0.006, 0.0015), (x, y, H - SPC - 0.031 + 0.0008), 'l5_taglio', smussa=0.0005, rot=(0, 0, 0.5 + k)))
    return C.unisci('L5_Libro', p, (0, 0, H / 2))


def _copertina():
    p = []
    z0, z1 = H - SPC, H
    p.append(C.box_da('piatto_sopra', (X0 + 0.005, -LY / 2, z0), (LX / 2, LY / 2, z1), 'l5_tela', smussa=0.0015))
    p.append(C.box_da('risguardo', (X0 + 0.01, -LY / 2 + 0.005, z0 - 0.0006), (LX / 2 - 0.005, LY / 2 - 0.005, z0), 'carta', smussa=0))
    # cornice dorata, titolo e un fregio
    m, t = 0.012, 0.0022
    xa, xb, ya, yb = X0 + 0.016 + m, LX / 2 - m, -LY / 2 + m, LY / 2 - m
    zz = (z1, z1 + 0.0007)
    for nome, q0, q1 in (('sx', (xa, ya), (xa + t, yb)), ('dx', (xb - t, ya), (xb, yb)), ('giu', (xa, ya), (xb, ya + t)), ('su', (xa, yb - t), (xb, yb))):
        p.append(C.box_da(f'cornice_{nome}', (q0[0], q0[1], zz[0]), (q1[0], q1[1], zz[1]), 'ottone', smussa=0))
    xc = (xa + xb) / 2
    p.append(scritta('titolo1', 'IL CONTE DI', 0.0125, 0.0012, (xc, 0.062, z1 + 0.0004), (0, 0, 0), 'ottone', grassetto=0.0006))
    p.append(scritta('titolo2', 'MONTECRISTO', 0.0145, 0.0012, (xc, 0.038, z1 + 0.0004), (0, 0, 0), 'ottone', grassetto=0.0007))
    p.append(C.box('fregio', (0.018, 0.018, 0.0012), (xc, -0.01, z1 + 0.0006), 'ottone', smussa=0, rot=(0, 0, math.pi / 4)))
    p.append(C.box('fregio_riga', (0.07, 0.0032, 0.0012), (xc, -0.01, z1 + 0.0006), 'ottone', smussa=0))
    return C.unisci('L5_Copertina', p, CERNIERA)


def _chiave():
    """La chiave nascosta: come la L1, ma a grandezza vera e senza etichetta."""
    q = []
    k = 0.5                       # L1 è 2:1
    z = 0.0
    q.append(toro('anello_testa', 0.05 * k, 0.016 * k, (-0.11 * k, 0, z), 'ottone', schiaccia=0.55, seg=20))
    q.append(C.cil('collo', 0.017 * k, 0.04 * k, (-0.05 * k, 0, z), 'ottone', asse='X', smussa=0.002))
    q.append(C.cil('collare', 0.024 * k, 0.012 * k, (-0.04 * k, 0, z), 'ottone', asse='X', smussa=0.002))
    q.append(C.cil('canna', 0.014 * k, 0.2 * k, (0.07 * k, 0, z), 'ottone', asse='X', seg=10))
    for nome, x0, x1, y0 in (('base', 0.10, 0.165, -0.026), ('dente1', 0.10, 0.118, -0.068), ('dente2', 0.127, 0.14, -0.058), ('dente3', 0.148, 0.165, -0.068)):
        q.append(C.box_da(f'mappa_{nome}', (x0 * k, y0 * k, -0.003), (x1 * k, -0.002, 0.003), 'ottone', smussa=0.0015))
    ob = C.unisci('L5_Contenuto', q, (0, 0, 0))
    # adagiata in diagonale sul fondo della cavità
    ob.location = (0.006, 0.0, H - SPC - 0.031 + 0.007 - H / 2)        # fondo della cavità + raggio della canna
    ob.rotation_euler.z = math.radians(68)
    return ob


def costruisci(contorno=True):
    C.collezione('L5 Libro scavato')
    libro = _libro()
    cop = _copertina()
    chiave = _chiave()
    libro.location = (0, 0, 0)
    cop.location = (CERNIERA[0], CERNIERA[1], CERNIERA[2] - H / 2)
    C.figlio(cop, libro)
    C.figlio(chiave, libro)

    def posa(ang):
        def f():
            libro.location.z = H / 2
            libro.rotation_euler.z = math.radians(-8)
            cop.rotation_euler.y = math.radians(ang)
        return f

    tutti = [libro, cop, chiave]
    return {
        'nome': NOME, 'radici': [libro], 'contorno': [], 'pezzi': {'copertina': cop, 'contenuto': chiave},
        'viste': [
            dict(nome='chiuso', azimut=-30, quota=36, lente=60, posa=posa(0), inquadra=tutti, margine=0.78, lato=(1100, 900)),
            dict(nome='aperto', azimut=22, quota=44, lente=60, posa=posa(-118), inquadra=tutti, margine=0.84, lato=(1100, 900)),
        ],
    }
