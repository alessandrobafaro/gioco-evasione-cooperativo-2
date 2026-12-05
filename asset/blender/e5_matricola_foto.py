# E5 · Matricola: postazione per foto e impronte (metro a muro, macchina fotografica sul treppiede, tampone per le
# impronte) e scrivania della matricola. Qui si registra chi entra e chi esce: foto, impronte, fascicolo.
# Dalla pianta: pannello del metro 1,30 m sul muro nord; scrivania-sportello 2,80 × 0,60 m.
#
# Oggetti per il gioco (un kit: le radici sono esportate nell'origine):
#   E5_MetroMuro     appeso al muro: origine sul muro (piano y = 0) all'altezza del pavimento, sporge verso -Y;
#                    tacche ogni 5 cm da 1,20 a 2,10 m, numeri ogni 10 cm; la pedana con le orme è a terra, davanti
#   E5_Treppiede     origine a terra al centro; l'obiettivo guarda verso -Y
#     E5_Macchina    figlia del treppiede, perno nella testa del treppiede: ruota su Z (brandeggio) e su X (inclinazione)
#   E5_Tampone       da raccogliere: scatolina dell'inchiostro, origine al centro, appoggiata sul piano XY
#     E5_TamponeCoperchio  figlio, perno sulla cerniera (orlo a +Y); si apre ruotando su X da 0 a -110°
#   E5_Scrivania     origine a terra al centro; l'impiegato siede a -Y, lo sportello rialzato è verso +Y (il pubblico).
#                    Lo "sportello" è il piano rialzato del bancone, non si apre. Le due cassettiere sono vuote, a pannelli.
#     E5_Cassetto_1…6  figli della scrivania: i cassetti, 1–3 della cassettiera a -X e 4–6 di quella a +X, dall'alto
#                    in basso (moduli, fascicoli; cartellini delle impronte, foto, un registro); scatole aperte in alto,
#                    origine al centro del frontale; si aprono scorrendo verso -Y da 0 a 0,35 m
import math
import bpy
from mathutils import Euler, Vector
import comune as C

NOME = 'E5-matricola-foto'
C.colori({'e5_pannello': ('#E9EDEF', 0.6, 0)})


def _testo(nome, s, alto, spessore, loc, rot, mat, grassetto=0.0015, ris=2):
    """Come C.testo, ma con le curve delle lettere più rade (ris): per le scritte piccole e numerose."""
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


# ---------------------------------------------------------------- metro a muro
def _metro():
    p = []
    w, z0, z1 = 1.30, 1.14, 2.16
    p.append(C.box_da('pannello', (-w / 2, -0.012, z0), (w / 2, 0, z1), 'e5_pannello', smussa=0.006, seg=2))
    # una riga ogni 10 cm, con l'altezza scritta grande ai due capi; tacche corte ogni 5 cm
    for k in range(int(round((2.10 - 1.20) / 0.05)) + 1):
        z = 1.20 + k * 0.05
        if k % 2 == 0:
            p.append(C.box(f'riga{k}', (w - 0.36, 0.004, 0.007), (0, -0.014, z), 'inchiostro', smussa=0))
            for s in (-1, 1):
                p.append(_testo(f'cm{k}{s}', f'{round(z * 100)}', 0.055, 0.004, (s * (w / 2 - 0.09), -0.015, z), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.002))
        else:
            for s in (-1, 1):
                p.append(C.box(f'tacca{k}{s}', (0.08, 0.004, 0.006), (s * (w / 2 - 0.22), -0.014, z), 'inchiostro', smussa=0))
    # pedana con le orme, a terra davanti al pannello
    yp = -0.4
    p.append(C.box_da('pedana', (-0.3, yp - 0.22, 0), (0.3, yp + 0.22, 0.012), 'giallo_sicurezza', smussa=0.005))
    for s in (-1, 1):
        p.append(C.box(f'orma{s}', (0.09, 0.24, 0.004), (s * 0.1, yp, 0.013), 'inchiostro', smussa=0.03, seg=3, rot=(0, 0, s * 0.08)))
    return C.unisci('E5_MetroMuro', p)


# ---------------------------------------------------------------- treppiede e macchina fotografica
ZT = 1.32      # testa del treppiede


def _treppiede():
    p = []
    # tre gambe a due sezioni, con i puntali
    for k in range(3):
        a = math.radians(90 + k * 120)
        r0, r1 = 0.05, 0.42
        top = (r0 * math.cos(a), r0 * math.sin(a), ZT - 0.08)
        bot = (r1 * math.cos(a), r1 * math.sin(a), 0.02)
        mid = tuple(top[i] + (bot[i] - top[i]) * 0.5 for i in range(3))
        p.append(C.tubo(f'gamba_alta{k}', [top, mid], 0.017, 'plastica_nera'))
        p.append(C.tubo(f'gamba_bassa{k}', [mid, bot], 0.012, 'alluminio'))
        p.append(C.sfera(f'blocco{k}', 0.022, mid, 'plastica_nera', seg=10, scala=(1, 1, 1.4)))
        p.append(C.sfera(f'puntale{k}', 0.018, (bot[0], bot[1], 0.018), 'gomma_nera', seg=8))
        # crociera verso la colonna
        p.append(C.tubo(f'crociera{k}', [(0.02 * math.cos(a), 0.02 * math.sin(a), 0.62), (mid[0] * 0.98, mid[1] * 0.98, mid[2] - 0.02)], 0.008, 'alluminio'))
    p.append(C.tornio('corona', [(0.07, ZT - 0.11), (0.075, ZT - 0.08), (0.06, ZT - 0.05), (0.03, ZT - 0.04)], (0, 0, 0), 'plastica_nera', seg=12))
    p.append(C.cil('colonna', 0.016, ZT - 0.6, (0, 0, 0.6 + (ZT - 0.6) / 2 - 0.02), 'alluminio', seg=10))
    p.append(C.cil('testa', 0.035, 0.04, (0, 0, ZT - 0.02), 'plastica_nera', smussa=0.008, seg=12))
    tre = C.unisci('E5_Treppiede', p)

    q = []
    zc = ZT + 0.09
    q.append(C.box('piastra', (0.06, 0.08, 0.02), (0, 0, ZT + 0.01), 'plastica_nera', smussa=0.006))
    q.append(C.tubo('leva', [(0.03, 0.02, ZT + 0.01), (0.09, 0.12, ZT + 0.0), (0.12, 0.25, ZT - 0.02)], 0.009, 'plastica_nera'))
    q.append(C.box('corpo', (0.16, 0.09, 0.11), (0, 0.0, zc), 'plastica_nera', smussa=0.02, seg=3))
    q.append(C.box('impugnatura', (0.04, 0.1, 0.11), (0.07, -0.01, zc), 'gomma_nera', smussa=0.018, seg=3))
    q.append(C.box('mirino', (0.06, 0.07, 0.04), (0, 0.005, zc + 0.07), 'plastica_nera', smussa=0.012, seg=2))
    q.append(C.cil('pulsante_scatto', 0.01, 0.012, (0.07, -0.02, zc + 0.06), 'ferro_medio', smussa=0.003, seg=8))
    # obiettivo con le ghiere, verso -Y
    q.append(C.cil('obiettivo', 0.04, 0.1, (0, -0.095, zc - 0.005), 'plastica_nera', asse='Y', smussa=0.006, seg=18))
    q.append(C.cil('ghiera', 0.044, 0.025, (0, -0.11, zc - 0.005), 'gomma_nera', asse='Y', smussa=0.005, seg=18))
    q.append(C.cil('ghiera2', 0.042, 0.012, (0, -0.075, zc - 0.005), 'ferro_medio', asse='Y', smussa=0.003, seg=18))
    q.append(C.sfera('lente', 0.03, (0, -0.146, zc - 0.005), 'vetro_lente', seg=14, scala=(1, 0.35, 1)))
    # flash sulla slitta
    q.append(C.box('flash_piede', (0.04, 0.04, 0.03), (0, 0.0, zc + 0.1), 'plastica_nera', smussa=0.008))
    q.append(C.box('flash', (0.075, 0.05, 0.05), (0, -0.005, zc + 0.14), 'plastica_nera', smussa=0.012, rot=(math.radians(-6), 0, 0)))
    q.append(C.box('flash_vetro', (0.065, 0.01, 0.036), (0, -0.032, zc + 0.14), 'luce_neon', smussa=0.004, rot=(math.radians(-6), 0, 0)))
    q.append(C.sfera('led', 0.006, (-0.06, -0.046, zc + 0.04), 'led_rosso', seg=8))
    mac = C.unisci('E5_Macchina', q, (0, 0, ZT))
    C.figlio(mac, tre)
    return tre, mac


# ---------------------------------------------------------------- tampone per le impronte
def _tampone():
    p = []
    w, d, h = 0.14, 0.09, 0.022
    p.append(C.box('scatola', (w, d, h), (0, 0, 0), 'ferro_medio', smussa=0.006, seg=2))
    p.append(C.box('cuscinetto', (w - 0.02, d - 0.02, 0.006), (0, 0, h / 2 - 0.001), 'inchiostro', smussa=0.003, seg=1))
    p.append(C.cil('cerniera', 0.005, w - 0.02, (0, d / 2 + 0.002, h / 2), 'ferro_scuro', asse='X', seg=8))
    tamp = C.unisci('E5_Tampone', p)
    q = [C.box_da('coperchio', (-w / 2 - 0.003, -d / 2 - 0.003, h / 2), (w / 2 + 0.003, d / 2 + 0.003, h / 2 + 0.012), 'rosso_etichetta', smussa=0.005, seg=2)]
    q.append(C.box('etichetta', (0.07, 0.035, 0.003), (0, 0, h / 2 + 0.013), 'targhetta', smussa=0.002, seg=1))
    cop = C.unisci('E5_TamponeCoperchio', q, (0, d / 2 + 0.002, h / 2))
    C.figlio(cop, tamp)
    return tamp, cop


# ---------------------------------------------------------------- scrivania-sportello
DL, DP, DH = 2.80, 0.60, 0.75


def sul_vetro(nome, dim, centro, rot, sp_vetro, du, dv, mat, sporge=0.0024):
    """Lastrina sul vetro inclinato di uno schermo (centro e rotazione del vetro, spesso sp_vetro): (du, dv) spostamento
    nel piano del vetro dal suo centro; la faccia davanti sta `sporge` davanti al vetro (2,4 mm: 2 mm dopo la scala,
    puliti fino a una ventina di metri) e il retro dentro il vetro."""
    m = Euler(rot).to_matrix()
    c = Vector(centro) + m @ Vector((du, -(sp_vetro / 2 + sporge - dim[1] / 2), dv))
    return C.box(nome, dim, tuple(c), mat, smussa=0, rot=rot)


def _scrivania():
    p = []
    zs = 1.05            # piano dello sportello, verso il pubblico
    p.append(C.box_da('piano', (-DL / 2, -DP / 2, DH - 0.035), (DL / 2, DP / 2 - 0.05, DH), 'legno_chiaro', smussa=0.012, seg=3))
    # pannello verso il pubblico (+Y), fino allo sportello
    p.append(C.box_da('pannello', (-DL / 2, DP / 2 - 0.05, 0), (DL / 2, DP / 2, zs - 0.03), 'verde_istituto', smussa=0.01))
    p.append(C.box_da('sportello', (-DL / 2 - 0.02, DP / 2 - 0.12, zs - 0.03), (DL / 2 + 0.02, DP / 2 + 0.12, zs), 'legno_chiaro', smussa=0.012, seg=3))
    p.append(C.box_da('zoccolo', (-DL / 2, DP / 2 - 0.02, 0), (DL / 2, DP / 2 + 0.01, 0.08), 'ferro_scuro', smussa=0.006))
    # due cassettiere, vuote, a pannelli (fianchi, zoccolo, cielo, traversi; dietro c'è il pannello verso il pubblico);
    # i cassetti sono oggetti a parte
    cassetti = []
    for s in (-1, 1):
        x0, x1 = (-DL / 2, -DL / 2 + 0.45) if s < 0 else (DL / 2 - 0.45, DL / 2)
        y0, y1, t = -DP / 2 + 0.03, DP / 2 - 0.05, 0.02
        for xa in (x0, x1 - t):
            p.append(C.box_da(f'cassettiera{s}_fianco{xa}', (xa, y0, 0), (xa + t, y1, DH - 0.035), 'grigio_armadio', smussa=0.01))
        p.append(C.box_da(f'cassettiera{s}_zoccolo', (x0 + t, y0, 0), (x1 - t, y1, 0.04), 'grigio_armadio', smussa=0.004, seg=1))
        p.append(C.box_da(f'cassettiera{s}_cielo', (x0 + t, y0, DH - 0.055), (x1 - t, y1, DH - 0.035), 'grigio_armadio', smussa=0.004, seg=1))
        for k in range(1, 3):
            z = 0.05 + k * 0.215 - 0.0075
            p.append(C.box_da(f'cassettiera{s}_traverso{k}', (x0 + t, y0, z - 0.0075), (x1 - t, y0 + 0.02, z + 0.0075), 'grigio_armadio', smussa=0.002, seg=1))
        for k in (2, 1, 0):
            z0 = 0.05 + k * 0.215
            xm = (x0 + x1) / 2
            q = [C.box_da(f'cassetto{s}{k}', (x0 + 0.015, -DP / 2 + 0.015, z0), (x1 - 0.015, -DP / 2 + 0.035, z0 + 0.2), 'grigio_armadio', smussa=0.008)]
            q.append(C.box(f'maniglia{s}{k}', (0.14, 0.022, 0.02), (xm, -DP / 2 + 0.008, z0 + 0.16), 'ferro_scuro', smussa=0.008))
            q += _scatola(f'scatola{s}{k}', (x0 + 0.03, -DP / 2 + 0.035, z0 + 0.02), (x1 - 0.03, DP / 2 - 0.08, z0 + 0.17), 'grigio_armadio')
            _dentro(s, k, xm, z0 + 0.028, q)
            cassetti.append(C.unisci(f'E5_Cassetto_{len(cassetti) + 1}', q, (xm, -DP / 2 + 0.015, z0 + 0.1)))
    # computer
    xm = -0.35
    p.append(C.box('monitor_piede', (0.2, 0.14, 0.015), (xm, 0.1, DH + 0.008), 'plastica_nera', smussa=0.006))
    p.append(C.box('monitor_collo', (0.05, 0.03, 0.12), (xm, 0.12, DH + 0.07), 'plastica_nera', smussa=0.01))
    p.append(C.box('monitor', (0.5, 0.05, 0.32), (xm, 0.09, DH + 0.28), 'plastica_nera', smussa=0.015, seg=2, rot=(math.radians(-6), 0, math.radians(8))))
    rs = (math.radians(-6), 0, math.radians(8))
    cs = (xm - 0.004, 0.063, DH + 0.285)
    p.append(C.box('schermo', (0.45, 0.008, 0.27), cs, 'schermo_acceso', smussa=0.003, seg=1, rot=rs))
    # sullo schermo: la scheda con la foto segnaletica (2,4 mm davanti al vetro, il retro dentro il vetro)
    p.append(sul_vetro('scheda_foto', (0.1, 0.006, 0.13), cs, rs, 0.008, -0.138, 0.0145, 'stoffa_grigia'))
    p.append(sul_vetro('scheda_testo', (0.24, 0.006, 0.15), cs, rs, 0.008, 0.0644, 0.0048, 'bianco_smalto'))
    p.append(C.box('tastiera', (0.42, 0.14, 0.022), (xm, -0.15, DH + 0.011), 'plastica_nera', smussa=0.008))
    for r in range(3):
        p.append(C.box(f'tasti{r}', (0.38, 0.028, 0.008), (xm, -0.195 + r * 0.04, DH + 0.024), 'plastica_grigia', smussa=0.002, seg=1))
    # lettore d'impronte digitale, con il vetrino verde acceso
    p.append(C.box('lettore', (0.14, 0.16, 0.06), (0.15, -0.08, DH + 0.03), 'plastica_grigia', smussa=0.02, seg=3, rot=(0, 0, -0.15)))
    p.append(C.box('lettore_vetro', (0.08, 0.08, 0.008), (0.15, -0.09, DH + 0.061), 'schermo_verde', smussa=0.003, seg=1, rot=(0, 0, -0.15)))
    # registro grande della matricola, aperto
    xr = 0.62
    for s in (-1, 1):
        p.append(C.box(f'registro{s}', (0.25, 0.36, 0.025), (xr + s * 0.127, -0.05, DH + 0.015), 'carta', smussa=0.004, seg=1, rot=(0, s * math.radians(-3), 0)))
        for r in range(7):
            p.append(C.box(f'righe{s}{r}', (0.2, 0.006, 0.002), (xr + s * 0.127, 0.09 - r * 0.045, DH + 0.029), 'inchiostro', smussa=0, rot=(0, s * math.radians(-3), 0)))
    p.append(C.box('registro_copertina', (0.53, 0.375, 0.01), (xr, -0.05, DH + 0.005), 'cartella_rossa', smussa=0.003, seg=1))
    # fascicoli in pila, cartellino delle impronte e portatimbri
    for k, col in enumerate(('cartella_gialla', 'cartella_azzurra', 'cartella_gialla', 'cartella_rossa', 'cartella_azzurra')):
        p.append(C.box(f'fascicolo{k}', (0.25, 0.34, 0.025), (-1.0, 0.0, DH + 0.013 + k * 0.026), col, smussa=0.005, seg=1, rot=(0, 0, 0.06 * ((-1) ** k))))
    p.append(C.box('cartellino', (0.2, 0.2, 0.003), (1.07, -0.1, DH + 0.002), 'carta', smussa=0.001, seg=1, rot=(0, 0, 0.2)))
    for i in range(5):
        for j in range(2):
            p.append(C.box(f'casella{i}{j}', (0.032, 0.05, 0.002), (1.07 - 0.07 + i * 0.035, -0.1 - 0.03 + j * 0.065, DH + 0.004), 'stoffa_grigia', smussa=0, rot=(0, 0, 0.2)))
    p.append(C.box('portatimbri', (0.22, 0.06, 0.02), (1.1, 0.18, DH + 0.01), 'legno_scuro', smussa=0.005))
    for k in range(3):
        x = 1.03 + k * 0.07
        p.append(C.tornio(f'timbro{k}', [(0.012, DH + 0.01), (0.012, DH + 0.07), (0.02, DH + 0.08), (0.018, DH + 0.1), (0.0, DH + 0.105)], (x, 0.18, 0), 'legno_scuro', seg=10))
        p.append(C.box(f'timbro_base{k}', (0.05, 0.035, 0.018), (x, 0.18, DH + 0.022), 'plastica_nera', smussa=0.004))
    # vaschetta portadocumenti sullo sportello
    p.append(C.box('vaschetta', (0.3, 0.2, 0.05), (-0.95, DP / 2, zs + 0.025), 'plastica_grigia', smussa=0.008))
    p.append(C.box('vaschetta_carte', (0.26, 0.17, 0.03), (-0.95, DP / 2, zs + 0.045), 'carta', smussa=0.004, seg=1))
    scr = C.unisci('E5_Scrivania', p)
    for c in cassetti:
        C.figlio(c, scr)
    return scr, cassetti


def _scatola(nome, p0, p1, mat, s=0.008):
    """Scatola del cassetto, aperta in alto: fondo, due fianchi e il retro (il davanti è il frontale)."""
    (x0, y0, z0), (x1, y1, z1) = p0, p1
    q = [C.box_da(nome + '_fondo', (x0, y0, z0), (x1, y1, z0 + s), mat, smussa=0)]
    for sx in (-1, 1):
        xa = x0 if sx < 0 else x1 - s
        q.append(C.box_da(f'{nome}_fianco{sx}', (xa, y0, z0), (xa + s, y1, z1), mat, smussa=0))
    q.append(C.box_da(nome + '_retro', (x0 + s, y1 - s, z0), (x1 - s, y1, z1), mat, smussa=0))
    return q


def _dentro(s, k, xm, z, q):
    """Il contenuto dei cassetti (k = 2 è quello in alto): moduli, cartellini, fascicoli, rullini, timbri, registri."""
    n = f'{s}{k}'
    if k == 2 and s < 0:
        # moduli d'ingresso in pila e penne
        for j in range(3):
            q.append(C.box(f'moduli{n}{j}', (0.21, 0.29, 0.012), (xm - 0.05, -0.02, z + 0.006 + j * 0.012), ('carta', 'cartella_gialla', 'carta')[j], smussa=0.002, seg=1, rot=(0, 0, 0.05 * (j - 1))))
        for j, col in enumerate(('plastica_blu', 'inchiostro')):
            q.append(C.cil(f'penna{n}{j}', 0.006, 0.14, (xm + 0.12, -0.1 + 0.03 * j, z + 0.006), col, asse='Y', seg=6))
    elif k == 2:
        # cartellini delle impronte e un tampone di scorta
        q.append(C.box(f'cartellini{n}', (0.2, 0.2, 0.03), (xm - 0.04, 0.0, z + 0.015), 'carta', smussa=0.003, seg=1, rot=(0, 0, -0.08)))
        q.append(C.box(f'tampone{n}', (0.14, 0.09, 0.022), (xm + 0.06, -0.17, z + 0.011), 'rosso_etichetta', smussa=0.005, seg=1))
    elif k == 1 and s < 0:
        for j, col in enumerate(('cartella_azzurra', 'cartella_gialla', 'cartella_rossa')):
            q.append(C.box(f'fascicolo{n}{j}', (0.25, 0.34, 0.025), (xm, 0.0, z + 0.0125 + j * 0.026), col, smussa=0.004, seg=1, rot=(0, 0, 0.06 * (j - 1))))
    elif k == 1:
        # scatole delle foto segnaletiche
        for j in range(2):
            q.append(C.box(f'foto{n}{j}', (0.16, 0.12, 0.08), (xm, -0.12 + j * 0.16, z + 0.04), 'cartone', smussa=0.005, seg=1))
    elif s > 0:
        q.append(C.box(f'registro_vecchio{n}', (0.3, 0.38, 0.05), (xm, 0.0, z + 0.025), 'cartella_rossa', smussa=0.004, seg=1, rot=(0, 0, 0.05)))


def costruisci(contorno=True):
    C.collezione('E5 Matricola')
    metro = _metro()
    tre, mac = _treppiede()
    tamp, cop = _tampone()
    scr, cassetti = _scrivania()
    radici = [metro, tre, tamp, scr]

    cont = []
    if contorno:
        cont = C.plastico(-1.9, -3.05, 2.3, 0.0, muri=('N', 'W'), alto=2.4, zoccolo=1.0)

    def posa():
        metro.location = (-0.85, 0.0, 0)
        tre.location = (-0.85, -1.95, 0)
        tre.rotation_euler.z = math.pi
        mac.rotation_euler.x = math.radians(4)
        scr.location = (1.55, -1.55, 0)
        scr.rotation_euler.z = math.radians(90)
        tamp.location = (1.72, -2.25, 0.75 + 0.011)
        tamp.rotation_euler.z = math.radians(80)
        cop.rotation_euler.x = math.radians(-110)

    y0 = [c.location.y for c in cassetti]

    def posa_aperto():
        # la scrivania vista dal posto dell'impiegato, con i cassetti tirati fuori
        posa()
        for c, y, d in zip(cassetti, y0, (0.3, 0.0, 0.15, 0.0, 0.32, 0.0)):
            c.location.y = y - d

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'pezzi': {'macchina': mac, 'coperchio_tampone': cop, **{f'cassetto_{k + 1}': c for k, c in enumerate(cassetti)}},
        'viste': [dict(nome='', azimut=32, quota=20, lente=50, posa=posa, inquadra=radici + [mac, cop] + cont, margine=0.95, lato=(1300, 1000)),
                  dict(nome='aperto', azimut=62, quota=24, lente=50, posa=posa_aperto, inquadra=[scr] + cassetti, margine=0.92, lato=(1300, 1000))],
    }
