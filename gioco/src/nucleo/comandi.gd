extends Node
## Comandi — le azioni di input del gioco, definite qui e non in project.godot così ogni modulo le trova uguali.
## Tastiera e mouse, più il gamepad per il movimento e per girare la vista.

const AZIONI := {
	"muovi_avanti": [KEY_W, KEY_UP],
	"muovi_indietro": [KEY_S, KEY_DOWN],
	"muovi_sinistra": [KEY_A, KEY_LEFT],
	"muovi_destra": [KEY_D, KEY_RIGHT],
	"corri": [KEY_SHIFT],
	"accovacciati": [KEY_CTRL, KEY_C],
	"interagisci": [KEY_E],            # azione principale sull'oggetto evidenziato
	"azione_alternativa": [KEY_F],     # seconda azione (es. colpire, nascondere)
	"lascia": [KEY_G],                 # posa l'oggetto che si ha in mano
	"oggetto_successivo": [KEY_Q],     # scorre l'inventario
	"cambia_personaggio": [KEY_TAB],   # passa a un personaggio libero (quando i giocatori sono meno di 4)
	"mappa": [KEY_M],
	"taccuino": [KEY_J],               # indizi raccolti
	"chat": [KEY_ENTER],
	"pausa": [KEY_ESCAPE],
	# la vista isometrica (TelecameraGiocatore): scatti di 90° e zoom (anche con la rotella del mouse: girata è lo zoom,
	# premuta gira la vista; la legge la telecamera, non è un'azione)
	"ruota_vista_sinistra": [KEY_Z],
	"ruota_vista_destra": [KEY_X],
	"avvicina": [KEY_EQUAL, KEY_KP_ADD],
	"allontana": [KEY_MINUS, KEY_KP_SUBTRACT],
}
const ASSI := {
	"muovi_avanti": [JOY_AXIS_LEFT_Y, -1.0], "muovi_indietro": [JOY_AXIS_LEFT_Y, 1.0],
	"muovi_sinistra": [JOY_AXIS_LEFT_X, -1.0], "muovi_destra": [JOY_AXIS_LEFT_X, 1.0],
}
## I pulsanti del gamepad: i dorsali girano la vista (lo zoom è sulla levetta destra, la legge TelecameraGiocatore).
const PULSANTI := {
	"ruota_vista_sinistra": [JOY_BUTTON_LEFT_SHOULDER],
	"ruota_vista_destra": [JOY_BUTTON_RIGHT_SHOULDER],
}


func _enter_tree() -> void:
	for azione in AZIONI:
		if not InputMap.has_action(azione):
			InputMap.add_action(azione, 0.3)
		for tasto in AZIONI[azione]:
			var ev := InputEventKey.new()
			ev.physical_keycode = tasto
			InputMap.action_add_event(azione, ev)
	for azione in PULSANTI:
		for pulsante in PULSANTI[azione]:
			var eb := InputEventJoypadButton.new()
			eb.button_index = pulsante
			InputMap.action_add_event(azione, eb)
	for azione in ASSI:
		var ej := InputEventJoypadMotion.new()
		ej.axis = ASSI[azione][0]
		ej.axis_value = ASSI[azione][1]
		InputMap.action_add_event(azione, ej)
