# Animazioni dei personaggi · fotogrammi chiave calcolati per script, scritti come AnimationLibrary di Godot.
# Non è un asset: il nome non comincia con lettera+numero, così genera.py non lo prende per un oggetto dell'elenco.
#
#   python asset/blender/animazioni.py      → gioco/modelli/personaggi/animazioni.tres (e la copia in asset/modelli/personaggi/)
#
# Le animazioni sono fatte sullo scheletro del personaggio di riferimento (scheletro.RIFERIMENTO: corporatura media,
# 1,60 m, scala 1) e valgono per tutti, perché tutti hanno le stesse ossa con la stessa rotazione di riposo (vedi
# scheletro.py):
#   - per ogni osso una traccia di sola rotazione (rotazione locale, nelle assi del modello);
#   - per il bacino (Hips) anche la posizione, che in Godot si moltiplica per Skeleton3D.motion_scale = scala del
#     personaggio (anca / anca del riferimento: la scala delle gambe, fra 0,97 e 1,11): bacino, ginocchia e caviglie
#     di ognuno stanno a scala volte quelli del riferimento, così i piedi restano a terra.
# Figurine-giocattolo: gambe corte (anca a 41 cm), braccia di 0,52 m, testa grande, pancia larga. A riposo l'omero
# sta scostato dal corpo (una quarantina di gradi) perché il gomito passi fuori dalla pancia, e l'avambraccio si
# richiude verso il fianco (CHIUDE): le mani stanno vicine ai fianchi; i passi sono corti e fitti.
# Le andature sono sul posto (il nodo lo sposta chi lo usa). Con la scala s un ciclo percorre s volte la strada del
# riferimento: Personaggio lo suona a velocità 1/s, così i piedi non scivolano e la velocità a terra è quella scritta
# in VELOCITA (passo più svelto per i bassi, più lento per gli alti).
#
# Assi (quelli del modello nel .glb, in Godot): X a sinistra del personaggio, Y in alto, Z davanti.
# Rotazioni in gradi: beccheggio attorno a X (+ in avanti: si piega in avanti, la testa annuisce), imbardata
# attorno a Y (+ verso sinistra), rollio attorno a Z (+ verso destra).
#
# Ogni animazione è una funzione del tempo che dà i «comandi» della posa (posizione e rotazione del bacino, curva
# della colonna, testa, dove stanno caviglie e polsi): gambe e braccia si risolvono con la cinematica inversa a due
# ossa, così i piedi restano dove devono stare anche quando il bacino si muove.
import math
import os
import sys

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import bpy  # noqa: F401  (porta mathutils)
from mathutils import Vector, Quaternion, Matrix
import personaggi as P
import scheletro as S

FPS = 30
RADICE = os.path.dirname(os.path.dirname(QUI))
USCITE = [os.path.join(RADICE, 'gioco', 'modelli', 'personaggi', 'animazioni.tres'),
          os.path.join(RADICE, 'asset', 'modelli', 'personaggi', 'animazioni.tres')]

# velocità a terra dei cicli che si spostano (m/s, per il personaggio di riferimento a velocità 1): le stesse della
# simulazione (routine.json, «velocita»: passo 1,3, corsa 2,1, straccio 0,45…), che suona le andature a velocità 1
VELOCITA = {
    'cammina': 1.3, 'corri': 2.1, 'accovacciato_cammina': 0.7, 'spingi': 1.0, 'porta_in_braccio': 1.0,
    'strofina': 0.45, 'corri_urgente': 2.1, 'sali_scala_a_pioli': 0.43, 'porta_borsa': 1.3,
}
PASSO_PIOLI = 0.29          # come la scala alla marinara A16 (0,29 m veri per la scala delle altezze, nel modello)

# ---------------------------------------------------------------- scheletro di riferimento, in assi di Godot
_M = S.Misure(P.Corpo(S.RIFERIMENTO['altezza'], S.RIFERIMENTO['corporatura'], 'pelle_2'))


def _g(v):
    return Vector((v.x, v.z, -v.y))


POS = {b: _g(_M.giunture[b]) for b in S.NOMI_OSSA}
PADRE = dict(S.OSSA)
OFF = {b: POS[b] - (POS[PADRE[b]] if PADRE[b] else Vector()) for b in S.NOMI_OSSA}
BACINO = POS['Hips'].y                  # il bacino in piedi, a gambe tese (0,4625)
CAVIGLIA = POS['LeftFoot'].copy()       # la caviglia sinistra a riposo (0,136; 0,13; -0,01)
SPALLA = POS['LeftUpperArm'] - POS['UpperChest']    # il perno del braccio sinistro nel riferimento del petto
BRACCIO = OFF['LeftLowerArm'].length + OFF['LeftHand'].length     # dalla spalla al polso (0,366)
LATI = (('Left', 1), ('Right', -1))
LATO = {'Left': 's', 'Right': 'd'}      # i comandi usano s (sinistra) e d (destra): gs, gd, bs, bd, clav_s, clav_d
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
avvisi = {}         # 'animazione arto' → di quanti mm al massimo il bersaglio era fuori portata


def q(asse, gradi):
    return Quaternion(asse, math.radians(gradi))


def eul(p=0.0, y=0.0, r=0.0):
    """Beccheggio, imbardata, rollio in gradi → quaternione (prima il rollio, poi il beccheggio, poi l'imbardata)."""
    return q(Y, y) @ q(X, p) @ q(Z, r)


def specchia_q(qq):
    """La rotazione speculare rispetto al piano YZ (sinistra ↔ destra)."""
    return Quaternion((qq.w, qq.x, -qq.y, -qq.z))


def mx(v, s):
    """Vettore per il lato s (+1 sinistra, -1 destra): x cambia segno a destra."""
    return Vector((v[0] * s, v[1], v[2]))


def orienta(v0, s0, v1, s1):
    """Rotazione che porta la direzione v0 su v1 e il verso s0 (ortogonalizzato) su s1 (ortogonalizzato)."""
    a0 = v0.normalized()
    b0 = (s0 - a0 * s0.dot(a0)).normalized()
    a1 = v1.normalized()
    b1 = s1 - a1 * s1.dot(a1)
    if b1.length < 1e-6:
        b1 = a1.orthogonal()
    b1.normalize()
    M0 = Matrix((a0, b0, a0.cross(b0))).transposed()
    M1 = Matrix((a1, b1, a1.cross(b1))).transposed()
    return (M1 @ M0.transposed()).to_quaternion()


def liscio(t):
    t = min(1.0, max(0.0, t))
    return t * t * (3 - 2 * t)


def lerp(a, b, t):
    if isinstance(a, dict):
        return {k: lerp(a[k], b[k], t) if k in b else a[k] for k in a}
    if isinstance(a, Quaternion):
        return a.slerp(b, t)
    if isinstance(a, Vector):
        return a.lerp(b, t)
    if isinstance(a, (tuple, list)):
        return tuple(lerp(x, y, t) for x, y in zip(a, b))
    if isinstance(a, str):
        return a if t < 0.5 else b
    return a + (b - a) * t


def sequenza(chiavi, t, morbido=liscio):
    """Comandi interpolati fra le chiavi [(tempo, comandi), ...] (fermi prima della prima e dopo l'ultima)."""
    if t <= chiavi[0][0]:
        return chiavi[0][1]
    for (t0, c0), (t1, c1) in zip(chiavi, chiavi[1:]):
        if t <= t1:
            return lerp(c0, c1, morbido((t - t0) / (t1 - t0)))
    return chiavi[-1][1]


# ---------------------------------------------------------------- la posa
class Posa:
    def __init__(self):
        self.r = {b: Quaternion() for b in S.NOMI_OSSA}
        self.bacino = POS['Hips'].copy()

    def globali(self):
        R, Pp = {}, {}
        for b, padre in S.OSSA:
            if padre is None:
                R[b], Pp[b] = self.r[b], self.bacino.copy()
            else:
                R[b] = R[padre] @ self.r[b]
                Pp[b] = Pp[padre] + R[padre] @ OFF[b]
        return R, Pp


def _arto(posa, Rpadre, A, a, b, K, W, s0, polo, b_sup, b_inf):
    """Mette le due ossa di un arto con la giuntura in K e la punta in W (A = radice, a e b i vettori di riposo)."""
    Ru = orienta(a, s0, K - A, polo)
    Rf = orienta(b, s0, W - K, polo)
    posa.r[b_sup] = Rpadre.inverted() @ Ru
    posa.r[b_inf] = Ru.inverted() @ Rf
    return Rf


def _ik(A, W, L1, L2, polo, nome):
    d = W - A
    dist = d.length
    if dist > L1 + L2 - 1e-4:
        avvisi[nome] = max(avvisi.get(nome, 0), round(1000 * (dist - L1 - L2)))
    dist = min(max(dist, abs(L1 - L2) + 1e-3), L1 + L2 - 1e-4)
    dn = d.normalized()
    pp = polo - dn * polo.dot(dn)
    if pp.length < 1e-6:
        pp = dn.orthogonal()
    pp.normalize()
    ca = (L1 * L1 + dist * dist - L2 * L2) / (2 * L1 * dist)
    sa = math.sqrt(max(0.0, 1 - ca * ca))
    K = A + dn * (L1 * ca) + pp * (L1 * sa)
    return K, A + dn * dist, pp


def _tronco(c):
    """La posa del solo tronco (bacino, colonna, testa, clavicole) dai comandi c."""
    p = Posa()
    p.bacino = Vector(c.get('bacino', (0, BACINO, 0)))
    p.r['Hips'] = c.get('bacino_q', Quaternion()) @ eul(*c.get('bacino_r', (0, 0, 0)))
    col = c.get('colonna', (0, 0, 0))
    for b, f in (('Spine', 0.34), ('Chest', 0.36), ('UpperChest', 0.30)):
        p.r[b] = eul(col[0] * f, col[1] * f, col[2] * f)
    p.r['Neck'] = eul(*c.get('collo', (0, 0, 0)))
    p.r['Head'] = eul(*c.get('testa', (0, 0, 0)))
    for L, s in LATI:
        alza, avanti = c.get('clav_' + LATO[L], (0, 0))
        # sinistra: alzare è +Z, portare avanti è -Y; a destra il contrario
        p.r[L + 'Shoulder'] = q(Y, -avanti * s) @ q(Z, alza * s)
    return p


def al_mondo(c):
    """Comandi con i bersagli delle braccia portati nel riferimento del modello (mondo = 1), usando il tronco di
    questi stessi comandi: così si possono interpolare chiavi con riferimenti diversi."""
    p = _tronco(c)
    R, Pp = p.globali()
    Rpc, Opc = R['UpperChest'], Pp['UpperChest']
    n = dict(c)
    for L, s in LATI:
        br = c.get('b' + LATO[L])
        if br is None:
            continue
        br = dict(br)
        if 'omero' in br:
            br = in_ik(br, s)
        m = br.get('mondo', 0.0)
        w = Vector(br['polso'])
        pl = Vector(br.get('polo', (0.3 * s, -0.4, -1)))
        br['polso'] = tuple((Opc + Rpc @ w).lerp(w, m))
        br['polo'] = tuple((Rpc @ pl).lerp(pl, m))
        br['mondo'] = 1.0
        n['b' + LATO[L]] = br
    return n


def azione(chiavi, t):
    """Come sequenza, ma con le braccia interpolate nel riferimento del modello."""
    return sequenza([(tt, al_mondo(c)) for tt, c in chiavi], t)


def costruisci(c, nome='?'):
    """Dai comandi c alla posa (rotazioni locali e posizione del bacino)."""
    p = _tronco(c)
    R, Pp = p.globali()
    # gambe
    for L, s in LATI:
        g = c.get('g' + LATO[L])
        if g is None:
            continue
        A = Pp[L + 'UpperLeg']
        a, b = OFF[L + 'LowerLeg'], OFF[L + 'Foot']
        if 'piede_q' in g:
            Rp = g['piede_q']
        else:
            pb, py, pr = g.get('piede', (0, 0, 0))
            Rp = q(Y, py * s) @ q(X, -pb) @ q(Z, -pr * s)
        polo = Vector(g['polo']) if 'polo' in g else (q(Y, g.get('piede', (0, 0, 0))[1] * s * 0.6) @ Z)
        if 'coscia' in g:          # per direzioni
            K = A + Vector(g['coscia']).normalized() * a.length
            W = K + Vector(g['stinco']).normalized() * b.length
            pp = polo
        else:
            K, W, pp = _ik(A, Vector(g['caviglia']), a.length, b.length, polo, f'{nome} gamba {L}')
        Rs = _arto(p, R['Hips'], A, a, b, K, W, Z, pp, L + 'UpperLeg', L + 'LowerLeg')
        p.r[L + 'Foot'] = Rs.inverted() @ Rp
        p.r[L + 'Toes'] = q(X, -g.get('dita', 0.0))
    # braccia
    R, Pp = p.globali()
    Rpc, Opc = R['UpperChest'], Pp['UpperChest']
    for L, s in LATI:
        br = c.get('b' + LATO[L])
        if br is None:
            continue
        A = Pp[L + 'UpperArm']
        a, b = OFF[L + 'LowerArm'], OFF[L + 'Hand']
        m = br.get('mondo', 0.0)        # 0: bersagli nel riferimento del petto, 1: in quello del modello
        pl = Vector(br.get('polo', (0.3 * s, -0.4, -1)))
        polo = (Rpc @ pl).lerp(pl, m)
        if 'omero' in br:          # per direzioni, nel riferimento del petto
            K = A + (Rpc @ Vector(br['omero'])).normalized() * a.length
            av = (Rpc @ Vector(br['avambraccio'])).normalized()
            W = K + av * b.length
            om = (K - A).normalized()
            gp = -(av - om * av.dot(om))
            pp = gp.normalized() if gp.length > 0.05 else polo
        else:
            w = Vector(br['polso'])
            W = (Opc + Rpc @ w).lerp(w, m)
            K, W, pp = _ik(A, W, a.length, b.length, polo, f'{nome} braccio {L}')
        Rf = _arto(p, R[L + 'Shoulder'], A, a, b, K, W, Vector((0, 0, -1)), pp, L + 'UpperArm', L + 'LowerArm')
        mh = eul(*br.get('mano', (0, 0, 0)))
        p.r[L + 'Hand'] = mh if s > 0 else specchia_q(mh)
    return p


# le braccia a riposo: quanto si scosta dai fianchi l'omero (gradi dalla verticale: il gomito passa fuori dalla
# pancia), quanto vanno avanti, e di quanto l'avambraccio si richiude verso il corpo sotto il gomito (le mani
# tornano vicino ai fianchi invece di allontanarsi), da fermi e camminando
APERTURA = 46.0
AVANTI = 4.0
APERTURA_PASSO = 45.0
CHIUDE = 30.0


def appeso(s, apertura=None, avanti=None, gomito=24.0, mano=(0, 0, 0)):
    """Braccio a riposo lungo il fianco (per direzioni, nel riferimento del petto): scostato quanto basta perché la
    pancia della figurina ci passi in mezzo."""
    a = math.radians(APERTURA if apertura is None else apertura)
    om = Vector((math.sin(a) * s, -math.cos(a), math.sin(math.radians(AVANTI if avanti is None else avanti))))
    g = math.radians(gomito)
    av = (om.normalized() * math.cos(g) + Vector((0, 0, 1)) * math.sin(g)) + Vector((0.04 * s, 0, 0))
    av = q(Z, -CHIUDE * s) @ av
    return dict(omero=tuple(om), avambraccio=tuple(av), mano=mano)


def polso_da(c_braccio, s):
    """Dove sta il polso (riferimento del petto) per un braccio dato per direzioni: serve a passare all'IK."""
    A = POS[('Left' if s > 0 else 'Right') + 'UpperArm'] - POS['UpperChest']
    L1, L2 = OFF['LeftLowerArm'].length, OFF['LeftHand'].length
    K = A + Vector(c_braccio['omero']).normalized() * L1
    return tuple(K + Vector(c_braccio['avambraccio']).normalized() * L2)


def in_ik(c_braccio, s, polo=None):
    # il gomito dalla parte dell'omero: a riposo è dove lo mette il braccio per direzioni, fuori dalla pancia
    if polo is None:
        polo = tuple(Vector(c_braccio['omero']).normalized())
    return dict(polso=polso_da(c_braccio, s), polo=polo, mano=c_braccio.get('mano', (0, 0, 0)), mondo=0.0)


# ---------------------------------------------------------------- piedi: rotolare sul tallone e sulla pianta
# nel riferimento del piede (dalla caviglia): il tallone a terra e la pianta (sotto le dita) a terra; scarpe grandi e
# tonde, lunghe 37 cm
TALLONE = Vector((0, -0.13, -0.10))
PIANTA = Vector((0, -0.13, 0.11))
PUNTA = Vector((0, -0.11, 0.225))        # la punta della scarpa
DITA = OFF['LeftToes'] * 1.0             # la giuntura delle dita (alta 5,5 cm da terra)
DITA.x = 0.0


def piede_a_terra(x, z_tallone, beccheggio, yaw=0.0):
    """Caviglia di un piede appoggiato con il tallone (a terra) in z_tallone; beccheggio > 0 punta in su (gira sul
    tallone), < 0 tallone alzato (gira sulla giuntura delle dita, che resta ferma dov'era col piede piatto)."""
    r = q(Y, yaw) @ q(X, -beccheggio)
    if beccheggio >= 0:
        perno = Vector((x, 0, z_tallone))
        return perno - r @ TALLONE
    # col tallone alzato il piede gira sulla giuntura delle dita, che restano piatte e ferme a terra
    perno = Vector((x, 0, z_tallone)) + q(Y, yaw) @ (DITA - TALLONE)
    perno.y = DITA.y - TALLONE.y
    return perno - r @ DITA


# ---------------------------------------------------------------- andature
def andatura(t, T, v, beta, quota, su_giu=0.008, ondeggia=0.014, alza=0.045, tallone=16.0, punta=28.0, largo=0.125,
             inclina=4.0, bacino_gira=5.0, bacino_rolla=4.0, petto_gira=7.0, centro=0.01, fase_bassa=None,
             braccia=None, testa=(0, 0, 0), collo=(0, 0, 0), extra=None, piedi_yaw=6.0, ginocchia_fuori=0.0, colonna=None,
             calcio=0.0, ginocchio_su=0.0):
    """Comandi di un ciclo di passi sul posto. φ = 0: tallone sinistro a terra davanti.
    calcio: quanto sale il tallone dietro appena il piede si stacca (corsa); ginocchio_su: quanto il piede passa alto
    davanti prima di appoggiare (il ginocchio che spinge in avanti)."""
    phi = (t / T) % 1.0
    D = v * beta * T                       # quanto scorre all'indietro un piede appoggiato
    c = {}
    bassa = (beta - 0.5) / 2 if fase_bassa is None else fase_bassa
    y = quota - su_giu * math.cos(4 * math.pi * (phi - bassa))
    x = ondeggia * math.cos(2 * math.pi * (phi - beta / 2))
    c['bacino'] = (x, y, 0.0)
    c['bacino_r'] = (inclina * 0.4, -bacino_gira * math.cos(2 * math.pi * phi), bacino_rolla * math.cos(2 * math.pi * (phi - beta / 2)))
    col = colonna or (inclina * 0.6, 0, 0)
    c['colonna'] = (col[0], col[1] + petto_gira * math.cos(2 * math.pi * phi), col[2] - bacino_rolla * 0.7 * math.cos(2 * math.pi * (phi - beta / 2)))
    c['collo'] = collo
    c['testa'] = (testa[0] - inclina * 0.5, testa[1] - petto_gira * 0.3 * math.cos(2 * math.pi * phi), testa[2] - bacino_rolla * 0.3 * math.cos(2 * math.pi * (phi - beta / 2)))
    zh0 = centro + TALLONE.z + D / 2       # z del tallone quando appoggia
    for L, s in LATI:
        f = (phi + (0 if s > 0 else 0.5)) % 1.0
        xf = largo * s
        yaw = piedi_yaw * s
        if f < beta:
            tau = f / beta
            zt = zh0 - D * tau
            if tau < 0.18:
                b = tallone * (1 - liscio(tau / 0.18))
            elif tau < 0.55:
                b = 0.0
            else:
                b = -punta * ((tau - 0.55) / 0.45) ** 1.6
            A = piede_a_terra(xf, zt, b, yaw)
            dita = -b if b < 0 else 0.0
        else:
            sig = (f - beta) / (1 - beta)
            A0 = piede_a_terra(xf, zh0 - D, -punta, yaw)
            A1 = piede_a_terra(xf, zh0, tallone, yaw)
            # tangenti in z (per unità di σ) uguali alla velocità del piede appoggiato: si stacca e si posa senza
            # strappi (all'inizio va ancora un po' indietro, alla fine arriva già all'indietro, come un piede vero)
            m0 = -v * (1 - beta) * T
            m1 = 0.6 * m0
            if calcio > 0:
                # arco di Bézier: il tallone sale dietro, poi il ginocchio porta il piede avanti e lo cala sul tallone
                P1 = A0 + Vector((0, calcio, m0 / 3))
                P2 = A1 + Vector((0, ginocchio_su, -m1 / 3))
                u = sig
                A = A0 * (1 - u) ** 3 + P1 * (3 * (1 - u) ** 2 * u) + P2 * (3 * (1 - u) * u * u) + A1 * u ** 3
                b = -punta - 20 * math.sin(math.pi * min(1.0, sig * 1.6)) + (tallone + punta) * liscio((sig - 0.35) / 0.65)
            else:
                s2, s3 = sig * sig, sig * sig * sig
                z = (2 * s3 - 3 * s2 + 1) * A0.z + (s3 - 2 * s2 + sig) * m0 + (-2 * s3 + 3 * s2) * A1.z + (s3 - s2) * m1
                A = A0.lerp(A1, liscio(sig))
                A.z = z
                A.y += alza * math.sin(math.pi * sig) ** 0.9
                b = -punta + (tallone + punta) * liscio((sig - 0.15) / 0.85) - 14 * math.sin(math.pi * sig) * (1 - sig)
            # la punta non deve strisciare né entrare nel pavimento
            r = q(Y, yaw) @ q(X, -b)
            basso = min((A + r @ P_).y for P_ in (TALLONE, PIANTA, PUNTA))
            minimo = 0.015 * math.sin(math.pi * min(1.0, sig * 1.5)) ** 0.5
            if basso < minimo:
                A.y += minimo - basso
            dita = punta * (1 - liscio(sig / 0.3))
        polo = (ginocchia_fuori * s, 0, 1)
        c['g' + LATO[L]] = dict(caviglia=tuple(A), piede=(b, yaw, 0), dita=dita, polo=polo)
    if braccia:
        braccia(c, phi)
    if extra:
        extra(c, phi)
    return c


def braccia_oscillanti(ampiezza=24.0, gomito=(24, 46), apertura=None, avanti=None):
    def f(c, phi):
        aper = APERTURA_PASSO if apertura is None else apertura
        avan = AVANTI if avanti is None else avanti
        for L, s in LATI:
            a = -ampiezza * math.cos(2 * math.pi * phi) * s       # avanti (+) / indietro (-)
            av = math.radians(avan + a)
            ap = math.radians(aper)
            om = Vector((math.sin(ap) * s, -math.cos(ap) * math.cos(av), math.cos(ap) * math.sin(av)))
            g = math.radians(gomito[0] + (gomito[1] - gomito[0]) * max(0.0, a / ampiezza))
            avm = om * math.cos(g) + Vector((0, om.z, -om.y)).normalized() * math.sin(g)
            avm = q(Z, -CHIUDE * s) @ (avm + Vector((0.03 * s, 0, 0)))
            c['b' + LATO[L]] = dict(omero=tuple(om), avambraccio=tuple(avm), mano=(0, 0, -8))
    return f


def braccia_corsa(ampiezza=40.0, centro=-6.0, gomito=(84.0, 110.0), dentro=-0.08, apertura=42.0):
    """Braccia della corsa: gomiti piegati, il braccio va più indietro che avanti; davanti il gomito si chiude e la
    mano sale verso il petto, un po' verso il mezzo."""
    def f(c, phi):
        for L, s in LATI:
            k = -math.cos(2 * math.pi * phi) * s                  # +1 tutto avanti, -1 tutto indietro
            av = math.radians(centro + ampiezza * k)
            ap = math.radians(apertura)
            om = Vector((math.sin(ap) * s, -math.cos(ap) * math.cos(av), math.cos(ap) * math.sin(av)))
            g = math.radians(gomito[0] + (gomito[1] - gomito[0]) * (0.5 + 0.5 * k))
            perp = Vector((0, om.z, -om.y))          # perpendicolare all'omero, verso il davanti
            avm = om * math.cos(g) + perp.normalized() * math.sin(g)
            avm += Vector((-dentro * s * (0.6 + 0.4 * k), 0, 0))
            c['b' + LATO[L]] = dict(omero=tuple(om), avambraccio=tuple(avm), mano=(0, 0, 10))
    return f


# ---------------------------------------------------------------- pose fisse e azioni
def in_piedi(t=0.0, T=4.0, respiro=1.0):
    """Posa del fermo: peso un po' su una gamba, braccia scostate dai fianchi, respiro e sguardo che si muove."""
    w = 2 * math.pi * t / T
    c = dict(
        bacino=(0.006 * math.sin(w), BACINO - 0.006 + 0.001 * math.sin(2 * w), 0.0),
        bacino_r=(2.0, 1.5 * math.sin(w), 1.2 * math.sin(w)),
        colonna=(1.0 + 0.8 * respiro * math.sin(2 * w), -1.0 * math.sin(w), -1.0 * math.sin(w)),
        collo=(0, 0, 0),
        testa=(-1.0 + respiro * math.sin(2 * w + 1), 5.0 * math.sin(w + 1.2) * respiro, 0.6 * math.sin(w)),
        gs=dict(caviglia=(0.14, CAVIGLIA.y, -0.005), piede=(0, 8, 0), polo=(0.15, 0, 1)),
        gd=dict(caviglia=(-0.14, CAVIGLIA.y, 0.008), piede=(0, 8, 0), polo=(-0.15, 0, 1)),
        bs=appeso(1, APERTURA + 1.5 * math.sin(2 * w) * respiro),
        bd=appeso(-1, APERTURA + 1.5 * math.sin(2 * w) * respiro),
    )
    return c


def in_piedi_ik(t=0.0, T=4.0, respiro=1.0):
    """Come in_piedi ma con le braccia per cinematica inversa (per le azioni che partono e finiscono lì)."""
    c = in_piedi(t, T, respiro)
    c['bs'] = in_ik(c['bs'], 1)
    c['bd'] = in_ik(c['bd'], -1)
    return c


def con(c, **mod):
    """Copia dei comandi c con alcune voci cambiate (i dizionari di gambe e braccia si aggiornano, non si sostituiscono)."""
    n = dict(c)
    for k, v in mod.items():
        if isinstance(v, dict) and isinstance(n.get(k), dict) and not v.get('_nuovo'):
            d = dict(n[k])
            d.update(v)
            n[k] = d
        else:
            n[k] = {a: b for a, b in v.items() if a != '_nuovo'} if isinstance(v, dict) else v
    return n


def respiro(c, t, T, ampiezza=1.0, colonna=True):
    w = 2 * math.pi * t / T
    n = dict(c)
    if colonna:
        col = n.get('colonna', (0, 0, 0))
        n['colonna'] = (col[0] + ampiezza * math.sin(w), col[1], col[2])
    te = n.get('testa', (0, 0, 0))
    n['testa'] = (te[0] - 0.5 * ampiezza * math.sin(w + 0.6), te[1], te[2])
    return n


# a terra, steso sulla schiena: la testa verso la schiena del personaggio (-Z del modello), i piedi verso il davanti
STESO = q(X, -90)
A_TERRA_DIETRO = 0.15       # a terra (dopo una caduta all'indietro) il bacino sta 15 cm dietro l'origine
SCHIENA = 0.17              # da steso sulla schiena il bacino sta tanto sopra il piano (mezza pancia)


def steso_a_terra(t=0.0, T=4.0):
    d = A_TERRA_DIETRO
    c = dict(
        bacino=(0.0, SCHIENA, -d), bacino_q=STESO, bacino_r=(0, 0, 4),
        colonna=(-4, 0, 6), collo=(20, 0, 0), testa=(6, -34, 8),
        gs=dict(caviglia=(0.20, 0.11, 0.30 - d), piede_q=STESO @ q(Z, 25) @ q(X, 30), polo=(0.6, 1, 0)),
        gd=dict(caviglia=(-0.24, 0.14, 0.22 - d), piede_q=STESO @ q(Z, -55) @ q(X, 20), polo=(-1, 0.7, 0)),
        bs=dict(polso=(0.42, 0.07, -0.40 - d), mondo=1.0, polo=(0.4, 1.0, 0.2), mano=(-80, 0, 0)),
        bd=dict(polso=(-0.42, 0.08, -0.66 - d), mondo=1.0, polo=(-1.0, 0.6, 0.4), mano=(-70, 0, 0)),
    )
    return respiro(c, t, T, 0.8)


def sdraiato_a_letto(t=0.0, T=5.0):
    c = dict(
        bacino=(0.0, SCHIENA, 0.0), bacino_q=STESO,
        colonna=(0, 0, 0), collo=(26, 0, 0), testa=(4, 4, 0),
        gs=dict(caviglia=(0.13, 0.10, 0.31), piede_q=STESO @ q(Z, 12) @ q(X, 18), polo=(0.3, 1, 0)),
        gd=dict(caviglia=(-0.13, 0.10, 0.31), piede_q=STESO @ q(Z, -12) @ q(X, 18), polo=(-0.3, 1, 0)),
        bs=dict(polso=(0.31, 0.24, -0.22), mondo=1.0, polo=(1, 0.3, 0), mano=(0, 0, -60)),
        bd=dict(polso=(-0.31, 0.25, -0.20), mondo=1.0, polo=(-1, 0.3, 0), mano=(0, 0, -60)),
    )
    return respiro(c, t, T, 1.2)


# seduto: sedile alto SEDILE centrato sull'origine. Le gambe sono corte: la figurina si siede sul davanti del sedile,
# con le cosce in giù e le punte dei piedi che arrivano (quasi) a terra
SEDILE = 0.44


def seduto_su_sedia(t=0.0, T=4.0, respiro_=1.0):
    """Seduto su una sedia o una panca alta SEDILE, con il sedile centrato sull'origine."""
    c = dict(
        bacino=(0.0, SEDILE + 0.10, 0.10), bacino_r=(-6, 0, 0),
        colonna=(8, 0, 0), collo=(0, 0, 0), testa=(-3, 0, 0),
        gs=dict(caviglia=(0.14, 0.29, 0.23), piede=(-45, 6, 0), polo=(0.1, 0, 1)),
        gd=dict(caviglia=(-0.14, 0.29, 0.24), piede=(-45, 6, 0), polo=(-0.1, 0, 1)),
        bs=dict(polso=(0.24, SEDILE + 0.29, 0.29), mondo=1.0, polo=(1, -0.2, -0.3), mano=(0, 0, -20)),
        bd=dict(polso=(-0.24, SEDILE + 0.29, 0.30), mondo=1.0, polo=(-1, -0.2, -0.3), mano=(0, 0, -20)),
    )
    return respiro(c, t, T, respiro_)


def accovacciato_fermo(t=0.0, T=3.0):
    """Accovacciato per passare sotto le cose basse: ginocchia piegate e busto molto in avanti, la testa (grande) giù."""
    c = dict(
        bacino=(0.0, 0.30, -0.07), bacino_r=(36, 0, 0),
        colonna=(26, 0, 0), collo=(-6, 0, 0), testa=(-10, 0, 0),
        gs=dict(caviglia=(0.16, CAVIGLIA.y, 0.07), piede=(0, 10, 0), polo=(0.35, 0, 1)),
        gd=dict(caviglia=(-0.16, CAVIGLIA.y, -0.04), piede=(-8, 10, 0), dita=0, polo=(-0.35, 0, 1)),
        bs=dict(polso=(0.28, -0.14, 0.24), polo=(1, -0.2, -0.5), mano=(0, 0, -10)),
        bd=dict(polso=(-0.27, -0.15, 0.23), polo=(-1, -0.2, -0.5), mano=(0, 0, -10)),
    )
    return respiro(c, t, T, 1.2)


# ---------------------------------------------------------------- l'elenco
ANIMAZIONI = {}       # nome → (durata, ciclo, funzione t → comandi, fps)


def anim(nome, durata, ciclo=True, fps=FPS):
    def reg(f):
        ANIMAZIONI[nome] = (durata, ciclo, f, fps)
        return f
    return reg


@anim('fermo', 4.0, fps=10)
def _fermo(t):
    return in_piedi(t, 4.0)


# passi corti e fitti: un ciclo (due passi) fa 0,6 m
T_CAMMINA = 0.46


@anim('cammina', T_CAMMINA, fps=60)
def _cammina(t):
    return andatura(t, T_CAMMINA, VELOCITA['cammina'], 0.56, BACINO - 0.022, su_giu=0.008, alza=0.045,
                    braccia=braccia_oscillanti())


T_CORRI = 0.44


@anim('corri', T_CORRI, fps=60)
def _corri(t):
    c = andatura(t, T_CORRI, VELOCITA['corri'], 0.34, BACINO - 0.035, su_giu=0.014, ondeggia=0.01, alza=0.0, tallone=8,
                 punta=32, largo=0.11, inclina=14, bacino_gira=9, petto_gira=12, centro=-0.02,
                 fase_bassa=0.18, braccia=braccia_corsa(), testa=(0, 0, 0), calcio=0.13, ginocchio_su=0.07,
                 colonna=(10, 0, 0))
    return c


@anim('accovacciato', 3.0, fps=10)
def _accovacciato(t):
    return accovacciato_fermo(t, 3.0)


T_ACC = 0.80


@anim('accovacciato_cammina', T_ACC)
def _acc_cammina(t):
    def braccia(c, phi):
        for L, s in LATI:
            w = math.sin(2 * math.pi * phi) * s
            c['b' + LATO[L]] = dict(polso=(0.28 * s, -0.14 + 0.02 * w, 0.23 + 0.02 * w), polo=(1 * s, -0.2, -0.5), mano=(0, 0, -10))
    c = andatura(t, T_ACC, VELOCITA['accovacciato_cammina'], 0.62, 0.32, su_giu=0.006, ondeggia=0.016, alza=0.05,
                 tallone=10, punta=22, largo=0.16, inclina=0, bacino_gira=4, petto_gira=4, centro=0.0,
                 braccia=braccia, ginocchia_fuori=0.35, colonna=(26, 0, 0), collo=(-6, 0, 0), testa=(-10, 0, 0))
    c['bacino_r'] = (36 + c['bacino_r'][0], c['bacino_r'][1], c['bacino_r'][2])
    x, y, z = c['bacino']
    c['bacino'] = (x, y, -0.06)
    return c


# azioni: partono e finiscono vicine al fermo; braccia per cinematica inversa nel riferimento del petto
BASE = in_piedi_ik(0.0, 4.0, respiro=0.0)


@anim('interagisci', 1.0, ciclo=False)
def _interagisci(t):
    tocca = con(BASE, colonna=(6, -8, 0), testa=(4, -10, 0), bacino_r=(2, -4, 0),
                bd=dict(polso=(-0.11, 0.17, 0.30), polo=(-1, -0.6, -0.4), mano=(0, 0, 10)))
    preme = con(tocca, bd=dict(polso=(-0.10, 0.17, 0.33), polo=(-1, -0.6, -0.4), mano=(0, 0, 18)))
    return azione([(0.0, BASE), (0.35, tocca), (0.47, preme), (0.62, tocca), (1.0, BASE)], t)


@anim('raccogli', 1.3, ciclo=False)
def _raccogli(t):
    giu = con(BASE, bacino=(0.0, 0.25, -0.10), bacino_r=(48, -6, 0), colonna=(32, -10, 0), collo=(-10, 0, 0), testa=(-8, -6, 0),
              gs=dict(caviglia=(0.16, CAVIGLIA.y, 0.05), piede=(0, 10, 0), polo=(0.45, 0, 1)),
              gd=dict(caviglia=(-0.15, CAVIGLIA.y, -0.05), piede=(0, 10, 0), polo=(-0.45, 0, 1)),
              bs=dict(polso=(0.27, -0.12, 0.22), polo=(1, 0, 0), mano=(0, 0, -20)),
              bd=dict(polso=(-0.14, 0.12, 0.30), mondo=1.0, polo=(-1, 0.2, 0), mano=(0, 0, 35)))
    preso = con(giu, bd=dict(polso=(-0.14, 0.13, 0.29), mondo=1.0, polo=(-1, 0.2, 0), mano=(0, 0, 15)))
    su = con(BASE, bd=dict(polso=(-0.14, -0.12, 0.27), polo=(-1, -0.6, -0.6), mano=(0, 0, 0), mondo=0.0))
    return azione([(0.0, BASE), (0.48, giu), (0.62, preso), (1.05, su), (1.3, BASE)], t)


GUARDIA = con(BASE, bacino=(0.0, BACINO - 0.02, -0.01), bacino_r=(4, -10, 0), colonna=(6, -6, 0), testa=(-4, 14, 0),
              gs=dict(caviglia=(0.14, CAVIGLIA.y, 0.07), piede=(0, 18, 0), polo=(0.2, 0, 1)),
              gd=dict(caviglia=(-0.15, CAVIGLIA.y, -0.06), piede=(0, 22, 0), polo=(-0.2, 0, 1)),
              bs=dict(polso=(0.12, 0.06, 0.29), polo=(1, -0.3, 0), mano=(0, 0, 0)),
              bd=dict(polso=(-0.11, 0.03, 0.28), polo=(-1, -0.3, 0), mano=(0, 0, 0)))


@anim('pugno', 0.7, ciclo=False)
def _pugno(t):
    carica = con(GUARDIA, bacino_r=(4, -22, 0), colonna=(6, -18, 0), testa=(-4, 34, 0),
                 bd=dict(polso=(-0.26, 0.02, 0.10), polo=(-1, -0.4, -0.3), mano=(0, 0, 0)))
    colpo = con(GUARDIA, bacino=(0.0, BACINO - 0.025, 0.01), bacino_r=(8, 10, 0), colonna=(10, 14, 0), testa=(-10, -20, 0),
                bd=dict(polso=(-0.20, 0.09, 0.34), polo=(-1, -0.3, 0), mano=(0, 0, 0)))
    return azione([(0.0, BASE), (0.12, GUARDIA), (0.22, carica), (0.32, colpo), (0.40, colpo), (0.58, GUARDIA), (0.7, BASE)], t)


@anim('colpo_con_attrezzo', 1.0, ciclo=False)
def _colpo(t):
    pronto = con(GUARDIA, bs=dict(polso=(0.27, -0.12, 0.20), polo=(0.8, -0.4, -0.6), mano=(0, 0, -10)))
    alza = con(pronto, bacino_r=(0, -14, 0), colonna=(-6, -16, 0), testa=(2, 22, 0),
               clav_d=(20, -4), bd=dict(polso=(-0.34, 0.30, -0.04), polo=(-1, 0.2, -0.5), mano=(0, 0, 35)))
    colpo = con(pronto, bacino=(0.0, BACINO - 0.03, 0.015), bacino_r=(12, 4, 0), colonna=(22, 4, 0), testa=(-18, 0, 0),
                bd=dict(polso=(-0.09, -0.10, 0.32), polo=(-1, -0.2, -0.3), mano=(0, 0, -20)))
    # a metà del colpo il braccio passa di fianco, fuori dalla testa e dalla pancia
    mezzo = con(colpo, bacino_r=(6, -4, 0), colonna=(8, -6, 0), testa=(-6, 10, 0),
                bd=dict(polso=(-0.36, 0.12, 0.18), polo=(-1, 0, -0.3), mano=(0, 0, 10)))
    return azione([(0.0, BASE), (0.12, pronto), (0.42, alza), (0.49, mezzo), (0.55, colpo), (0.66, colpo), (1.0, BASE)], t)


@anim('a_terra', 4.0, fps=8)
def _a_terra(t):
    return steso_a_terra(t, 4.0)


@anim('seduto', 4.0, fps=8)
def _seduto(t):
    return seduto_su_sedia(t, 4.0)


@anim('sdraiato', 5.0, fps=8)
def _sdraiato(t):
    return sdraiato_a_letto(t, 5.0)


# banco da lavoro alto 0,88 m nel modello (0,90 veri per la scala delle altezze), bordo a 0,29 m davanti
@anim('lavora_in_piedi', 2.4, fps=15)
def _lavora(t):
    w = 2 * math.pi * t / 2.4
    c = con(BASE, bacino=(0.0, BACINO - 0.012, -0.02), bacino_r=(5, 0, 0), colonna=(12 + 1.5 * math.sin(2 * w), 3 * math.sin(w), 0),
            collo=(4, 0, 0), testa=(12, 4 * math.sin(w), 0),
            gs=dict(caviglia=(0.15, CAVIGLIA.y, 0.0), piede=(0, 10, 0), polo=(0.2, 0, 1)),
            gd=dict(caviglia=(-0.15, CAVIGLIA.y, -0.01), piede=(0, 10, 0), polo=(-0.2, 0, 1)),
            bs=dict(polso=(0.16, 0.92 + 0.012 * math.sin(2 * w), 0.35 + 0.03 * math.sin(w)), mondo=1.0, polo=(1, -0.5, -0.5), mano=(0, 0, -15)),
            bd=dict(polso=(-0.14, 0.92 + 0.012 * math.sin(2 * w + 1), 0.36 - 0.03 * math.sin(w)), mondo=1.0, polo=(-1, -0.5, -0.5), mano=(0, 0, -15)))
    return c


MANIGLIA_SPINGI = 0.30


def _braccia_spingi(c, phi=0.0):
    for L, s in LATI:
        c['b' + LATO[L]] = dict(polso=(0.19 * s, -0.05, MANIGLIA_SPINGI), polo=(0.9 * s, -0.6, -0.4), mano=(-80, 0, 0))


T_SPINGI = 0.56


@anim('spingi', T_SPINGI, fps=60)
def _spingi(t):
    return andatura(t, T_SPINGI, VELOCITA['spingi'], 0.60, BACINO - 0.024, su_giu=0.006, alza=0.04, inclina=10, bacino_gira=3,
                    petto_gira=2, centro=-0.01, braccia=_braccia_spingi, testa=(-6, 0, 0))


@anim('spingi_fermo', 3.0, fps=10)
def _spingi_fermo(t):
    c = con(in_piedi(t, 3.0, 0.6), bacino_r=(5, 0, 0), colonna=(7, 0, 0), testa=(-6, 0, 0))
    _braccia_spingi(c)
    return respiro(c, t, 3.0, 0.8)


# portare in braccio: chi porta tiene le braccia davanti, alte; chi è portato ci sta sopra.
# PUNTO_PORTATO è dove va l'origine (il bacino) di chi è portato, nel riferimento del petto (UpperChest) di chi porta:
# le braccia sono corte e la pancia è grande, quindi il portato sta alto, davanti alla faccia
PUNTO_PORTATO = Vector((0.0, 0.05, 0.36))


def _braccia_porta(c, phi=0.0):
    c['bs'] = dict(polso=(0.22, -0.02, 0.30), polo=(0.6, -0.8, -0.5), mano=(-70, 0, 20))
    c['bd'] = dict(polso=(-0.20, 0.03, 0.31), polo=(-0.6, -0.8, -0.5), mano=(-70, 0, 20))


T_PORTA = 0.56


@anim('porta_in_braccio', T_PORTA, fps=60)
def _porta(t):
    return andatura(t, T_PORTA, VELOCITA['porta_in_braccio'], 0.60, BACINO - 0.022, su_giu=0.006, alza=0.035, inclina=-6,
                    bacino_gira=3, petto_gira=2, largo=0.14, braccia=_braccia_porta, testa=(6, 0, 0), centro=0.0)


@anim('porta_in_braccio_fermo', 3.0, fps=10)
def _porta_fermo(t):
    c = con(in_piedi(t, 3.0, 0.6), bacino_r=(-3, 0, 0), colonna=(-5, 0, 0), testa=(6, 0, 0))
    _braccia_porta(c)
    return respiro(c, t, 3.0, 0.8)


# il portato: bacino nell'origine, steso di traverso (testa verso +X, cioè la sinistra di chi porta), pancia in su,
# schiena sul braccio sinistro di chi porta e ginocchia sul destro; nel suo riferimento (assi di chi porta).
_TRAVERSO = Matrix(((0, 1, 0), (0, 0, 1), (1, 0, 0))).to_quaternion()      # Y→+X, Z→+Y, X→+Z


@anim('portato', 3.0, fps=10)
def _portato(t):
    w = 2 * math.pi * t / 3.0
    c = dict(
        bacino=(0.0, 0.0, 0.0), bacino_q=q(Z, 22) @ _TRAVERSO, bacino_r=(-10, 0, 0),
        colonna=(-14 + 0.6 * math.sin(w), 0, 0), collo=(-24, 0, 0), testa=(-16, 18, 6),
        gs=dict(coscia=(-0.8, 0.45, -0.12), stinco=(-0.25, -1, -0.1), piede_q=q(X, 30) @ q(Y, -90), polo=(0, 1, 0)),
        gd=dict(coscia=(-0.8, 0.45, 0.10), stinco=(-0.30, -1, 0.05), piede_q=q(X, 25) @ q(Y, -90), polo=(0, 1, 0)),
        bs=dict(polso=(0.24, -0.22, 0.16), mondo=1.0, polo=(0.3, 0, 1), mano=(0, 0, -30)),
        bd=dict(polso=(0.15, 0.22, -0.06), mondo=1.0, polo=(0, 1, -0.5), mano=(0, 0, -20)),
    )
    return c


# un piolo per ciclo per ogni mano e ogni piede (le gambe corte non ne saltano uno): si sale di un piolo a ciclo
T_SCALA = PASSO_PIOLI / VELOCITA['sali_scala_a_pioli']


@anim('sali_scala_a_pioli', T_SCALA)
def _scala(t):
    """Sul posto, di fronte alla scala: i pioli stanno a 30 cm davanti all'origine e scendono di un piolo a ciclo."""
    phi = t / T_SCALA
    v = PASSO_PIOLI / T_SCALA
    tiene = 0.62
    corsa = v * tiene * T_SCALA
    c = dict(bacino=(0.015 * math.cos(2 * math.pi * phi), 0.56, 0.08), bacino_r=(4, 3 * math.cos(2 * math.pi * phi), 0),
             colonna=(-2, -3 * math.cos(2 * math.pi * phi), 0), collo=(-4, 0, 0), testa=(-8, 0, 0))
    for L, s in LATI:
        f = (phi + (0 if s > 0 else 0.5)) % 1.0
        # mano: afferra in alto e scende col piolo, poi lascia e risale
        alto_m, alto_p = 1.14, 0.30
        if f < tiene:
            ym = alto_m - corsa * f / tiene
            stacco = 0.0
        else:
            sg = (f - tiene) / (1 - tiene)
            ym = alto_m - corsa + corsa * liscio(sg)
            stacco = math.sin(math.pi * sg)
        c['b' + LATO[L]] = dict(polso=(0.19 * s, ym + 0.04, 0.27 - 0.06 * stacco), mondo=1.0, polo=(0.8 * s, -0.6, -0.4),
                                     mano=(-80 - 20 * stacco, 0, 10))
        # piede opposto: in fase con la mano dell'altro lato
        g = (f + 0.5) % 1.0
        if g < tiene:
            yp = alto_p - corsa * g / tiene
            st = 0.0
        else:
            sg = (g - tiene) / (1 - tiene)
            yp = alto_p - corsa + corsa * liscio(sg)
            st = math.sin(math.pi * sg)
        c['g' + LATO[L]] = dict(caviglia=(0.12 * s, yp + CAVIGLIA.y, 0.19 - 0.06 * st), piede=(-10 * st, 4, 0), polo=(0.2 * s, 0, 1))
    return c


@anim('parla', 3.2, fps=15)
def _parla(t):
    w = 2 * math.pi * t / 3.2
    c = in_piedi_ik(t, 3.2, 0.6)
    g = 0.5 + 0.5 * math.sin(w)
    c = con(c, colonna=(3, 4 * math.sin(w), 0), testa=(-3 + 4 * math.sin(2 * w), -6 * math.sin(w), 2 * math.sin(w)),
            bd=dict(polso=lerp((-0.30, -0.20, 0.12), (-0.16, -0.04, 0.28), g), polo=(-1, -0.6, -0.5), mano=(0, 0, lerp(0, 20, g))),
            bs=dict(polso=lerp((0.30, -0.20, 0.10), (0.20, -0.10, 0.26), 0.5 + 0.5 * math.sin(w + 2.2)), polo=(1, -0.6, -0.5), mano=(0, 0, 10)))
    return c


# ---------------------------------------------------------------- in più
@anim('guarda', 6.0, fps=10)
def _guarda(t):
    w = 2 * math.pi * t / 6.0
    c = in_piedi_ik(t, 6.0, 0.6)
    # le braccia restano scostate dai fianchi: corte come sono, dietro la schiena non ci arrivano
    return con(c, testa=(-3, 40 * math.sin(w), 0), colonna=(0, 10 * math.sin(w - 0.4), 0))


@anim('in_guardia', 2.0, fps=15)
def _in_guardia(t):
    w = 2 * math.pi * t / 2.0
    c = con(GUARDIA, bacino=(0.0, BACINO - 0.03 + 0.004 * math.sin(w), -0.01), bacino_r=(6, -6, 0), colonna=(8 + math.sin(w), -4, 0),
            testa=(-6, 10 + 4 * math.sin(w / 2), 0),
            gs=dict(caviglia=(0.16, CAVIGLIA.y, 0.06), piede=(0, 14, 0), polo=(0.3, 0, 1)),
            gd=dict(caviglia=(-0.17, CAVIGLIA.y, -0.06), piede=(0, 20, 0), polo=(-0.3, 0, 1)),
            bs=dict(polso=(0.16, -0.02, 0.28), polo=(1, -0.3, 0), mano=(0, 0, 10)),
            bd=dict(polso=(-0.16, -0.04, 0.27), polo=(-1, -0.3, 0), mano=(0, 0, 10)))
    return c


@anim('perquisito', 3.0, fps=10)
def _perquisito(t):
    c = con(in_piedi(t, 3.0, 0.6),
            gs=dict(caviglia=(0.22, CAVIGLIA.y, 0.0), piede=(0, 10, 0), polo=(0.3, 0, 1)),
            gd=dict(caviglia=(-0.22, CAVIGLIA.y, 0.0), piede=(0, 10, 0), polo=(-0.3, 0, 1)),
            bacino=(0.0, BACINO - 0.028, 0.0), testa=(-3, 0, 0))
    for L, s in LATI:
        c['b' + LATO[L]] = dict(omero=(s, -0.22, 0.05), avambraccio=(s, -0.10, 0.12), mano=(0, 0, 0))
    return respiro(c, t, 3.0, 1.0)


@anim('perquisisce', 2.4, fps=15)
def _perquisisce(t):
    """Perquisisce qualcuno che sta in piedi mezzo metro davanti: le mani scendono dai fianchi alle ginocchia, a colpetti."""
    ph = (t / 2.4) % 1.0
    k = liscio(ph / 0.7) if ph < 0.7 else 1 - liscio((ph - 0.7) / 0.3)      # 0 in alto, 1 in basso
    pacca = 0.02 * max(0.0, math.sin(2 * math.pi * ph * 7))
    y = lerp(0.80, 0.34, k)
    c = con(BASE, bacino=(0.0, BACINO - 0.015 - 0.10 * k, -0.04 - 0.05 * k), bacino_r=(6 + 26 * k, 0, 0), colonna=(10 + 30 * k, 0, 0),
            collo=(-4 * k, 0, 0), testa=(2 - 8 * k, 0, 0),
            gs=dict(caviglia=(0.17, CAVIGLIA.y, 0.02), piede=(0, 12, 0), polo=(0.4, 0, 1)),
            gd=dict(caviglia=(-0.17, CAVIGLIA.y, -0.02), piede=(0, 12, 0), polo=(-0.4, 0, 1)),
            bs=dict(polso=(0.24 + pacca, y, 0.34), mondo=1.0, polo=(1, -0.4, -0.5), mano=(0, 0, -60)),
            bd=dict(polso=(-0.24 - pacca, y, 0.34), mondo=1.0, polo=(-1, -0.4, -0.5), mano=(0, 0, -60)))
    return c


T_STRACCIO = 0.80


@anim('strofina', T_STRACCIO)
def _strofina(t):
    def braccia(c, phi):
        sw = math.sin(4 * math.pi * phi)
        c['bd'] = dict(polso=(-0.10 + 0.07 * sw, -0.09, 0.28), polo=(-1, -0.2, 0.2), mano=(0, 0, 0))
        c['bs'] = dict(polso=(0.07 + 0.06 * sw, 0.05, 0.27), polo=(1, -0.3, -0.2), mano=(0, 0, 0))
        col = c['colonna']
        c['colonna'] = (col[0], col[1] - 8 * sw, col[2])
    return andatura(t, T_STRACCIO, VELOCITA['strofina'], 0.72, BACINO - 0.012, su_giu=0.004, alza=0.03, inclina=8, bacino_gira=3,
                    petto_gira=0, braccia=braccia, testa=(8, 0, 0), centro=0.0)


@anim('mangia_seduto', 3.0, fps=15)
def _mangia(t):
    ph = (t / 3.0) % 1.0
    k = liscio(ph / 0.3) if ph < 0.5 else 1 - liscio((ph - 0.5) / 0.3)
    c = seduto_su_sedia(t, 3.0, 0.4)
    return con(c, colonna=(12 + 5 * k, 0, 0), testa=(-2 + 5 * k, 0, 0),
               bs=dict(polso=(0.18, 0.79, 0.38), mondo=1.0, polo=(1, -0.2, -0.2), mano=(0, 0, -10)),
               bd=dict(polso=lerp((-0.15, 0.79, 0.38), (-0.08, 1.10, 0.36), k), mondo=1.0, polo=(-1, -0.4, 0), mano=(0, 0, 30 * k)))


@anim('scrivi_seduto', 2.5, fps=15)
def _scrivi(t):
    w = 2 * math.pi * t / 2.5
    c = seduto_su_sedia(t, 2.5, 0.4)
    return con(c, colonna=(14, -4, 0), testa=(12, 4, 0),
               bs=dict(polso=(0.17, 0.79, 0.40), mondo=1.0, polo=(1, -0.3, -0.2), mano=(0, 0, -10)),
               bd=dict(polso=(-0.09 + 0.025 * math.sin(w), 0.795 + 0.005 * abs(math.sin(4 * w)), 0.39 + 0.01 * math.sin(3 * w)), mondo=1.0,
                       polo=(-1, -0.2, 0.1), mano=(0, 0, -10)))


@anim('dorme', 5.0, fps=8)
def _dorme(t):
    # sul fianco destro, rannicchiato
    c = dict(
        bacino=(0.0, 0.22, 0.0), bacino_q=q(Z, 90) @ STESO, bacino_r=(-25, 0, 0),
        colonna=(16, 0, 0), collo=(12, 0, -10), testa=(8, 0, -10),
        gs=dict(caviglia=(0.17, 0.27, 0.20), piede_q=q(Z, 90) @ STESO @ q(X, 30), polo=(0, 0.2, 1)),
        gd=dict(caviglia=(0.13, 0.14, 0.25), piede_q=q(Z, 90) @ STESO @ q(X, 25), polo=(0, -0.2, 1)),
        bs=dict(polso=(0.32, 0.30, -0.30), mondo=1.0, polo=(0, 1, 1), mano=(0, 0, -20)),
        bd=dict(polso=(0.30, 0.12, -0.40), mondo=1.0, polo=(0, -0.5, 1), mano=(0, 0, -20)),
    )
    return respiro(c, t, 5.0, 1.2)


@anim('porta_borsa', T_CAMMINA, fps=60)
def _porta_borsa(t):
    """Cammina con una borsa pesante nella mano destra: braccio destro teso, scostato dal fianco, che dondola appena;
    il corpo pende un po' a sinistra per fare contrappeso. La borsa si attacca a mano()."""
    def braccia(c, phi):
        braccia_oscillanti()(c, phi)
        dondola = 4.0 * math.cos(2 * math.pi * phi)
        a = math.radians(40)
        av = math.radians(4 + dondola)
        om = Vector((-math.sin(a), -math.cos(a) * math.cos(av), math.cos(a) * math.sin(av)))
        c['bd'] = dict(omero=tuple(om), avambraccio=tuple(om + Vector((0.02, 0, 0.06))), mano=(0, 0, 0))
        col = c['colonna']
        c['colonna'] = (col[0], col[1], col[2] - 5)
        c['clav_d'] = (-6, 0)
    return andatura(t, T_CAMMINA, VELOCITA['porta_borsa'], 0.56, BACINO - 0.024, su_giu=0.007, alza=0.04, braccia=braccia,
                    bacino_rolla=5.0)


T_URGENTE = 0.36


@anim('corri_urgente', T_URGENTE, fps=60)
def _corri_urgente(t):
    def braccia(c, phi):
        w = math.sin(2 * math.pi * phi)
        c['bs'] = dict(polso=(0.12, -0.08 + 0.01 * w, 0.27), polo=(1, -0.3, 0), mano=(0, 0, -30))
        c['bd'] = dict(polso=(-0.12, -0.05 - 0.01 * w, 0.27), polo=(-1, -0.3, 0), mano=(0, 0, -30))
    return andatura(t, T_URGENTE, VELOCITA['corri_urgente'], 0.42, BACINO - 0.05, su_giu=0.01, ondeggia=0.025, alza=0.06, tallone=6,
                    punta=26, largo=0.08, inclina=10, bacino_gira=4, bacino_rolla=8, petto_gira=4, centro=0.02,
                    fase_bassa=0.21, braccia=braccia, testa=(-8, 0, 0), ginocchia_fuori=-0.3, piedi_yaw=0)


@anim('cade', 1.1, ciclo=False)
def _cade(t):
    inizio = in_piedi_ik(0.0, 4.0, 0.0)
    fine = steso_a_terra(0.0, 4.0)
    # a metà: le ginocchia cedono, si va all'indietro col bacino
    meta = con(inizio, bacino=(0.0, 0.28, -0.12), bacino_r=(-10, 6, 4), colonna=(14, 0, 0), testa=(14, -10, 0),
               gs=dict(caviglia=(0.16, CAVIGLIA.y, 0.04), piede=(10, 8, 0), polo=(0.4, 0, 1)),
               gd=dict(caviglia=(-0.18, CAVIGLIA.y, 0.06), piede=(10, 8, 0), polo=(-0.4, 0, 1)),
               bs=dict(polso=(0.36, -0.06, 0.20), polo=(1, 0, -1), mano=(0, 0, 0)),
               bd=dict(polso=(-0.37, -0.03, 0.17), polo=(-1, 0, -1), mano=(0, 0, 0)))
    if t < 0.5:
        return azione([(0.0, inizio), (0.5, meta)], t)
    # seconda metà: si stende (le braccia passano al riferimento del mondo)
    s = liscio((t - 0.5) / 0.6)
    m2 = dict(meta)
    m2['bacino_q'] = Quaternion()
    m2['gs'] = dict(meta['gs'], piede_q=q(Y, 8) @ q(X, -10))
    m2['gd'] = dict(meta['gd'], piede_q=q(Y, -8) @ q(X, -10))
    f2 = dict(fine)
    f2['bacino_r'] = (0, 0, 4)
    f2['bs'] = dict(fine['bs'])
    f2['bd'] = dict(fine['bd'])
    return lerp(al_mondo(m2), al_mondo(f2), s)


# ---------------------------------------------------------------- scrittura dell'AnimationLibrary
def _traccia_rot(chiavi, toll=0.05):
    """Chiavi (t, quaternione) → lista ridotta: toglie quelle che l'interpolazione delle vicine rifà entro toll gradi."""
    out = []
    prec = None
    for t, qq in chiavi:
        qq = qq.normalized()
        if prec is not None and prec.dot(qq) < 0:
            qq = -qq
        out.append((t, qq))
        prec = qq
    if all(abs(a[1].rotation_difference(out[0][1]).angle) < math.radians(0.02) for a in out):
        return out[:1]
    tenuti = [out[0]]
    i = 0
    while i < len(out) - 1:
        j = i + 2
        while j < len(out):
            t0, q0 = out[i]
            t1, q1 = out[j]
            ok = True
            for k in range(i + 1, j):
                tk, qk = out[k]
                s = (tk - t0) / (t1 - t0)
                if math.degrees(q0.slerp(q1, s).rotation_difference(qk).angle) > toll:
                    ok = False
                    break
            if not ok:
                break
            j += 1
        i = j - 1
        tenuti.append(out[i])
    return tenuti


def _traccia_pos(chiavi, toll=0.0008):
    if all((c[1] - chiavi[0][1]).length < 1e-5 for c in chiavi):
        return chiavi[:1]
    tenuti = [chiavi[0]]
    i = 0
    while i < len(chiavi) - 1:
        j = i + 2
        while j < len(chiavi):
            t0, p0 = chiavi[i]
            t1, p1 = chiavi[j]
            if any((p0.lerp(p1, (chiavi[k][0] - t0) / (t1 - t0)) - chiavi[k][1]).length > toll for k in range(i + 1, j)):
                break
            j += 1
        i = j - 1
        tenuti.append(chiavi[i])
    return tenuti


def _n(x):
    s = f'{x:.5f}'.rstrip('0').rstrip('.')
    return '0' if s in ('-0', '') else s


# il corpo di riferimento, per controllare che gomiti, polsi e pugni non entrino nella pancia o nella testa
_K = P.Corpo(S.RIFERIMENTO['altezza'], S.RIFERIMENTO['corporatura'], 'pelle_2')
TESTA_C = Vector((0, _K.zc, 0))
TESTA_R = Vector((_K.rt[0], _K.rt[2], _K.rt[1]))
dentro = {}         # 'animazione parte' → di quanti mm al massimo entra nel corpo


def _a_riposo(R, Pp, punto):
    """Il punto riportato nel riferimento di riposo del tronco, dalla vertebra più vicina."""
    b = 'Chest'
    for _ in range(2):
        q_ = R[b].inverted() @ (punto - Pp[b]) + POS[b]
        b = min(('Hips', 'Spine', 'Chest', 'UpperChest'), key=lambda o: abs(POS[o].y + 0.06 - q_.y))
    return R[b].inverted() @ (punto - Pp[b]) + POS[b]


def controlla_corpo(p, nome):
    R, Pp = p.globali()
    for L, s in LATI:
        pugno = Pp[L + 'Hand'] + R[L + 'Hand'] @ Vector((0.083 * s, -0.004, 0))
        for parte, punto, r in (('gomito', Pp[L + 'LowerArm'], 0.062), ('polso', Pp[L + 'Hand'], 0.052), ('pugno', pugno, 0.05)):
            q_ = _a_riposo(R, Pp, punto)
            mm = 0
            if _K.z_ing + 0.02 < q_.y < _K.z_mento:
                rx, ry, cy = _K.sez(q_.y)
                e = math.hypot(q_.x / (rx + r + 0.008), (q_.z + cy) / (ry + r + 0.008))
                if e < 1:
                    mm = round(1000 * (1 - e) * min(rx, ry))
            # la testa (gira con l'osso Head)
            h = R['Head'].inverted() @ (punto - Pp['Head']) + POS['Head'] - TESTA_C
            e = math.sqrt(sum((h[i] / (TESTA_R[i] + r)) ** 2 for i in range(3)))
            if e < 1:
                mm = max(mm, round(1000 * (1 - e) * TESTA_R[2]))
            if mm > 0:
                k_ = f'{nome} {parte} {L}'
                dentro[k_] = max(dentro.get(k_, 0), mm)


def campiona(nome):
    durata, ciclo, f, fps = ANIMAZIONI[nome]
    n = max(2, round(durata * fps))
    tempi = [durata * i / n for i in range(n + 1)]
    pose = []
    for i, t in enumerate(tempi):
        tt = 0.0 if (ciclo and i == n) else t          # nei cicli l'ultima chiave è la prima
        pose.append(costruisci(f(tt), nome))
        controlla_corpo(pose[-1], nome)
    return tempi, pose


def scrivi(percorsi=USCITE, solo=None):
    avvisi.clear()
    dentro.clear()
    risorse = []
    for i, nome in enumerate(ANIMAZIONI):
        if solo and nome not in solo:
            continue
        durata, ciclo, f, fps = ANIMAZIONI[nome]
        tempi, pose = campiona(nome)
        righe = [f'[sub_resource type="Animation" id="a{i}"]', f'resource_name = &"{nome}"', f'length = {_n(durata)}']
        if ciclo:
            righe.append('loop_mode = 1')
        k = 0
        for b in S.NOMI_OSSA:
            chiavi = _traccia_rot([(t, p.r[b]) for t, p in zip(tempi, pose)])
            vals = ', '.join(f'{_n(t)}, 1, {_n(qq.x)}, {_n(qq.y)}, {_n(qq.z)}, {_n(qq.w)}' for t, qq in chiavi)
            righe += [f'tracks/{k}/type = "rotation_3d"', f'tracks/{k}/imported = false', f'tracks/{k}/enabled = true',
                      f'tracks/{k}/path = NodePath("Armatura/Skeleton3D:{b}")', f'tracks/{k}/interp = 1',
                      f'tracks/{k}/loop_wrap = true', f'tracks/{k}/keys = PackedFloat32Array({vals})']
            k += 1
        chiavi = _traccia_pos([(t, p.bacino.copy()) for t, p in zip(tempi, pose)])
        vals = ', '.join(f'{_n(t)}, 1, {_n(v.x)}, {_n(v.y)}, {_n(v.z)}' for t, v in chiavi)
        righe += [f'tracks/{k}/type = "position_3d"', f'tracks/{k}/imported = false', f'tracks/{k}/enabled = true',
                  'tracks/%d/path = NodePath("Armatura/Skeleton3D:Hips")' % k, f'tracks/{k}/interp = 1',
                  f'tracks/{k}/loop_wrap = true', f'tracks/{k}/keys = PackedFloat32Array({vals})']
        tipo = 'ciclo' if ciclo else 'azione'
        righe.append(f'metadata/tipo = "{tipo}"')
        if nome in VELOCITA:
            righe.append(f'metadata/velocita_a_terra = {_n(VELOCITA[nome])}')
        risorse.append((nome, i, '\n'.join(righe)))
    testo = ['[gd_resource type="AnimationLibrary" load_steps=%d format=3]' % (len(risorse) + 1), '']
    for _, _, r in risorse:
        testo += [r, '']
    testo.append('[resource]')
    testo.append('_data = {')
    testo.append(',\n'.join(f'&"{nome}": SubResource("a{i}")' for nome, i, _ in risorse))
    testo.append('}')
    dati = '\n'.join(testo) + '\n'
    for p in percorsi:
        os.makedirs(os.path.dirname(p), exist_ok=True)
        with open(p, 'w') as fh:
            fh.write(dati)
    return len(dati)


if __name__ == '__main__':
    n = scrivi()
    for a, mm in sorted(avvisi.items()):
        if mm > 3:
            print(f'attenzione: {a} fuori portata di {mm} mm')
    for a, mm in sorted(dentro.items()):
        if mm > 15:
            print(f'attenzione: {a} dentro il corpo di {mm} mm')
    print(f'{len(ANIMAZIONI)} animazioni, {n // 1024} kB → {USCITE[0]}')
