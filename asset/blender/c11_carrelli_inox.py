# C11 · Carrelli d'acciaio della mensa e della cucina, e il carrello a pianale della dispensa.
# Dalla pianta: in mensa, accanto al banco di distribuzione, il carrello dei vassoi sporchi (0,80 × 1,30 m, VASSOI);
# in cucina il carrello inox a tre ripiani (1,50 × 0,80 m, CARRELLO); in dispensa il carrello a pianale (1,20 × 0,80 m).
#   Portavassoi  carrello "sbarazzo": torre d'acciaio a due colonne, aperta davanti e dietro, con sette guide per
#                colonna; i vassoi di C2 (0,45 × 0,33 m) entrano di taglio, due per guida (uno da ogni lato), e sono
#                sporchi: piatti con gli avanzi, tovaglioli appallottolati, bicchieri rovesciati. In cima la bacinella
#                delle posate. 1,30 × 0,80 × 1,72 m, maniglione sul lato corto +X.
#   Carrello     tre ripiani a vaschetta 1,15 × 0,62 m (a 0,22, 0,55 e 0,88 m), quattro montanti tondi, paracolpi,
#                maniglione sul lato +X; sopra pentolone col coperchio, teglie, casseruola. 1,34 × 0,66 m.
#   Pianale      piano grigio 1,10 × 0,72 m a 0,27 m su quattro ruote grosse (Ø 0,20 m), maniglione a U sul lato +X;
#                sopra due sacchi di farina e la cassa di patate di C6. 1,20 × 0,77 m.
#
# Oggetti per il gioco (radici separate, tutte esportate nell'origine, senza parti mobili; si spingono interi):
#   C11_Portavassoi, C11_Carrello, C11_Pianale   origine a terra al centro dell'ingombro, davanti verso -Y,
#                                                maniglione verso +X (si spingono lungo X)
import math
import bmesh
import bpy
import comune as C
import c2_banco_distribuzione as C2     # colore dei vassoi
import c6_dispensa as C6                # sacco e cassa sul pianale

NOME = 'C11-carrelli-inox'

C.colori({
    'c11_avanzi': ('#B5763C', 0.80, 0),
})


def _tubo(nome, punti, r, mat, passi=3):
    """Come C.tubo, ma con meno passi lungo la curva (maniglie e manici piccoli): un terzo dei triangoli."""
    cu = bpy.data.curves.new(nome, 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = r
    cu.bevel_resolution = 1
    cu.use_fill_caps = True
    sp = cu.splines.new('BEZIER')
    sp.bezier_points.add(len(punti) - 1)
    for bp, p in zip(sp.bezier_points, punti):
        bp.co = p
        bp.handle_left_type = bp.handle_right_type = 'AUTO'
    cu.resolution_u = passi
    tmp = bpy.data.objects.new(nome + '_curva', cu)
    C._coll.objects.link(tmp)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
    bpy.data.objects.remove(tmp)
    bpy.data.curves.remove(cu)
    me.materials.clear()
    me.materials.append(C.materiale(mat))
    ob = bpy.data.objects.new(nome, me)
    C._coll.objects.link(ob)
    return ob


def _ruota(nome, x, y, r, zp, p, larga=0.03, fissa=False, mozzo='ferro_medio'):
    """Ruota sotto il telaio: piastra a quota zp, forcella (spostata di lato se piroettante), ruota col mozzo.
    La gomma è un tornio con gli spigoli tondi: costa meno di un cilindro smussato."""
    off = 0.0 if fissa else 0.25 * r
    w, k = larga / 2, min(0.012, larga / 3)
    p.append(C.box(f'{nome}_piastra', (0.07, 0.06, 0.01), (x, y, zp - 0.005), 'ferro_medio', smussa=0))
    p.append(C.box(f'{nome}_forcella', (larga + 0.02, 0.4 * r + 0.02, zp - r - 0.01), (x + off, y, (zp - 0.01 + r) / 2), 'ferro_medio', smussa=0.006, seg=1))
    p.append(C.tornio(f'{nome}_ruota', [(0.5 * r, -w), (r - k, -w), (r, -w + k), (r, w - k), (r - k, w), (0.5 * r, w)], (x + off, y, r), 'gomma_nera', seg=12, rot=(math.pi / 2, 0, 0)))
    p.append(C.cil(f'{nome}_mozzo', 0.5 * r, larga + 0.006, (x + off, y, r), mozzo, asse='Y', seg=8))


def _unisci_centrato(nome, parti):
    """Unisce le parti con l'origine a terra al centro dell'ingombro."""
    bpy.context.view_layer.update()
    pts = C._punti(parti)
    cx = (min(v.x for v in pts) + max(v.x for v in pts)) / 2
    cy = (min(v.y for v in pts) + max(v.y for v in pts)) / 2
    ob = C.unisci(nome, parti, (cx, cy, 0))
    ob.location = (0, 0, 0)
    return ob


# ---------------------------------------------------------------- avanzi sui vassoi
def _avanzi(k, x, y, z, p):
    """Due o tre cose lasciate su un vassoio sporco (scelte a giro con k)."""
    t = k % 4
    if t in (0, 2):      # piatto con gli avanzi e una forchetta
        p.append(C.tornio(f'piatto{k}', [(0, z), (0.06, z), (0.088, z + 0.018), (0.07, z + 0.014), (0, z + 0.006)], (x - 0.08, y, 0), 'ceramica', seg=10))
        p.append(C.sfera(f'avanzo{k}', 0.045, (x - 0.075, y + 0.01, z + 0.016), 'cibo' if t == 0 else 'sugo', seg=6, scala=(1.2, 0.9, 0.35)))
        p.append(C.box(f'forchetta{k}', (0.16, 0.014, 0.006), (x + 0.07, y - 0.08, z + 0.004), 'inox', smussa=0, rot=(0, 0, math.radians(18))))
    if t in (1, 2):      # tovagliolo appallottolato
        p.append(C.sfera(f'tovagliolo{k}', 0.035, (x + 0.13, y + 0.06, z + 0.028), 'carta', seg=6, scala=(1.2, 1.0, 0.8)))
    if t in (1, 3):      # bicchiere rovesciato
        p.append(C.cil(f'bicchiere{k}', 0.03, 0.09, (x - 0.07, y + 0.02, z + 0.03), 'plastica_bianca', asse='X', seg=8, r2=0.035))
    if t == 3:           # macchia di sugo e buccia d'arancia
        p.append(C.cil(f'macchia{k}', 0.06, 0.004, (x + 0.06, y - 0.06, z + 0.002), 'sugo', seg=8))
        p.append(C.sfera(f'buccia{k}', 0.035, (x + 0.1, y + 0.08, z + 0.012), 'arancio', seg=6, scala=(1.3, 1.0, 0.35)))


# ---------------------------------------------------------------- carrello portavassoi
def _portavassoi():
    p = []
    CI, TP = 0.50, 0.025          # larghezza utile di una colonna, spessore delle fiancate
    W = 2 * CI + 3 * TP           # 1,075 m
    D = 0.74                      # profondità della torre
    x0 = -W / 2
    zb, zt = 0.20, 1.62           # fondo e cielo
    xf = [x0 + TP / 2, 0.0, -x0 - TP / 2]      # fiancate
    # fondo a vasca, fiancate piene, cielo con la sponda
    p.append(C.box_da('fondo', (x0, -D / 2, zb - 0.05), (-x0, D / 2, zb), 'inox', smussa=0.008))
    for i, x in enumerate(xf):
        p.append(C.box_da(f'fiancata{i}', (x - TP / 2, -D / 2, zb), (x + TP / 2, D / 2, zt), 'inox', smussa=0.008, seg=1))
        for s in (-1, 1):           # bordo arrotolato davanti e dietro
            p.append(C.cil(f'bordo{i}{s}', 0.016, zt - zb, (x, s * D / 2, (zb + zt) / 2), 'inox', seg=8))
    p.append(C.box_da('cielo', (x0 - 0.01, -D / 2 - 0.01, zt), (-x0 + 0.01, D / 2 + 0.01, zt + 0.025), 'inox', smussa=0.008))
    for s in (-1, 1):
        p.append(C.box_da(f'sponda_l{s}', (x0 - 0.01, s * (D / 2 + 0.01) - 0.012, zt + 0.02), (-x0 + 0.01, s * (D / 2 + 0.01) + 0.012, zt + 0.06), 'inox', smussa=0.006, seg=1))
        p.append(C.box_da(f'sponda_c{s}', (s * (-x0 + 0.01) - 0.012, -D / 2, zt + 0.02), (s * (-x0 + 0.01) + 0.012, D / 2, zt + 0.06), 'inox', smussa=0.006, seg=1))
    # guide: sette per colonna, lungo tutta la profondità
    livelli = [0.33 + k * 0.18 for k in range(7)]
    for k, z in enumerate(livelli):
        for i, x in enumerate(xf):
            xa, xb = (x + TP / 2, x + TP / 2 + 0.022) if i == 0 else ((x - TP / 2 - 0.022, x - TP / 2) if i == 2 else (x - TP / 2 - 0.022, x + TP / 2 + 0.022))
            p.append(C.box_da(f'guida{k}{i}', (xa, -D / 2 + 0.01, z - 0.012), (xb, D / 2 - 0.01, z), 'acciaio_zincato', smussa=0))
    # vassoi infilati: (colonna, livello, lato) — davanti quasi pieno, dietro qualcuno
    pieni = [(c, k, -1) for c in (0, 1) for k in range(7) if (c, k) not in ((0, 5), (1, 2))] + [(0, 1, 1), (0, 3, 1), (1, 4, 1)]
    for n, (c, k, s) in enumerate(pieni):
        xc = x0 + TP + CI / 2 + c * (CI + TP)
        fuori = 0.005 + 0.01 * ((n * 7) % 3)                     # qualcuno sporge un po'
        yc = s * (0.04 + 0.165 + fuori)
        z = livelli[k]
        ang = math.radians(((n * 5) % 3 - 1) * 1.5)
        p.append(C.box(f'vassoio{n}', (0.45, 0.33, 0.022), (xc, yc, z + 0.011), 'c2_vassoio', smussa=0.006, seg=1, rot=(0, 0, ang)))
        if s < 0 and k > 0:
            _avanzi(n, xc, yc, z + 0.022, p)
    # in cima: bacinella delle posate sporche e una pila di bicchieri
    zc = zt + 0.025
    xb = x0 + 0.33
    p.append(C.box_da('bacinella', (xb - 0.25, -0.17, zc), (xb + 0.25, 0.17, zc + 0.13), 'plastica_grigia', smussa=0.02, seg=2))
    p.append(C.box_da('bacinella_acqua', (xb - 0.22, -0.14, zc + 0.12), (xb + 0.22, 0.14, zc + 0.135), 'c11_avanzi', smussa=0))
    for k in range(9):
        x = xb - 0.17 + (k % 5) * 0.085 + (0.04 if k >= 5 else 0)
        y = -0.07 + (k // 5) * 0.12 + ((k * 3) % 4) * 0.008
        a = math.radians(((k * 7) % 5 - 2) * 9)
        p.append(C.box(f'posata{k}', (0.014, 0.008, 0.2), (x, y, zc + 0.17), 'inox', smussa=0, rot=(a, -a * 0.6, 0)))
        if k % 3 == 0:
            p.append(C.box(f'cucchiaio{k}', (0.035, 0.012, 0.05), (x + math.sin(-a * 0.6) * 0.1, y - math.sin(a) * 0.1, zc + 0.27), 'inox', smussa=0.006, seg=1, rot=(a, -a * 0.6, 0)))
    xb2 = -x0 - 0.2
    p.append(C.tornio('bicchieri', [(0.032, zc), (0.04, zc + 0.02), (0.042, zc + 0.24), (0.044, zc + 0.26), (0.0, zc + 0.26)], (xb2, 0.05, 0), 'plastica_bianca', seg=10))
    p.append(C.tornio('bicchieri2', [(0.032, zc), (0.04, zc + 0.02), (0.042, zc + 0.16), (0.044, zc + 0.18), (0.0, zc + 0.18)], (xb2 + 0.02, -0.08, 0), 'plastica_bianca', seg=10))
    # carrello: ruote, paracolpi sugli spigoli del fondo, maniglione sul lato +X
    for sx in (-1, 1):
        for sy in (-1, 1):
            _ruota(f'r{sx}{sy}', sx * (W / 2 - 0.07), sy * (D / 2 - 0.08), 0.05, zb - 0.05, p, fissa=sx > 0)
            p.append(C.cil(f'paracolpi{sx}{sy}', 0.035, 0.06, (sx * (W / 2 - 0.005), sy * (D / 2 - 0.005), zb - 0.025), 'gomma_nera', seg=10))
    xm = -x0 + 0.12
    for z in (0.9, 1.2):
        for sy in (-1, 1):
            p.append(C.cil(f'staffa{z}{sy}', 0.014, 0.12, (-x0 + 0.06, sy * 0.24, z), 'inox', asse='X', seg=8))
    for sy in (-1, 1):
        p.append(C.cil(f'montante_maniglia{sy}', 0.016, 0.36, (xm, sy * 0.24, 1.05), 'inox', seg=8))
    p.append(_tubo('maniglia', [(xm, -0.24, 1.2), (xm + 0.012, 0.0, 1.21), (xm, 0.24, 1.2)], 0.018, 'inox'))
    p.append(C.cil('impugnatura', 0.024, 0.34, (xm + 0.005, 0, 1.205), 'plastica_nera', asse='Y', seg=10))
    return _unisci_centrato('C11_Portavassoi', p)


# ---------------------------------------------------------------- carrello inox a tre ripiani
def _pentola(nome, r, h, x, y, z, p, coperchio=True, manico_lungo=False):
    p.append(C.tornio(nome, [(0, z), (r - 0.012, z), (r, z + 0.012), (r, z + h - 0.006), (r + 0.01, z + h), (r - 0.01, z + h),
                             (0, z + h - 0.03)], (x, y, 0), 'inox', seg=14))
    if coperchio:
        p.append(C.tornio(nome + '_coperchio', [(0, z + h + 0.06), (0.4 * r, z + h + 0.05), (r + 0.012, z + h + 0.01), (r + 0.012, z + h)], (x, y, 0), 'inox', seg=14))
        p.append(C.cil(nome + '_pomolo', 0.026, 0.03, (x, y, z + h + 0.07), 'plastica_nera', seg=8))
    if manico_lungo:
        f = math.radians(45)          # il manico va verso il fondo del ripiano, non sopra le teglie
        p.append(C.box(nome + '_manico', (0.24, 0.035, 0.022), (x + (r + 0.11) * math.cos(f), y + (r + 0.11) * math.sin(f), z + h - 0.03), 'plastica_nera', smussa=0.01, seg=1, rot=(0, math.radians(-10), f)))
    else:
        for s in (-1, 1):
            p.append(_tubo(f'{nome}_maniglia{s}', [(x + s * (r - 0.005), y - 0.06, z + h - 0.06), (x + s * (r + 0.045), y, z + h - 0.04), (x + s * (r - 0.005), y + 0.06, z + h - 0.06)], 0.011, 'inox', passi=2))


def _carrello():
    p = []
    L, P = 1.15, 0.62
    a, b = L / 2, P / 2
    ripiani = (0.22, 0.55, 0.88)
    zt = ripiani[-1] + 0.07                    # cima dei montanti
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (a - 0.03), sy * (b - 0.03)
            p.append(C.cil(f'montante{sx}{sy}', 0.017, zt - 0.17, (x, y, (zt + 0.17) / 2), 'inox', seg=10))
            p.append(C.cil(f'tappo{sx}{sy}', 0.021, 0.02, (x, y, zt), 'gomma_nera', seg=10))
            _ruota(f'r{sx}{sy}', sx * (a - 0.08), sy * (b - 0.08), 0.06, ripiani[0] - 0.03, p, fissa=sx > 0)
            p.append(C.cil(f'paracolpi{sx}{sy}', 0.036, 0.05, (sx * (a - 0.005), sy * (b - 0.005), ripiani[0] - 0.01), 'gomma_nera', seg=10))
    for k, z in enumerate(ripiani):
        p.append(C.box_da(f'ripiano{k}', (-a, -b, z - 0.03), (a, b, z), 'inox', smussa=0.008, seg=1))
        for s in (-1, 1):
            p.append(C.box_da(f'sponda_l{k}{s}', (-a, s * b - 0.012, z), (a, s * b + 0.002 * s, z + 0.035), 'inox', smussa=0.005, seg=1))
            p.append(C.box_da(f'sponda_c{k}{s}', (s * a - 0.012, -b, z), (s * a + 0.002 * s, b, z + 0.035), 'inox', smussa=0.005, seg=1))
    # maniglione sul lato +X
    xm = a + 0.11
    for sy in (-1, 1):
        p.append(_tubo(f'braccio{sy}', [(a - 0.03, sy * (b - 0.08), zt - 0.12), (a + 0.05, sy * (b - 0.08), zt - 0.05), (xm, sy * (b - 0.08), zt + 0.04)], 0.016, 'inox'))
    p.append(C.cil('maniglia', 0.016, 2 * (b - 0.08), (xm, 0, zt + 0.04), 'inox', asse='Y', seg=10))
    p.append(C.cil('impugnatura', 0.024, 2 * (b - 0.08) - 0.08, (xm, 0, zt + 0.04), 'plastica_nera', asse='Y', seg=10))
    # sopra: pentolone col coperchio, tre teglie e il mestolo
    z = ripiani[2]
    _pentola('pentolone', 0.2, 0.3, -0.3, 0.02, z, p)
    for k in range(3):
        p.append(C.box_da(f'teglia{k}', (0.03 + k * 0.006, -0.17 - k * 0.004, z + k * 0.068), (0.53 + k * 0.006, 0.16 - k * 0.004, z + 0.065 + k * 0.068), 'acciaio_anello', smussa=0.008, seg=1))
    p.append(C.cil('mestolo_manico', 0.008, 0.34, (0.28, -0.02, z + 0.215), 'inox', asse='X', seg=8))
    p.append(C.sfera('mestolo', 0.05, (0.07, -0.02, z + 0.225), 'inox', seg=10, scala=(1, 1, 0.5)))
    # in mezzo: casseruola col manico lungo e una pila di teglie da forno
    z = ripiani[1]
    _pentola('casseruola', 0.15, 0.13, -0.3, 0.0, z, p, coperchio=False, manico_lungo=True)
    for k in range(4):
        p.append(C.box_da(f'teglia_forno{k}', (0.05, -0.22 + k * 0.004, z + k * 0.03), (0.52, 0.2 + k * 0.004, z + 0.028 + k * 0.03), 'ferro_scuro', smussa=0.006, seg=1))
    # sotto: due pentole, una col coperchio
    z = ripiani[0]
    _pentola('pentola1', 0.16, 0.22, -0.28, 0.02, z, p)
    _pentola('pentola2', 0.14, 0.18, 0.18, -0.02, z, p, coperchio=False)
    return _unisci_centrato('C11_Carrello', p)


# ---------------------------------------------------------------- carrello a pianale
def _senza_stampa(sacco):
    """Il sacco di C6 senza la stampa sul davanti (fascia, scritte): per quello di sotto, che ha sopra l'altro sacco."""
    me = sacco.data
    tieni = {i for i, m in enumerate(me.materials) if m.name in ('M_tela_grezza', 'M_coperta_bordo')}
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index not in tieni], context='FACES')
    bm.to_mesh(me)
    bm.free()
    return sacco


def _pianale():
    p = []
    L, P = 1.10, 0.72
    a, b = L / 2, P / 2
    zp = 0.23                          # sotto del piano
    zs = zp + 0.04                     # sopra del piano
    p.append(C.box_da('piano', (-a, -b, zp), (a, b, zs), 'plastica_grigia', smussa=0.012, seg=2))
    p.append(C.box_da('telaio', (-a + 0.03, -b + 0.03, zp - 0.04), (a - 0.03, b - 0.03, zp), 'ferro_scuro', smussa=0.006, seg=1))
    # righe antiscivolo sul piano
    for k in range(9):
        x = -a + 0.08 + k * (L - 0.16) / 8
        p.append(C.box_da(f'riga{k}', (x - 0.012, -b + 0.06, zs), (x + 0.012, b - 0.06, zs + 0.004), 'gomma_nera', smussa=0))
    for sx in (-1, 1):
        for sy in (-1, 1):
            _ruota(f'r{sx}{sy}', sx * (a - 0.13), sy * (b - 0.11), 0.1, zp - 0.04, p, larga=0.05, fissa=sx > 0, mozzo='plastica_rossa')
            p.append(C.cil(f'paracolpi{sx}{sy}', 0.04, 0.045, (sx * (a - 0.01), sy * (b - 0.01), zp + 0.02), 'gomma_nera', seg=10))
    # maniglione a U sul lato +X, con la traversa in mezzo
    xm = a + 0.025
    zh = 0.95
    for sy in (-1, 1):
        y = sy * (b - 0.08)
        p.append(C.box_da(f'attacco{sy}', (a - 0.1, y - 0.03, zs), (a + 0.04, y + 0.03, zs + 0.03), 'ferro_scuro', smussa=0.006, seg=1))
        p.append(C.cil(f'ritto{sy}', 0.017, zh - 0.08 - zs, (xm, y, (zh - 0.08 + zs) / 2), 'blu_letto', seg=10))
        p.append(_tubo(f'curva{sy}', [(xm, y, zh - 0.09), (xm, y * 0.98, zh - 0.02), (xm, y - sy * 0.07, zh)], 0.017, 'blu_letto'))
    p.append(C.cil('traverso_alto', 0.017, 2 * (b - 0.08) - 0.13, (xm, 0, zh), 'blu_letto', asse='Y', seg=10))
    p.append(C.cil('impugnatura', 0.025, 2 * (b - 0.08) - 0.2, (xm, 0, zh), 'plastica_nera', asse='Y', seg=10))
    p.append(C.cil('traverso_medio', 0.014, 2 * (b - 0.08), (xm, 0, 0.6), 'blu_letto', asse='Y', seg=10))
    # carico: due sacchi di farina uno sull'altro e la cassa di patate (C6)
    s1, s2, cassa = _senza_stampa(C6._sacco()), C6._sacco(), C6._cassa()
    s1.location, s1.rotation_euler.z = (-0.27, 0.0, zs + 0.004), math.radians(90)
    s2.location, s2.rotation_euler.z = (-0.25, 0.015, zs + 0.15), math.radians(84)
    cassa.location, cassa.rotation_euler.z = (0.24, 0.0, zs + 0.004), math.radians(90)
    p += [s1, s2, cassa]
    return _unisci_centrato('C11_Pianale', p)


def costruisci(contorno=True):
    C.collezione('C11 Carrelli inox')
    portavassoi = _portavassoi()
    carrello = _carrello()
    pianale = _pianale()
    radici = [portavassoi, carrello, pianale]

    cont = []
    if contorno:
        cont = C.plastico(-2.55, -1.0, 2.55, 0.7, muri=('N', 'W'), alto=2.3, zoccolo=1.2)

    def posa():
        C.in_fila(radici, spazio=0.35, y=0.0)

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=28, quota=20, lente=45, posa=posa, inquadra=radici + cont, margine=0.95, lato=(1500, 950))],
    }
