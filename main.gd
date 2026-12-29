extends Node
# Gets players connected. What happens in the match is up to game.gd.
#
# Start without clicking:
#   godot --headless -- --server
#   godot -- --join=127.0.0.1

@onready var game = $Game
@onready var world = $World
@onready var effects = $Effects
@onready var sounds = $Sounds
@onready var m_spawner = $MultiplayerSpawner

@onready var ui_interface = $Menu
@onready var text_inp_ip = $Menu/Box/Ip
@onready var status_label = $Menu/Box/Status

func _ready() -> void:
	multiplayer.peer_connected.connect(_peer_connected)
	multiplayer.peer_disconnected.connect(_peer_disconnected)
	multiplayer.connected_to_server.connect(_connected_to_server)
	multiplayer.connection_failed.connect(_connection_failed)
	multiplayer.server_disconnected.connect(_server_disconnected)

	# after a disconnect the scene reloads, do not auto join again then
	if get_tree().has_meta("args_used"): return
	get_tree().set_meta("args_used", true)
	for arg in OS.get_cmdline_user_args():
		if arg == "--server":
			start_server()
		elif arg.begins_with("--join="):
			start_client(arg.trim_prefix("--join="))

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("fullscreen"):
		var is_full = get_window().mode == Window.MODE_FULLSCREEN
		get_window().mode = Window.MODE_WINDOWED if is_full else Window.MODE_FULLSCREEN

func start_server() -> void:
	var peer = ENetMultiplayerPeer.new()
	var err = peer.create_server(Config.PORT, Config.MAX_PLAYERS)
	if err != OK:
		printerr("could not start the server: ", error_string(err))
		status_label.text = "COULD NOT START SERVER"
		return
	print("server started on port ", Config.PORT)
	multiplayer.multiplayer_peer = peer
	ui_interface.visible = false
	game.stop_match() # nobody is here yet

func start_client(ip: String) -> void:
	var peer = ENetMultiplayerPeer.new()
	var err = peer.create_client(ip, Config.PORT)
	if err != OK:
		status_label.text = "BAD ADDRESS"
		return
	multiplayer.multiplayer_peer = peer
	status_label.text = "CONNECTING..."
	_set_buttons_disabled(true)

func _peer_connected(id: int) -> void:
	if not multiplayer.is_server(): return
	print("peer connected ", id)
	_shorten_timeout(id)
	game.add_player(id)

func _peer_disconnected(id: int) -> void:
	if not multiplayer.is_server(): return
	print("peer disconnected ", id)
	game.remove_player(id)

func _connected_to_server() -> void:
	_shorten_timeout(1)
	ui_interface.visible = false

func _connection_failed() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	status_label.text = "CONNECTION FAILED"
	_set_buttons_disabled(false)

func _server_disconnected() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	get_tree().reload_current_scene.call_deferred()

# notice a crashed peer after 3 to 8 seconds, by default it can take 30
func _shorten_timeout(id: int) -> void:
	multiplayer.multiplayer_peer.get_peer(id).set_timeout(32, 3000, 8000)

func _set_buttons_disabled(disabled: bool) -> void:
	$Menu/Box/Server.disabled = disabled
	$Menu/Box/Client.disabled = disabled

func _on_server_pressed() -> void:
	start_server()

func _on_client_pressed() -> void:
	start_client(text_inp_ip.text.strip_edges())
