# C12 · Postazione dell'agente in mensa: pedana rialzata nell'angolo, con lo sgabello alto, il leggio col registro
# delle presenze e il fischietto appeso. Dalla pianta (Mensa, AGENTE): un quadrato di 0,90 × 0,90 m nell'angolo
# nord-ovest, a 0,40 m dai due muri, da cui l'agente vede tutti e sei i tavoli.
# Pedana alta 0,30 m (0,60 × 0,90 m) con due gradini da 0,10 m sul lato +X, nel quadrato di 0,90 × 0,90 m;
# sgabello alto (sedile a 1,02 m da terra), leggio col piano inclinato a 1,30 m, verso -Y.
#
# Oggetti per il gioco:
#   C12_Pedana    origine a terra al centro del quadrato; l'agente guarda verso -Y, i gradini salgono da +X.
#                 Sgabello, leggio e fischietto (appeso al fianco destro del leggio) fanno parte della mesh.
#   C12_Registro  registro delle presenze aperto, da raccogliere: origine al centro, appoggiato sul piano XY
#                 (0,44 × 0,31 m). Sul leggio sta a (-0,15, -0,27, 1,30) dalla pedana, girato di 180° su Z (si legge
#                 da +Y, dove sta l'agente) e inclinato col piano, che scende di 12° verso +Y.
import math
import bmesh
import bpy
from mathutils import Vector
import comune as C
import c1_tavolo_mensa as C1            # i tavoli dell'anteprima

NOME = 'C12-postazione-agente-mensa'
HP = 0.30                      # piano della pedana
XP = 0.15                      # la pedana va da -0,45 a XP; poi i due gradini fino a +0,45
LEGGIO = (-0.15, -0.27, 1.30)  # centro del piano del leggio (sopra)
INCL = math.radians(-12)       # il piano scende verso l'agente (+Y)

C.colori({
    'c12_pedana': ('#5E7F93', 0.50, 0),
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


def _tubo(nome, punti, r, mat, passi=3):
    """Come C.tubo, ma con meno passi lungo la curva (cordino del fischietto, gancio)."""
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


def _asta(nome, a, b, r, mat, seg=8):
    """Cilindro dritto da a a b (gambe divaricate dello sgabello)."""
    a, b = Vector(a), Vector(b)
    ob = C.cil(nome, r, (b - a).length, tuple((a + b) / 2), mat, seg=seg)
    ob.rotation_euler = (b - a).to_track_quat('Z', 'Y').to_euler()
    return ob


def _sul_leggio(dx, dy, dz):
    """Punto nel riferimento del piano del leggio: dx lungo X, dy giù per la pendenza (verso +Y, cioè verso l'agente),
    dz fuori dal piano."""
    c, s = math.cos(INCL), math.sin(INCL)
    return (LEGGIO[0] + dx, LEGGIO[1] + dy * c - dz * s, LEGGIO[2] + dy * s + dz * c)


# ---------------------------------------------------------------- pedana, sgabello, leggio, fischietto
def _pedana():
    p = []
    # pedana: cassone verniciato, tappeto di gomma sopra, bordo giallo sui lati che danno sulla sala
    p.append(C.box_da('cassone', (-0.45, -0.45, 0), (XP, 0.45, HP - 0.02), 'c12_pedana', smussa=0.012))
    p.append(C.box_da('zoccolo', (-0.43, -0.43, 0), (XP - 0.02, 0.43, 0.04), 'ferro_scuro', smussa=0.006, seg=1))
    p.append(C.box_da('tappeto', (-0.445, -0.445, HP - 0.02), (XP - 0.005, 0.445, HP), 'gomma_nera', smussa=0.008, seg=1))
    p.append(C.box_da('bordo_davanti', (-0.45, -0.455, HP - 0.035), (XP, -0.425, HP + 0.002), 'giallo_sicurezza', smussa=0.004, seg=1))
    p.append(C.box_da('bordo_lato', (XP - 0.03, -0.455, HP - 0.035), (XP + 0.005, 0.45, HP + 0.002), 'giallo_sicurezza', smussa=0.004, seg=1))
    # due gradini sul lato +X, con il naso giallo
    for k, (x0, x1, z) in enumerate(((XP, XP + 0.15, 0.2), (XP + 0.15, 0.45, 0.1))):
        p.append(C.box_da(f'gradino{k}', (x0 - 0.01, -0.32, 0), (x1, 0.32, z - 0.015), 'c12_pedana', smussa=0.01, seg=1))
        p.append(C.box_da(f'pedata{k}', (x0 - 0.01, -0.315, z - 0.015), (x1 - 0.005, 0.315, z), 'gomma_nera', smussa=0.006, seg=1))
        p.append(C.box_da(f'naso{k}', (x1 - 0.03, -0.32, z - 0.03), (x1 + 0.005, 0.32, z + 0.002), 'giallo_sicurezza', smussa=0.004, seg=1))
    # corrimano sul fianco dei gradini (dietro, +Y)
    yc = 0.385
    for k, (x, z0, z1) in enumerate(((XP - 0.04, HP, 1.0), (0.41, 0.0, 0.9))):
        p.append(C.cil(f'colonnina{k}', 0.018, z1 - z0, (x, yc, (z0 + z1) / 2), 'ferro_medio', seg=8))
    p.append(_tubo('corrimano', [(XP - 0.04, yc, 1.0), (0.3, yc, 0.97), (0.41, yc, 0.9)], 0.02, 'ferro_medio', passi=2))
    p.append(C.cil('piastra_colonnina', 0.04, 0.012, (0.41, yc, 0.006), 'ferro_scuro', seg=8))

    # sgabello alto: quattro gambe divaricate, poggiapiedi, sedile imbottito
    xs, ys, zs = -0.17, 0.16, HP + 0.72
    for k in range(4):
        a = math.radians(45 + 90 * k)
        c, s = math.cos(a), math.sin(a)
        p.append(_asta(f'gamba{k}', (xs + 0.2 * c, ys + 0.2 * s, HP), (xs + 0.11 * c, ys + 0.11 * s, zs - 0.05), 0.014, 'ferro_scuro'))
        p.append(C.cil(f'puntale{k}', 0.02, 0.02, (xs + 0.2 * c, ys + 0.2 * s, HP + 0.01), 'gomma_nera', seg=8))
        a2 = math.radians(45 + 90 * (k + 1))
        q0 = (xs + 0.165 * c, ys + 0.165 * s, HP + 0.3)
        q1 = (xs + 0.165 * math.cos(a2), ys + 0.165 * math.sin(a2), HP + 0.3)
        p.append(_asta(f'poggiapiedi{k}', q0, q1, 0.011, 'ferro_medio', seg=6))
    p.append(C.cil('telaio_sedile', 0.13, 0.03, (xs, ys, zs - 0.045), 'ferro_scuro', seg=12))
    p.append(C.cil('sedile', 0.18, 0.07, (xs, ys, zs), 'similpelle', smussa=0.025, seg=16))

    # leggio: piede, colonna, piano inclinato col bordino che tiene il registro
    xl, yl = LEGGIO[0], LEGGIO[1]
    p.append(C.box_da('piede_leggio', (xl - 0.16, yl - 0.13, HP), (xl + 0.16, yl + 0.13, HP + 0.025), 'ferro_scuro', smussa=0.008, seg=1))
    p.append(C.box_da('colonna_leggio', (xl - 0.035, yl - 0.035, HP + 0.02), (xl + 0.035, yl + 0.035, LEGGIO[2] - 0.06), 'ferro_scuro', smussa=0.008, seg=1))
    p.append(C.box('attacco_leggio', (0.16, 0.12, 0.04), (xl, yl, LEGGIO[2] - 0.06), 'ferro_scuro', smussa=0.008, seg=1, rot=(INCL, 0, 0)))
    p.append(C.box('piano_leggio', (0.54, 0.4, 0.03), _sul_leggio(0, 0, -0.015), 'legno_chiaro', smussa=0.01, seg=2, rot=(INCL, 0, 0)))
    p.append(C.box('bordino', (0.54, 0.025, 0.035), _sul_leggio(0, 0.2125, 0.005), 'legno_scuro', smussa=0.008, seg=1, rot=(INCL, 0, 0)))
    # fischietto appeso al gancio sul fianco destro del leggio, col cordino rosso
    xg, yg, zg = _sul_leggio(0.27, 0.05, -0.03)
    xg += 0.012
    p.append(C.box('gancio', (0.03, 0.02, 0.02), (xg, yg, zg), 'ferro_medio', smussa=0.004, seg=1))
    zf = zg - 0.27
    for s in (-1, 1):
        p.append(_tubo(f'cordino{s}', [(xg + 0.015, yg, zg), (xg + 0.02, yg + s * 0.03, zg - 0.13), (xg + 0.02, yg, zf + 0.035)], 0.0045, 'rosso_sicurezza', passi=2))
    p.append(C.toro('anello', 0.012, 0.003, (xg + 0.02, yg, zf + 0.03), 'acciaio_anello', rot=(0, math.pi / 2, 0), seg=10))
    p.append(C.cil('fischietto', 0.03, 0.04, (xg + 0.02, yg, zf - 0.005), 'acciaio_anello', asse='X', smussa=0.007, seg=12))
    p.append(C.box('boccaglio', (0.034, 0.07, 0.022), (xg + 0.02, yg - 0.05, zf + 0.01), 'acciaio_anello', smussa=0.007, seg=1))
    p.append(C.box('feritoia', (0.024, 0.02, 0.008), (xg + 0.02, yg - 0.012, zf + 0.022), 'inchiostro', smussa=0))
    return C.unisci('C12_Pedana', p, (0, 0, 0))


# ---------------------------------------------------------------- registro delle presenze
def _registro():
    p = []
    lx, ly = 0.22, 0.31          # una pagina
    # copertina rigida (due piatti e il dorso) e le due mazzette di pagine
    for s in (-1, 1):
        p.append(C.box(f'piatto{s}', (lx + 0.01, ly + 0.012, 0.006), (s * (lx / 2 + 0.004), 0, 0.003), 'cartella_rossa', smussa=0.002, seg=1, rot=(0, s * math.radians(-2), 0)))
        p.append(C.box(f'pagine{s}', (lx - 0.006, ly - 0.004, 0.016), (s * (lx / 2 + 0.002), 0, 0.012), 'carta', smussa=0.004, seg=1, rot=(0, s * math.radians(-3), 0)))
    p.append(C.cil('dorso', 0.012, ly + 0.01, (0, 0, 0.008), 'cartella_rossa', asse='Y', seg=8))
    pend = math.tan(math.radians(3))
    zp = lambda x: 0.0205 + (abs(x) - (lx / 2 + 0.002)) * pend      # sopra delle pagine: sale verso il bordo esterno
    def segno(nome, x0, y0, x1, y1, mat, rz=0.0):
        """Riga piatta stampata o scritta sulla pagina (un quadrilatero che segue la pendenza della pagina)."""
        bm = bmesh.new()
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        c, s_ = math.cos(rz), math.sin(rz)
        vs = []
        for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1)):
            dx, dy = x - cx, y - cy
            X, Y = cx + dx * c - dy * s_, cy + dx * s_ + dy * c
            vs.append(bm.verts.new((X, Y, zp(X) + 0.0012)))
        bm.faces.new(vs)
        return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)

    # righe della tabella (poche e larghe: ogni segno prende il contorno nero), il margine rosso e le crocette
    for s in (-1, 1):
        xa, xb = (-(lx - 0.012), -0.016) if s < 0 else (0.016, lx - 0.012)
        for k in range(6):
            y = 0.09 - k * 0.04
            p.append(segno(f'riga{s}{k}', xa, y - 0.002, xb, y + 0.002, 'righe_materasso'))
        x = xa + 0.11
        p.append(segno(f'margine{s}', x - 0.002, -0.125, x + 0.002, 0.11, 'rosso_etichetta'))
        for k in range(5):
            if (k + (s > 0)) % 3:
                y = 0.07 - k * 0.04
                xc = x + 0.04 + 0.02 * (k % 2)
                p.append(segno(f'crocetta{s}{k}', xc - 0.012, y - 0.003, xc + 0.012, y + 0.003, 'blu_agenti', rz=math.radians(40)))
    p.append(scritta('intestazione', 'PRESENZE', 0.026, (-lx / 2 - 0.004, 0.13, zp(lx / 2) + 0.002), (0, -math.radians(-3), 0), 'inchiostro'))
    # segnalibro e penna
    p.append(C.box_da('segnalibro', (-0.008, -ly / 2 - 0.07, 0.0), (0.008, -ly / 2 + 0.01, 0.002), 'rosso_sicurezza', smussa=0))
    pen = (0.1, -0.06, zp(0.1) + 0.007)
    p.append(C.cil('penna', 0.0065, 0.15, pen, 'plastica_blu', asse='X', seg=8))
    p[-1].rotation_euler = (0, math.pi / 2, math.radians(28))
    p.append(C.cil('cappuccio', 0.0075, 0.045, (pen[0] + 0.058 * math.cos(math.radians(28)), pen[1] + 0.058 * math.sin(math.radians(28)), pen[2]), 'plastica_bianca', seg=8))
    p[-1].rotation_euler = (0, math.pi / 2, math.radians(28))
    registro = C.unisci('C12_Registro', p, (0, 0, -0.004))     # i piatti inclinati scendono di 4 mm sotto lo zero
    registro.location = (0, 0, 0)
    return registro


def costruisci(contorno=True):
    C.collezione('C12 Postazione agente mensa')
    pedana = _pedana()
    registro = _registro()
    radici = [pedana, registro]

    cont = []
    if contorno:
        # angolo nord-ovest della mensa (X = x, Y = 12 - y della pianta) con i due tavoli più vicini
        cont = C.plastico(0, -6.45, 4.4, 0, muri=('N', 'W'), alto=2.4)
        tav = C1.costruisci(contorno=False)['radici'][0]
        C.collezione('Anteprima (non si esporta)')
        tav2 = tav.copy()
        C._coll.objects.link(tav2)
        tav.location, tav2.location = (3.2, -3.0, 0), (3.2, -5.4, 0)
        cont += [tav, tav2]
        C.collezione('C12 Postazione agente mensa')

    def posa():
        pedana.location = (0.85, -0.85, 0)
        pedana.rotation_euler.z = math.radians(30)          # guarda verso il centro della sala
        registro.parent = pedana
        registro.matrix_parent_inverse.identity()
        registro.location = _sul_leggio(0, -0.01, -0.003)
        registro.rotation_euler = (-INCL, 0, math.pi)     # girato verso l'agente (intestazione in alto, segnalibro sul bordino)

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=48, quota=30, lente=60, posa=posa, inquadra=radici + cont, margine=0.95, lato=(1200, 1100)),
                  dict(nome='pedana', azimut=62, quota=30, lente=50, posa=posa, inquadra=radici, margine=0.85, lato=(1000, 1100))],
    }
