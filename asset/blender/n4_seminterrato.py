# N4 · Gli oggetti del seminterrato: scatoloni, mobili rotti accatastati, vecchi materassi appoggiati al muro, il
# secchio sotto la perdita con la pozza, le trappole per topi, il fusto e la tanica, le ragnatele negli angoli bassi.
# Non si prendono e non hanno regole: sono arredo (strumenti/arredi/aggiunte/seminterrato.js).
# SCALA: grandezza vera. Pochi triangoli: ogni nodo è una mesh sola. Il davanti verso -Y.
#
#   N4_Scatoloni      quattro scatoloni impilati (uno aperto), origine a terra al centro, il retro verso +Y
#   N4_MobiliRotti    un tavolo capovolto con due sedie sopra, una sedia senza gamba appoggiata davanti
#   N4_Materassi      due vecchi materassi in piedi sul lato lungo, appoggiati al muro (+Y), con le macchie
#   N4_Secchio        secchio di plastica con l'acqua sporca e la pozza attorno (la perdita gocciola dall'alto)
#   N4_Trappola       trappola per topi di legno con la molla e il pezzetto di formaggio (10 × 5 cm)
#   N4_Fusto          fusto d'olio da 200 litri e tanica, origine a terra al centro dell'ingombro
#   N4_Ragnatela      ragnatela d'angolo: origine sullo spigolo fra due muri (il muro di fondo +Y, quello di
#                     sinistra -X), all'altezza del suo vertice; la tela scende fra i due muri
import math
import bpy
import comune as C

NOME = 'N4-seminterrato'

C.colori({
    'n4_macchia':  ('#B7A57A', 0.95, 0),
    'n4_acqua':    ('#7C979B', 0.15, 0),
    'n4_pozza':    ('#6E7F80', 0.10, 0),
    'n4_ragnatela': ('#D8D8D2', 0.90, 0),
    'n4_formaggio': ('#F0C850', 0.70, 0),
    'n4_fusto':    ('#3E6E8E', 0.50, 0),
})


def B(nome, p0, p1, mat):
    return C.box_da(nome, p0, p1, mat, smussa=0)


def Bs(nome, p0, p1, mat, s=0.008):
    return C.box_da(nome, p0, p1, mat, smussa=s, seg=1)


def disco(nome, r, z, h, x, y, mat, seg=10, r2=None):
    return C.cil(nome, r, h, (x, y, z + h / 2), mat, seg=seg, r2=r2)


def senza_fondo(o):
    """Toglie le facce che guardano in basso (stanno sul pavimento, non si vedono)."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.normal_update()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.z < -0.9], context='FACES')
    bm.to_mesh(o.data)
    bm.free()


def fondi(nome, parti):
    return C.unisci(nome, parti, (0, 0, 0))


def asta(nome, p0, p1, r, mat, seg=6):
    from mathutils import Vector
    a, b = Vector(p0), Vector(p1)
    d = b - a
    o = C.cil(nome, r, d.length, tuple((a + b) / 2), mat, seg=seg)
    o.rotation_mode = 'QUATERNION'
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    return o


def scatola(p, nome, x, y, z, lx, ly, lz, rz=0.0, nastro=True):
    o = B(nome, (-lx / 2, -ly / 2, 0), (lx / 2, ly / 2, lz - 0.002), 'cartone')
    parti = [o]
    if nastro:
        parti.append(B(nome + '_nastro', (-0.03, -ly / 2 - 0.003, lz - 0.07), (0.03, ly / 2 + 0.003, lz + 0.0005), 'legno_chiaro'))
        parti.append(B(nome + '_scritta', (-lx * 0.3, -ly / 2 - 0.0035, lz * 0.3), (lx * 0.1, -ly / 2 + 0.002, lz * 0.55), 'inchiostro'))
    for q in parti:
        q.location.rotate(__import__('mathutils').Euler((0, 0, rz)))
        q.rotation_euler.z += rz
        q.location.x += x
        q.location.y += y
        q.location.z += z
    p += parti


# ---------------------------------------------------------------- scatoloni
def scatoloni():
    p = []
    scatola(p, 's1', -0.3, 0.02, 0.0, 0.6, 0.42, 0.42)
    scatola(p, 's2', 0.33, 0.0, 0.0, 0.55, 0.45, 0.38, rz=0.05)
    scatola(p, 's3', -0.27, 0.04, 0.42, 0.5, 0.36, 0.34, rz=-0.08)
    # lo scatolone aperto in cima a destra, con le falde aperte e delle carte dentro
    xa, za = 0.3, 0.38
    p.append(B('s4', (xa - 0.22, -0.16, za), (xa + 0.22, 0.16, za + 0.28), 'cartone'))
    for s in (-1, 1):
        f = B(f's4_falda{s}', (-0.22, -0.004, 0), (0.22, 0.004, 0.15), 'cartone')
        f.rotation_euler.x = s * math.radians(40)
        f.location = (xa, s * 0.205, za + 0.33)
        p.append(f)
    p.append(B('s4_carte', (xa - 0.19, -0.13, za + 0.24), (xa + 0.17, 0.12, za + 0.3), 'carta'))
    return fondi('N4_Scatoloni', p)


# ---------------------------------------------------------------- mobili rotti
def sedia(p, nome, x, y, z, rz=0.0, rx=0.0, senza_gamba=False, capovolta=False):
    """Sedia di plastica e tubo (40 × 40 cm, seduta a 45 cm)."""
    parti = [B(nome + '_seduta', (-0.2, -0.2, 0.43), (0.2, 0.2, 0.46), 'verde_istituto'),
             B(nome + '_schienale', (-0.2, 0.17, 0.62), (0.2, 0.2, 0.84), 'verde_istituto')]
    for sx in (-1, 1):
        for sy in (-1, 1):
            if senza_gamba and sx > 0 and sy < 0:
                parti.append(B(nome + '_moncone', (sx * 0.18 - 0.011, sy * 0.18 - 0.011, 0.34), (sx * 0.18 + 0.011, sy * 0.18 + 0.011, 0.43), 'ferro_medio'))
                continue
            parti.append(B(nome + f'_gamba{sx}{sy}', (sx * 0.18 - 0.011, sy * 0.18 - 0.011, 0.0), (sx * 0.18 + 0.011, sy * 0.18 + 0.011, 0.43), 'ferro_medio'))
        parti.append(B(nome + f'_montante{sx}', (sx * 0.18 - 0.011, 0.175, 0.46), (sx * 0.18 + 0.011, 0.197, 0.835), 'ferro_medio'))
    from mathutils import Matrix, Vector
    bpy.context.view_layer.update()      # le parti appena create hanno ancora la matrice vecchia
    m = Matrix.Translation(Vector((x, y, z))) @ Matrix.Rotation(rz, 4, 'Z') @ Matrix.Rotation(rx, 4, 'X')
    if capovolta:
        m = m @ Matrix.Translation(Vector((0, 0, 0.46))) @ Matrix.Rotation(math.pi, 4, 'X')
    for q in parti:
        q.matrix_world = m @ q.matrix_world
    p += parti


def mobili_rotti():
    p = []
    # tavolo capovolto: il piano a terra, le gambe in aria (una piegata)
    p.append(B('piano', (-0.6, -0.38, 0.0), (0.6, 0.38, 0.03), 'legno_chiaro'))
    p.append(B('piano_bordo', (-0.58, -0.36, 0.03), (0.58, 0.36, 0.09), 'grigio_armadio'))
    for sx in (-1, 1):
        for sy in (-1, 1):
            if sx > 0 and sy < 0:
                p.append(asta('gamba_piegata', (sx * 0.54, sy * 0.32, 0.09), (sx * 0.4, sy * 0.5, 0.62), 0.016, 'ferro_medio'))
            else:
                p.append(B(f'gamba{sx}{sy}', (sx * 0.54 - 0.016, sy * 0.32 - 0.016, 0.09), (sx * 0.54 + 0.016, sy * 0.32 + 0.016, 0.74), 'ferro_medio'))
    # la sedia senza una gamba, in piedi sul fondo del tavolo fra le gambe, un po' storta
    sedia(p, 'sedia_rotta', -0.05, 0.02, 0.09, rz=0.35, rx=-0.06, senza_gamba=True)
    # due sedie impilate accanto al tavolo (quella sopra spostata e girata appena: niente facce che coincidono)
    sedia(p, 'sedia1', 0.85, 0.0, 0.0, rz=0.0)
    sedia(p, 'sedia2', 0.865, 0.015, 0.075, rz=0.04)
    return fondi('N4_MobiliRotti', p)


# ---------------------------------------------------------------- materassi
def materassi():
    p = []
    L, T, H = 1.9, 0.12, 0.8
    from mathutils import Matrix, Vector
    for k, (yb, ang, mat) in enumerate(((0.06, 0.13, 'materasso'), (-0.1, 0.2, 'materasso'))):
        # in piedi sul lato lungo, il fondo staccato dal muro e la cima appoggiata
        parti = [Bs(f'materasso{k}', (-L / 2, -T / 2, 0.0), (L / 2, T / 2, H), mat, s=0.03)]
        for i, (x0, z0, w, h) in enumerate(((-0.6, 0.35, 0.3, 0.2), (0.25, 0.15, 0.4, 0.25), (0.55, 0.55, 0.18, 0.12))):
            # le macchie 3,5 mm davanti alle righe (che sporgono di 3 mm dalla stoffa), il dorso fuori dalle righe
            parti.append(B(f'macchia{k}{i}', (x0, -T / 2 - 0.0065, z0), (x0 + w, -T / 2 - 0.0005, z0 + h), 'n4_macchia'))
        for i in range(3):
            parti.append(B(f'riga{k}{i}', (-L / 2 + 0.05, -T / 2 - 0.003, 0.2 + i * 0.2), (L / 2 - 0.05, -T / 2 + 0.003, 0.212 + i * 0.2), 'righe_materasso'))
        bpy.context.view_layer.update()
        # la cima si appoggia indietro, verso il muro (+Y): rotazione negativa attorno a X, attorno allo spigolo di dietro
        m = Matrix.Translation(Vector((0.04 * k, yb, 0.0))) @ Matrix.Rotation(-ang, 4, 'X') @ Matrix.Translation(Vector((0, -T / 2, 0)))
        for q in parti:
            q.matrix_world = m @ q.matrix_world
        p += parti
    return fondi('N4_Materassi', p)


# ---------------------------------------------------------------- secchio e pozza
def secchio():
    p = [C.tornio('secchio', [(0.11, 0.0), (0.115, 0.01), (0.145, 0.28), (0.15, 0.285), (0.142, 0.285), (0.105, 0.02), (0.0, 0.02)], (0, 0, 0), 'plastica_rossa', seg=12),
         disco('acqua', 0.132, 0.19, 0.006, 0, 0, 'n4_acqua', seg=12)]
    # il manico ad arco, alzato: tre tratti dritti dai due perni sul bordo
    arco = [(-0.152, 0.0, 0.26), (-0.11, 0.0, 0.37), (0.11, 0.0, 0.37), (0.152, 0.0, 0.26)]
    for i in range(3):
        p.append(asta(f'manico{i}', arco[i], arco[i + 1], 0.004, 'ferro_medio', seg=4))
    # la pozza: una lastra irregolare spessa 1 cm (sopra la finitura del pavimento)
    # (le tre macchie non si toccano: niente facce sovrapposte quasi alla stessa quota)
    for i, (x, y, r, sx, sy) in enumerate(((0.1, -0.05, 0.26, 1.3, 0.85), (-0.33, 0.12, 0.06, 1.2, 0.8), (0.5, 0.2, 0.05, 1.3, 0.9))):
        d = disco(f'pozza{i}', r, 0.0, 0.0105, x, y, 'n4_pozza', seg=10 if i == 0 else 7)
        d.scale = (sx, sy, 1.0)
        senza_fondo(d)                  # il fondo non si vede e starebbe sullo stesso piano di quello del secchio
        p.append(d)
    return fondi('N4_Secchio', p)


# ---------------------------------------------------------------- trappola per topi
def trappola():
    p = [B('base', (-0.05, -0.025, 0.0), (0.05, 0.025, 0.012), 'legno_chiaro'),
         B('molla', (-0.006, -0.02, 0.012), (0.006, 0.02, 0.022), 'acciaio_zincato'),
         B('arco', (-0.045, -0.021, 0.012), (-0.005, -0.017, 0.016), 'acciaio_zincato'),
         B('arco2', (-0.045, 0.017, 0.012), (-0.005, 0.021, 0.016), 'acciaio_zincato'),
         B('arco3', (-0.047, -0.021, 0.012), (-0.043, 0.021, 0.016), 'acciaio_zincato'),
         B('esca', (0.022, -0.012, 0.012), (0.042, 0.008, 0.026), 'n4_formaggio')]
    return fondi('N4_Trappola', p)


# ---------------------------------------------------------------- fusto e tanica
def fusto():
    p = []
    xf = -0.12
    prof = [(0.27, 0.0), (0.285, 0.015), (0.285, 0.28), (0.293, 0.29), (0.285, 0.3), (0.285, 0.58), (0.293, 0.59), (0.285, 0.6),
            (0.285, 0.865), (0.278, 0.88), (0.0, 0.88)]
    p.append(C.tornio('fusto', prof, (xf, 0, 0), 'n4_fusto', seg=14))
    p.append(disco('fusto_tappo', 0.03, 0.876, 0.015, xf + 0.17, 0.05, 'acciaio_zincato', seg=8))
    p.append(disco('fusto_sfiato', 0.02, 0.876, 0.012, xf - 0.18, -0.06, 'acciaio_zincato', seg=6))
    p.append(B('fusto_etichetta', (xf - 0.1, -0.2945, 0.38), (xf + 0.1, -0.278, 0.52), 'giallo_sicurezza'))
    # la tanica rossa accanto
    xt = 0.3
    p.append(Bs('tanica', (xt - 0.085, -0.17, 0.0), (xt + 0.085, 0.17, 0.46), 'rosso_sicurezza', s=0.015))
    p.append(B('tanica_maniglia', (xt - 0.02, -0.12, 0.455), (xt + 0.02, 0.06, 0.5), 'rosso_sicurezza'))
    p.append(disco('tanica_bocchettone', 0.025, 0.455, 0.04, xt, 0.12, 'giallo_sicurezza', seg=8))
    return fondi('N4_Fusto', p)


# ---------------------------------------------------------------- ragnatela
def ragnatela():
    """Ragnatela d'angolo: lo spigolo è l'asse Z nell'origine, i muri sono il piano y = 0 (di fondo) e il piano x = 0 (a
    sinistra). La tela sta sul piano diagonale fra i due muri, staccata di 3 mm, e scende dal vertice per 40 cm."""
    p = []
    from mathutils import Vector
    st = 0.0015
    # il piano della tela: punti (u, z) con u lungo la diagonale x = -y verso la stanza → (x, y) = (u, -u) / √2
    def punto(u, z):
        return (0.004 + u / math.sqrt(2), -0.004 - u / math.sqrt(2), z)
    raggi = [(0.42, -0.02), (0.38, -0.16), (0.3, -0.27), (0.2, -0.36), (0.08, -0.4)]
    for i, (u, z) in enumerate(raggi):
        p.append(asta(f'raggio{i}', punto(0.0, 0.0), punto(u, z), st, 'n4_ragnatela', seg=3))
    for k, f in enumerate((0.3, 0.55, 0.8)):
        for i in range(len(raggi) - 1):
            a = raggi[i]
            b = raggi[i + 1]
            p.append(asta(f'giro{k}{i}', punto(a[0] * f, a[1] * f), punto(b[0] * f, b[1] * f), st, 'n4_ragnatela', seg=3))
    # i fili di ancoraggio ai due muri
    p.append(asta('filo_muro_x', punto(0.42, -0.02), (0.004, -0.33, -0.05), st, 'n4_ragnatela', seg=3))
    p.append(asta('filo_muro_y', punto(0.08, -0.4), (0.3, -0.004, -0.45), st, 'n4_ragnatela', seg=3))
    return fondi('N4_Ragnatela', p)


def costruisci(contorno=True):
    C.collezione('N4 Seminterrato')
    radici = [scatoloni(), mobili_rotti(), materassi(), secchio(), trappola(), fusto(), ragnatela()]

    def posa():
        C.in_fila(radici, spazio=0.3, y=0.0)

    return {
        'nome': NOME, 'radici': radici, 'contorno': [],
        'viste': [dict(nome='', azimut=20, quota=25, lente=50, posa=posa, inquadra=radici, margine=0.95, lato=(1800, 1000))],
    }
