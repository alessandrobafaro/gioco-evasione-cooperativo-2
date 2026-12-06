# N3 · Gli oggetti del mestiere della lavanderia: lo stendino coi panni, l'asse da stiro col ferro e le camicie
# stirate, i fustini e le taniche di detersivo, la bilancia a piattaforma col sacco da pesare, i sacchi della biancheria.
# Non si prendono e non hanno regole: sono arredo (strumenti/arredi/aggiunte/igiene.js).
# SCALA: grandezza vera. Pochi triangoli: ogni nodo è una mesh sola. Origine a terra al centro dell'ingombro, il
# davanti verso -Y, il retro (+Y) verso il muro.
#
#   N3_Stendino          stendino pieghevole bianco (140 × 55 cm, alto 1 m) con lenzuolo, asciugamani e calzini
#   N3_AsseDaStiro       asse da stiro aperta, col ferro in piedi e una pila di camicie stirate (130 × 38 cm)
#   N3_Detersivi         tre fustini di detersivo (due impilati) e due taniche
#   N3_Bilancia          bilancia a piattaforma con la colonna e il quadrante, un sacco di biancheria sopra
#   N3_SacchiBiancheria  tre sacchi di tela pieni, accasciati uno contro l'altro
import math
import bpy
import comune as C

NOME = 'N3-lavanderia'

C.colori({
    'n3_tela_blu':  ('#5C7FA8', 0.95, 0),
    'n3_fustino':   ('#E8833A', 0.55, 0),
    'n3_camicia':   ('#9FB8D0', 0.90, 0),
})


def B(nome, p0, p1, mat):
    return C.box_da(nome, p0, p1, mat, smussa=0)


def Bs(nome, p0, p1, mat, s=0.008):
    return C.box_da(nome, p0, p1, mat, smussa=s, seg=1)


def disco(nome, r, z, h, x, y, mat, seg=10, r2=None):
    return C.cil(nome, r, h, (x, y, z + h / 2), mat, seg=seg, r2=r2)


def fondi(nome, parti):
    return C.unisci(nome, parti, (0, 0, 0))


def asta(nome, p0, p1, r, mat, seg=6):
    """Tondino dritto da p0 a p1."""
    from mathutils import Vector
    a, b = Vector(p0), Vector(p1)
    d = b - a
    o = C.cil(nome, r, d.length, tuple((a + b) / 2), mat, seg=seg)
    o.rotation_mode = 'QUATERNION'
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    return o


def sacco(p, nome, x, y, r, h, mat, inclina=(0.0, 0.0), seg=8, schiaccia=0.85):
    """Sacco di tela pieno, chiuso in cima, un po' accasciato."""
    s = C.tornio(nome, [(r * 0.8, 0.0), (r, h * 0.12), (r * 0.98, h * 0.62), (r * 0.7, h * 0.86), (r * 0.25, h * 0.97), (0.0, h)],
                 (x, y, 0), mat, seg=seg)
    s.scale = (1.0, schiaccia, 1.0)
    s.rotation_euler = (inclina[0], inclina[1], 0.0)
    p.append(s)
    p.append(C.cil(nome + '_collo', r * 0.16, h * 0.12, (x, y, h * 1.01), mat, seg=6, r2=r * 0.24))
    if inclina != (0.0, 0.0):
        p[-1].rotation_euler = (inclina[0], inclina[1], 0.0)
        # il collo segue l'inclinazione attorno alla base del sacco
        from mathutils import Matrix, Vector
        m = Matrix.Rotation(inclina[0], 4, 'X') @ Matrix.Rotation(inclina[1], 4, 'Y')
        p[-1].location = Vector((x, y, 0)) + (m @ Vector((0, 0, h * 1.01)))
        # inclinato, il bordo del fondo scenderebbe sotto il pavimento: si alza il sacco (col collo) finché il punto
        # più basso sta 2 mm sotto (appoggiato, non dentro il solaio)
        bpy.context.view_layer.update()
        basso = min((s.matrix_world @ v.co).z for v in s.data.vertices)
        if basso < -0.002:
            s.location.z += -0.002 - basso
            p[-1].location.z += -0.002 - basso


# ---------------------------------------------------------------- stendino
def stendino():
    p = []
    L, W, H = 1.4, 0.55, 1.0
    a = L / 2
    # due cavalletti a X alle estremità, le aste lunghe in cima e sulle ali
    for sx in (-1, 1):
        x = sx * (a - 0.02)
        for sy in (-1, 1):
            # la gamba nasce dentro il piede (niente tappi a filo del pavimento)
            p.append(asta(f'gamba{sx}{sy}', (x, sy * (W / 2 - 0.02), 0.013), (x, -sy * 0.06, H), 0.009, 'bianco_smalto'))
        # il piede più grosso della gamba (3,5 mm per parte: i fianchi non stanno sullo stesso piano)
        p.append(asta(f'piede{sx}', (x, -W / 2, 0.013), (x, W / 2, 0.013), 0.013, 'plastica_grigia'))
    for y, z in ((-0.06, H), (0.06, H), (-0.2, 0.62), (0.2, 0.62)):
        p.append(asta(f'asta{y}{z}', (-a, y * (1.0 if abs(y) > 0.1 else 1.0), z), (a, y, z), 0.006, 'bianco_smalto'))
    # lenzuolo piegato a metà sulle aste di cima, asciugamani sulle ali, calzini
    p.append(B('lenzuolo_d', (-0.6, -0.075, 0.55), (0.25, -0.066, H + 0.004), 'lenzuolo'))
    p.append(B('lenzuolo_t', (-0.6, 0.066, 0.55), (0.25, 0.075, H + 0.004), 'lenzuolo'))
    p.append(B('lenzuolo_su', (-0.6, -0.075, H - 0.002), (0.25, 0.075, H + 0.01), 'lenzuolo'))
    for i, (x0, x1, y, mat) in enumerate(((0.3, 0.62, -0.2, 'azzurro'), (0.3, 0.6, 0.2, 'stoffa_verde'), (-0.55, -0.2, 0.2, 'n3_camicia'))):
        s = -1 if y < 0 else 1
        p.append(B(f'telo{i}_su', (x0, y - 0.02, 0.616), (x1, y + 0.02, 0.632), mat))
        p.append(B(f'telo{i}_giu', (x0, y + s * 0.012, 0.25), (x1, y + s * 0.022, 0.62), mat))
    for i, x in enumerate((-0.4, -0.3, -0.2)):
        p.append(B(f'calzino{i}', (x - 0.025, -0.211, 0.42), (x + 0.025, -0.199, 0.632), 'stoffa_grigia' if i % 2 else 'lenzuolo'))
    return fondi('N3_Stendino', p)


# ---------------------------------------------------------------- asse da stiro
def asse_da_stiro():
    p = []
    H = 0.88
    # il piano imbottito: rettangolo con la punta stretta verso +X
    p.append(Bs('piano', (-0.65, -0.19, H - 0.03), (0.35, 0.19, H), 'grigio_armadio', s=0.01))
    punta = C.cil('punta', 0.19, 0.03, (0.35, 0.0, H - 0.015), 'grigio_armadio', seg=12)
    punta.scale = (1.6, 1.0, 1.0)
    p.append(punta)
    p.append(Bs('fodera', (-0.64, -0.183, H - 0.002), (0.34, 0.183, H + 0.012), 'stoffa_blu', s=0.005))
    fodera_punta = C.cil('fodera_punta', 0.183, 0.014, (0.34, 0.0, H + 0.005), 'stoffa_blu', seg=12)
    fodera_punta.scale = (1.6, 1.0, 1.0)
    p.append(fodera_punta)
    # gambe a X (vista di lato) e il poggiaferro
    for sy in (-1, 1):
        y = sy * 0.15
        p.append(asta(f'gamba_a{sy}', (-0.45, y, 0.0), (0.1, y, H - 0.03), 0.011, 'ferro_medio'))
        p.append(asta(f'gamba_b{sy}', (0.15, y, 0.0), (-0.4, y, H - 0.03), 0.011, 'ferro_medio'))
    for x in (-0.45, 0.15):
        p.append(asta(f'piede{x}', (x, -0.17, 0.012), (x, 0.17, 0.012), 0.012, 'gomma_nera'))
    p.append(B('poggiaferro', (-0.82, -0.12, H - 0.025), (-0.64, 0.12, H - 0.012), 'ferro_medio'))
    # il ferro in piedi sul poggiaferro, col filo
    xf = -0.73
    p.append(Bs('ferro_piastra', (xf - 0.06, -0.035, H - 0.012), (xf + 0.05, 0.035, H + 0.19), 'acciaio_anello', s=0.01))
    p.append(Bs('ferro_corpo', (xf - 0.045, -0.04, H - 0.012), (xf + 0.02, 0.04, H + 0.18), 'azzurro', s=0.015))
    p.append(B('ferro_manico', (xf + 0.02, -0.012, H + 0.04), (xf + 0.075, 0.012, H + 0.15), 'plastica_bianca'))
    p.append(C.tubo('filo', [(xf + 0.01, 0.0, H - 0.01), (xf + 0.08, 0.12, H - 0.25), (xf + 0.25, 0.16, 0.012)], 0.004, 'plastica_bianca', seg=4))
    # camicie stirate in pila e una stesa sul piano
    for k, mat in enumerate(('n3_camicia', 'lenzuolo', 'n3_camicia', 'stoffa_grigia')):
        p.append(Bs(f'camicia{k}', (-0.6 + (0.006 if k % 2 else 0), -0.15, H + 0.012 + k * 0.022), (-0.32, 0.13, H + 0.034 + k * 0.022), mat, s=0.006))
    p.append(B('camicia_stesa', (-0.2, -0.17, H + 0.011), (0.2, 0.15, H + 0.019), 'lenzuolo'))
    p.append(B('maniche', (-0.06, -0.17, H + 0.016), (0.06, 0.15, H + 0.024), 'lenzuolo'))
    return fondi('N3_AsseDaStiro', p)


# ---------------------------------------------------------------- detersivi e bilancia
def detersivi():
    p = []
    # tre fustini di cartone (due impilati) con l'etichetta e il manico
    for k, (x, y, z, mat) in enumerate(((-0.33, 0.0, 0.0, 'n3_fustino'), (-0.33, 0.0, 0.42, 'plastica_blu'), (0.03, 0.02, 0.0, 'n3_fustino'))):
        p.append(C.tornio(f'fustino{k}', [(0.155, z), (0.16, z + 0.01), (0.16, z + 0.405), (0.155, z + 0.415), (0.0, z + 0.415)], (x, y, 0), 'bianco_smalto', seg=12))
        p.append(disco(f'fustino_et{k}', 0.1625, z + 0.12, 0.2, x, y, mat, seg=12))
        p.append(disco(f'fustino_coperchio{k}', 0.158, z + 0.41, 0.012, x, y, mat, seg=12))
        p.append(B(f'fustino_manico{k}', (x - 0.07, y - 0.012, z + 0.42), (x + 0.07, y + 0.012, z + 0.44), 'plastica_nera'))
    # due taniche da 10 litri
    for k, (x, mat) in enumerate(((0.32, 'plastica_verde'), (0.5, 'plastica_bianca'))):
        p.append(Bs(f'tanica{k}', (x - 0.08, -0.12, 0.0), (x + 0.08, 0.12, 0.34), mat, s=0.02))
        p.append(B(f'tanica_manico{k}', (x - 0.02, -0.05, 0.33), (x + 0.02, 0.07, 0.39), mat))
        p.append(disco(f'tanica_tappo{k}', 0.025, 0.335, 0.035, x, -0.08, 'plastica_rossa', seg=8))
    return fondi('N3_Detersivi', p)


def bilancia():
    p = [Bs('piattaforma', (-0.25, -0.2, 0.0), (0.25, 0.2, 0.07), 'grigio_armadio', s=0.01),
         B('piatto', (-0.23, -0.18, 0.068), (0.23, 0.18, 0.076), 'acciaio_zincato'),
         B('colonna', (-0.03, 0.17, 0.07), (0.03, 0.23, 0.95), 'grigio_armadio'),
         Bs('testa', (-0.14, 0.13, 0.95), (0.14, 0.24, 1.17), 'grigio_armadio', s=0.012),
         C.cil('quadrante', 0.09, 0.012, (0.0, 0.126, 1.06), 'bianco_smalto', asse='Y', seg=12),
         B('lancetta', (-0.004, 0.1165, 1.06), (0.004, 0.12, 1.135), 'rosso_sicurezza')]
    sacco(p, 'sacco', 0.0, -0.02, 0.18, 0.5, 'tela_grezza')
    for o in p[-2:]:
        o.location.z += 0.076
    return fondi('N3_Bilancia', p)


def sacchi_biancheria():
    p = []
    sacco(p, 'sacco1', -0.38, 0.03, 0.24, 0.66, 'tela_grezza', inclina=(0.0, 0.12))
    sacco(p, 'sacco2', 0.04, -0.02, 0.26, 0.7, 'n3_tela_blu', inclina=(0.06, -0.05))
    sacco(p, 'sacco3', 0.42, 0.05, 0.22, 0.58, 'stoffa_grigia', inclina=(0.0, -0.18))
    return fondi('N3_SacchiBiancheria', p)


def costruisci(contorno=True):
    C.collezione('N3 Lavanderia')
    radici = [stendino(), asse_da_stiro(), detersivi(), bilancia(), sacchi_biancheria()]

    def posa():
        C.in_fila(radici, spazio=0.3, y=0.0)

    return {
        'nome': NOME, 'radici': radici, 'contorno': [],
        'viste': [dict(nome='', azimut=20, quota=25, lente=50, posa=posa, inquadra=radici, margine=0.95, lato=(1800, 1000))],
    }
