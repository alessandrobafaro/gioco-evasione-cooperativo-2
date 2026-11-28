# C6 · Dispensa: scaffale a ripiani con le scorte, sacco di farina, cassa di patate, bidone.
# In pianta gli scaffali corrono lungo i muri della dispensa con 0,45–0,50 m di profondità: il modulo è
# 1,20 × 0,45 m, alto 2,00 m, con cinque ripiani e la crociera dietro; si mette in fila.
#
# Oggetti per il gioco (radici separate, tutte esportate nell'origine; nessuna parte mobile):
#   C6_Scaffale   origine a terra al centro dell'ingombro, davanti verso -Y; le scorte sui ripiani fanno parte della mesh
#   C6_Sacco      sacco di farina da 25 kg, 0,62 × 0,40 × 0,15 m, sdraiato; origine a terra al centro
#   C6_Cassa      cassa di legno a doghe piena di patate, 0,60 × 0,40 × 0,32 m; origine a terra al centro
#   C6_Bidone     bidone di plastica da 120 litri, Ø 0,50 × 0,86 m, con i due tappi; origine a terra al centro
import math
import bpy
import comune as C

NOME = 'C6-dispensa'
SX, SY, SZ = 1.20, 0.45, 2.00
RIPIANI = (0.12, 0.56, 1.0, 1.44, 1.88)

C.colori({
    'c6_zincato':  ('#B9C2C7', 0.45, 0),
    'c6_patate':   ('#C9A064', 0.85, 0),
    'c6_pasta':    ('#3E6FB8', 0.55, 0),
    'c6_latta':    ('#D4473A', 0.45, 0),
    'c6_olio':     ('#E6C94A', 0.45, 0),
    'c6_tappo':    ('#E8E4D8', 0.50, 0),
})


def _testo(nome, s, alto, spessore, loc, rot, mat, grassetto=0.0, risoluzione=2):
    """Come C.testo, ma con le curve delle lettere più rade (le scritte pesano meno)."""
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.extrude = spessore / 2
    cu.offset = grassetto
    cu.align_x = 'CENTER'
    cu.align_y = 'CENTER'
    cu.resolution_u = risoluzione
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


# ---------------------------------------------------------------- scaffale
def _scaffale():
    p = []
    a, b = SX / 2, SY / 2
    # montanti ad angolo con i fori, piedini
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (a - 0.02), sy * (b - 0.02)
            p.append(C.box_da(f'ala_x{sx}{sy}', (x - 0.02, y - 0.02, 0.01), (x + 0.02, y - 0.02 + 0.005 * 2, SZ), 'c6_zincato', smussa=0.002, seg=1))
            p.append(C.box_da(f'ala_y{sx}{sy}', (x - sx * 0.02 - 0.005, y - 0.02, 0.01), (x - sx * 0.02 + 0.005, y + 0.02, SZ), 'c6_zincato', smussa=0.002, seg=1))
            p.append(C.box_da(f'piede{sx}{sy}', (x - 0.03, y - 0.03, 0), (x + 0.03, y + 0.03, 0.012), 'plastica_nera', smussa=0.003, seg=1))
            if sy < 0:
                for k in range(19):
                    z = 0.08 + k * 0.1
                    p.append(C.box_da(f'foro{sx}{k}', (x - 0.009, y - 0.023, z), (x + 0.009, y - 0.019, z + 0.035), 'ferro_scuro', smussa=0))
    # ripiani con il bordo piegato
    for k, z in enumerate(RIPIANI):
        p.append(C.box_da(f'ripiano{k}', (-a + 0.005, -b + 0.005, z - 0.012), (a - 0.005, b - 0.005, z), 'c6_zincato', smussa=0.004, seg=1))
        for s in (-1, 1):
            p.append(C.box_da(f'piega{k}{s}', (-a + 0.005, s * b - 0.012, z - 0.04), (a - 0.005, s * b + 0.002 - (0.014 if s > 0 else 0), z), 'c6_zincato', smussa=0.003, seg=1))
    # crociera dietro
    lung = math.hypot(SX - 0.08, RIPIANI[3] - RIPIANI[0])
    ang = math.atan2(RIPIANI[3] - RIPIANI[0], SX - 0.08)
    for s in (-1, 1):
        p.append(C.box(f'crociera{s}', (lung, 0.006, 0.03), (0, b - 0.006, (RIPIANI[0] + RIPIANI[3]) / 2), 'c6_zincato', smussa=0.002, seg=1, rot=(0, s * ang, 0)))

    # scorte
    z = RIPIANI[0]
    for k, x in enumerate((-0.28, 0.3)):
        p.append(C.box_da(f'sacco_basso{k}', (x - 0.27, -0.18, z), (x + 0.27, 0.18, z + 0.14), 'tela_grezza', smussa=0.05, seg=3))
        p.append(C.box_da(f'sacco_basso_etichetta{k}', (x - 0.1, -0.12, z + 0.13), (x + 0.1, 0.06, z + 0.146), 'carta', smussa=0.004, seg=1))
    z = RIPIANI[1]
    for i in range(2):
        for k in range(5):
            x, y = -0.44 + k * 0.22, -0.09 + i * 0.2
            p.append(C.cil(f'latta{i}{k}', 0.08, 0.19, (x, y, z + 0.095), 'acciaio_anello', seg=12))
            p.append(C.cil(f'etichetta_latta{i}{k}', 0.082, 0.12, (x, y, z + 0.095), 'c6_latta', seg=12))
    z = RIPIANI[2]
    for k in range(7):
        x = -0.5 + k * 0.08
        p.append(C.box_da(f'pasta{k}', (x - 0.033, -0.16, z), (x + 0.033, 0.12, z + 0.2), 'c6_pasta', smussa=0.006, seg=1))
        p.append(C.box_da(f'finestrella{k}', (x - 0.02, -0.164, z + 0.07), (x + 0.02, -0.158, z + 0.15), 'c6_tappo', smussa=0, seg=1))
    for k in range(3):
        x = 0.16 + k * 0.15
        p.append(C.box_da(f'olio{k}', (x - 0.06, -0.12, z), (x + 0.06, 0.06, z + 0.26), 'c6_olio', smussa=0.012, seg=1))
        p.append(C.cil(f'olio_tappo{k}', 0.02, 0.03, (x + 0.03, -0.06, z + 0.27), 'plastica_verde', seg=8))
        p.append(C.box_da(f'olio_manico{k}', (x - 0.035, -0.04, z + 0.26), (x + 0.0, 0.0, z + 0.29), 'c6_olio', smussa=0.006, seg=1))
    z = RIPIANI[3]
    for k, (x, w, h) in enumerate(((-0.36, 0.42, 0.3), (0.1, 0.4, 0.26), (0.42, 0.26, 0.36))):
        p.append(C.box_da(f'cartone{k}', (x - w / 2, -0.17, z), (x + w / 2, 0.17, z + h), 'cartone', smussa=0.012, seg=1))
        p.append(C.box_da(f'nastro{k}', (x - 0.03, -0.172, z + h - 0.09), (x + 0.03, 0.172, z + h + 0.002), 'giallo_sicurezza', smussa=0.002, seg=1))
    z = RIPIANI[4]
    for k, x in enumerate((-0.38, -0.12, 0.14)):
        p.append(C.cil(f'secchio{k}', 0.11, 0.2, (x, -0.02, z + 0.1), 'plastica_bianca', r2=0.12, seg=12))
        p.append(C.cil(f'secchio_coperchio{k}', 0.125, 0.025, (x, -0.02, z + 0.21), 'plastica_rossa' if k != 1 else 'plastica_verde', seg=12))
    p.append(C.box_da('cartone_alto', (0.28, -0.17, z), (0.56, 0.15, z + 0.12), 'cartone', smussa=0.012, seg=1))
    return C.unisci('C6_Scaffale', p, (0, 0, 0))


# ---------------------------------------------------------------- sacco, cassa, bidone
def _sacco():
    p = []
    lx, ly, hz = 0.62, 0.40, 0.15
    p.append(C.box_da('sacco', (-lx / 2 + 0.02, -ly / 2, 0), (lx / 2 - 0.02, ly / 2, hz), 'tela_grezza', smussa=0.06, seg=3))
    # le due bocche cucite, più sottili e piatte
    for s in (-1, 1):
        p.append(C.box_da(f'bocca{s}', (s * (lx / 2 - 0.05) - 0.045, -ly / 2 + 0.02, 0.02), (s * (lx / 2 - 0.05) + 0.045, ly / 2 - 0.02, 0.07), 'tela_grezza', smussa=0.02, seg=2))
        p.append(C.box_da(f'cucitura{s}', (s * (lx / 2 - 0.02) - 0.012, -ly / 2 + 0.03, 0.03), (s * (lx / 2 - 0.02) + 0.012, ly / 2 - 0.03, 0.06), 'coperta_bordo', smussa=0.006, seg=1))
    # stampa: fascia blu e scritta
    p.append(C.box_da('fascia', (-0.2, -0.15, hz - 0.012), (0.2, 0.15, hz + 0.004), 'carta', smussa=0.01, seg=1))
    p.append(C.box_da('righina', (-0.2, 0.08, hz + 0.002), (0.2, 0.11, hz + 0.006), 'c6_pasta', smussa=0, seg=1))
    p.append(_testo('scritta', 'FARINA', 0.075, 0.004, (0, -0.03, hz + 0.006), (0, 0, 0), 'c6_pasta', grassetto=0.002))
    p.append(_testo('kg', '25 kg', 0.04, 0.003, (0, -0.105, hz + 0.006), (0, 0, 0), 'inchiostro', grassetto=0.001))
    return C.unisci('C6_Sacco', p, (0, 0, 0))


def _cassa():
    p = []
    lx, ly, hz = 0.60, 0.40, 0.32
    t = 0.014
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.box_da(f'cantonale{sx}{sy}', (sx * lx / 2 - 0.022, sy * ly / 2 - 0.022, 0), (sx * lx / 2 + 0.022, sy * ly / 2 + 0.022, hz), 'legno_scuro', smussa=0.006, seg=1))
    # doghe sui fianchi lunghi
    for s in (-1, 1):
        for k, z in enumerate((0.02, 0.125, 0.23)):
            p.append(C.box_da(f'doga{s}{k}', (-lx / 2 + 0.02, s * ly / 2 - t / 2, z), (lx / 2 - 0.02, s * ly / 2 + t / 2, z + 0.075), 'legno_chiaro', smussa=0.004, seg=1))
    # testate piene col foro per la mano
    for s in (-1, 1):
        tes = C.box_da(f'testata{s}', (s * lx / 2 - t / 2, -ly / 2 + 0.02, 0.02), (s * lx / 2 + t / 2, ly / 2 - 0.02, hz - 0.01), 'legno_chiaro', smussa=0.004, seg=1)
        C.buca(tes, f'presa{s}', (0.1, 0.1, 0.04), (s * lx / 2, 0, hz - 0.06))
        p.append(tes)
    p.append(C.box_da('fondo', (-lx / 2 + 0.02, -ly / 2 + 0.02, 0.01), (lx / 2 - 0.02, ly / 2 - 0.02, 0.025), 'legno_chiaro', smussa=0.003, seg=1))
    # patate: un mucchio e qualche patata in cima
    p.append(C.box_da('mucchio', (-lx / 2 + 0.03, -ly / 2 + 0.03, 0.03), (lx / 2 - 0.03, ly / 2 - 0.03, hz - 0.05), 'c6_patate', smussa=0.03, seg=1))
    for k, (x, y) in enumerate(((-0.19, -0.1), (-0.06, 0.07), (0.08, -0.08), (0.2, 0.08), (-0.18, 0.11), (0.03, 0.0), (0.18, -0.11))):
        p.append(C.sfera(f'patata{k}', 0.05, (x, y, hz - 0.045), 'c6_patate', seg=8, scala=(1.25, 0.95, 0.8)))
    return C.unisci('C6_Cassa', p, (0, 0, 0))


def _bidone():
    r, h = 0.25, 0.86
    prof = [(0, 0), (r - 0.03, 0), (r - 0.01, 0.01), (r - 0.01, 0.26), (r + 0.006, 0.28), (r + 0.006, 0.3), (r - 0.01, 0.32),
            (r - 0.01, 0.56), (r + 0.006, 0.58), (r + 0.006, 0.6), (r - 0.01, 0.62), (r - 0.01, h - 0.03), (r - 0.03, h), (0, h)]
    p = [C.tornio('bidone', prof, (0, 0, 0), 'plastica_blu', seg=20)]
    # anello di presa in cima e i due tappi
    p.append(C.toro('orlo', r - 0.03, 0.018, (0, 0, h - 0.005), 'plastica_blu', seg=20))
    for k, (x, y, rr) in enumerate(((-0.12, 0.06, 0.04), (0.13, -0.05, 0.03))):
        p.append(C.cil(f'tappo{k}', rr, 0.03, (x, y, h + 0.012), 'c6_tappo', smussa=0.006, seg=10))
    # etichetta bianca sulla pancia
    p.append(C.cil('etichetta', r - 0.004, 0.16, (0, 0, 0.44), 'plastica_bianca', seg=20))
    return C.unisci('C6_Bidone', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('C6 Dispensa')
    scaffale = _scaffale()
    sacco = _sacco()
    cassa = _cassa()
    bidone = _bidone()
    radici = [scaffale, sacco, cassa, bidone]

    cont = []
    if contorno:
        cont = C.plastico(-1.3, -1.25, 1.75, 0.35, muri=('N', 'W'), alto=2.4, zoccolo=1.2)
        # copie solo per l'anteprima: una pila di sacchi, due casse una sopra l'altra, un secondo bidone
        C.collezione('Anteprima (non si esporta)')
        for nome, o, loc, rz in (('sacco2', sacco, (-0.82, -0.6, 0.0), 8), ('sacco3', sacco, (-0.86, -0.62, 0.15), -5),
                                 ('cassa2', cassa, (0.15, -0.75, 0.32), 6), ('bidone2', bidone, (1.4, -0.1, 0), 40)):
            c = o.copy()
            C._coll.objects.link(c)
            c.location = loc
            c.rotation_euler.z = math.radians(rz)
            cont.append(c)

    def posa():
        scaffale.location = (0, 0.35 - SY / 2, 0)
        sacco.location = (-0.84, -0.58, 0.30)
        sacco.rotation_euler.z = math.radians(-6)
        cassa.location = (0.17, -0.73, 0)
        cassa.rotation_euler.z = math.radians(-4)
        bidone.location = (1.3, -0.72, 0)

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=26, quota=20, lente=45, posa=posa, inquadra=radici + cont, margine=0.95, lato=(1200, 1100))],
    }
