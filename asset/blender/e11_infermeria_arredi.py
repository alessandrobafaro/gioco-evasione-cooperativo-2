# E11 · Infermeria, gli arredi che mancavano: il comodino d'ospedale accanto ai letti della degenza, il tavolo
# della degenza, la bilancia pesapersone dell'ambulatorio e l'asta della flebo.
# Dalla pianta: comodini 0,45 × 0,45 m, tavolo 1,40 × 0,80 m, bilancia 0,50 × 0,50 m (in ambulatorio).
#
# Oggetti per il gioco (un kit: le radici sono esportate nell'origine; origine a terra al centro dell'ingombro,
# davanti verso -Y):
#   E11_Comodino    bianco e grigio su ruote: piano con il bordo, cassetto, vano aperto sotto, portasciugamani
#                   sul fianco destro; sopra un bicchiere d'acqua e una scatola di medicine
#     E11_Cassetto  figlio del comodino; origine al centro del frontale; si apre scorrendo verso -Y da 0 a 0,30 m
#     E11_Asciugamano  figlio del comodino: l'asciugamano azzurro piegato sul portasciugamani; origine nel punto
#                   di aggancio, sull'asse della barra (x = 0,27, z = 0,72). Si prende.
#     E11_Cambio    figlio del comodino: il cambio piegato sul ripiano del vano; origine al centro della faccia di
#                   sotto (z = 0,375). Si prende. Ciabatte e rotolo di carta restano fusi nel comodino.
#   E11_Tavolo      lato lungo su X; sopra una caraffa d'acqua, due bicchieri e una partita a carte (si siede ai
#                   lati lunghi). Nessuna parte mobile.
#   E11_Bilancia    bilancia a colonna con la stadera a due pesi scorrevoli e l'asta dell'altezza con la squadretta;
#                   origine a terra al centro della pedana (0,50 × 0,50), pedana davanti (-Y), colonna dietro; la
#                   stadera sporge di 0,31 m a destra (+X), a 1,30 m da terra. Nessuna parte mobile.
#   E11_Asta        asta della flebo su cinque ruote, con la sacca appesa a un gancio, il gocciolatore e il
#                   tubicino arrotolato. Nessuna parte mobile.
import math
import bpy
import comune as C

NOME = 'E11-infermeria-arredi'
C.colori({
    'e11_piano':      ('#C9DCD2', 0.50, 0),          # laminato verde chiaro del tavolo
    'e11_sacca':      ('#E4F2F7', 0.10, 0, 0.45),    # plastica trasparente della sacca e della caraffa
    'e11_tubicino':   ('#D6E9EF', 0.20, 0),          # tubicino della flebo
})


# ---------------------------------------------------------------- attrezzi di questo file
def _tubo(nome, punti, r, mat, passi=2):
    """Come C.tubo, ma con meno passi lungo la curva: per tubicini e manici (un terzo dei triangoli)."""
    cu = bpy.data.curves.new(nome, 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = r
    cu.bevel_resolution = 2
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


def _ruota(nome, x, y, r, zt, p, mat='plastica_grigia', ang=0.0):
    """Ruota piroettante leggera: perno, forcella e ruota; zt = quota dell'attacco."""
    ox, oy = r * 0.35 * math.sin(ang), -r * 0.35 * math.cos(ang)
    p.append(C.cil(nome + '_perno', 0.01, zt - 2 * r + 0.01, (x, y, 2 * r + (zt - 2 * r) / 2), 'ferro_medio', seg=8))
    p.append(C.box(nome + '_forcella', (0.026, 2 * r * 0.9, 0.024), (x + ox, y + oy, 2 * r + 0.004), mat, smussa=0, rot=(0, 0, ang)))
    p.append(C.cil(nome, r, 0.022, (x + ox, y + oy, r), 'gomma_nera', asse='X', seg=10))
    p[-1].rotation_euler = (0, math.pi / 2, ang)


# ---------------------------------------------------------------- comodino
CW, CD, CH = 0.45, 0.45, 0.82
ZB = 0.12                     # fondo del mobile (sopra le ruote)
ZC = (0.62, 0.78)             # vano del cassetto


def _comodino():
    p = []
    a, b, t = CW / 2, CD / 2, 0.018
    for sx in (-1, 1):
        for sy in (-1, 1):
            _ruota(f'ruota{sx}{sy}', sx * (a - 0.06), sy * (b - 0.06), 0.03, ZB - 0.03, p, ang=0.4 * sx)
    # base grigia e cassa bianca: fianchi, schiena, ripiano a metà del vano e divisorio sotto il cassetto
    p.append(C.box_da('base', (-a, -b, ZB - 0.035), (a, b, ZB), 'plastica_grigia', smussa=0.012, seg=2))
    for sx in (-1, 1):
        p.append(C.box_da(f'fianco{sx}', (sx * a - t * (sx > 0), -b, ZB), (sx * a + t * (sx < 0), b, CH - 0.03), 'bianco_smalto', smussa=0.006, seg=1))
    p.append(C.box_da('schiena', (-a + t, b - t, ZB), (a - t, b, CH - 0.03), 'bianco_smalto', smussa=0.004, seg=1))
    p.append(C.box_da('ripiano', (-a + t, -b + 0.01, 0.36), (a - t, b - t, 0.375), 'bianco_smalto', smussa=0.004, seg=1))
    p.append(C.box_da('divisorio', (-a + t, -b, ZC[0] - 0.02), (a - t, b - t, ZC[0]), 'plastica_grigia', smussa=0.004, seg=1))
    p.append(C.box_da('fondo_vano', (-a + t, -b + 0.005, ZB), (a - t, b - t, ZB + 0.008), 'plastica_grigia', smussa=0))
    # piano grigio con il bordo rialzato su tre lati
    p.append(C.box_da('piano', (-a - 0.012, -b - 0.015, CH - 0.03), (a + 0.012, b + 0.005, CH), 'plastica_grigia', smussa=0.01, seg=2))
    p.append(C.box_da('bordo_retro', (-a - 0.012, b - 0.012, CH), (a + 0.012, b + 0.005, CH + 0.025), 'plastica_grigia', smussa=0.006, seg=1))
    for sx in (-1, 1):
        p.append(C.box_da(f'bordo{sx}', (sx * (a + 0.012) - 0.017 * (sx > 0), -b + 0.04, CH), (sx * (a + 0.012) + 0.017 * (sx < 0), b + 0.005, CH + 0.025), 'plastica_grigia', smussa=0.006, seg=1))
    # portasciugamani sul fianco destro, con l'asciugamano appeso (oggetto a parte, si prende)
    xr = a + 0.045
    zr = 0.72
    p.append(C.cil('portasciugamani', 0.01, 0.34, (xr, 0, zr), 'inox', asse='Y', seg=10))
    for sy in (-1, 1):
        p.append(C.box_da(f'staffa{sy}', (a, sy * 0.17 - 0.008, zr - 0.012), (xr + 0.01, sy * 0.17 + 0.008, zr + 0.012), 'inox', smussa=0.003, seg=1))
    s_ = []
    for s in (-1, 1):
        s_.append(C.box_da(f'asciugamano{s}', (xr + s * 0.014 - 0.006, -0.12, zr - (0.24 if s > 0 else 0.17)), (xr + s * 0.014 + 0.006, 0.12, zr), 'azzurro', smussa=0.005, seg=1))
    s_.append(C.cil('asciugamano_piega', 0.02, 0.24, (xr, 0, zr), 'azzurro', asse='Y', seg=10))
    s_.append(C.box_da('asciugamano_orlo', (xr + 0.002, -0.12, zr - 0.24), (xr + 0.026, 0.12, zr - 0.215), 'bianco_smalto', smussa=0.003, seg=1))
    asciugamano = C.unisci('E11_Asciugamano', s_, (xr, 0, zr))
    # nel vano: le ciabatte in fondo, un cambio piegato (oggetto a parte, si prende) e un rotolo di carta sul ripiano
    for sx in (-1, 1):
        p.append(C.box(f'ciabatta{sx}', (0.095, 0.25, 0.035), (sx * 0.07, -0.04, ZB + 0.008 + 0.0175), 'stoffa_blu', smussa=0.016, seg=2, rot=(0, 0, sx * 0.08)))
    cambio = C.unisci('E11_Cambio', [C.box('cambio', (0.26, 0.28, 0.09), (-0.06, 0.02, 0.375 + 0.045), 'stoffa_grigia', smussa=0.025, seg=2)], (-0.06, 0.02, 0.375))
    p.append(C.cil('rotolo', 0.055, 0.1, (0.13, 0.03, 0.375 + 0.05), 'bianco_smalto', seg=12))
    p.append(C.cil('rotolo_anima', 0.02, 0.102, (0.13, 0.03, 0.375 + 0.05), 'cartone', seg=8))
    # sopra: il bicchiere d'acqua, la scatola di medicine e un blister
    z = CH
    p.append(C.tornio('bicchiere', [(0.0, z), (0.03, z), (0.037, z + 0.11), (0.034, z + 0.11), (0.027, z + 0.004), (0.0, z + 0.004)], (0.1, 0.06, 0), 'e11_sacca', seg=12))
    p.append(C.tornio('acqua', [(0.0, z + 0.004), (0.028, z + 0.004), (0.033, z + 0.075), (0.0, z + 0.075)], (0.1, 0.06, 0), 'acqua', seg=12))
    p.append(C.box('medicine', (0.11, 0.05, 0.045), (-0.07, 0.07, z + 0.0225), 'plastica_bianca', smussa=0.004, seg=1, rot=(0, 0, 0.2)))
    p.append(C.box('medicine_fascia', (0.03, 0.052, 0.047), (-0.09, 0.066, z + 0.0225), 'plastica_verde', smussa=0, rot=(0, 0, 0.2)))
    p.append(C.box('blister', (0.1, 0.045, 0.003), (-0.06, -0.07, z + 0.0015), 'alluminio', smussa=0, rot=(0, 0, -0.3)))
    for i in range(4):
        for j in range(2):
            dx, dy = -0.03 + i * 0.02, -0.01 + j * 0.02
            c, s = math.cos(-0.3), math.sin(-0.3)
            p.append(C.box(f'pillola{i}{j}', (0.012, 0.012, 0.006), (-0.06 + dx * c - dy * s, -0.07 + dx * s + dy * c, z + 0.005), 'plastica_bianca', smussa=0, rot=(0, 0, -0.3)))
    com = C.unisci('E11_Comodino', p)
    C.figlio(asciugamano, com)
    C.figlio(cambio, com)

    # cassetto: frontale grigio con la presa incassata, cassa bianca, dentro una lettera e un rosario
    q = []
    yf = -b
    q.append(C.box_da('frontale', (-a + 0.004, yf - 0.02, ZC[0] + 0.006), (a - 0.004, yf, ZC[1] - 0.004), 'plastica_grigia', smussa=0.008, seg=2))
    q.append(C.box_da('presa', (-0.12, yf - 0.026, ZC[1] - 0.05), (0.12, yf - 0.016, ZC[1] - 0.025), 'bianco_smalto', smussa=0.004, seg=1))
    q.append(C.box_da('presa_ombra', (-0.11, yf - 0.021, ZC[1] - 0.045), (0.11, yf - 0.019, ZC[1] - 0.025), 'ferro_scuro', smussa=0))
    zc0 = ZC[0] + 0.012
    q.append(C.box_da('cassa_fondo', (-a + t + 0.005, yf, zc0), (a - t - 0.005, b - t - 0.01, zc0 + 0.01), 'bianco_smalto', smussa=0))
    for sx in (-1, 1):
        q.append(C.box_da(f'cassa_lato{sx}', (sx * (a - t - 0.005) - 0.01 * (sx > 0), yf, zc0), (sx * (a - t - 0.005) + 0.01 * (sx < 0), b - t - 0.01, zc0 + 0.1), 'bianco_smalto', smussa=0))
    q.append(C.box_da('cassa_retro', (-a + t + 0.005, b - t - 0.02, zc0), (a - t - 0.005, b - t - 0.01, zc0 + 0.1), 'bianco_smalto', smussa=0))
    q.append(C.box('lettera', (0.16, 0.1, 0.003), (-0.05, -0.02, zc0 + 0.012), 'carta', smussa=0, rot=(0, 0, 0.15)))
    # il francobollo sporge 2 mm dalla lettera: con 1 mm i due colori si contendevano i pixel
    q.append(C.box('lettera_bollo', (0.02, 0.024, 0.0024), (0.005, 0.005, zc0 + 0.0143), 'rosso_etichetta', smussa=0, rot=(0, 0, 0.15)))
    q.append(C.toro('rosario', 0.045, 0.005, (0.08, 0.06, zc0 + 0.015), 'legno_scuro', schiaccia=1.0, seg=12))
    cas = C.unisci('E11_Cassetto', q, (0, yf - 0.02, (ZC[0] + ZC[1]) / 2))
    C.figlio(cas, com)
    return com, cas


# ---------------------------------------------------------------- tavolo della degenza
TW, TD, TH = 1.40, 0.80, 0.75


def _tavolo():
    p = []
    a, b = TW / 2, TD / 2
    p.append(C.box_da('piano', (-a, -b, TH - 0.025), (a, b, TH), 'e11_piano', smussa=0.01, seg=2))
    p.append(C.box_da('bordo', (-a - 0.004, -b - 0.004, TH - 0.022), (a + 0.004, b + 0.004, TH - 0.006), 'plastica_grigia', smussa=0.005, seg=1))
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (a - 0.07), sy * (b - 0.07)
            p.append(C.cil(f'gamba{sx}{sy}', 0.022, TH - 0.045, (x, y, (TH - 0.025) / 2 + 0.01), 'bianco_smalto', seg=12))
            p.append(C.cil(f'puntale{sx}{sy}', 0.025, 0.02, (x, y, 0.01), 'gomma_nera', seg=10))
    for sy in (-1, 1):
        p.append(C.box_da(f'fascia{sy}', (-a + 0.09, sy * (b - 0.07) - 0.01, TH - 0.1), (a - 0.09, sy * (b - 0.07) + 0.01, TH - 0.025), 'bianco_smalto', smussa=0.005, seg=1))
    for sx in (-1, 1):
        p.append(C.box_da(f'fascia_testa{sx}', (sx * (a - 0.07) - 0.01, -b + 0.09, TH - 0.1), (sx * (a - 0.07) + 0.01, b - 0.09, TH - 0.025), 'bianco_smalto', smussa=0.005, seg=1))
    z = TH
    # caraffa di plastica trasparente con il coperchio azzurro, mezza d'acqua. Il fondo sta 2 mm sopra il piano e la
    # bocca 2 mm sotto il coperchio: sugli stessi piani, attraverso la plastica il verde del piano e l'azzurro del
    # coperchio si contendevano i pixel con il suo velo
    xc, yc = -0.38, 0.12
    p.append(C.tornio('caraffa', [(0.0, z + 0.002), (0.06, z + 0.002), (0.066, z + 0.03), (0.062, z + 0.19), (0.058, z + 0.198), (0.0, z + 0.198)], (xc, yc, 0), 'e11_sacca', seg=14))
    p.append(C.tornio('caraffa_acqua', [(0.0, z + 0.004), (0.058, z + 0.004), (0.06, z + 0.12), (0.0, z + 0.12)], (xc, yc, 0), 'acqua', seg=14))
    p.append(C.cil('coperchio', 0.064, 0.02, (xc, yc, z + 0.21), 'plastica_blu', seg=14))
    p.append(C.cil('coperchio_pomolo', 0.018, 0.02, (xc, yc, z + 0.23), 'plastica_blu', seg=8))
    p.append(C.box('beccuccio', (0.05, 0.045, 0.02), (xc - 0.075, yc, z + 0.205), 'plastica_blu', smussa=0.006, seg=1, rot=(0, math.radians(15), 0)))
    p.append(_tubo('manico', [(xc + 0.055, yc, z + 0.17), (xc + 0.11, yc, z + 0.15), (xc + 0.105, yc, z + 0.07), (xc + 0.058, yc, z + 0.05)], 0.011, 'plastica_blu'))
    # due bicchieri di plastica
    for k, (x, y) in enumerate(((-0.2, 0.22), (-0.14, -0.2))):
        p.append(C.tornio(f'bicchiere{k}', [(0.0, z), (0.026, z), (0.035, z + 0.095), (0.032, z + 0.095), (0.023, z + 0.004), (0.0, z + 0.004)], (x, y, 0), 'plastica_bianca', seg=10))
    # la partita a carte: il mazzo, quattro carte scoperte in mezzo e le carte coperte dei due giocatori
    cw, ch = 0.07, 0.115          # carte un po' più grandi del vero, per leggerle da lontano
    p.append(C.box('mazzo', (cw, ch, 0.02), (0.42, 0.04, z + 0.01), 'carta', smussa=0.003, seg=1, rot=(0, 0, 0.1)))
    p.append(C.box('mazzo_dorso', (cw - 0.008, ch - 0.008, 0.002), (0.42, 0.04, z + 0.0205), 'cartella_rossa', smussa=0, rot=(0, 0, 0.1)))
    semi = (('ottone', 'denari'), ('cartella_rossa', 'coppe'), ('plastica_blu', 'spade'), ('plastica_verde', 'bastoni'))
    for k, (mat, seme) in enumerate(semi):
        x, y, r = 0.0 + k * 0.09 - 0.13, 0.02 + 0.01 * (k % 2), 0.06 * (k - 1.5)
        p.append(C.box(f'carta{k}', (cw, ch, 0.002), (x, y, z + 0.001), 'carta', smussa=0, rot=(0, 0, r)))
        if seme == 'denari':
            p.append(C.cil(f'seme{k}', 0.02, 0.002, (x, y, z + 0.0025), mat, seg=10))
        elif seme == 'coppe':
            p.append(C.box(f'seme{k}', (0.03, 0.035, 0.002), (x, y, z + 0.0025), mat, smussa=0, rot=(0, 0, r)))
        else:
            p.append(C.box(f'seme{k}', (0.012, 0.08, 0.002), (x, y, z + 0.0025), mat, smussa=0, rot=(0, 0, r + 0.5)))
    for s in (-1, 1):
        for k in range(3):
            x, y, r = -0.03 + k * 0.05, s * 0.27, s * (0.25 - 0.25 * k)
            p.append(C.box(f'coperta{s}{k}', (cw, ch, 0.002), (x, y, z + 0.001 + k * 0.0022), 'carta', smussa=0, rot=(0, 0, r)))
            p.append(C.box(f'coperta_dorso{s}{k}', (cw - 0.008, ch - 0.008, 0.0015), (x, y, z + 0.0018 + k * 0.0022), 'cartella_rossa', smussa=0, rot=(0, 0, r)))
    return C.unisci('E11_Tavolo', p)


# ---------------------------------------------------------------- bilancia pesapersone a colonna
def _bilancia():
    p = []
    # pedana: cassa bianca, piedini, tappeto di gomma a righe
    p.append(C.box_da('pedana', (-0.23, -0.25, 0.012), (0.23, 0.25, 0.08), 'bianco_smalto', smussa=0.02, seg=2))
    p.append(C.box_da('pedana_fascia', (-0.232, -0.252, 0.012), (0.232, 0.252, 0.03), 'plastica_grigia', smussa=0.008, seg=1))
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.cil(f'piedino{sx}{sy}', 0.02, 0.014, (sx * 0.19, sy * 0.21, 0.007), 'gomma_nera', seg=8))
    p.append(C.box_da('tappeto', (-0.19, -0.23, 0.08), (0.19, 0.12, 0.09), 'gomma_nera', smussa=0.004, seg=1))
    for k in range(6):
        x = -0.15 + k * 0.06
        p.append(C.box_da(f'riga{k}', (x - 0.008, -0.21, 0.09), (x + 0.008, 0.1, 0.095), 'plastica_nera', smussa=0))
    # colonna dietro, con il piede svasato
    yc = 0.18
    p.append(C.box_da('colonna_piede', (-0.07, yc - 0.06, 0.08), (0.07, yc + 0.06, 0.16), 'bianco_smalto', smussa=0.015, seg=2))
    p.append(C.box_da('colonna', (-0.035, yc - 0.03, 0.12), (0.035, yc + 0.03, 1.42), 'bianco_smalto', smussa=0.01, seg=1))
    p.append(C.box_da('colonna_cappello', (-0.045, yc - 0.04, 1.42), (0.045, yc + 0.04, 1.45), 'plastica_grigia', smussa=0.008, seg=1))
    # testa della stadera: blocco del fulcro, le due aste graduate, i pesi scorrevoli, la forcella dell'ago
    zs = 1.3
    ya = yc - 0.065
    p.append(C.box_da('fulcro', (-0.06, yc - 0.08, zs - 0.09), (0.06, yc - 0.02, zs + 0.07), 'bianco_smalto', smussa=0.012, seg=2))
    xa0, xa1 = -0.08, 0.5
    for nome, z, hz, xp, wp in (('alta', zs + 0.035, 0.026, 0.27, 0.03), ('bassa', zs - 0.035, 0.032, 0.12, 0.045)):
        p.append(C.box_da(f'asta_{nome}', (xa0, ya - 0.006, z - hz / 2), (xa1, ya + 0.006, z + hz / 2), 'alluminio', smussa=0.003, seg=1))
        for k in range(7):
            x = 0.08 + k * 0.06
            p.append(C.box(f'tacca_{nome}{k}', (0.003, 0.002, hz * 0.5), (x, ya - 0.007, z + hz * 0.2), 'inchiostro', smussa=0))
        p.append(C.box_da(f'peso_{nome}', (xp - wp / 2, ya - 0.018, z - hz / 2 - 0.012), (xp + wp / 2, ya + 0.018, z + hz / 2 + 0.008), 'ferro_scuro', smussa=0.006, seg=1))
        p.append(C.box(f'peso_{nome}_tacca', (0.004, 0.004, 0.02), (xp, ya - 0.019, z + 0.002), 'ottone', smussa=0))
    # braccio sotto le aste e forcella dove galleggia la punta della stadera
    p.append(C.box_da('braccio', (0.03, ya - 0.008, zs - 0.075), (xa1 + 0.06, ya + 0.008, zs - 0.06), 'bianco_smalto', smussa=0.004, seg=1))
    p.append(C.box_da('forcella_ritto', (xa1 + 0.04, ya - 0.008, zs - 0.075), (xa1 + 0.06, ya + 0.008, zs + 0.07), 'bianco_smalto', smussa=0.004, seg=1))
    p.append(C.box_da('forcella_alto', (xa1 - 0.01, ya - 0.008, zs + 0.055), (xa1 + 0.06, ya + 0.008, zs + 0.07), 'bianco_smalto', smussa=0.004, seg=1))
    p.append(C.box_da('punta', (xa1, ya - 0.004, zs - 0.01), (xa1 + 0.035, ya + 0.004, zs + 0.01), 'rosso_sicurezza', smussa=0))
    p.append(C.box_da('punta_tacca', (xa1 + 0.03, ya - 0.0105, zs - 0.002), (xa1 + 0.04, ya - 0.0085, zs + 0.002), 'inchiostro', smussa=0))
    # asta dell'altezza sul retro della colonna, alzata, con la squadretta aperta in avanti
    yh = yc + 0.042
    zt = 1.86
    p.append(C.box_da('asta_altezza', (-0.014, yh - 0.012, 0.95), (0.014, yh + 0.012, zt), 'alluminio', smussa=0.004, seg=1))
    for k in range(9):
        z = 1.45 + k * 0.045
        p.append(C.box(f'tacca_altezza{k}', (0.016 if k % 2 else 0.024, 0.002, 0.003), (0.0, yh - 0.0125, z), 'inchiostro', smussa=0))
    for z in (1.0, 1.36):
        p.append(C.box_da(f'guida{z}', (-0.024, yc + 0.02, z - 0.02), (0.024, yh + 0.016, z + 0.02), 'plastica_grigia', smussa=0.004, seg=1))
    p.append(C.box_da('squadretta_attacco', (-0.02, yh - 0.02, zt - 0.03), (0.02, yh + 0.016, zt + 0.015), 'plastica_nera', smussa=0.004, seg=1))
    p.append(C.box_da('squadretta', (-0.016, yh - 0.3, zt - 0.008), (0.016, yh - 0.02, zt + 0.006), 'plastica_nera', smussa=0.004, seg=1))
    return C.unisci('E11_Bilancia', p)


# ---------------------------------------------------------------- asta della flebo
def _asta():
    p = []
    zh = 0.09
    for k in range(5):
        ang = math.radians(90 + 72 * k)
        c, s = math.cos(ang), math.sin(ang)
        p.append(C.box((f'razza{k}'), (0.26, 0.034, 0.022), (0.13 * c, 0.13 * s, zh), 'inox', smussa=0.006, seg=1, rot=(0, 0, ang)))
        _ruota(f'ruota{k}', 0.26 * c, 0.26 * s, 0.025, zh - 0.01, p, ang=ang)
    p.append(C.cil('mozzo', 0.035, 0.05, (0, 0, zh + 0.01), 'inox', seg=10))
    # palo in due pezzi, con la ghiera e il pomello per regolare l'altezza
    p.append(C.cil('palo', 0.013, 1.2 - zh, (0, 0, (1.2 + zh) / 2), 'inox', seg=10))
    p.append(C.cil('palo_alto', 0.009, 0.78, (0, 0, 1.2 + 0.39), 'inox', seg=8))
    p.append(C.cil('ghiera', 0.02, 0.045, (0, 0, 1.2), 'plastica_grigia', seg=10))
    p.append(C.cil('pomello', 0.012, 0.04, (0.035, 0, 1.2), 'plastica_nera', asse='X', seg=8))
    # testa a quattro ganci
    zt = 1.98
    for k in range(4):
        ang = math.radians(45 + 90 * k)
        c, s = math.cos(ang), math.sin(ang)
        p.append(C.box(f'braccio{k}', (0.12, 0.012, 0.012), (0.06 * c, 0.06 * s, zt), 'inox', smussa=0, rot=(0, 0, ang)))
        p.append(C.box(f'gancio{k}', (0.012, 0.012, 0.045), (0.12 * c, 0.12 * s, zt + 0.02), 'inox', smussa=0, rot=(0, 0, ang)))
    p.append(C.sfera('testa', 0.016, (0, 0, zt + 0.01), 'inox', seg=8))
    # la sacca appesa al gancio davanti a destra
    ang = math.radians(-45)
    xs, ys = 0.12 * math.cos(ang), 0.12 * math.sin(ang)
    zs = zt - 0.037
    p.append(C.box('sacca_linguetta', (0.035, 0.008, 0.07), (xs * 0.92, ys * 0.92, zt - 0.03), 'e11_sacca', smussa=0.003, seg=1, rot=(0, 0, ang + math.pi / 2)))
    p.append(C.box('sacca', (0.13, 0.03, 0.2), (xs, ys, zs - 0.13), 'e11_sacca', smussa=0.014, seg=2, rot=(0, 0, ang + math.pi / 2)))
    p.append(C.box('sacca_liquido', (0.115, 0.022, 0.13), (xs, ys, zs - 0.16), 'acqua', smussa=0.008, seg=1, rot=(0, 0, ang + math.pi / 2)))
    nx, ny = math.cos(ang - math.pi / 2), math.sin(ang - math.pi / 2)        # davanti della sacca
    p.append(C.box('sacca_etichetta', (0.07, 0.002, 0.06), (xs + nx * 0.0155, ys + ny * 0.0155, zs - 0.12), 'targhetta', smussa=0, rot=(0, 0, ang + math.pi / 2)))
    p.append(C.box('sacca_etichetta_riga', (0.05, 0.002, 0.008), (xs + nx * 0.0165, ys + ny * 0.0165, zs - 0.11), 'rosso_etichetta', smussa=0, rot=(0, 0, ang + math.pi / 2)))
    # raccordo, gocciolatore e tubicino che ricade e si aggancia al palo, con il morsetto a rotella
    zb = zs - 0.23
    p.append(C.cil('raccordo', 0.006, 0.03, (xs, ys, zb - 0.015), 'plastica_bianca', seg=6))
    p.append(C.cil('gocciolatore', 0.012, 0.06, (xs, ys, zb - 0.06), 'e11_sacca', seg=8))
    p.append(C.cil('gocciolatore_goccia', 0.009, 0.02, (xs, ys, zb - 0.08), 'acqua', seg=6))
    p.append(_tubo('tubicino', [(xs, ys, zb - 0.09), (xs + 0.02, ys - 0.03, zb - 0.45), (xs - 0.02, ys - 0.06, 0.9), (0.03, -0.05, 0.75), (0.01, -0.016, 1.05)], 0.004, 'e11_tubicino'))
    p.append(C.box('morsetto', (0.018, 0.016, 0.045), (xs + 0.012, ys - 0.035, zb - 0.38), 'plastica_blu', smussa=0.004, seg=1, rot=(0, 0, ang)))
    p.append(C.box('clip', (0.02, 0.012, 0.03), (0.0, -0.016, 1.05), 'plastica_bianca', smussa=0.004, seg=1))
    return C.unisci('E11_Asta', p)


def costruisci(contorno=True):
    C.collezione('E11 Infermeria, arredi')
    com, cas = _comodino()
    tav = _tavolo()
    bil = _bilancia()
    asta = _asta()
    radici = [com, tav, bil, asta]

    degenza, ambulatorio, letto, sedie = [], [], None, []
    if contorno:
        # dalla degenza: il letto di E1 e due sedie della sala visite (D4)
        import e1_infermeria_letti as E1
        import d4_tavolo_visite as D4
        C.collezione('Anteprima (non si esporta)')
        letto = E1._letto()
        sedie = [D4._sedia(), D4._sedia()]
        degenza = C.plastico(-1.25, -2.85, 3.05, 0.0, muri=('N', 'W'), alto=2.3, zoccolo=1.2) + [letto] + sedie
        degenza += list(letto.children_recursive) + [c for s in sedie for c in s.children_recursive if c not in sedie]
        ambulatorio = C.plastico(-0.9, -1.0, 0.65, 0.0, muri=('N', 'W'), alto=2.3, zoccolo=1.2)
        C.collezione('E11 Infermeria, arredi')

    cas0 = cas.location.y
    panni = {o.name: o for o in com.children if o is not cas}
    asc, cambio = panni['E11_Asciugamano'], panni['E11_Cambio']
    pezzi_com = [com, cas, asc, cambio]

    def mostra(oggetti, si):
        for o in oggetti:
            o.hide_render = not si

    def posa_degenza():
        mostra(ambulatorio + [bil], False)
        com.location = (0.86, -CD / 2 - 0.02, 0)
        cas.location.y = cas0 - 0.18
        asta.location = (-0.72, -0.55, 0)
        asta.rotation_euler.z = math.radians(15)
        tav.location = (2.05, -1.7, 0)
        if contorno:
            s1, s2 = sedie
            letto.location = (0, -1.03, 0)
            letto.rotation_euler.z = math.radians(-90)
            s1.location = (1.85, -2.38, 0)
            s1.rotation_euler.z = math.radians(180 + 8)
            s2.location = (2.3, -1.02, 0)
            s2.rotation_euler.z = math.radians(-6)

    def posa_ambulatorio():
        mostra(degenza + pezzi_com + [asta, tav], False)
        mostra(ambulatorio + [bil], True)
        bil.location = (-0.3, -0.27, 0)

    def posa_aperto():
        # il comodino da vicino: cassetto aperto, asciugamano tolto dalla barra e cambio tirato fuori dal vano,
        # lasciati a terra davanti
        mostra(degenza + ambulatorio + [bil, asta, tav], False)
        mostra(pezzi_com, True)
        com.location = (0, 0, 0)
        cas.location.y = cas0 - 0.26
        asc.location = (-0.42, -0.42, 0.02)
        asc.rotation_euler = (0, math.radians(-90), math.radians(25))
        cambio.location = (0.22, -0.55, 0)
        cambio.rotation_euler.z = math.radians(-20)

    return {
        'nome': NOME, 'radici': radici, 'contorno': degenza + ambulatorio, 'pezzi': {'cassetto': cas, 'asciugamano': asc, 'cambio': cambio},
        'viste': [dict(nome='degenza', azimut=30, quota=22, lente=50, posa=posa_degenza, inquadra=[com, cas, tav, asta] + degenza, margine=0.95, lato=(1300, 1000)),
                  dict(nome='ambulatorio', azimut=28, quota=16, lente=50, posa=posa_ambulatorio, inquadra=[bil] + ambulatorio, margine=0.95, lato=(900, 1100)),
                  dict(nome='aperto', azimut=30, quota=24, lente=50, posa=posa_aperto, inquadra=pezzi_com, margine=0.8, lato=(1000, 1100))],
    }
