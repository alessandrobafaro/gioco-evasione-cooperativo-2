# P4 · Visite, controllo e atrio: le cose del mestiere (tavoli e sedie delle visite D4, angolo dei bambini D5,
# metal detector e raggi X D6, bancone della portineria D7, sedie d'attesa D8, perquisizione D9).
#
# Oggetti per il gioco (un kit: le radici sono esportate nell'origine; nessuna parte mobile):
#   P4_PilaVaschette     cinque vaschette grigie dei raggi X impilate una dentro l'altra, 0,42 × 0,30 m, alte 0,14 m:
#                        sul nastro d'uscita della macchina. Origine al centro della faccia di sotto.
#   P4_RegistroVisitatori il registro dei visitatori aperto, con le righe e la penna: 0,46 × 0,32 m, alto 3 cm.
#                        Origine al centro della faccia di sotto; la testa delle pagine verso +Y (si legge da -Y).
#   P4_Regolamento       «regolamento dei colloqui» in cornice: testata blu, quattro pittogrammi (niente telefoni,
#                        niente pacchi, niente contatti, silenzio) e le righe del testo. 0,50 × 0,70 m, sporge 2,4 cm.
#                        Origine sul muro al centro.
#   P4_Portaombrelli     portaombrelli d'acciaio Ø 0,24 m alto 0,50 m con due ombrelli chiusi (uno nero col manico
#                        a gancio, uno blu): alto 0,86 m. A terra, origine al centro.
import math
import bpy
import bmesh
from mathutils import Vector
import comune as C

NOME = 'P4-ingresso'

C.colori({
    'p4_vaschetta': ('#7E868E', 0.55, 0),
    'p4_registro': ('#7A2E2A', 0.70, 0),
    'p4_testata': ('#2F5A8C', 0.55, 0),
    'p4_righe': ('#9AA3AD', 0.80, 0),
})


def asta(nome, p0, p1, r, mat, seg=8):
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    ob = C._oggetto(nome, C._cil(r, d.length, seg), mat, (p0 + p1) / 2, (0, 0, 0), 0, 1)
    ob.rotation_mode = 'QUATERNION'
    ob.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    return ob


def _vaschetta(nome, z, sc):
    """Vaschetta aperta: fondo e quattro sponde svasate (un guscio vero)."""
    W, D, H, T = 0.40 * sc, 0.28 * sc, 0.075, 0.006
    bm = bmesh.new()
    giu = [bm.verts.new((sx * W / 2 * 0.94, sy * D / 2 * 0.92, 0)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    su = [bm.verts.new((sx * W / 2, sy * D / 2, H)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    bm.faces.new(list(reversed(giu)))
    for i in range(4):
        j = (i + 1) % 4
        bm.faces.new((giu[i], giu[j], su[j], su[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=T)
    return C._oggetto(nome, bm, 'p4_vaschetta', (0, 0, z), (0, 0, 0), 0, 1)


def _pila_vaschette():
    p = [_vaschetta(f'v{k}', 0.016 * k, 1.0 + 0.0 * k) for k in range(5)]
    return C.unisci('P4_PilaVaschette', p)


def _registro():
    p = []
    # copertina aperta e due blocchi di pagine leggermente bombati
    p.append(C.box('copertina', (0.46, 0.32, 0.006), (0, 0, 0.003), 'p4_registro', smussa=0.003, seg=1))
    for s in (-1, 1):
        p.append(C.box(f'pagine{s}', (0.215, 0.30, 0.018), (0.112 * s, 0, 0.015), 'carta', smussa=0.006, seg=2, rot=(0, math.radians(-2 * s), 0)))
        for k in range(8):
            p.append(C.box(f'riga{s}{k}', (0.17, 0.003, 0.003), (0.112 * s, -0.11 + 0.028 * k, 0.0255 + 0.0035 * (s * 0.0)), 'p4_righe', smussa=0,
                           rot=(0, math.radians(-2 * s), 0)))
    p.append(C.box('colonna', (0.004, 0.24, 0.003), (-0.17, 0, 0.0262), 'rosso_sicurezza', smussa=0))
    # penna di traverso
    p.append(C.cil('penna', 0.0055, 0.14, (0.07, -0.04, 0.03), 'plastica_blu', asse='X', seg=8))
    p[-1].rotation_euler = (0, math.pi / 2, math.radians(25))
    return C.unisci('P4_RegistroVisitatori', p)


def _pittogramma(nome, x, z, y0, segno):
    """Cerchio rosso di divieto con la barra e un segno nero (rettangoli) dentro."""
    p = []
    p.append(C.cil(nome + 'fondo', 0.055, 0.004, (x, y0 - 0.002, z), 'bianco_smalto', asse='Y', seg=14))
    p.append(C._oggetto(nome + 'anello', C._toro(0.050, 0.008, 14, 3, schiaccia=0.4), 'rosso_sicurezza', (x, y0 - 0.0055, z),
                        (math.pi / 2, 0, 0), 0, 1))
    for i, (dx, dz, w, h) in enumerate(segno):
        p.append(C.box(nome + f's{i}', (w, 0.003, h), (x + dx, y0 - 0.0055, z + dz), 'inchiostro', smussa=0))
    p.append(C.box(nome + 'barra', (0.10, 0.003, 0.012), (x, y0 - 0.0085, z), 'rosso_sicurezza', smussa=0, rot=(0, math.radians(-45), 0)))
    return p


def _regolamento():
    W, H = 0.50, 0.70
    p = []
    p.append(C.box('cornice', (W, 0.016, H), (0, -0.008, 0), 'legno_scuro', smussa=0.004, seg=1))
    p.append(C.box('foglio', (W - 0.05, 0.004, H - 0.05), (0, -0.018, 0), 'carta', smussa=0))
    y0 = -0.020
    p.append(C.box('testata', (W - 0.08, 0.003, 0.07), (0, y0 - 0.0015, H / 2 - 0.08), 'p4_testata', smussa=0))
    p.append(C.box('titolo', (0.26, 0.003, 0.018), (0, y0 - 0.0045, H / 2 - 0.08), 'bianco_smalto', smussa=0))
    segni = (
        ((0, 0, 0.026, 0.044), (0, 0.015, 0.016, 0.008)),                       # telefono
        ((0, -0.005, 0.044, 0.032), (0, 0.015, 0.012, 0.010)),                  # pacco
        ((-0.012, 0, 0.012, 0.05), (0.012, 0, 0.012, 0.05)),                    # due persone
        ((0, 0.005, 0.03, 0.03), (0, -0.022, 0.012, 0.012)),                    # bocca / silenzio
    )
    for i, s in enumerate(segni):
        x = -0.15 + 0.10 * i
        p += _pittogramma(f'p{i}', x, H / 2 - 0.20, y0, s)
    for k in range(9):
        w = (0.38, 0.40, 0.33, 0.40, 0.36, 0.25, 0.40, 0.38, 0.22)[k]
        p.append(C.box(f'riga{k}', (w, 0.003, 0.010), (-0.20 + w / 2, y0 - 0.0015, -0.02 - 0.03 * k), 'p4_righe', smussa=0))
    return C.unisci('P4_Regolamento', p)


def _ombrello(nome, mat, x, y, giro, gancio):
    p = []
    L = 0.70
    # tela chiusa: un fuso stretto, puntale in basso
    p.append(C.tornio(nome + 'tela', [(0.004, 0.02), (0.022, 0.12), (0.032, 0.35), (0.024, 0.55), (0.010, 0.64), (0.0, 0.66)], (0, 0, 0), mat, seg=10))
    p.append(C.cil(nome + 'puntale', 0.006, 0.03, (0, 0, 0.012), 'ferro_medio', seg=6))
    p.append(C.cil(nome + 'asta', 0.006, 0.12, (0, 0, 0.70), 'ferro_medio', seg=6))
    if gancio:
        p.append(C._oggetto(nome + 'manico', C._toro(0.035, 0.010, 12, 6), 'legno_scuro', (0.035, 0, 0.77), (math.pi / 2, 0, 0), 0, 1))
    else:
        p.append(C.cil(nome + 'manico', 0.014, 0.10, (0, 0, 0.80), 'plastica_nera', seg=8))
    p.append(C.box(nome + 'fascetta', (0.012, 0.03, 0.04), (0.022, 0, 0.36), mat, smussa=0.004, seg=1))
    o = C.unisci(nome, p)
    o.location = (x, y, 0.004)
    o.rotation_euler = (math.radians(giro[0]), math.radians(giro[1]), 0)
    return o


def _portaombrelli():
    p = []
    # cilindro aperto: guscio con il fondo
    bm = bmesh.new()
    n, R, H = 16, 0.12, 0.50
    giu = [bm.verts.new((R * math.cos(2 * math.pi * i / n), R * math.sin(2 * math.pi * i / n), 0)) for i in range(n)]
    su = [bm.verts.new((R * math.cos(2 * math.pi * i / n), R * math.sin(2 * math.pi * i / n), H)) for i in range(n)]
    bm.faces.new(list(reversed(giu)))
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((giu[i], giu[j], su[j], su[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.006)
    p.append(C._oggetto('vaso', bm, 'inox', (0, 0, 0), (0, 0, 0), 0, 1))
    p.append(C._oggetto('orlo', C._toro(R, 0.008, 16, 5), 'inox', (0, 0, H), (0, 0, 0), 0, 1))
    p.append(C._oggetto('base', C._toro(R - 0.005, 0.010, 16, 5), 'ferro_scuro', (0, 0, 0.010), (0, 0, 0), 0, 1))
    a = _ombrello('oA', 'plastica_nera', -0.04, 0.02, (4, -6), True)
    b = _ombrello('oB', 'p4_testata', 0.045, -0.02, (-5, 5), False)
    bpy.context.view_layer.update()
    return C.unisci('P4_Portaombrelli', p + [a, b])


def costruisci(contorno=True):
    C.collezione('P4 Ingresso')
    radici = [_pila_vaschette(), _registro(), _regolamento(), _portaombrelli()]
    pila, registro, regolamento, portaombrelli = radici
    cont = []
    if contorno:
        cont = C.plastico(-1.2, -0.9, 1.2, 0.0, muri=('N',), alto=1.9)
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('tavolo', (-0.2, -0.85, 0.70), (0.9, -0.4, 0.75), 'legno_chiaro', smussa=0.01))
        C.collezione('P4 Ingresso')

    def posa():
        regolamento.location = (-0.5, 0, 1.25)
        portaombrelli.location = (-0.95, -0.3, 0)
        pila.location = (0.05, -0.62, 0.75)
        registro.location = (0.55, -0.62, 0.75)
        registro.rotation_euler.z = math.radians(-10)
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=20, quota=20, lente=45, posa=posa, inquadra=radici, margine=0.9, lato=(1200, 1000))],
    }
