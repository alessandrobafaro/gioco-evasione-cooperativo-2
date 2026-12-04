# M4 · Detenuti generici: le comparse che riempiono il carcere accanto ai quattro giocabili (44 detenuti nella
# simulazione). Dodici figure diverse per età, corporatura, pelle, capelli e barba; in abiti propri, più qualche
# lavorante (divisa grigia da lavoro), due cuochi e un lavapiatti. Figurine-giocattolo come i giocabili (personaggi.py):
# testa grande, gambe corte, fra 1,53 e 1,69 m alla cima del cranio, con un'espressione ciascuno.
#
# Regola: i colori dominanti dei giocabili (rosso, giallo, azzurro, verde, e il berretto arancione) non li usa
# nessuno; le comparse vestono grigi, bianco, nero, marrone, sabbia, tortora, viola prugna, cachi. Così i quattro
# si riconoscono a colpo d'occhio anche in mezzo agli altri.
#
#   M4_Detenuto_01  giovane magro, maglietta bianca e tuta grigia                         (1,62 m)
#   M4_Detenuto_02  anziano tondo, calvo con gli occhiali, camicia sabbia e cardigan marrone (1,53 m)
#   M4_Detenuto_03  robusto, rasato con la barba corta, felpa antracite e jeans           (1,68 m)
#   M4_Detenuto_04  medio, ricci neri, polo viola prugna e pantaloni neri                 (1,58 m)
#   M4_Detenuto_05  magro alto, pettinato col pizzetto, felpa grigio chiaro con la zip    (1,69 m)
#   M4_Detenuto_06  tondo, biondo con la barba, maglione cachi e tuta nera                (1,57 m)
#   M4_Detenuto_07  medio, rasato coi baffi, canottiera bianca e pantaloncini tortora     (1,59 m)
#   M4_Detenuto_08  lavorante: divisa grigia da lavoro                                     (1,60 m)
#   M4_Detenuto_09  lavorante robusto, calvo, col cappellino                               (1,66 m)
#   M4_Detenuto_10  cuoco: giacca bianca, cappello, grembiule                              (1,55 m)
#   M4_Detenuto_11  lavapiatti: maglietta tortora e grembiule a pettorina bianco            (1,63 m)
#   M4_Detenuto_12  anziano magro, capelli e barba grigi, maglione sabbia                  (1,57 m)
#
# Oggetti per il gioco: come M1, una mesh sola per figura, in T-pose, origine a terra fra i piedi, guarda verso -Y.
# Per il gioco li arma (scheletro e pesi) esporta_personaggi.py, che scrive gioco/modelli/personaggi/<nome>.glb.
# Qui niente .fbx: lo scheletro c'è già, Mixamo non serve.
import comune as C
import personaggi as P

NOME = 'M4-detenuti-generici'

C.colori({
    'm4_bianco':     ('#E9E7E1', 0.95, 0),
    'm4_grigio':     ('#B7BBC0', 0.95, 0),
    'm4_antracite':  ('#3E4249', 0.95, 0),
    'm4_marrone':    ('#7B5A43', 0.95, 0),
    'm4_prugna':     ('#6E4E7E', 0.95, 0),
    'm4_sabbia':     ('#CBBE9F', 0.95, 0),
    'm4_tortora':    ('#9C8E80', 0.95, 0),
    'm4_cachi':      ('#8C8763', 0.95, 0),
    'm4_capelli_bianchi': ('#E4E2DC', 0.80, 0),
})


def _lavorante():
    return dict(
        sopra=dict(colore='m_lavorante', maniche='corte', collo='colletto', orlo='fuori', bottoni=4, tasca='petto'),
        sotto=dict(colore='m_lavorante_scuro'),
        scarpe=dict(colore='m_cuoio_nero', tipo='scarponi'),
    )


DETENUTI = {
    'M4_Detenuto_01': dict(
        altezza=1.62, corporatura='magra', pelle='pelle_1', capelli=('corti', 'capelli_castani'),
        faccia=dict(espressione='tranquillo', sopracciglia='normali', naso='piccolo', bocca='sorriso', mascella=0.24),
        abiti=dict(sopra=dict(colore='m4_bianco', maniche='corte', collo='giro', orlo='fuori'),
                   sotto=dict(colore='m_grigio_tuta', tipo='tuta'),
                   scarpe=dict(colore='m4_bianco', tipo='ginnastica', suola='m_suola', lacci='m_grigio_tuta'))),
    'M4_Detenuto_02': dict(
        altezza=1.53, corporatura='tonda', pelle='pelle_2', capelli=('calvo', 'm4_capelli_bianchi'),
        faccia=dict(espressione='stanco', occhiali='tondi', sopracciglia='folte', naso='grosso', bocca='perplessa', palpebre=True, mascella=0.12,
                    peli='m4_capelli_bianchi'),
        abiti=dict(sopra=dict(colore='m4_sabbia', maniche='lunghe', collo='colletto', orlo='dentro'),
                   sotto=dict(colore='m_grigio_completo'),
                   giacca=dict(tipo='cardigan', colore='m4_marrone', bottoni_colore='m_cuoio_nero'),
                   scarpe=dict(colore='m_cuoio', tipo='scarpe'))),
    'M4_Detenuto_03': dict(
        altezza=1.68, corporatura='robusta', pelle='pelle_4', capelli=('rasati', 'm_rasato'),
        faccia=dict(espressione='arrabbiato', barba='corta', peli='capelli_neri', sopracciglia='arrabbiate', naso='grosso', bocca='seria', mascella=0.1),
        abiti=dict(sopra=dict(colore='m4_antracite', maniche='lunghe', collo='giro', fascia=True, polsini='m_nero_tuta'),
                   sotto=dict(colore='m_jeans'),
                   scarpe=dict(colore='m_nero_tuta', tipo='ginnastica', suola='m_suola'))),
    'M4_Detenuto_04': dict(
        altezza=1.58, corporatura='media', pelle='pelle_3', capelli=('ricci', 'capelli_neri'),
        faccia=dict(espressione='allegro', sopracciglia='normali', naso='tondo', bocca='contento', mascella=0.18),
        abiti=dict(sopra=dict(colore='m4_prugna', maniche='corte', collo='polo', orlo='fuori'),
                   sotto=dict(colore='m_nero_tuta'),
                   scarpe=dict(colore='m4_grigio', tipo='ginnastica', suola='m_suola'))),
    'M4_Detenuto_05': dict(
        altezza=1.69, corporatura='magra', pelle='pelle_2', capelli=('pettinati', 'capelli_neri'),
        faccia=dict(espressione='furbo', barba='pizzetto', sopracciglia='sottili', naso='lungo', bocca='ghigno', mascella=0.22),
        abiti=dict(sopra=dict(colore='m4_grigio', maniche='lunghe', collo='zip', zip=True, zip_colore='m_nero_tuta',
                              fascia=True, fascia_colore='m4_grigio', tasca='marsupio'),
                   sotto=dict(colore='m_nero_tuta', tipo='tuta'),
                   scarpe=dict(colore='m_nero_tuta', tipo='ginnastica', suola='m_suola', lacci='m_suola'))),
    'M4_Detenuto_06': dict(
        altezza=1.57, corporatura='tonda', pelle='pelle_1', capelli=('corti', 'capelli_biondi'),
        faccia=dict(espressione='allegro', barba='piena', sopracciglia='folte', naso='tondo', bocca='contento', mascella=0.12),
        abiti=dict(sopra=dict(colore='m4_cachi', maniche='lunghe', collo='giro', orlo='fuori', fascia=True),
                   sotto=dict(colore='m_nero_tuta', tipo='tuta'),
                   scarpe=dict(colore='m4_bianco', tipo='ginnastica', suola='m_suola'))),
    'M4_Detenuto_07': dict(
        altezza=1.59, corporatura='media', pelle='pelle_3', capelli=('rasati', 'm_rasato'),
        faccia=dict(espressione='burbero', baffi='normali', peli='capelli_neri', sopracciglia='folte', naso='grosso', bocca='seria', mascella=0.14),
        abiti=dict(sopra=dict(colore='m4_bianco', maniche='nessuna', collo='giro', orlo='fuori'),
                   sotto=dict(colore='m4_tortora', tipo='corti'),
                   scarpe=dict(colore='m_cuoio_nero', tipo='ginnastica', suola='m_suola'))),
    'M4_Detenuto_08': dict(
        altezza=1.60, corporatura='media', pelle='pelle_2', capelli=('corti', 'capelli_neri'),
        faccia=dict(espressione='tranquillo', sopracciglia='normali', naso='lungo', bocca='sorriso', mascella=0.2),
        abiti=_lavorante()),
    'M4_Detenuto_09': dict(
        altezza=1.66, corporatura='robusta', pelle='pelle_4', capelli=('calvo', 'capelli_neri'),
        faccia=dict(espressione='severo', barba='corta', sopracciglia='folte', naso='grosso', bocca='seria', mascella=0.1),
        abiti=dict(_lavorante(), cappello=('baseball', 'm_lavorante_scuro'))),
    'M4_Detenuto_10': dict(
        altezza=1.55, corporatura='tonda', pelle='pelle_1', capelli=('corti', 'capelli_castani'),
        faccia=dict(espressione='allegro', baffi='folti', sopracciglia='normali', naso='grosso', bocca='contento', mascella=0.12),
        abiti=dict(sopra=dict(colore='m_bianco_stoffa', maniche='lunghe', collo='coreana', orlo='fuori', bottoni='doppio',
                              bottoni_colore='m_quadri_cuoco'),
                   sotto=dict(colore='m_quadri_cuoco'),
                   grembiule=dict(tipo='vita', colore='m_bianco_stoffa'),
                   scarpe=dict(colore='m_cuoio_nero', tipo='zoccoli'),
                   cappello='cuoco')),
    'M4_Detenuto_11': dict(
        altezza=1.63, corporatura='magra', pelle='pelle_4', capelli=('corti', 'capelli_neri'),
        faccia=dict(espressione='tranquillo', sopracciglia='alte', naso='tondo', bocca='sorriso', mascella=0.22),
        abiti=dict(sopra=dict(colore='m4_tortora', maniche='corte', collo='giro', orlo='fuori'),
                   sotto=dict(colore='m_quadri_cuoco'),
                   grembiule=dict(tipo='pettorina', colore='m_bianco_stoffa'),
                   scarpe=dict(colore='m_cuoio_nero', tipo='zoccoli'))),
    'M4_Detenuto_12': dict(
        altezza=1.57, corporatura='magra', pelle='pelle_1', capelli=('pettinati', 'capelli_grigi'),
        faccia=dict(espressione='stanco', barba='piena', sopracciglia='folte', naso='lungo', bocca='seria', palpebre=True, mascella=0.16),
        abiti=dict(sopra=dict(colore='m4_sabbia', maniche='lunghe', collo='giro', orlo='fuori', fascia=True),
                   sotto=dict(colore='m4_marrone'),
                   scarpe=dict(colore='m_cuoio', tipo='scarpe'))),
}


def dati():
    """Nome → argomenti di personaggi.personaggio() (li usa anche esporta_personaggi.py)."""
    return {n: dict(d) for n, d in DETENUTI.items()}


def costruisci(contorno=True):
    C.collezione('M4 Detenuti generici')
    tutti = [P.personaggio(nome, **d) for nome, d in DETENUTI.items()]
    cont = []
    if contorno:
        cont = C.plastico(-9.6, -1.3, 9.6, 0.7, muri=('N',), alto=2.6)

    def posa():
        C.in_fila(tutti, spazio=0.06)

    return {
        'nome': NOME, 'radici': tutti, 'contorno': cont,
        'viste': [dict(nome='', azimut=12, quota=7, lente=60, posa=posa, inquadra=tutti, margine=0.96, lato=(3200, 900))],
    }
