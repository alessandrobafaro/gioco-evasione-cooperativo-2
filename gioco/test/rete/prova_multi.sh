#!/bin/bash
# Prova a più processi del modulo rete, tutta su questa macchina e senza schermo.
#
#  1. Partita ospitata: Anna ospita (server e giocatore), Bruno entra con il codice partita, Carla con "localhost:porta",
#     Dario con "127.0.0.1:porta"; Ezio, il quinto, deve essere rifiutato. Personaggi (con una richiesta doppia),
#     inizio, movimento, stato, richieste (anche false), eventi, istantanee della Sim finta, Dario che esce e rientra a
#     partita iniziata, caduta del server (Anna si uccide con SIGKILL), poi Bruno ospita di nuovo e Carla rientra.
#  2. Server dedicato senza schermo (`-- --server`, la scena principale vera) con Fabio e Gina; rimasto vuoto a partita
#     iniziata torna da solo in sala d'attesa (--attesa-vuoto 3) e Ugo ci fa una partita nuova.
#
# Ogni processo è guidato da un copione in test/rete/copioni/ (vedi test/rete/attore.gd) e scrive il suo esito.
#
# Uso (da qualunque cartella):
#   test/rete/prova_multi.sh [-n GIRI] [--tramite URL] [--ritardo MS] [--variazione MS] [--perdita PERCENTO] [--solo-ospitata|--solo-dedicato]
# Con --tramite tutti entrano con il codice della stanza, passando dal programma di tramite/ in ascolto a quell'indirizzo
# (lo accende e lo spegne test/rete/prova_tramite.sh). Con --ritardo/--perdita i client della prova 1 passano da test/rete/ripetitore_lento.py (ritardo e perdita in tutte
# e due le direzioni). Esce con 0 se tutti i giri vanno bene. I registri restano nella cartella stampata alla fine.

set -u
cd "$(dirname "$0")/../.." || exit 2          # la cartella gioco/
[ -d .godot/imported ] || godot --headless --import >/dev/null 2>&1

giri=1
ritardo=""
variazione=20
perdita=0
tramite=""
fai_ospitata=1
fai_dedicato=1
while [ $# -gt 0 ]; do
	case "$1" in
		-n) giri="$2"; shift 2 ;;
		--ritardo) ritardo="$2"; shift 2 ;;
		--variazione) variazione="$2"; shift 2 ;;
		--perdita) perdita="$2"; shift 2 ;;
		--tramite) tramite="$2"; shift 2 ;;
		--solo-ospitata) fai_dedicato=0; shift ;;
		--solo-dedicato) fai_ospitata=0; shift ;;
		*) echo "argomento sconosciuto: $1"; exit 2 ;;
	esac
done
if [ -n "$ritardo" ] || [ "$perdita" != "0" ]; then lento=1; ritardo="${ritardo:-0}"; else lento=0; fi

base="$(mktemp -d "${TMPDIR:-/tmp}/prova_rete.XXXXXX")"
attore() {   # attore DIR NOME COPIONE [argomenti...]
	local d="$1" n="$2" c="$3"; shift 3
	timeout 300 godot --headless --path . -s res://test/rete/attore.gd -- \
		--copione "res://test/rete/copioni/$c.gd" --nome "$n" --dir "$d" "$@" >"$d/$n.log" 2>&1
	echo $? >"$d/uscita.$n"
}
aspetta_file() {   # aspetta_file FILE SECONDI
	local i=0
	while [ ! -e "$1" ] && [ $i -lt $(($2 * 10)) ]; do sleep 0.1; i=$((i + 1)); done
	[ -e "$1" ]
}
controlla_esiti() {   # controlla_esiti DIR NOMI... → stampa e restituisce il numero di problemi
	local d="$1"; shift
	local problemi=0
	for n in "$@"; do
		local e; e="$(cat "$d/esito.$n" 2>/dev/null || echo "nessun esito")"
		local u; u="$(cat "$d/uscita.$n" 2>/dev/null || echo "?")"
		if [ "$e" = "OK" ]; then
			echo "    $n: OK (uscita $u)"
		else
			echo "    $n: FALLITO (uscita $u)"; echo "$e" | sed 's/^/        /'
			problemi=$((problemi + 1))
		fi
		if grep -q -E "SCRIPT ERROR|^ERROR:" "$d/$n.log" 2>/dev/null; then
			echo "    $n: errori nel registro:"; grep -A2 -E "SCRIPT ERROR|^ERROR:" "$d/$n.log" | head -20 | sed 's/^/        /'
			problemi=$((problemi + 1))
		fi
	done
	return $problemi
}

falliti=0
for giro in $(seq 1 "$giri"); do
	echo "== giro $giro di $giri"
	porta=$((20000 + (RANDOM % 1000) * 10))

	if [ $fai_ospitata = 1 ]; then
		d="$base/giro$giro/ospitata"; mkdir -p "$d"
		porta_amici=$porta
		extra=()
		if [ $lento = 1 ]; then
			porta_amici=$((porta + 3))
			python3 test/rete/ripetitore_lento.py --ascolta $porta_amici --verso $porta --ritardo "$ritardo" \
				--variazione "$variazione" --perdita "$perdita" >"$d/ripetitore.log" 2>&1 &
			ripetitore=$!
			extra=(--ritardo "$ritardo")
			echo "   passando dal ripetitore: ritardo ${ritardo}±${variazione} ms, perdita ${perdita}% per direzione"
		fi
		e_carla="localhost:$porta_amici"; e_dario="127.0.0.1:$porta_amici"; per_anna=(--upnp --tramite no)
		if [ -n "$tramite" ]; then
			extra+=(--tramite "$tramite"); per_anna=(); e_carla=codice; e_dario=codice
		fi
		inizio=$(date +%s)
		pids=()
		attore "$d" Anna ospite --porta $porta --porta_amici $porta_amici "${per_anna[@]}" "${extra[@]}" 2>/dev/null &   # alla fine si uccide: niente «Killed»
		pids+=($!)
		aspetta_file "$d/aperto" 30 || echo "   Anna non ha aperto la partita"
		attore "$d" Bruno cliente --entrata codice --porta $porta "${extra[@]}" &
		pids+=($!)
		attore "$d" Carla cliente --entrata "$e_carla" --porta $porta "${extra[@]}" &
		pids+=($!)
		attore "$d" Dario cliente --entrata "$e_dario" --porta $porta "${extra[@]}" &
		pids+=($!)
		attore "$d" Ezio quinto --entrata "$e_dario" "${extra[@]}" &
		pids+=($!)
		wait "${pids[@]}"
		[ $lento = 1 ] && kill $ripetitore 2>/dev/null && wait $ripetitore 2>/dev/null
		echo "   partita ospitata ($(($(date +%s) - inizio)) s):"
		controlla_esiti "$d" Anna Bruno Carla Dario Ezio || falliti=$((falliti + 1))
		grep -h "mi sono accorto della caduta" "$d"/*.log | sed 's/^/    /'
		[ $lento = 1 ] && sed 's/^/    /' "$d/ripetitore.log" | tail -1
	fi

	if [ $fai_dedicato = 1 ]; then
		d="$base/giro$giro/dedicato"; mkdir -p "$d"
		porta2=$((porta + 5))
		inizio=$(date +%s)
		timeout 300 godot --headless --path . -- --server --porta $porta2 --senza-upnp --attesa-vuoto 3 >"$d/server.log" 2>&1 &
		server=$!
		i=0; while ! grep -q "Server dedicato pronto" "$d/server.log" 2>/dev/null && [ $i -lt 300 ]; do sleep 0.1; i=$((i + 1)); done
		attore "$d" Fabio cliente_dedicato --sim-vera --entrata "127.0.0.1:$porta2" &
		f1=$!
		attore "$d" Gina cliente_dedicato --sim-vera --entrata "127.0.0.1:$porta2" &
		f2=$!
		wait $f1 $f2
		# rimasto vuoto a partita iniziata, il server torna da solo in sala d'attesa (qui dopo 3 secondi): Ugo ricomincia
		i=0; while ! grep -q "si torna alla sala d'attesa" "$d/server.log" 2>/dev/null && [ $i -lt 100 ]; do sleep 0.1; i=$((i + 1)); done
		attore "$d" Ugo cliente_dedicato_dopo --sim-vera --entrata "127.0.0.1:$porta2"
		sleep 0.5
		kill -INT $server 2>/dev/null; wait $server 2>/dev/null
		echo "   server dedicato ($(($(date +%s) - inizio)) s):"
		problemi=0
		controlla_esiti "$d" Fabio Gina Ugo || problemi=1
		for riga in "Server dedicato in ascolto sulla porta UDP $porta2" "Entra Fabio" "Entra Gina" "La partita comincia" "Esce Fabio" "Esce Gina" \
				"si torna alla sala d'attesa" "Entra Ugo"; do
			grep -q "$riga" "$d/server.log" || { echo "    server: manca «$riga» nel registro"; problemi=1; }
		done
		if grep -q -E "SCRIPT ERROR|^ERROR:" "$d/server.log"; then
			echo "    server: errori nel registro:"; grep -A2 -E "SCRIPT ERROR|^ERROR:" "$d/server.log" | head -20 | sed 's/^/        /'; problemi=1
		fi
		[ $problemi = 0 ] && echo "    server: OK" || falliti=$((falliti + 1))
	fi
done

echo
echo "registri in $base"
if [ $falliti = 0 ]; then echo "prova_multi: tutto a posto ($giri giri)"; exit 0; fi
echo "prova_multi: $falliti prove fallite su $giri giri"
exit 1
