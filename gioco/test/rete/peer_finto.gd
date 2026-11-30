extends MultiplayerPeerExtension
## Peer finto per le fotografie: dice di essere il client `io`, collegato al server 1, e butta via tutto quello che
## gli si manda. Serve solo a mostrare la sala d'attesa vista da un client senza un server vero.

var io := 2
var _annunciato := false
var _modo := MultiplayerPeer.TRANSFER_MODE_RELIABLE
var _canale := 0


func _get_unique_id() -> int:
	return io


func _get_connection_status() -> MultiplayerPeer.ConnectionStatus:
	return MultiplayerPeer.CONNECTION_CONNECTED


func _is_server() -> bool:
	return false


func _poll() -> void:
	if not _annunciato:
		_annunciato = true
		peer_connected.emit(1)


func _get_available_packet_count() -> int:
	return 0


func _get_packet_script() -> PackedByteArray:
	return PackedByteArray()


func _put_packet_script(_p: PackedByteArray) -> Error:
	return OK


func _get_max_packet_size() -> int:
	return 1 << 20


func _set_target_peer(_p: int) -> void:
	pass


func _get_packet_peer() -> int:
	return 1


func _get_packet_mode() -> MultiplayerPeer.TransferMode:
	return _modo


func _get_packet_channel() -> int:
	return 0


func _set_transfer_mode(m: MultiplayerPeer.TransferMode) -> void:
	_modo = m


func _get_transfer_mode() -> MultiplayerPeer.TransferMode:
	return _modo


func _set_transfer_channel(c: int) -> void:
	_canale = c


func _get_transfer_channel() -> int:
	return _canale


func _is_server_relay_supported() -> bool:
	return false


func _close() -> void:
	pass


func _disconnect_peer(_p: int, _forza: bool) -> void:
	pass
