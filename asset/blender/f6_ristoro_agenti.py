# F6 · Sala ristoro degli agenti (primo piano, Ala C): tavolo, divano, cucinotto, caffettiera moka e bacheca dei turni.
# Dalla pianta: tavolo 3,00 × 1,20 m, cucinotto lungo il muro profondo 0,60 m con il frigorifero in fondo
# (qui 3,00 m in tutto), bacheca dei turni lunga sul muro (qui 2,00 × 0,90 m), divano a tre posti 2,00 × 0,85 m.
#
# Oggetti per il gioco:
#   F6_Tavolo      origine a terra al centro dell'ingombro (con due tazze e il giornale sopra)
#   F6_Divano      origine a terra al centro dell'ingombro, seduta verso -Y
#   F6_Cucinotto   origine a terra al centro dell'ingombro, davanti verso -Y (lavello, fornello, microonde, frigorifero).
#                  Basi e pensili hanno quattro vani da 0,60 m con un ripiano (le basi da z = 0,135, i pensili da 1,505);
#                  il microonde ha il vano col piatto girevole; il frigo il vano da z = 0,10 a 1,27 (ripiani a 0,50 e 0,88),
#                  il freezer sopra, da 1,39 a 1,80. Le parti apribili, tutte figlie del cucinotto e chiuse a riposo:
#     F6_AntaBassa_1…4   ante delle basi, da sinistra; perno sull'orlo di dietro dal lato delle cerniere (opposto alla
#                        maniglia), a z = 0. La 1 e la 3 hanno le cerniere a destra e si aprono su Z da 0 a +100°,
#                        la 2 e la 4 a sinistra e si aprono da 0 a -100° (la 4 è più bassa: sopra c'è la fascia dei comandi)
#     F6_AntaAlta_1…4    ante dei pensili, stessa regola: 1 e 3 da 0 a +100°, 2 e 4 da 0 a -100°
#     F6_SportelloMicroonde  perno sulla cerniera a sinistra del microonde (x = -0,24, a z = 0,90): su Z da 0 a -100°
#     F6_PortaFrigo      porta del frigo (sotto), perno sulla cerniera a destra (x = 1,498): su Z da 0 a +105°
#     F6_PortaFreezer    porta del freezer (sopra), stesso asse: su Z da 0 a +105°
#   F6_Moka        da raccogliere: origine al centro, appoggiata sul piano XY; sul fornello va a z = 0,90 + 0,11
#   F6_Bacheca     origine sul muro (piano y = 0) al centro del retro; sporge verso -Y; si appende con il centro a 1,50 m
import math, re
import bpy, bmesh
import comune as C

NOME = 'F6-ristoro-agenti'
ZT = 0.90                   # piano del cucinotto

C.colori({
    'f6_sughero': ('#C8A070', 0.95, 0),
    'f6_interno': ('#E6EEF0', 0.45, 0),
    'f6_trasparente': ('#D6ECF2', 0.10, 0, 0.45),
    'f6_brina': ('#EEF6FA', 0.70, 0),
})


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


def prisma_y(nome, profilo, y0, y1, mat, smussa=0.004, seg=1):
    """Solido a sezione costante: profilo [(x, z), ...] tirato lungo Y da y0 a y1."""
    bm = bmesh.new()
    a = [bm.verts.new((u, y0, v)) for u, v in profilo]
    b = [bm.verts.new((u, y1, v)) for u, v in profilo]
    bm.faces.new(a)
    bm.faces.new(b[::-1])
    n = len(profilo)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), smussa, seg)


DAVANTI = (math.pi / 2, 0, 0)


def _tazza(nome, x, y, z, mat, p, giro=0):
    p.append(C.cil(nome, 0.042, 0.095, (x, y, z + 0.0475), mat, smussa=0.008, seg=12))
    p.append(C.cil(nome + '_caffe', 0.034, 0.004, (x, y, z + 0.094), 'legno_scuro', seg=12))
    a = math.radians(giro)
    p.append(C.toro(nome + '_manico', 0.026, 0.008, (x + 0.045 * math.cos(a), y + 0.045 * math.sin(a), z + 0.05), mat, rot=(math.pi / 2, 0, a), seg=12))


# ---------------------------------------------------------------- tavolo
def _tavolo():
    p = []
    L, P, H = 3.0, 1.2, 0.76
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (L / 2 - 0.12), sy * (P / 2 - 0.12)
            p.append(C.box_da(f'gamba{sx}{sy}', (x - 0.03, y - 0.03, 0.02), (x + 0.03, y + 0.03, H - 0.04), 'ferro_medio', smussa=0.01))
            p.append(C.cil(f'piedino{sx}{sy}', 0.028, 0.02, (x, y, 0.01), 'gomma_nera', seg=8))
        p.append(C.box_da(f'traverso{sx}', (sx * (L / 2 - 0.12) - 0.02, -P / 2 + 0.12, H - 0.1), (sx * (L / 2 - 0.12) + 0.02, P / 2 - 0.12, H - 0.04), 'ferro_medio', smussa=0.008))
    for sy in (-1, 1):
        p.append(C.box_da(f'fascia{sy}', (-L / 2 + 0.12, sy * (P / 2 - 0.12) - 0.02, H - 0.1), (L / 2 - 0.12, sy * (P / 2 - 0.12) + 0.02, H - 0.04), 'ferro_medio', smussa=0.008))
    # il piano finisce 2 mm sopra il fondo del bordo (due facce di sotto sullo stesso piano si contendono i pixel)
    p.append(C.box_da('piano', (-L / 2, -P / 2, H - 0.038), (L / 2, P / 2, H), 'legno_chiaro', smussa=0.015, seg=2))
    p.append(C.box_da('bordo', (-L / 2 - 0.004, -P / 2 - 0.004, H - 0.04), (L / 2 + 0.004, P / 2 + 0.004, H - 0.02), 'plastica_grigia', smussa=0.006))
    # sopra: due tazze, il giornale, la zuccheriera
    _tazza('tazza1', -0.6, -0.25, H, 'plastica_bianca', p, giro=-30)
    _tazza('tazza2', 0.75, 0.2, H, 'rosso_etichetta', p, giro=200)
    # giornale piegato: testata, foto e righe
    g = math.radians(14)
    c, s = math.cos(g), math.sin(g)
    def G(u, v):
        return (0.15 + u * c - v * s, -0.18 + u * s + v * c, H + 0.0155)
    p.append(C.box('giornale', (0.46, 0.34, 0.014), (0.15, -0.18, H + 0.007), 'carta', smussa=0.004, seg=1, rot=(0, 0, g)))
    p.append(C.box('testata', (0.38, 0.05, 0.002), G(0, 0.12), 'inchiostro', smussa=0, rot=(0, 0, g)))
    p.append(C.box('foto', (0.16, 0.14, 0.002), G(-0.1, -0.01), 'cartella_azzurra', smussa=0, rot=(0, 0, g)))
    for k in range(4):
        p.append(C.box(f'riga{k}', (0.16, 0.012, 0.002), G(0.1, 0.04 - k * 0.04), 'stoffa_grigia', smussa=0, rot=(0, 0, g)))
    p.append(C.cil('zuccheriera', 0.05, 0.08, (-0.1, 0.25, H + 0.04), 'ceramica', smussa=0.012, seg=12))
    p.append(C.sfera('zuccheriera_pomo', 0.018, (-0.1, 0.25, H + 0.088), 'ceramica', seg=8))
    return C.unisci('F6_Tavolo', p, (0, 0, 0))


# ---------------------------------------------------------------- divano
def _divano():
    p = []
    L, P = 2.0, 0.85
    mat = 'stoffa_blu'
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.cil(f'piede{sx}{sy}', 0.025, 0.08, (sx * (L / 2 - 0.08), sy * (P / 2 - 0.08), 0.04), 'legno_scuro', seg=8, r2=0.02))
    p.append(C.box_da('base', (-L / 2 + 0.16, -P / 2 + 0.02, 0.08), (L / 2 - 0.16, P / 2 - 0.02, 0.3), mat, smussa=0.04, seg=3))
    p.append(C.box_da('schienale', (-L / 2 + 0.16, P / 2 - 0.2, 0.25), (L / 2 - 0.16, P / 2, 0.82), mat, smussa=0.07, seg=4))
    for s in (-1, 1):
        x0, x1 = sorted((s * L / 2, s * (L / 2 - 0.18)))
        p.append(C.box_da(f'bracciolo{s}', (x0, -P / 2, 0.08), (x1, P / 2, 0.62), mat, smussa=0.07, seg=4))
    w = (L - 0.36) / 3
    for k in range(3):
        x = -L / 2 + 0.18 + w * (k + 0.5)
        p.append(C.box(f'cuscino{k}', (w - 0.015, P - 0.24, 0.16), (x, -0.1, 0.37), mat, smussa=0.06, seg=4))
        p.append(C.box(f'cuscino_schiena{k}', (w - 0.02, 0.17, 0.4), (x, P / 2 - 0.26, 0.6), mat, smussa=0.07, seg=4, rot=(math.radians(-10), 0, 0)))
    # un cuscinetto arancio buttato in un angolo
    p.append(C.box('cuscinetto', (0.36, 0.14, 0.34), (-L / 2 + 0.36, P / 2 - 0.38, 0.6), 'stoffa_arancio', smussa=0.08, seg=4, rot=(math.radians(-14), 0, math.radians(18))))
    return C.unisci('F6_Divano', p, (0, 0, 0))


# ---------------------------------------------------------------- cucinotto
X0, XF, X1 = -1.5, 0.9, 1.5            # bancone da X0 a XF (quattro moduli da 0,60), frigorifero da XF a X1
Y0, Y1 = -0.3, 0.3
ZP0, ZP1 = 1.48, 2.18                  # pensili
XFC = (XF + 0.01 + X1) / 2             # asse del frigorifero
YFF = -0.25                            # davanti del mobile del frigo, dietro le porte
XI = 0.25                              # mezza larghezza dei vani del frigo
ZFR, ZFZ = (0.1, 1.27), (1.39, 1.80)   # vano del frigo e vano del freezer
PERNO_FRIGO = (X1 - 0.002, YFF - 0.002)
XMO = 0.0                              # asse del microonde
PERNO_MO = (XMO - 0.24, -0.06)


def vano(ob, nome, dim, loc):
    """Vano passante: come C.buca, ma il foro viene dopo lo smusso (gli orli restano vivi e costano poco)."""
    t = C.buca(ob, nome, dim, loc)
    ob.modifiers.move(0, len(ob.modifiers) - 1)
    return t


def _anta(nome, k, ya, yb, z0, z1, zm0, zm1):
    """Anta del modulo k (0…3 da sinistra) con la sua maniglia: perno sull'orlo di dietro, dal lato delle cerniere."""
    xa = X0 + k * 0.6
    xm = xa + (0.5 if k % 2 else 0.1)
    q = [C.box_da('anta', (xa + 0.006, ya, z0), (xa + 0.594, yb, z1), 'bianco_smalto', smussa=0.008),
         C.box_da('maniglia', (xm - 0.012, ya - 0.025, zm0), (xm + 0.012, ya, zm1), 'ferro_medio', smussa=0.006)]
    return C.unisci(nome, q, (xa + 0.006 if k % 2 else xa + 0.594, yb, 0))


def _porta_frigo(nome, z0, z1, luce, maniglia):
    """Pezzi di una porta del frigo: battente da z0 a z1, guarnizione e controporta attorno alla luce del vano
    (z0, z1), maniglia da maniglia[0] a maniglia[1]."""
    q = [C.box_da('battente', (XF + 0.012, Y0, z0), (X1 - 0.002, YFF - 0.002, z1), 'bianco_smalto', smussa=0.02, seg=3),
         C.box_da('guarnizione', (XFC - XI - 0.02, YFF - 0.002, luce[0] - 0.02), (XFC + XI + 0.02, YFF + 0.006, luce[1] + 0.02), 'plastica_grigia', smussa=0.006, seg=1),
         C.box_da('controporta', (XFC - XI + 0.012, YFF + 0.006, luce[0] + 0.012), (XFC + XI - 0.012, YFF + 0.024, luce[1] - 0.012), 'f6_interno', smussa=0.01, seg=1),
         C.box_da('maniglia', (XF + 0.05, Y0 - 0.04, maniglia[0]), (XF + 0.075, Y0, maniglia[1]), 'ferro_medio', smussa=0.008)]
    return q


def _cucinotto():
    """Il cucinotto con le parti che si aprono, sue figlie: F6_AntaBassa_1…4, F6_AntaAlta_1…4, F6_SportelloMicroonde,
    F6_PortaFrigo, F6_PortaFreezer (si ritrovano con parti_cucinotto)."""
    p, figlie = [], []
    x0, xf, x1, y0, y1 = X0, XF, X1, Y0, Y1
    p.append(C.box_da('zoccolo', (x0, y0 + 0.06, 0), (xf, y1, 0.1), 'ferro_scuro', smussa=0.008))
    # basi: un mobile solo con quattro vani passanti (il retro lo chiude il fondo), un ripiano per vano
    basi = C.box_da('basi', (x0, y0 + 0.02, 0.1), (xf, y1, ZT - 0.04), 'bianco_smalto', smussa=0.01)
    for k in range(4):
        xa = x0 + k * 0.6
        zt = 0.765 if k == 3 else 0.825            # sotto il fornello c'è la fascia dei comandi
        vano(basi, f'vano_basso{k}', (0.55, 0.8, zt - 0.135), (xa + 0.3, 0, (0.135 + zt) / 2))
        if k:                                     # nel primo, sotto il lavello, sta il secchio
            p.append(C.box_da(f'ripiano_basso{k}', (xa + 0.025, y0 + 0.04, 0.42), (xa + 0.575, y1 - 0.03, 0.44), 'bianco_smalto', smussa=0, seg=1))
        z1, zm = (0.776, (0.57, 0.75)) if k == 3 else (ZT - 0.06, (ZT - 0.3, ZT - 0.12))
        figlie.append(_anta(f'F6_AntaBassa_{k + 1}', k, y0, y0 + 0.02, 0.12, z1, *zm))
    p.append(basi)
    p.append(C.box_da('fondo_basi', (x0 + 0.02, y1 - 0.03, 0.12), (xf - 0.02, y1 - 0.012, ZT - 0.05), 'bianco_smalto', smussa=0, seg=1))
    # dentro le basi: secchio e detersivo sotto il lavello, una pentola, una pila di piatti
    p.append(C.cil('secchio', 0.11, 0.22, (-1.3, 0.04, 0.245), 'plastica_blu', seg=12, r2=0.12))
    p.append(C.cil('secchio_orlo', 0.126, 0.014, (-1.3, 0.04, 0.35), 'plastica_blu', seg=12))
    p.append(C.cil('detersivo', 0.035, 0.2, (-1.06, -0.06, 0.235), 'plastica_verde', seg=10))
    p.append(C.cil('detersivo_tappo', 0.015, 0.03, (-1.06, -0.06, 0.35), 'plastica_bianca', seg=8))
    p.append(C.cil('pentola', 0.11, 0.11, (-0.6, 0.02, 0.495), 'inox', seg=12))
    for s in (-1, 1):
        p.append(C.box('pentola_manico' + str(s), (0.04, 0.025, 0.015), (-0.6 + s * 0.125, 0.02, 0.535), 'ferro_scuro', smussa=0.005, seg=1))
    p.append(C.cil('pila_piatti', 0.1, 0.05, (0.0, 0.03, 0.465), 'ceramica', seg=14))
    piano = C.box_da('piano', (x0, y0 - 0.02, ZT - 0.04), (xf, y1, ZT), 'legno_chiaro', smussa=0.012)
    # lavello: vasca incassata nel piano, con il rubinetto
    xl = -0.95
    C.buca(piano, 'foro_lavello', (0.44, 0.36, 0.2), (xl, -0.02, ZT))
    p.append(piano)
    p.append(C.box_da('bordo_lavello', (xl - 0.27, -0.24, ZT), (xl + 0.27, 0.2, ZT + 0.008), 'inox', smussa=0.004))
    p.append(C.box_da('vasca', (xl - 0.22, -0.2, ZT - 0.2), (xl + 0.22, 0.16, ZT - 0.02), 'inox', smussa=0.02))
    p.append(C.box_da('vasca_fondo', (xl - 0.2, -0.18, ZT - 0.19), (xl + 0.2, 0.14, ZT - 0.18), 'ferro_medio', smussa=0.003))
    p.append(C.cil('rubinetto_base', 0.025, 0.05, (xl, 0.24, ZT + 0.025), 'inox', smussa=0.006, seg=10))
    p.append(C.tubo('rubinetto', [(xl, 0.24, ZT + 0.04), (xl, 0.24, ZT + 0.3), (xl, 0.16, ZT + 0.34), (xl, 0.08, ZT + 0.26)], 0.014, 'inox'))
    p.append(C.box('leva', (0.012, 0.09, 0.012), (xl, 0.2, ZT + 0.09), 'inox', smussa=0.004, rot=(math.radians(-25), 0, 0)))
    # scolapiatti con due piatti
    xs = -0.4
    p.append(C.box_da('scolapiatti', (xs - 0.2, -0.12, ZT), (xs + 0.2, 0.2, ZT + 0.05), 'plastica_bianca', smussa=0.01))
    for k in range(2):
        p.append(C.cil(f'piatto{k}', 0.11, 0.015, (xs - 0.05 + k * 0.08, 0.04, ZT + 0.14), 'ceramica', asse='X', smussa=0.004, seg=16))
    # fornello a due fuochi; le manopole stanno sulla fascia dei comandi sopra l'ultima anta
    xh = 0.5
    p.append(C.box_da('fornello', (xh - 0.18, -0.24, ZT), (xh + 0.18, 0.24, ZT + 0.02), 'plastica_nera', smussa=0.008))
    xa = x0 + 3 * 0.6
    p.append(C.box_da('fascia_comandi', (xa + 0.006, y0, 0.784), (xa + 0.594, y0 + 0.02, ZT - 0.06), 'bianco_smalto', smussa=0.008))
    for k, y in enumerate((-0.11, 0.11)):
        p.append(C.cil(f'fuoco{k}', 0.075, 0.01, (xh, y, ZT + 0.025), 'ferro_scuro', seg=14))
        p.append(C.cil(f'spartifiamma{k}', 0.035, 0.016, (xh, y, ZT + 0.03), 'ferro_medio', seg=12))
        p.append(C.cil(f'manopola{k}', 0.02, 0.025, (xh - 0.08 + k * 0.16, y0 - 0.0125, 0.812), 'plastica_nera', asse='Y', seg=10))
    # piastrelle e pensili: anche qui quattro vani passanti con un ripiano, chiusi dietro dal fondo
    p.append(C.box_da('piastrelle', (x0, y1 - 0.015, ZT), (xf, y1, ZP0), 'piastrella', smussa=0.003))
    for k in range(5):
        z = ZT + 0.12 + k * 0.12
        p.append(C.box_da(f'fuga{k}', (x0, y1 - 0.017, z - 0.003), (xf, y1 - 0.015, z + 0.003), 'plastica_grigia', smussa=0, seg=1))
    pensili = C.box_da('pensili', (x0, 0.0, ZP0), (xf, y1, ZP1), 'bianco_smalto', smussa=0.01)
    for k in range(4):
        xa = x0 + k * 0.6
        vano(pensili, f'vano_alto{k}', (0.55, 0.8, ZP1 - ZP0 - 0.05), (xa + 0.3, 0.15, (ZP0 + ZP1) / 2))
        p.append(C.box_da(f'ripiano_alto{k}', (xa + 0.025, 0.02, 1.82), (xa + 0.575, y1 - 0.03, 1.84), 'bianco_smalto', smussa=0, seg=1))
        figlie.append(_anta(f'F6_AntaAlta_{k + 1}', k, -0.02, 0.0, 1.49, 2.17, 1.52, 1.7))
    p.append(pensili)
    p.append(C.box_da('fondo_pensili', (x0 + 0.02, y1 - 0.03, ZP0 + 0.02), (xf - 0.02, y1 - 0.012, ZP1 - 0.02), 'bianco_smalto', smussa=0, seg=1))
    # nei pensili: tre tazze, i barattoli del caffè e dello zucchero, i bicchieri, un pacco di pasta
    for k, mat in enumerate(('plastica_bianca', 'rosso_etichetta', 'plastica_blu')):
        p.append(C.cil(f'tazza_pensile{k}', 0.04, 0.09, (-1.38 + k * 0.12, 0.08 - (k % 2) * 0.06, 1.55), mat, seg=10))
    for k, (mat, h) in enumerate((('rosso_etichetta', 0.16), ('plastica_bianca', 0.13))):
        p.append(C.cil(f'barattolo{k}', 0.055, h, (-0.75 + k * 0.15, 0.1, 1.505 + h / 2), mat, seg=12))
        p.append(C.cil(f'barattolo_coperchio{k}', 0.058, 0.02, (-0.75 + k * 0.15, 0.1, 1.505 + h + 0.01), 'ferro_medio', seg=12))
    # (i bicchieri stanno 2 mm sopra il ripiano: a contatto, attraverso il vetro il bianco del ripiano si contendeva i
    # pixel con il fondo)
    for k in range(3):
        p.append(C.cil(f'bicchiere{k}', 0.035, 0.1, (-0.12 + k * 0.1, 0.12, 1.557), 'vetro', seg=10))
    p.append(C.box_da('pasta', (0.45, 0.05, 1.84), (0.65, 0.12, 2.1), 'cartella_azzurra', smussa=0.006, seg=1))

    # microonde sotto i pensili: guscio con il vano passante e la sede dello sportello, comandi a destra
    xm = XMO
    mo = C.box_da('microonde', (xm - 0.24, -0.08, ZT), (xm + 0.24, 0.28, ZT + 0.28), 'plastica_bianca', smussa=0.015)
    C.buca(mo, 'sede_sportello', (0.365, 0.03, 0.32), (xm - 0.0775, -0.075, ZT + 0.14))
    mx0, mx1, mz0, mz1 = xm - 0.215, xm + 0.09, ZT + 0.035, ZT + 0.245
    vano(mo, 'vano_microonde', (mx1 - mx0, 0.5, mz1 - mz0), ((mx0 + mx1) / 2, 0.1, (mz0 + mz1) / 2))
    p.append(mo)
    k = 0.003
    my0, my1 = -0.058, 0.25
    for nome, q0, q1 in (('mo_fondo', (mx0, my1, mz0), (mx1, 0.265, mz1)), ('mo_pavimento', (mx0, my0, mz0), (mx1, my1, mz0 + k)),
                         ('mo_cielo', (mx0, my0, mz1 - k), (mx1, my1, mz1)), ('mo_fianco_s', (mx0, my0, mz0), (mx0 + k, my1, mz1)),
                         ('mo_fianco_d', (mx1 - k, my0, mz0), (mx1, my1, mz1))):
        p.append(C.box_da(nome, q0, q1, 'f6_interno', smussa=0, seg=1))
    # l'anello è 2 mm più basso del fondo del piatto di vetro (a contatto, attraverso il vetro si contendevano i pixel)
    p.append(C.cil('mo_anello', 0.06, 0.008, ((mx0 + mx1) / 2, 0.1, mz0 + k + 0.004), 'plastica_grigia', seg=10))
    p.append(C.cil('mo_piatto', 0.12, 0.008, ((mx0 + mx1) / 2, 0.1, mz0 + k + 0.014), 'f6_trasparente', seg=16))
    p.append(C.box_da('microonde_pannello', (xm + 0.12, -0.088, ZT + 0.16), (xm + 0.21, -0.08, ZT + 0.22), 'schermo_verde', smussa=0.003))
    for k in range(2):
        p.append(C.cil(f'microonde_tasto{k}', 0.018, 0.012, (xm + 0.165, -0.088, ZT + 0.06 + k * 0.05), 'plastica_grigia', asse='Y', seg=10))
    q = [C.box_da('sportello', (xm - 0.238, -0.08, ZT + 0.004), (xm + 0.103, -0.0605, ZT + 0.276), 'plastica_bianca', smussa=0.008),
         C.box_da('vetro', (xm - 0.21, -0.088, ZT + 0.04), (xm + 0.09, -0.08, ZT + 0.24), 'schermo', smussa=0.006)]
    figlie.append(C.unisci('F6_SportelloMicroonde', q, (PERNO_MO[0], PERNO_MO[1], ZT)))

    # frigorifero: mobile con i due vani passanti rivestiti dentro (sulla linea di F17), le due porte a parte
    mob = C.box_da('frigo', (xf + 0.01, YFF, 0.02), (x1, y1, 1.86), 'bianco_smalto', smussa=0.02, seg=3)
    for nome, (z0, z1) in (('vano_frigo', ZFR), ('vano_freezer', ZFZ)):
        vano(mob, nome, (2 * XI, 1.0, z1 - z0), (XFC, 0, (z0 + z1) / 2))
    p.append(mob)
    k = 0.004
    yi0, yi1 = YFF + 0.002, y1 - 0.03
    for nome, (z0, z1) in (('frigo', ZFR), ('freezer', ZFZ)):
        for parte, q0, q1 in (('fondo', (XFC - XI, yi1, z0), (XFC + XI, y1 - 0.012, z1)),
                              ('pavimento', (XFC - XI, yi0, z0), (XFC + XI, yi1, z0 + k)),
                              ('cielo', (XFC - XI, yi0, z1 - k), (XFC + XI, yi1, z1)),
                              ('fianco_s', (XFC - XI, yi0, z0), (XFC - XI + k, yi1, z1)),
                              ('fianco_d', (XFC + XI - k, yi0, z0), (XFC + XI, yi1, z1))):
            p.append(C.box_da(f'{nome}_{parte}', q0, q1, 'f6_interno', smussa=0, seg=1))
    # due ripiani di vetro; davanti restano liberi 11 cm per i balconcini della porta
    for i, z in enumerate((0.5, 0.88)):
        p.append(C.box_da(f'frigo_vetro{i}', (XFC - XI + k, -0.13, z - 0.006), (XFC + XI - k, yi1, z), 'f6_trasparente', smussa=0, seg=1))
        p.append(C.box_da(f'frigo_profilo{i}', (XFC - XI + k, -0.136, z - 0.016), (XFC + XI - k, -0.118, z + 0.004), 'plastica_grigia', smussa=0.004, seg=1))
    # dentro: il cartone del latte, una vaschetta col coperchio, due mele; nel freezer ghiaccio e surgelati
    # latte e vaschetta 2 mm sopra i ripiani di vetro (a contatto, attraverso il vetro il loro fondo si contendeva i pixel
    # con quello del ripiano)
    p.append(C.box_da('latte', (XFC - 0.18, 0.0, 0.502), (XFC - 0.11, 0.07, 0.7), 'plastica_bianca', smussa=0.008, seg=1))
    p.append(C.box_da('latte_fascia', (XFC - 0.1805, -0.0005, 0.56), (XFC - 0.1095, 0.0705, 0.63), 'plastica_blu', smussa=0.006, seg=1))
    p.append(C.box('vaschetta', (0.18, 0.13, 0.06), (XFC + 0.06, 0.06, 0.912), 'plastica_bianca', smussa=0.012, seg=1))
    p.append(C.box('vaschetta_coperchio', (0.186, 0.136, 0.014), (XFC + 0.06, 0.06, 0.947), 'plastica_rossa', smussa=0.005, seg=1))
    for i, (x, y, mat) in enumerate(((XFC + 0.08, 0.0, 'plastica_rossa'), (XFC + 0.16, 0.09, 'plastica_verde'))):
        p.append(C.sfera(f'mela{i}', 0.04, (x, y, ZFR[0] + k + 0.038), mat, seg=8))
    p.append(C.box_da('ghiaccio', (XFC - 0.2, -0.1, ZFZ[0] + k), (XFC - 0.02, 0.2, ZFZ[0] + 0.05), 'f6_brina', smussa=0.015, seg=1))
    p.append(C.box_da('surgelati', (XFC + 0.02, -0.08, ZFZ[0] + k), (XFC + 0.21, 0.18, ZFZ[0] + 0.12), 'plastica_verde', smussa=0.025, seg=1))
    p.append(C.box_da('brina', (XFC - XI + 0.02, -0.2, ZFZ[1] - 0.02), (XFC + XI - 0.02, yi1, ZFZ[1] - k), 'f6_brina', smussa=0.008, seg=1))
    p.append(C.box_da('frigo_piedi', (xf + 0.04, y0 + 0.04, 0), (x1 - 0.03, y1 - 0.04, 0.02), 'gomma_nera', smussa=0.004))
    p.append(C.box_da('frigo_fessura', (xf + 0.01, y0 - 0.004, 1.32), (x1, YFF, 1.335), 'plastica_grigia', smussa=0.002))
    # porta del frigo: due balconcini con l'acqua e un vasetto, fuori il foglio e due calamite
    q = _porta_frigo('porta_frigo', 0.022, 1.318, ZFR, (0.9, 1.25))
    xb, yb0, yb1 = XI - 0.03, YFF + 0.024, -0.145
    for i, zb in enumerate((0.3, 0.78)):
        q.append(C.box_da(f'balcone{i}', (XFC - xb, yb0, zb), (XFC + xb, yb1, zb + 0.008), 'plastica_bianca', smussa=0, seg=1))
        # il bordo trasparente sta 2 mm dentro il davanti del ripiano e dei fianchi e comincia 2 mm sopra il fondo (sugli
        # stessi piani, attraverso il bordo il bianco si contendeva i pixel con il suo velo)
        q.append(C.box_da(f'balcone_bordo{i}', (XFC - xb, yb1 - 0.010, zb + 0.002), (XFC + xb, yb1 - 0.002, zb + 0.05), 'f6_trasparente', smussa=0.003, seg=1))
        for s in (-1, 1):
            q.append(C.box_da(f'balcone_fianco{i}{s}', (XFC + s * xb - 0.004, yb0, zb), (XFC + s * xb + 0.004, yb1, zb + 0.05), 'plastica_bianca', smussa=0, seg=1))
    yc = (yb0 + yb1) / 2
    q.append(C.tornio('bottiglia', [(0.0, 0.308), (0.032, 0.308), (0.034, 0.318), (0.034, 0.5), (0.027, 0.54), (0.013, 0.565)], (XFC - 0.14, yc, 0), 'acqua', seg=10))
    q.append(C.cil('bottiglia_tappo', 0.015, 0.02, (XFC - 0.14, yc, 0.575), 'plastica_blu', seg=8))
    # il succo sta 3 mm prima del bordo trasparente (a 0,6 mm, attraverso il velo il suo dietro sfarfallava)
    q.append(C.box_da('succo', (XFC - 0.07, yc - 0.0324, 0.308), (XFC + 0.0, yc + 0.0276, 0.52), 'arancio', smussa=0.01, seg=1))
    q.append(C.cil('vasetto', 0.034, 0.08, (XFC + 0.1, yc, 0.828), 'rosso_etichetta', seg=10))
    q.append(C.cil('vasetto_tappo', 0.036, 0.02, (XFC + 0.1, yc, 0.878), 'ottone', seg=10))
    q.append(C.box_da('foglietto', (xf + 0.22, y0 - 0.004, 1.0), (xf + 0.44, y0, 1.28), 'carta', smussa=0.002, seg=1))
    q.append(C.cil('calamita0', 0.018, 0.012, (xf + 0.33, y0 - 0.008, 1.26), 'plastica_rossa', asse='Y', seg=10))
    figlie.append(C.unisci('F6_PortaFrigo', q, (PERNO_FRIGO[0], PERNO_FRIGO[1], 0)))
    # porta del freezer, con l'altra calamita
    q = _porta_frigo('porta_freezer', 1.337, 1.858, ZFZ, (1.42, 1.72))
    q.append(C.cil('calamita1', 0.018, 0.012, (xf + 0.5, y0 - 0.008, 1.5), 'plastica_gialla', asse='Y', seg=10))
    figlie.append(C.unisci('F6_PortaFreezer', q, (PERNO_FRIGO[0], PERNO_FRIGO[1], 0)))

    cucinotto = C.unisci('F6_Cucinotto', p, (0, 0, 0))
    for f in figlie:
        C.figlio(f, cucinotto)
    return cucinotto


def parti_cucinotto(cucinotto):
    """Le parti apribili del cucinotto, per nome senza il codice (es. 'AntaBassa_2', 'PortaFrigo')."""
    return {o.name.split('.')[0][3:]: o for o in cucinotto.children}


# ---------------------------------------------------------------- moka
def _moka():
    p = []
    p.append(C.tornio('caldaia', [(0.054, 0.0), (0.047, 0.088), (0.051, 0.094)], (0, 0, 0), 'alluminio', seg=8, smussa=0.003))
    p.append(C.tornio('giunto', [(0.053, 0.092), (0.053, 0.108)], (0, 0, 0), 'ferro_medio', seg=8))
    p.append(C.tornio('bricco', [(0.05, 0.106), (0.058, 0.19), (0.056, 0.196)], (0, 0, 0), 'alluminio', seg=8, smussa=0.003))
    p.append(C.tornio('coperchio', [(0.057, 0.194), (0.046, 0.21), (0.012, 0.216)], (0, 0, 0), 'alluminio', seg=8))
    p.append(C.cil('pomolo', 0.013, 0.018, (0, 0, 0.222), 'plastica_nera', smussa=0.004, seg=10))
    p.append(prisma_y('beccuccio', [(0.045, 0.16), (0.09, 0.205), (0.07, 0.207), (0.045, 0.196)], -0.014, 0.014, 'alluminio', smussa=0.003))
    p.append(C.tubo('manico', [(-0.05, 0, 0.188), (-0.085, 0, 0.182), (-0.098, 0, 0.14), (-0.09, 0, 0.105)], 0.012, 'plastica_nera'))
    p.append(C.cil('valvola', 0.008, 0.014, (0.05, 0, 0.055), 'ottone', asse='X', seg=8))
    centro = (-0.004, 0, 0.111)
    moka = C.unisci('F6_Moka', p, centro)
    moka.location = (0, 0, 0)
    return moka


# ---------------------------------------------------------------- bacheca dei turni
def _bacheca():
    p = []
    W, H = 2.0, 0.9
    a, h = W / 2, H / 2
    p.append(C.box_da('cornice', (-a, -0.03, -h), (a, 0, h), 'alluminio', smussa=0.01))
    p.append(C.box_da('sughero', (-a + 0.03, -0.034, -h + 0.03), (a - 0.03, -0.03, h - 0.03), 'f6_sughero', smussa=0.002))
    ys = -0.036              # fogli appuntati
    # foglio dei turni: intestazione e griglia 7 giorni × 3 turni, a colori
    xg, zg, wg, hg = -0.38, 0.0, 0.92, 0.7
    p.append(C.box_da('foglio_turni', (xg - wg / 2, ys - 0.002, zg - hg / 2), (xg + wg / 2, ys, zg + hg / 2), 'carta', smussa=0.002, seg=1))
    # caselle, scritte e righe stanno 2,4 mm davanti al loro foglio: con 2 mm sfarfallavano guardando la bacheca da
    # lontano
    yd = ys - 0.002 - 0.0024
    p.append(scritta('titolo', 'TURNI', 0.07, (xg, yd, zg + hg / 2 - 0.07), DAVANTI, 'inchiostro'))
    colori = ['plastica_gialla', 'plastica_arancio', 'plastica_blu']
    cw, ch = 0.11, 0.14
    for g in range(7):
        x = xg - 3 * cw + g * cw
        p.append(scritta(f'giorno{g}', 'LMMGVSD'[g], 0.04, (x, yd, zg + 0.17), DAVANTI, 'inchiostro'))
        for t in range(3):
            if (g, t) in ((5, 1), (6, 0)):
                continue
            z = zg + 0.06 - t * ch
            p.append(C.box_da(f'casella{g}{t}', (x - cw / 2 + 0.008, yd, z - ch / 2 + 0.008), (x + cw / 2 - 0.008, ys - 0.0015, z + ch / 2 - 0.008), colori[(t + g) % 3], smussa=0, seg=1))
    # foglio dell'ordine di servizio, con le righe
    xo = 0.45
    p.append(C.box('foglio_ordine', (0.34, 0.002, 0.48), (xo, ys - 0.001, 0.08), 'carta', smussa=0, rot=(0, math.radians(-3), 0)))
    for k in range(8):
        p.append(C.box(f'riga{k}', (0.24 if k else 0.16, 0.003, 0.012), (xo, ys - 0.0029, 0.26 - k * 0.05), 'inchiostro', smussa=0, rot=(0, math.radians(-3), 0)))
    # foglietti adesivi e puntine
    for k, (x, z, mat, r) in enumerate(((0.78, 0.25, 'plastica_gialla', 6), (0.8, -0.05, 'cartella_azzurra', -8), (0.3, -0.3, 'plastica_gialla', 4),
                                       (0.66, -0.3, 'plastica_verde', -3))):
        p.append(C.box(f'postit{k}', (0.12, 0.003, 0.12), (x, ys - 0.0015, z), mat, smussa=0, rot=(0, math.radians(r), 0)))
    for k, (x, z) in enumerate(((xg - 0.4, 0.32), (xg + 0.4, 0.32), (xo, 0.3), (0.78, 0.3), (0.3, -0.25))):
        p.append(C.sfera(f'puntina{k}', 0.014, (x, ys - 0.006, z), 'plastica_rossa', seg=8))
    return C.unisci('F6_Bacheca', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('F6 Ristoro agenti')
    tavolo = _tavolo()
    divano = _divano()
    cucinotto = _cucinotto()
    parti = parti_cucinotto(cucinotto)
    moka = _moka()
    bacheca = _bacheca()

    cont = []
    if contorno:
        cont = C.plastico(-2.7, -2.9, 3.1, 0.6, muri=('N', 'W'), alto=2.5)

    def stanza(aperto):
        def posa():
            cucinotto.location = (1.55, 0.3, 0)
            moka.location = (1.55 + 0.5, 0.3 + 0.11, ZT + 0.03 + 0.111)
            moka.rotation_euler.z = math.radians(200)
            bacheca.location = (-1.3, 0.6, 1.5)
            tavolo.location = (0.1, -1.45, 0)
            divano.location = (-2.25, -1.5, 0)
            divano.rotation_euler.z = math.radians(90)
            # aperti: un'anta bassa sotto il lavello, una del fornello, due pensili, il microonde e le due porte del frigo
            aperture = {'AntaBassa_2': -100, 'AntaBassa_4': -95, 'AntaAlta_2': -85, 'AntaAlta_4': -80,
                        'SportelloMicroonde': -100, 'PortaFrigo': 105, 'PortaFreezer': 75}
            for nome, o in parti.items():
                o.rotation_euler.z = math.radians(aperture.get(nome, 0) if aperto else 0)
            tavolo.hide_render = aperto          # nel primo piano del cucinotto il tavolo starebbe davanti
        return posa

    radici = [tavolo, divano, cucinotto, moka, bacheca]
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont, 'pezzi': {re.sub(r'(?<=[a-z])(?=[A-Z])', '_', k).lower(): o for k, o in parti.items()},
        'viste': [dict(nome='', azimut=26, quota=22, lente=50, posa=stanza(False), inquadra=radici + cont, margine=0.95, lato=(1250, 1050)),
                  dict(nome='moka', azimut=22, quota=24, lente=50, posa=stanza(False), inquadra=[moka], margine=0.42, lato=(900, 900)),
                  dict(nome='aperto', azimut=18, quota=12, lente=45, posa=stanza(True), inquadra=[cucinotto] + list(parti.values()), margine=0.94, lato=(1300, 1000))],
    }
