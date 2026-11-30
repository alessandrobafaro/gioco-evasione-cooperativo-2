# M5 · Agenti e portiere: le comparse in divisa (13 agenti nella simulazione) accanto all'agente di M2, più il
# portiere della via di fuga 1, che si riconosce perché è l'unico agente a capo scoperto.
# Tutti con la divisa di M2 (personaggi.abiti_agente: giacca blu, berretto con la visiera, radio e chiavi);
# cambiano corpo, pelle, faccia e capelli.
#
#   M5_Agente_01   donna, capelli raccolti sotto il berretto                                   (1,68 m)
#   M5_Agente_02   alto e magro, pizzetto                                                      (1,86 m)
#   M5_Agente_03   anziano tondo, baffi grigi e occhiali                                       (1,71 m)
#   M5_Agente_04   medio, barba corta                                                          (1,78 m)
#   M5_Agente_05   robusto, occhiali squadrati                                                 (1,84 m)
#   M5_Portiere    il portiere (Ag. Colombo, vegano e chiacchierone): magro, senza berretto, capelli raccolti
#                  a crocchia, barba castana piena, occhialini tondi, badge al collo            (1,81 m)
#
# Oggetti per il gioco: come M2, una mesh sola per figura, in T-pose, origine a terra fra i piedi, guarda verso -Y.
# Per il gioco li arma esporta_personaggi.py (gioco/modelli/personaggi/<nome>.glb). Niente .fbx.
import comune as C
import personaggi as P

NOME = 'M5-agenti'


def _divisa(cappello=True, accessori_in_piu=()):
    ab, acc = P.abiti_agente()
    ab = dict(ab)
    if not cappello:
        ab.pop('cappello')
    return ab, list(acc) + list(accessori_in_piu)


def _agente(altezza, corporatura, pelle, capelli, faccia, cappello=True, accessori_in_piu=()):
    ab, acc = _divisa(cappello, accessori_in_piu)
    return dict(altezza=altezza, corporatura=corporatura, pelle=pelle, capelli=capelli, faccia=faccia, abiti=ab, accessori=acc)


AGENTI = {
    'M5_Agente_01': _agente(1.68, 'donna', 'pelle_2', ('raccolti', 'capelli_castani'),
                            dict(occhi='grandi', ciglia=True, sopracciglia='sottili', naso='piccolo', bocca='seria', mascella=0.26)),
    'M5_Agente_02': _agente(1.86, 'magra', 'pelle_3', ('corti', 'capelli_neri'),
                            dict(barba='pizzetto', sopracciglia='arrabbiate', naso='lungo', bocca='seria', mascella=0.2)),
    'M5_Agente_03': _agente(1.71, 'tonda', 'pelle_1', ('calvo', 'capelli_grigi'),
                            dict(baffi='folti', occhiali='tondi', sopracciglia='folte', naso='grosso', bocca='perplessa',
                                 palpebre=True, mascella=0.1)),
    'M5_Agente_04': _agente(1.78, 'media', 'pelle_4', ('corti', 'capelli_neri'),
                            dict(barba='corta', sopracciglia='normali', naso='tondo', bocca='seria', mascella=0.16)),
    'M5_Agente_05': _agente(1.84, 'robusta', 'pelle_1', ('corti', 'capelli_castani'),
                            dict(occhiali='quadri', sopracciglia='folte', naso='grosso', bocca='ghigno', mascella=0.12)),
    'M5_Portiere': _agente(1.81, 'magra', 'pelle_1', ('raccolti', 'capelli_castani'),
                           dict(barba='piena', occhiali='tondi', sopracciglia='alte', naso='lungo', bocca='contento', mascella=0.2),
                           cappello=False, accessori_in_piu=('badge_collo',)),
}


def dati():
    """Nome → argomenti di personaggi.personaggio() (li usa anche esporta_personaggi.py)."""
    return {n: dict(d) for n, d in AGENTI.items()}


def costruisci(contorno=True):
    C.collezione('M5 Agenti')
    tutti = [P.personaggio(nome, **d) for nome, d in AGENTI.items()]
    cont = []
    if contorno:
        cont = C.plastico(-5.4, -1.3, 5.4, 0.7, muri=('N',), alto=2.6)

    def posa():
        C.in_fila(tutti, spazio=0.06)

    return {
        'nome': NOME, 'radici': tutti, 'contorno': cont,
        'viste': [dict(nome='', azimut=12, quota=7, lente=60, posa=posa, inquadra=tutti, margine=0.96, lato=(2400, 900))],
    }
