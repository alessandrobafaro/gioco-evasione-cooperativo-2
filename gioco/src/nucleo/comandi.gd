extends Node
## Comandi — le azioni di input del gioco, definite qui e non in project.godot così ogni modulo le trova uguali.
## Tastiera e mouse, più il gamepad per il movimento.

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
}
const ASSI := {
	"muovi_avanti": [JOY_AXIS_LEFT_Y, -1.0], "muovi_indietro": [JOY_AXIS_LEFT_Y, 1.0],
	"muovi_sinistra": [JOY_AXIS_LEFT_X, -1.0], "muovi_destra": [JOY_AXIS_LEFT_X, 1.0],
}


func _enter_tree() -> void:
	for azione in AZIONI:
		if not InputMap.has_action(azione):
			InputMap.add_action(azione, 0.3)
		for tasto in AZIONI[azione]:
			var ev := InputEventKey.new()
			ev.physical_keycode = tasto
			InputMap.action_add_event(azione, ev)
	for azione in ASSI:
		var ej := InputEventJoypadMotion.new()
		ej.axis = ASSI[azione][0]
		ej.axis_value = ASSI[azione][1]
		InputMap.action_add_event(azione, ej)
