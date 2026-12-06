'use strict';
// Gli attrezzi del mestiere degli agenti: box del piano terra, posto dell'isolamento e locali del primo piano che non
// sono celle (modelli P5). Etichetta "mestiere": vedi test/arredi/prova_servizi_e_uffici.
// Nel box la parete est (x = 43,4) resta libera: lì va la lavagna dei turni, che ha regole di gioco e la mette un altro.
// Bagni del primo piano: niente (sono piastrellati e pieni di sanitari: non c'è un attrezzo che ci stia bene).
module.exports = ({ metti, aMuro, controMuro, dentro, F, r3 }) => {
  const M = (...e) => ['mestiere', ...e];
  const contro = (id, modello, nodo, piano, x, y, verso, o = {}) => {
    const v = controMuro(id, modello, nodo, piano, x, y, verso, o);
    if (verso === 'n') v.y = r3(v.y + 0.01);
    if (verso === 's') v.y = r3(v.y - 0.01);
    if (verso === 'o') v.x = r3(v.x + 0.01);
    if (verso === 'e') v.x = r3(v.x - 0.01);
    return v;
  };
  const K5 = 'P5-uffici-agenti';
  // sopra un piano d'appoggio, senza collisione (le cose piccole spariscono da lontano)
  const sopra = (id, nodo, piano, x, y, dir, alza, ...et) => metti(id, K5, nodo, piano, x, y, dir, { alza, collisione: 'nessuna', etichette: M(...et) });

  /* ---------------------------------------------------------------- box agenti (pt) */
  contro('box_attaccapanni', K5, 'P5_Attaccapanni', 'pt', 41.45, 0.5, 'n', { etichette: M('attaccapanni') });
  sopra('box_caricatore_radio', 'P5_CaricatoreRadio', 'pt', 41.42, 1.7, 0, 0.76, 'radio');
  sopra('box_tazza', 'P5_TazzaBlu', 'pt', 41.45, 2.7, 0, 0.76, 'tazza');
  aMuro('box_pronto_soccorso', K5, 'P5_ProntoSoccorso', 'pt', 42.95, 0.5, 'n', 1.45, { etichette: M('pronto_soccorso') });

  /* ---------------------------------------------------------------- posto dell'agente all'isolamento (s) */
  contro('isolamento_posto_attaccapanni', K5, 'P5_Attaccapanni', 's', 18.55, 11.4, 'e', { etichette: M('attaccapanni') });
  sopra('isolamento_posto_tazza', 'P5_TazzaBlu', 's', 15.25, 10.06, 270, 0.76, 'tazza');   // davanti ai monitor

  /* ---------------------------------------------------------------- comandante (p1) */
  contro('comandante_attaccapanni', K5, 'P5_Attaccapanni', 'p1', 5.3, 12.5, 'n', { etichette: M('attaccapanni') });
  sopra('comandante_faldoni', 'P5_Faldoni', 'p1', 2.62, 14.75, 180, 0.76, 'faldoni');

  /* ---------------------------------------------------------------- sala controllo e bussola (p1) */
  contro('sala_controllo_attaccapanni', K5, 'P5_Attaccapanni', 'p1', 43.85, 0.5, 'n', { etichette: M('attaccapanni') });
  contro('sala_controllo_ventilatore', K5, 'P5_Ventilatore', 'p1', 50.6, 5.3, 's', { etichette: M('ventilatore') });
  metti('sala_controllo_pianta', K5, 'P5_PiantaGrande', 'p1', 53.45, 5.12, 180, { etichette: M('pianta') });
  sopra('sala_controllo_tazza', 'P5_TazzaBlu', 'p1', 45.12, 1.62, 90, 0.76, 'tazza');
  sopra('sala_controllo_b_tazza', 'P5_TazzaBianca', 'p1', 42.7, 3.15, 270, 0.76, 'tazza');

  /* ---------------------------------------------------------------- tvcc (p1) */
  // la scrivania F10 ha già tazza, portapenne, piantina e pratiche: i faldoni nel vuoto fra la tazza e il computer
  sopra('tvcc_faldoni', 'P5_Faldoni', 'p1', 45.25, 9.95, 270, 0.75, 'faldoni');
  sopra('tvcc_ventilatore', 'P5_VentilatoreTavolo', 'p1', 46.95, 9.8, 270, 0.75, 'ventilatore');

  /* ---------------------------------------------------------------- armeria (p1) */
  // scudi e caschi antisommossa nell'angolo nord-ovest, prima delle rastrelliere e in fila con loro (pianta: gen2.js):
  // fra loro e il muro nord, aperto, scorre il cancello del corridoio (fino a x = 45,02, y 12,04–12,33); 20 cm dal muro
  // ovest, dove si apre la porta dell'armeria
  dentro('armeria_scudi_caschi', K5, 'P5_ScudiCaschi', 'p1', F('p1', 43.8, 12.4), 90, { retro: 12.4, etichette: M('scudi') });

  /* ---------------------------------------------------------------- spogliatoio (p1) */
  // anfibi a terra in testa alla panca e accanto agli armadietti (non sulla panca: lì davanti si aprono le ante)
  metti('spogliatoio_anfibi_1', K5, 'P5_Anfibi', 'p1', 45.75, 18.25, 0, { collisione: 'nessuna', etichette: M('anfibi') });
  metti('spogliatoio_anfibi_2', K5, 'P5_Anfibi', 'p1', 45.75, 17.27, 90, { collisione: 'nessuna', etichette: M('anfibi') });

  /* ---------------------------------------------------------------- ristoro (p1) */
  metti('ristoro_pianta', K5, 'P5_PiantaGrande', 'p1', 53.45, 33.45, 180, { etichette: M('pianta') });
  contro('ristoro_attaccapanni', K5, 'P5_Attaccapanni', 'p1', 43.6, 30.45, 'o', { etichette: M('attaccapanni') });
  sopra('ristoro_tazza_1', 'P5_TazzaBianca', 'p1', 47.25, 26.35, 90, 0.76, 'tazza');
  sopra('ristoro_tazza_2', 'P5_TazzaBlu', 'p1', 49.95, 26.85, 270, 0.76, 'tazza');

  /* ---------------------------------------------------------------- archivio (p1) */
  sopra('archivio_faldoni', 'P5_Faldoni', 'p1', 20.5, 39.45, 180, 0.75, 'faldoni');   // fra le pratiche e la tazza della scrivania

  /* ---------------------------------------------------------------- direttore (p1) */
  // ritratto e bandiera sul muro ovest, dietro le sedie degli ospiti; pianta nell'angolo nord-est; attaccapanni a est
  aMuro('direttore_ritratto', K5, 'P5_Ritratto', 'p1', 21.2, 41.8, 'o', 1.6, { etichette: M('ritratto') });
  metti('direttore_bandiera', K5, 'P5_Bandiera', 'p1', 21.33, 42.92, 90, { etichette: M('bandiera') });
  metti('direttore_pianta', K5, 'P5_PiantaGrande', 'p1', 29.55, 36.85, 90, { etichette: M('pianta') });
  contro('direttore_attaccapanni', K5, 'P5_AttaccapanniCivile', 'p1', 29.7, 42.48, 'e', { etichette: M('attaccapanni') });

  /* ---------------------------------------------------------------- segreteria (p1) */
  // la scrivania F10 è già piena (computer, pratiche, tazza, portapenne, piantina)
  metti('segreteria_pianta', K5, 'P5_PiantaMedia', 'p1', 30.32, 43.55, 270, { etichette: M('pianta') });

  /* ---------------------------------------------------------------- uffici amministrativi (p1) */
  // sulle scrivanie F10 (computer, tastiera, pratiche, tazza, portapenne, piantina) ci sta solo il ventilatorino
  sopra('uffici_ventilatore_3', 'P5_VentilatoreTavolo', 'p1', 40.92, 39.36, 90, 0.75, 'ventilatore');
  metti('uffici_pianta_1', K5, 'P5_PiantaGrande', 'p1', 34.98, 43.45, 90, { etichette: M('pianta') });
  metti('uffici_pianta_2', K5, 'P5_PiantaMedia', 'p1', 47.12, 40.8, 180, { etichette: M('pianta') });
  contro('uffici_attaccapanni', K5, 'P5_AttaccapanniCivile', 'p1', 47.1, 39.25, 'e', { etichette: M('attaccapanni') });
};
