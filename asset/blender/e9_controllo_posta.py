# E9 · Controllo della posta: il tavolo dove gli agenti aprono lettere e pacchi prima della consegna, e il mobile
# con il registratore delle telefonate (ogni chiamata dei quattro telefoni a parete è registrata).
# Dalla pianta: tavolo 2,20 × 0,90 m con due sedie ai lati lunghi; registratore 1,20 × 0,45 m.
#
# Oggetti per il gioco:
#   E9_Tavolo         origine a terra al centro dell'ingombro, lungo X; sopra: lettere aperte e buste tagliate,
#                     la pila della posta da aprire, il taglierino, il timbro con il tampone, la vaschetta
#                     "CONTROLLATO". Si siede dai due lati lunghi (±Y).
#     E9_Pacco        figlio del tavolo: il pacco aperto, da frugare (vestiti e una scatola di biscotti);
#                     origine al centro del fondo, sul piano del tavolo. I lembi sono fissi, già aperti.
#       E9_Maglione, E9_Maglietta, E9_Pantaloni  figli del pacco: i vestiti piegati dentro (il maglione sul fondo,
#                     maglietta e pantaloni sopra); origine al centro della faccia di sotto. Si prendono.
#       E9_MagliettaVerde  figlio del pacco: la maglietta tirata fuori e lasciata sul lembo davanti (inclinata);
#                     origine al centro della faccia di sotto. Si prende.
#       E9_Latta      figlio del pacco: la latta dei biscotti aperta, appoggiata sui pantaloni; origine al centro del
#                     fondo. Si prende.
#     E9_CoperchioLatta  figlio del tavolo: il coperchio della latta, lasciato sul tavolo; origine al centro della
#                     faccia di sotto. Si prende e si rimette sulla latta (sta 0,09 m sopra il suo fondo).
#   E9_Lettera        lettera aperta sulla sua busta tagliata, da raccogliere: origine al centro, distesa sul
#                     piano XY (nell'anteprima sta sul tavolo).
#   E9_Registratore   origine a terra al centro, davanti verso -Y, retro contro il muro: mobile d'acciaio con
#                     sopra il registratore a quattro linee (display e lucina REC per ogni telefono), le cuffie
#                     appese, il registro delle chiamate. Il mobile è vuoto, a pannelli, con un ripiano (dentro
#                     raccoglitori, nastri e il gruppo di continuità). Le quattro unità del registratore sono fisse.
#     E9_Anta_1       figlia del registratore: l'anta sinistra; perno sull'asse delle cerniere, spigolo davanti a
#                     sinistra (x = -0,575, y = -0,22); si apre ruotando su Z da 0 a -105°
#     E9_Anta_2       figlia del registratore: l'anta destra, con la serratura; perno sullo spigolo davanti a destra
#                     (x = +0,575, y = -0,22); si apre ruotando su Z da 0 a +105°
import math
import bpy
from mathutils import Matrix, Vector
import comune as C

NOME = 'E9-controllo-posta'
TL, TP, TH = 2.20, 0.90, 0.75          # tavolo
RW, RP, RH = 1.20, 0.45, 0.80          # mobile del registratore

C.colori({
    'e9_laminato': ('#8FA3AE', 0.55, 0),       # piano del tavolo, grigio azzurro
    'e9_nastro':   ('#9C6A35', 0.45, 0),       # nastro adesivo marrone del pacco
    'e9_latta':    ('#2C5AA0', 0.30, 0),       # scatola di latta dei biscotti
    'e9_penna':    ('#3B62B5', 0.50, 0),       # inchiostro blu della scrittura a mano
    'e9_timbro':   ('#C0302A', 0.60, 0),       # inchiostro rosso del timbro
    'e9_registro': ('#2F5E4A', 0.70, 0),       # tela verde scuro del registro delle chiamate
})


# ---------------------------------------------------------------- attrezzi di questo file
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
    """Come C.tubo, ma con meno passi lungo la curva: per cavi e archetti (un terzo dei triangoli)."""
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


def sposta(pezzi, x, y, z=0.0, rz=0.0):
    """Ruota su Z (attorno all'origine) e sposta un gruppo di pezzi costruiti attorno all'origine."""
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(rz, 4, 'Z')
    for o in pezzi:
        o.matrix_basis = M @ o.matrix_basis
    return pezzi


def _busta(nome, w, h, mat='carta', francobollo='rosso_etichetta', tagliata=False):
    """Busta distesa (lato lungo su X), centrata nell'origine, con il francobollo e l'indirizzo."""
    q = [C.box(nome, (w, h, 0.003), (0, 0, 0.0015), mat, smussa=0.0012, seg=1)]
    # francobollo e indirizzo sporgono 1,9 mm dalla carta: con meno di 1,2 mm i colori si contendono i pixel
    q.append(C.box(nome + '_bollo', (0.022, 0.026, 0.002), (w / 2 - 0.022, h / 2 - 0.024, 0.0039), francobollo, smussa=0))
    for k, l in enumerate((0.09, 0.07, 0.08)):
        q.append(C.box(f'{nome}_riga{k}', (l, 0.005, 0.002), (0.01 + l / 2 - 0.03, -0.005 - k * 0.014, 0.0039), 'inchiostro', smussa=0))
    if tagliata:
        # la striscia tagliata via dall'orlo alto, lasciata accanto
        q.append(C.box(nome + '_striscia', (w * 0.9, 0.008, 0.002), (0.01, h / 2 + 0.018, 0.001), mat, smussa=0, rot=(0, 0, 0.12)))
    return q


def _foglio(nome, w=0.21, h=0.297, righe=8, mat='carta'):
    """Foglio scritto a mano, disteso e centrato nell'origine (lato lungo su Y)."""
    q = [C.box(nome, (w, h, 0.002), (0, 0, 0.001), mat, smussa=0.0008, seg=1)]
    for k in range(righe):
        l = (0.15, 0.16, 0.14, 0.165, 0.12, 0.16, 0.15, 0.09)[k % 8]
        # le righe scritte sporgono 1,9 mm dal foglio (vedi _busta)
        q.append(C.box(f'{nome}_riga{k}', (l, 0.0045, 0.002), (-w / 2 + 0.025 + l / 2, h / 2 - 0.05 - k * (h - 0.08) / righe, 0.0029), 'e9_penna', smussa=0))
    return q


# ---------------------------------------------------------------- tavolo e cose sopra
def _tavolo():
    p = []
    a, b = TL / 2, TP / 2
    p.append(C.box_da('piano', (-a, -b, TH - 0.03), (a, b, TH), 'e9_laminato', smussa=0.01, seg=2))
    p.append(C.box_da('bordo', (-a - 0.004, -b - 0.004, TH - 0.026), (a + 0.004, b + 0.004, TH - 0.008), 'plastica_grigia', smussa=0.006, seg=1))
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (a - 0.06), sy * (b - 0.06)
            p.append(C.box_da(f'gamba{sx}{sy}', (x - 0.02, y - 0.02, 0.015), (x + 0.02, y + 0.02, TH - 0.03), 'ferro_medio', smussa=0.007, seg=1))
            p.append(C.box_da(f'piedino{sx}{sy}', (x - 0.023, y - 0.023, 0), (x + 0.023, y + 0.023, 0.016), 'gomma_nera', smussa=0.004, seg=1))
    for sy in (-1, 1):
        p.append(C.box_da(f'fascia{sy}', (-a + 0.08, sy * (b - 0.06) - 0.01, TH - 0.1), (a - 0.08, sy * (b - 0.06) + 0.01, TH - 0.03), 'ferro_medio', smussa=0.005, seg=1))
    for sx in (-1, 1):
        p.append(C.box_da(f'fascia_testa{sx}', (sx * (a - 0.06) - 0.01, -b + 0.08, TH - 0.1), (sx * (a - 0.06) + 0.01, b - 0.08, TH - 0.03), 'ferro_medio', smussa=0.005, seg=1))

    z = TH
    # a sinistra: la posta da aprire, una pila di buste di tutti i tipi con l'elastico
    pila = [('carta', 0.0), ('cartella_gialla', 0.25), ('bianco_smalto', -0.18), ('cartella_azzurra', 0.1), ('carta', -0.06), ('bianco_smalto', 0.2)]
    for k, (mat, r) in enumerate(pila):
        w, h = (0.24, 0.16) if mat == 'cartella_gialla' else (0.22, 0.11)
        g = _busta(f'pila{k}', w, h, mat)
        p += sposta(g, -0.82 + 0.01 * (k % 3), 0.12 - 0.012 * k, z + k * 0.0045, r)
    # l'elastico entra 2 mm nel piano: con 1 mm il suo fondo stava troppo vicino a quello della prima busta
    p.append(C.box('elastico', (0.008, 0.13, 0.031), (-0.84, 0.08, z + 0.0135), 'plastica_rossa', smussa=0.003, seg=1, rot=(0, 0, 0.05)))
    # in mezzo: lettere aperte e buste tagliate (la lettera da raccogliere si mette davanti, nell'anteprima)
    p += sposta(_foglio('foglio1'), 0.08, 0.14, z, -0.35)
    p += sposta(_busta('aperta1', 0.22, 0.11, 'carta', tagliata=True), 0.4, 0.29, z, 0.1)
    p += sposta(_foglio('foglio2', righe=6), 0.5, 0.0, z, 0.3)
    p += sposta(_busta('aperta2', 0.22, 0.11, 'bianco_smalto', 'plastica_blu', tagliata=True), 0.52, -0.33, z, -0.15)
    # il coperchio della latta dei biscotti, tolto e lasciato sul tavolo (oggetto a parte: si rimette sulla latta).
    # L'orlo comincia 1,5 mm più su del coperchio: con i due fondi sullo stesso piano (e poi a 1 mm) i colori si
    # contendevano i pixel
    coperchio = C.unisci('E9_CoperchioLatta', [C.cil('coperchio_latta', 0.09, 0.016, (-0.24, -0.33, z + 0.008), 'e9_latta', seg=16),
                                                C.cil('coperchio_orlo', 0.092, 0.0045, (-0.24, -0.33, z + 0.00375), 'ottone', seg=16)], (-0.24, -0.33, z))
    # il taglierino giallo con la lama fuori
    t = []
    t.append(C.box('taglierino', (0.15, 0.03, 0.02), (0, 0, 0.01), 'plastica_gialla', smussa=0.008, seg=2))
    t.append(C.box('taglierino_guida', (0.11, 0.012, 0.006), (-0.01, 0, 0.021), 'ferro_scuro', smussa=0.002, seg=1))
    t.append(C.box('taglierino_cursore', (0.024, 0.02, 0.012), (0.02, 0, 0.024), 'ferro_scuro', smussa=0.004, seg=1))
    t.append(C.box('lama', (0.045, 0.016, 0.002), (0.09, 0.0, 0.01), 'acciaio_anello', smussa=0))
    t.append(C.box('lama_punta', (0.02, 0.016, 0.002), (0.112, 0.004, 0.01), 'acciaio_anello', smussa=0, rot=(0, 0, 0.6)))
    p += sposta(t, -0.66, -0.34, z, 0.35)
    # timbro e tampone aperto
    m = []
    m.append(C.box('timbro_base', (0.07, 0.045, 0.012), (0, 0, 0.006), 'e9_timbro', smussa=0.002, seg=1))
    m.append(C.box('timbro_legno', (0.07, 0.045, 0.022), (0, 0, 0.023), 'legno_scuro', smussa=0.005, seg=1))
    m.append(C.tornio('timbro_manico', [(0.012, 0.03), (0.012, 0.06), (0.024, 0.075), (0.022, 0.095), (0.0, 0.102)], (0, 0, 0), 'legno_chiaro', seg=10))
    p += sposta(m, 0.92, -0.1, z)
    s = []
    s.append(C.box('tampone', (0.13, 0.085, 0.014), (0, 0, 0.007), 'ferro_medio', smussa=0.004, seg=1))
    s.append(C.box('tampone_inchiostro', (0.11, 0.068, 0.004), (0, 0, 0.0145), 'e9_timbro', smussa=0.001, seg=1))
    s.append(C.box('tampone_coperchio', (0.13, 0.085, 0.006), (0, 0.05, 0.056), 'ferro_medio', smussa=0.003, seg=1, rot=(math.radians(-100), 0, 0)))
    p += sposta(s, 0.8, -0.3, z, -0.2)
    # la vaschetta "CONTROLLATO", con dentro le lettere già viste
    v = []
    vw, vp, vh, sp = 0.27, 0.36, 0.07, 0.006
    v.append(C.box_da('vasca_fondo', (-vw / 2, -vp / 2, 0), (vw / 2, vp / 2, sp), 'plastica_verde', smussa=0.003, seg=1))
    for sx in (-1, 1):
        v.append(C.box_da(f'vasca_fianco{sx}', (sx * vw / 2 - sp * (sx > 0), -vp / 2, 0), (sx * vw / 2 + sp * (sx < 0), vp / 2, vh), 'plastica_verde', smussa=0.003, seg=1))
    v.append(C.box_da('vasca_retro', (-vw / 2, vp / 2 - sp, 0), (vw / 2, vp / 2, vh), 'plastica_verde', smussa=0.003, seg=1))
    v.append(C.box_da('vasca_davanti', (-vw / 2, -vp / 2, 0), (vw / 2, -vp / 2 + sp, vh * 0.6), 'plastica_verde', smussa=0.003, seg=1))
    v.append(C.box_da('vasca_targa', (-0.11, -vp / 2 - 0.002, 0.008), (0.11, -vp / 2 + 0.001, 0.036), 'targhetta', smussa=0, seg=1))
    v.append(scritta('vasca_scritta', 'CONTROLLATO', 0.019, (0, -vp / 2 - 0.0035, 0.022), (math.pi / 2, 0, 0), 'inchiostro'))
    for k, mat in enumerate(('carta', 'bianco_smalto', 'cartella_azzurra', 'carta')):
        v.append(C.box(f'vasca_lettera{k}', (0.22, 0.3, 0.003), (0.004 * k, 0.006 * k, sp + 0.002 + k * 0.004), mat, smussa=0.001, seg=1, rot=(0, 0, 0.04 * (k - 1.5))))
    p += sposta(v, 0.86, 0.2, z, 0.0)
    tavolo = C.unisci('E9_Tavolo', p)
    C.figlio(coperchio, tavolo)
    pacco = _pacco()
    pacco.location = (-0.38, 0.08, TH)
    pacco.rotation_euler.z = math.radians(-6)
    C.figlio(pacco, tavolo)
    return tavolo, pacco


PL, PW, PH = 0.42, 0.32, 0.18           # pacco


def _pacco():
    """Pacco di cartone aperto, con i lembi rovesciati, il nastro tagliato, vestiti e biscotti dentro."""
    p = []
    t = 0.006
    a, b = PL / 2, PW / 2
    p.append(C.box_da('fondo', (-a, -b, 0), (a, b, t), 'cartone', smussa=0.002, seg=1))
    for sy in (-1, 1):
        p.append(C.box_da(f'parete_y{sy}', (-a, sy * b - t * (sy > 0), 0), (a, sy * b + t * (sy < 0), PH), 'cartone', smussa=0.002, seg=1))
    for sx in (-1, 1):
        p.append(C.box_da(f'parete_x{sx}', (sx * a - t * (sx > 0), -b + t, 0), (sx * a + t * (sx < 0), b - t, PH), 'cartone', smussa=0.002, seg=1))
    # lembi aperti: quelli lunghi rovesciati in fuori, quelli corti dritti e un po' aperti
    for sy, ang in ((-1, 115), (1, 100)):
        al = math.radians(ang)
        d = (0, sy * math.sin(al), math.cos(al))
        cer = (0, sy * (b - t / 2), PH)
        c = (0, cer[1] + d[1] * b / 2, PH + d[2] * b / 2)
        rx = math.pi / 2 - al if sy > 0 else math.pi / 2 + al
        p.append(C.box(f'lembo_y{sy}', (PL - 0.004, b, t), c, 'cartone', smussa=0.002, seg=1, rot=(rx, 0, 0)))
        # il nastro tagliato a metà, sull'orlo libero del lembo
        cn = (0, cer[1] + d[1] * (b - 0.022), PH + d[2] * (b - 0.022))
        p.append(C.box(f'nastro_y{sy}', (PL * 0.86, 0.044, t + 0.002), cn, 'e9_nastro', smussa=0, rot=(rx, 0, 0)))
    for sx, ang in ((-1, 35), (1, 50)):
        al = math.radians(ang)
        d = (sx * math.sin(al), 0, math.cos(al))
        lw = 0.14
        c = (sx * (a - t / 2) + d[0] * lw / 2, 0, PH + d[2] * lw / 2)
        ry = al - math.pi / 2 if sx > 0 else -(math.pi / 2 + al)
        p.append(C.box(f'lembo_x{sx}', (lw, PW - 0.02, t), c, 'cartone', smussa=0.002, seg=1, rot=(0, ry, 0)))
        # il nastro che scende sulla parete corta, tagliato in cima
        p.append(C.box(f'nastro_x{sx}', (0.002, 0.044, 0.07), (sx * (a + 0.001), 0, PH - 0.035), 'e9_nastro', smussa=0))
    # etichetta con l'indirizzo sulla parete davanti
    p.append(C.box('etichetta', (0.15, 0.002, 0.09), (-0.08, -b - 0.001, PH * 0.45), 'carta', smussa=0, seg=1))
    for k, l in enumerate((0.11, 0.09, 0.1)):
        p.append(C.box(f'etichetta_riga{k}', (l, 0.002, 0.007), (-0.08 - 0.065 + l / 2 + 0.01, -b - 0.0025, PH * 0.45 + 0.022 - k * 0.022), 'inchiostro', smussa=0))
    # dentro: un maglione piegato sul fondo, una maglietta e i pantaloni piegati sopra, la latta dei biscotti
    # (ogni vestito e la latta sono oggetti a parte, figli del pacco: si tirano fuori)
    figli = []
    figli.append(C.unisci('E9_Maglione', [C.box('maglione', (PL - 0.03, PW - 0.03, 0.08), (0, 0.0, t + 0.04), 'stoffa_rossa', smussa=0.025, seg=2)], (0, 0, t)))
    figli.append(C.unisci('E9_Maglietta', [C.box('maglietta', (0.19, 0.22, 0.035), (-0.095, 0.01, t + 0.08 + 0.0175), 'stoffa_grigia', smussa=0.012, seg=2, rot=(0, 0, 0.12))], (-0.095, 0.01, t + 0.08)))
    figli.append(C.unisci('E9_Pantaloni', [C.box('pantaloni', (0.19, 0.25, 0.04), (0.1, 0.0, t + 0.08 + 0.02), 'stoffa_blu', smussa=0.014, seg=2, rot=(0, 0, -0.06))], (0.1, 0.0, t + 0.08)))
    # una maglietta verde tirata fuori e lasciata sul lembo davanti
    al = math.radians(115)
    rx = math.pi / 2 + al
    ny, nz = -math.sin(al - math.pi / 2), math.cos(al - math.pi / 2)       # normale di sopra del lembo
    cy, cz = -(b - t / 2) - math.sin(al) * 0.075, PH + math.cos(al) * 0.075
    m = [C.box('fuori', (0.19, 0.15, 0.014), (0, 0.025, 0), 'stoffa_verde', smussa=0.006, seg=1)]
    for sx in (-1, 1):
        m.append(C.box(f'fuori_manica{sx}', (0.075, 0.06, 0.012), (sx * 0.11, -0.03, 0), 'stoffa_verde', smussa=0.005, seg=1, rot=(0, 0, sx * 0.45)))
    m.append(C.box('fuori_collo', (0.06, 0.014, 0.016), (0, -0.047, 0), 'stoffa_grigia', smussa=0.005, seg=1))
    M = Matrix.Translation((-0.07, cy + ny * 0.01, cz + nz * 0.01)) @ Matrix.Rotation(rx, 4, 'X')
    for o in m:
        o.matrix_basis = M @ o.matrix_basis
    figli.append(C.unisci('E9_MagliettaVerde', m, tuple(M @ Vector((0, 0, -0.007)))))
    # la latta dei biscotti, aperta, con i biscotti in vista
    xl, yl = 0.1, 0.0
    zl = t + 0.12
    # la latta finisce 3 mm sotto la cima del bordo, che la copre (a filo, le due cime si contendevano i pixel)
    q = [C.cil('latta', 0.085, 0.087, (xl, yl, zl + 0.0435), 'e9_latta', seg=16)]
    q.append(C.cil('latta_bordo', 0.087, 0.012, (xl, yl, zl + 0.084), 'ottone', seg=16))
    q.append(C.cil('latta_carta', 0.078, 0.004, (xl, yl, zl + 0.091), 'carta', seg=16))
    for k in range(5):
        an = 2 * math.pi * k / 5 + 0.3
        rr = 0.045 if k else 0.0
        q.append(C.cil(f'biscotto{k}', 0.026, 0.012, (xl + rr * math.cos(an), yl + rr * math.sin(an), zl + 0.093 + 0.006), 'pane', seg=12))
    figli.append(C.unisci('E9_Latta', q, (xl, yl, zl)))
    pacco = C.unisci('E9_Pacco', p, (0, 0, 0))
    for o in figli:
        C.figlio(o, pacco)
    return pacco


# ---------------------------------------------------------------- lettera da raccogliere
def _lettera():
    p = []
    # busta tagliata sotto, girata di traverso
    p += sposta(_busta('busta', 0.23, 0.12, 'carta', 'plastica_blu', tagliata=False), 0.035, -0.12, -0.003, 0.32)
    # foglio piegato in tre e riaperto: i pannelli di testa e di piede un po' rialzati
    w, h = 0.21, 0.297
    hp = h / 3
    # pannello: (spostamento dal suo centro alla piega, piega, angolo)
    for k, (y0, piega, ang) in enumerate(((0.0, 0.0, 0.0), (hp / 2, hp / 2, 0.16), (-hp / 2, -hp / 2, -0.16))):
        q = [C.box(f'pannello{k}', (w, hp, 0.002), (0, 0, 0.001), 'carta', smussa=0.0008, seg=1)]
        n = 3
        for r in range(n):
            l = (0.16, 0.14, 0.15, 0.12)[(r + k) % 4]
            if k == 2 and r == n - 1:
                l = 0.06          # la firma
            q.append(C.box(f'riga{k}{r}', (l, 0.005, 0.001), (-w / 2 + 0.025 + l / 2 + (0.09 if k == 2 and r == n - 1 else 0), hp / 2 - 0.022 - r * 0.028, 0.0024), 'e9_penna', smussa=0))
        if k == 1:
            # il timbro rosso del controllo, in alto a destra
            q.append(C.box('timbro_o1', (0.06, 0.004, 0.001), (0.055, 0.016, 0.0024), 'e9_timbro', smussa=0))
            q.append(C.box('timbro_o2', (0.06, 0.004, 0.001), (0.055, -0.012, 0.0024), 'e9_timbro', smussa=0))
            q.append(C.box('timbro_v1', (0.004, 0.028, 0.001), (0.025 + 0.002, 0.002, 0.0024), 'e9_timbro', smussa=0))
            q.append(C.box('timbro_v2', (0.004, 0.028, 0.001), (0.085 - 0.002, 0.002, 0.0024), 'e9_timbro', smussa=0))
            q.append(C.box('timbro_dentro', (0.045, 0.006, 0.001), (0.055, 0.002, 0.0024), 'e9_timbro', smussa=0))
        # il pannello gira attorno alla sua piega
        for o in q:
            o.location.y += y0
        M = Matrix.Translation((0, piega, 0)) @ Matrix.Rotation(ang, 4, 'X')
        for o in q:
            o.matrix_basis = M @ o.matrix_basis
        p += q
    for o in p:
        o.matrix_basis = Matrix.Rotation(-0.12, 4, 'Z') @ o.matrix_basis
    bpy.context.view_layer.update()
    pts = C._punti(p)
    lo = [min(v[i] for v in pts) for i in range(3)]
    hi = [max(v[i] for v in pts) for i in range(3)]
    centro = tuple((u + v) / 2 for u, v in zip(lo, hi))
    ob = C.unisci('E9_Lettera', p, centro)
    ob.location = (0, 0, 0)
    return ob, centro[2] - lo[2]


# ---------------------------------------------------------------- registratore delle telefonate
def _registratore():
    p = []
    a, b = RW / 2, RP / 2
    # mobile d'acciaio a due ante, con le feritoie di aerazione: vuoto, a pannelli, con un ripiano a metà
    t = 0.02
    for s in (-1, 1):
        p.append(C.box_da(f'fianco{s}', (s * a - t * (s > 0), -b + 0.02, 0.07), (s * a + t * (s < 0), b, RH - 0.03), 'grigio_armadio', smussa=0.012, seg=2))
    p.append(C.box_da('schiena', (-a + t, b - t, 0.07), (a - t, b, RH - 0.03), 'grigio_armadio', smussa=0.004, seg=1))
    p.append(C.box_da('fondo', (-a + t, -b + 0.02, 0.07), (a - t, b - t, 0.1), 'grigio_armadio', smussa=0.004, seg=1))
    p.append(C.box_da('cielo', (-a + t, -b + 0.02, RH - 0.06), (a - t, b - t, RH - 0.03), 'grigio_armadio', smussa=0.004, seg=1))
    p.append(C.box_da('ripiano', (-a + t, -b + 0.04, 0.42), (a - t, b - t, 0.435), 'grigio_armadio', smussa=0.003, seg=1))
    p.append(C.box_da('zoccolo', (-a + 0.03, -b + 0.05, 0), (a - 0.03, b - 0.03, 0.075), 'ferro_scuro', smussa=0.006, seg=1))
    p.append(C.box_da('piano', (-a - 0.01, -b, RH - 0.03), (a + 0.01, b + 0.005, RH), 'ferro_medio', smussa=0.01, seg=2))
    # dentro: in basso i raccoglitori dei tabulati delle chiamate, sul ripiano le scatole dei nastri e il gruppo
    # di continuità del registratore
    for k, col in enumerate(('cartella_azzurra', 'cartella_rossa', 'cartella_azzurra', 'cartella_gialla', 'cartella_azzurra')):
        p.append(C.box_da(f'raccoglitore{k}', (-a + 0.05 + k * 0.075, -0.12, 0.1), (-a + 0.115 + k * 0.075, 0.17, 0.4), col, smussa=0.006, seg=1))
        p.append(C.box_da(f'raccoglitore_etichetta{k}', (-a + 0.06 + k * 0.075, -0.124, 0.28), (-a + 0.105 + k * 0.075, -0.12, 0.36), 'targhetta', smussa=0))
    for k in range(6):
        p.append(C.box_da(f'nastri{k}', (-0.5 + k * 0.07, -0.1, 0.435), (-0.44 + k * 0.07, 0.12, 0.6), 'plastica_nera', smussa=0.004, seg=1))
        p.append(C.box_da(f'nastri_etichetta{k}', (-0.49 + k * 0.07, -0.104, 0.5), (-0.45 + k * 0.07, -0.1, 0.56), 'targhetta', smussa=0))
    p.append(C.box_da('ups', (0.2, -0.12, 0.435), (0.5, 0.15, 0.64), 'plastica_nera', smussa=0.012, seg=2))
    p.append(C.box_da('ups_spia', (0.42, -0.124, 0.58), (0.46, -0.12, 0.6), 'led_verde', smussa=0))

    # il registratore: armadietto rack con quattro cassetti, uno per linea
    z0 = RH
    xr, kw, kp, kh = 0.16, 0.6, 0.38, 0.48
    yr = 0.01
    p.append(C.box_da('rack', (xr - kw / 2, yr - kp / 2, z0), (xr + kw / 2, yr + kp / 2, z0 + kh), 'ferro_scuro', smussa=0.012, seg=2))
    hu = (kh - 0.06) / 4
    for i in range(4):
        zc = z0 + kh - 0.035 - hu * (i + 0.5)
        yf = yr - kp / 2
        p.append(C.box_da(f'unita{i}', (xr - kw / 2 + 0.02, yf - 0.012, zc - hu / 2 + 0.006), (xr + kw / 2 - 0.02, yf + 0.002, zc + hu / 2 - 0.006), 'ferro_medio', smussa=0.004, seg=1))
        # numero della linea, display con la durata, lucina REC
        p.append(C.box_da(f'numero_fondo{i}', (xr - kw / 2 + 0.035, yf - 0.016, zc - 0.034), (xr - kw / 2 + 0.085, yf - 0.012, zc + 0.034), 'targhetta', smussa=0))
        p.append(scritta(f'numero{i}', str(i + 1), 0.055, (xr - kw / 2 + 0.06, yf - 0.0175, zc - 0.002), (math.pi / 2, 0, 0), 'inchiostro'))
        p.append(C.box_da(f'display{i}', (xr - 0.13, yf - 0.016, zc - 0.022), (xr + 0.04, yf - 0.012, zc + 0.026), 'schermo_verde', smussa=0))
        p.append(C.box(f'display_cifre{i}', (0.12, 0.002, 0.016), (xr - 0.045, yf - 0.0168, zc + 0.002), 'e9_registro', smussa=0))
        p.append(C.cil(f'rec{i}', 0.011, 0.01, (xr + 0.08, yf - 0.016, zc + 0.012), 'led_rosso', asse='Y', seg=8))
        p.append(scritta(f'rec_scritta{i}', 'REC', 0.02, (xr + 0.08, yf - 0.0135, zc - 0.022), (math.pi / 2, 0, 0), 'rosso_etichetta'))
        for j, x in enumerate((xr + 0.15, xr + 0.215)):
            p.append(C.cil(f'manopola{i}{j}', 0.017, 0.018, (x, yf - 0.021, zc), 'plastica_nera', asse='Y', seg=10))
    # i quattro cavi delle linee che escono dal retro e vanno alla scatola sul muro
    for i in range(4):
        x = xr - 0.09 + i * 0.06
        p.append(_tubo(f'cavo{i}', [(x, yr + kp / 2 - 0.02, z0 + 0.3), (x, b + 0.0, z0 + 0.36 + 0.02 * i), (xr - 0.03 + i * 0.02, b - 0.015, z0 + 0.62)], 0.007, 'plastica_grigia', passi=2))
    p.append(C.box_da('scatola_muro', (xr - 0.08, b - 0.03, z0 + 0.6), (xr + 0.08, b + 0.005, z0 + 0.72), 'plastica_bianca', smussa=0.008, seg=1))

    # cuffie appese a un gancio sul fianco destro del rack
    xg = xr + kw / 2
    zg = z0 + kh - 0.06
    p.append(C.box_da('gancio', (xg - 0.005, -0.05, zg - 0.012), (xg + 0.05, -0.03, zg + 0.008), 'acciaio_anello', smussa=0.004, seg=1))
    p.append(C.box_da('gancio_punta', (xg + 0.04, -0.05, zg - 0.012), (xg + 0.05, -0.03, zg + 0.03), 'acciaio_anello', smussa=0.004, seg=1))
    xc = xg + 0.03
    arco = [(xc, -0.04 + 0.085 * math.sin(t), zg - 0.085 * (1 - math.cos(t))) for t in (-1.45, -0.75, 0.0, 0.75, 1.45)]
    p.append(_tubo('archetto', arco, 0.011, 'plastica_nera', passi=2))
    for s in (-1, 1):
        yc = -0.04 + s * 0.085
        zc = zg - 0.085 - 0.02
        p.append(C.cil(f'padiglione{s}', 0.042, 0.03, (xc, yc + s * 0.012, zc), 'plastica_nera', asse='Y', smussa=0.01, seg=12))
        p.append(C.cil(f'cuscinetto{s}', 0.036, 0.016, (xc, yc - s * 0.008, zc), 'plastica_grigia', asse='Y', seg=12))
    p.append(_tubo('cavo_cuffie', [(xc, -0.04 + 0.1, zg - 0.13), (xc + 0.01, 0.07, zg - 0.3), (xg - 0.002, 0.05, z0 + 0.12)], 0.005, 'plastica_nera', passi=2))

    # il registro delle chiamate aperto, a sinistra, con la penna
    xl, yl = -0.37, -0.03
    reg = []
    reg.append(C.box('reg_copertina', (0.4, 0.29, 0.006), (0, 0, 0.003), 'e9_registro', smussa=0.002, seg=1))
    for s in (-1, 1):
        reg.append(C.box(f'reg_pagine{s}', (0.186, 0.27, 0.014), (s * 0.097, 0, 0.012), 'carta', smussa=0.003, seg=1, rot=(0, s * math.radians(-2.5), 0)))
        for r in range(5):
            reg.append(C.box(f'reg_riga{s}{r}', (0.15, 0.004, 0.001), (s * 0.097, 0.09 - r * 0.042, 0.0198), 'e9_penna', smussa=0, rot=(0, s * math.radians(-2.5), 0)))
        reg.append(C.box(f'reg_colonna{s}', (0.003, 0.23, 0.001), (s * 0.097 - 0.04, 0.0, 0.0198), 'e9_timbro', smussa=0, rot=(0, s * math.radians(-2.5), 0)))
    reg.append(C.cil('reg_penna', 0.0055, 0.15, (0.08, -0.02, 0.026), 'plastica_blu', asse='X', seg=8))
    reg[-1].rotation_euler = (0, math.pi / 2, 0.5)
    reg.append(C.cil('reg_penna_tappo', 0.0065, 0.035, (0.08 + 0.06 * math.cos(0.5), -0.02 + 0.06 * math.sin(0.5), 0.026), 'inchiostro', seg=8))
    reg[-1].rotation_euler = (0, math.pi / 2, 0.5)
    p += sposta(reg, xl, yl, RH, 0.08)
    mobile = C.unisci('E9_Registratore', p)

    # le due ante, con le cerniere sugli spigoli esterni: la sinistra si apre ruotando su Z verso -Y (angolo negativo),
    # la destra (con la serratura) dall'altra parte (angolo positivo)
    ante = []
    for s in (-1, 1):
        x0, x1 = (-a + 0.025, -0.008) if s < 0 else (0.008, a - 0.025)
        q = [C.box_da(f'anta{s}', (x0, -b + 0.005, 0.1), (x1, -b + 0.022, RH - 0.06), 'grigio_armadio', smussa=0.008, seg=1)]
        xm = (x0 + x1) / 2
        for k in range(3):
            q.append(C.box(f'feritoia{s}{k}', (0.3, 0.004, 0.014), (xm, -b + 0.004, RH - 0.15 - k * 0.04), 'ferro_scuro', smussa=0))
        q.append(C.box(f'maniglia{s}', (0.022, 0.025, 0.14), (s * 0.04, -b - 0.006, 0.45), 'ferro_scuro', smussa=0.008, seg=1))
        if s > 0:
            q.append(C.cil('serratura', 0.013, 0.01, (0.04, -b + 0.0, 0.58), 'ottone', asse='Y', seg=10))
        xc = x0 if s < 0 else x1
        anta = C.unisci(f'E9_Anta_{1 if s < 0 else 2}', q, (xc, -b + 0.005, 0))
        C.figlio(anta, mobile)
        ante.append(anta)
    return mobile, ante


def costruisci(contorno=True):
    C.collezione('E9 Controllo della posta')
    tavolo, pacco = _tavolo()
    lettera, zl = _lettera()
    reg, ante = _registratore()
    radici = [tavolo, lettera, reg]

    cont = []
    if contorno:
        # due sedie girevoli della postazione d'ufficio (F10) ai lati lunghi e due telefoni a parete (E7)
        import f10_postazione_ufficio as F10
        import e7_telefono_posta as E7
        C.collezione('Anteprima (non si esporta)')
        sedie = [F10._sedia(), F10._sedia()]
        telefoni = [E7._telefono(), E7._telefono()]
        cont = C.plastico(0.0, -3.4, 4.4, 0.0, muri=('N', 'W'), alto=2.5, zoccolo=1.0)
        cont += [o for coppia in sedie + telefoni for o in coppia]
        C.collezione('E9 Controllo della posta')

    def posa():
        reg.location = (1.55, -RP / 2 - 0.01, 0)
        xt, yt = 3.0, -2.1
        tavolo.location = (xt, yt, 0)
        lettera.location = (xt + 0.14, yt - 0.24, TH + zl)
        lettera.rotation_euler.z = math.radians(10)
        if contorno:
            (b1, s1), (b2, s2) = sedie
            b1.location = (xt - 0.15, yt - 0.8, 0)
            s1.rotation_euler.z = math.radians(180 + 12)
            b2.location = (xt + 0.4, yt + 0.78, 0)
            s2.rotation_euler.z = math.radians(-8)
            for (tel, cor), y in zip(telefoni, (-1.05, -2.2)):
                tel.location = (0.0, y, 0)
                tel.rotation_euler.z = math.radians(90)

    nel_pacco = {o.name: o for o in pacco.children}
    coperchio = [o for o in tavolo.children if o.name == 'E9_CoperchioLatta'][0]
    sciolti = list(nel_pacco.values()) + [coperchio]

    def posa_aperto():
        # le ante del mobile aperte; il maglione e la maglietta tirati fuori dal pacco e posati sul tavolo, la latta
        # tolta e richiusa con il suo coperchio
        posa()
        ante[0].rotation_euler.z = math.radians(-105)
        ante[1].rotation_euler.z = math.radians(100)
        bpy.context.view_layer.update()
        xt, yt = 3.0, -2.1

        def metti(o, x, y, z, rz):
            o.matrix_world = Matrix.Translation((xt + x, yt + y, TH + z)) @ Matrix.Rotation(rz, 4, 'Z')
        metti(nel_pacco['E9_Maglione'], -0.12, -0.27, 0.0, 0.1)
        metti(nel_pacco['E9_Maglietta'], -0.1, -0.28, 0.08, 0.3)
        metti(nel_pacco['E9_Latta'], -0.06, 0.35, 0.0, 0.0)
        metti(coperchio, -0.06, 0.35, 0.09, 0.0)
        lettera.location.x += 0.15

    tutti = radici + [pacco] + ante + sciolti + cont
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'pezzi': {'pacco': pacco, 'anta_1': ante[0], 'anta_2': ante[1], **{o.name[3:].lower(): o for o in sciolti}},
        'viste': [dict(nome='', azimut=34, quota=22, lente=50, posa=posa, inquadra=tutti, margine=0.95, lato=(1300, 1000)),
                  dict(nome='tavolo', azimut=18, quota=42, lente=50, posa=posa, inquadra=[tavolo, pacco, lettera], margine=0.9, lato=(1300, 900)),
                  dict(nome='aperto', azimut=24, quota=24, lente=50, posa=posa_aperto, inquadra=[reg, tavolo, pacco, lettera] + ante + sciolti, margine=0.95, lato=(1300, 1000))],
    }
