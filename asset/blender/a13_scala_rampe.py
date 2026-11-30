# A13 · Scala a rampe con corrimano (scale S1–S4): kit per comporre una scala a due rampe per piano.
# Dislivello fra i piani 3,50 m: due rampe da mezzo piano (1,75 m) con il pianerottolo in mezzo, girando a U
# attorno a un pozzo di 0,40 m. Rampa larga 1,20 m: 10 alzate da 17,5 cm e 9 pedate da 30 cm (2,70 m in pianta).
# Gradini in cemento con il paraspigolo giallo, corrimano a muro sul lato sinistro, ringhiera sul lato del pozzo.
#
# Oggetti per il gioco (due radici, tutte e due esportate nell'origine, niente parti mobili):
#   A13_Rampa         origine a terra (piano dove poggia il primo gradino), al centro dell'ingombro 1,20 × 2,70.
#                     Sale verso +Y: il primo gradino è a y = -1,35, l'ultima pedata (a +1,575) finisce a y = +1,35,
#                     dove comincia il pianerottolo. Ringhiera sul lato +X (pozzo), corrimano a muro sul lato -X.
#                     Sotto lo zero scende di 22 cm (la soletta della rampa entra nel solaio).
#   A13_Pianerottolo  origine sul piano di calpestio, al centro dell'ingombro 2,80 × 1,20 (soletta da 22 cm sotto).
#                     La rampa che arriva sta a sinistra (x da -1,40 a -0,20), quella che riparte a destra
#                     (x da +0,20 a +1,40), tutte e due sul lato -Y; in mezzo il pozzo, chiuso da un tratto di ringhiera.
# Per un piano: Rampa in (-0,80, 0, 0); Pianerottolo in (0, +1,95, +1,75); seconda Rampa ruotata di 180° in
# (+0,80, 0, +1,75); al piano sopra un Pianerottolo ruotato di 180° in (0, -1,95, +3,50).
import math
from mathutils import Vector
import bmesh
import comune as C

NOME = 'A13-scala-rampe'
LARGA = 1.20                  # larghezza della rampa
ALZ, PED, N = 0.175, 0.30, 10  # alzata, pedata, alzate per rampa
SOL = 0.22                    # spessore della soletta
POZZO = 0.40
Y0 = -(N - 1) * PED / 2       # piede della rampa
Y1 = -Y0
H_CORR = 0.90                 # altezza del corrimano sopra lo spigolo dei gradini
XR = LARGA / 2 - 0.05         # asse della ringhiera (lato pozzo)
XM = -LARGA / 2 + 0.075       # asse del corrimano a muro


# ---------------------------------------------------------------- attrezzi di questo file
def prisma(nome, profilo, x0, x1, mat, smussa=0.0, seg=2):
    """Profilo (y, z) chiuso, estruso lungo X da x0 a x1 (va bene anche concavo: i gradini)."""
    bm = bmesh.new()
    a = [bm.verts.new((x0, y, z)) for y, z in profilo]
    b = [bm.verts.new((x1, y, z)) for y, z in profilo]
    bm.faces.new(a)
    bm.faces.new(b[::-1])
    n = len(profilo)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], b[i], b[j], a[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), smussa, seg)


def asta(nome, p0, p1, r, mat, seg=10):
    """Tondino dritto da p0 a p1."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    ob = C.cil(nome, r, d.length, tuple((p0 + p1) / 2), mat, seg=seg)
    ob.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    return ob


def z_spigolo(y):
    """Quota della linea degli spigoli dei gradini (rampa)."""
    return ALZ + (y - Y0) * ALZ / PED


# ---------------------------------------------------------------- pezzi
def _rampa():
    p = []
    prof = [(Y0, -SOL), (Y0, ALZ)]
    for k in range(1, N):
        y = Y0 + k * PED
        prof += [(y, k * ALZ)]
        if k < N - 1:
            prof += [(y, (k + 1) * ALZ)]
    zf = (N - 1) * ALZ
    prof += [(Y1, zf - SOL)]
    p.append(prisma('gradini', prof, -LARGA / 2, LARGA / 2, 'cemento', smussa=0.012))
    # paraspigoli gialli su ogni gradino
    for k in range(1, N):
        y, z = Y0 + (k - 1) * PED, k * ALZ
        p.append(C.box_da(f'paraspigolo{k}', (-LARGA / 2 + 0.03, y - 0.012, z - 0.04), (LARGA / 2 - 0.03, y + 0.06, z + 0.008), 'giallo_sicurezza', smussa=0.004))
    # ringhiera sul lato del pozzo: pilastrino al piede, due bacchette per gradino, corrimano inclinato
    yp = Y0 + 0.06
    zc0 = z_spigolo(yp) + H_CORR
    p.append(C.box_da('pilastrino', (XR - 0.03, yp - 0.03, ALZ), (XR + 0.03, yp + 0.03, zc0 + 0.05), 'blu_letto', smussa=0.008))
    p.append(C.sfera('pomo', 0.04, (XR, yp, zc0 + 0.08), 'blu_letto', seg=12))
    for k in range(1, N):
        for dy in (0.10, 0.25):
            y = Y0 + (k - 1) * PED + dy
            if y < yp + 0.05:
                continue
            p.append(asta(f'bacchetta{k}_{dy}', (XR, y, k * ALZ), (XR, y, z_spigolo(y) + H_CORR - 0.01), 0.012, 'blu_letto', seg=8))
    # corrente basso che tiene le bacchette, parallelo alla rampa
    p.append(asta('corrente', (XR, yp, z_spigolo(yp) + 0.12), (XR, Y1, z_spigolo(Y1) + 0.12), 0.014, 'blu_letto', seg=8))
    p.append(asta('corrimano', (XR, yp, zc0), (XR, Y1, z_spigolo(Y1) + H_CORR), 0.028, 'ferro_scuro', seg=12))
    # corrimano a muro (il muro è il piano x = -0,60), con le mensoline e i terminali piegati verso il muro
    ya, yb = Y0 + 0.12, Y1 - 0.02
    za, zb = z_spigolo(ya) + H_CORR, z_spigolo(yb) + H_CORR
    p.append(asta('corrimano_muro', (XM, ya, za), (XM, yb, zb), 0.026, 'ferro_scuro', seg=12))
    p.append(asta('terminale', (XM, ya, za), (-LARGA / 2, ya, za), 0.026, 'ferro_scuro', seg=12))
    p.append(C.sfera('gomito', 0.026, (XM, ya, za), 'ferro_scuro', seg=12))
    for i, y in enumerate((Y0 + 0.55, 0.0, Y1 - 0.55)):
        z = z_spigolo(y) + H_CORR
        p.append(asta(f'mensola{i}', (-LARGA / 2, y, z - 0.07), (XM, y, z - 0.07), 0.012, 'ferro_scuro', seg=8))
        p.append(asta(f'mensola_su{i}', (XM, y, z - 0.07), (XM, y, z), 0.012, 'ferro_scuro', seg=8))
        p.append(C.cil(f'rosetta{i}', 0.035, 0.012, (-LARGA / 2 + 0.006, y, z - 0.07), 'ferro_scuro', asse='X'))
    return C.unisci('A13_Rampa', p)


def _pianerottolo():
    p = []
    L, P = 2 * LARGA + POZZO, LARGA
    p.append(C.box_da('soletta', (-L / 2, -P / 2, -SOL), (L / 2, P / 2, 0), 'cemento', smussa=0.012))
    # paraspigolo dove arriva la rampa di sinistra
    p.append(C.box_da('paraspigolo', (-L / 2 + 0.03, -P / 2 - 0.012, -0.04), (-POZZO / 2 - 0.03, -P / 2 + 0.06, 0.008), 'giallo_sicurezza', smussa=0.004))
    # ringhiera sul pozzo: dal pilastrino sinistro (dove finisce la rampa che arriva) al pilastrino della rampa che riparte
    y = -P / 2 + 0.05
    xa, xb = -POZZO / 2 - 0.05, POZZO / 2 + 0.05
    p.append(C.box_da('pilastrino', (xa - 0.03, y - 0.03, 0), (xa + 0.03, y + 0.03, H_CORR + 0.05), 'blu_letto', smussa=0.008))
    p.append(C.sfera('pomo', 0.04, (xa, y, H_CORR + 0.08), 'blu_letto', seg=12))
    p.append(asta('corrimano', (xa, y, H_CORR), (xb, y, H_CORR), 0.028, 'ferro_scuro', seg=12))
    p.append(asta('corrente', (xa, y, 0.12), (xb, y, 0.12), 0.014, 'blu_letto', seg=8))
    for i, x in enumerate((-0.09, 0.03, 0.15)):
        p.append(asta(f'bacchetta{i}', (x, y, 0), (x, y, H_CORR - 0.01), 0.012, 'blu_letto', seg=8))
    return C.unisci('A13_Pianerottolo', p)


def costruisci(contorno=True):
    C.collezione('A13 Scala a rampe')
    rampa = _rampa()
    pian = _pianerottolo()

    cont = []
    copie = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        # vano scala: pavimento, muro di fondo e i due muri di fianco (dove si attaccano i corrimano a muro)
        X0, X1 = -LARGA - POZZO / 2, LARGA + POZZO / 2
        cont += C.plastico(X0, -2.4, X1, Y1 + LARGA, muri=('N', 'W', 'E'), alto=4.4, zoccolo=1.2)
        cont.append(C.manichino((0.8, -1.75, 0)))
        # seconda rampa: copia solo per la scena
        for nome, sorg in (('rampa2', rampa),):
            c = sorg.copy()
            c.name = nome
            C._coll.objects.link(c)
            copie.append(c)
        cont += copie

    def posa():
        for o in cont:
            o.hide_render = False
        rampa.location = (-0.80, 0, 0)
        rampa.rotation_euler.z = 0
        pian.location = (0, Y1 + LARGA / 2, N * ALZ)
        pian.rotation_euler.z = 0
        copie[0].location = (0.80, 0, N * ALZ)
        copie[0].rotation_euler.z = math.pi

    def posa_pezzi():
        for o in cont:
            o.hide_render = True
        rampa.location = (-1.0, 0, 0)
        rampa.rotation_euler.z = math.radians(-90)
        pian.location = (1.2, 0, SOL)
        pian.rotation_euler.z = math.radians(-90)

    return {
        'nome': NOME, 'radici': [rampa, pian], 'contorno': cont, 'pezzi': {},
        'viste': [
            dict(nome='', azimut=10, quota=58, lente=50, posa=posa, inquadra=[rampa, pian] + cont, margine=0.9, lato=(1200, 1200)),
            dict(nome='pezzi', azimut=28, quota=22, lente=50, posa=posa_pezzi, inquadra=[rampa, pian], margine=0.88, lato=(1200, 900)),
        ],
    }
