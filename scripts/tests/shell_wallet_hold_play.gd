extends RefCounted

var expect: Callable
var _host: SceneTree
var root: Window
var shell: Node
var catalog: Catalog
var phase := "boot"
var frames := 0


func setup(host: SceneTree) -> void:
	_host = host
	expect = Callable(host, "expect")
	root = host.root
	var path := "user://shell_wallet_hold_fresh.json"
	_wipe_save_family(path)
	OS.set_environment("SPUD_SAVE", path)
	catalog = Catalog.load_dir("res://data")
	if catalog.error != "":
		_fail("shell wallet hold catalog loads")
		return
	var fresh := Farm.new_game(catalog)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_fail("shell wallet hold fresh save writes")
		return
	file.store_string(JSON.stringify(Farm.to_dict(fresh), "\t"))
	file.close()
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		_fail("main scene missing for shell wallet hold test")
		return
	shell = packed.instantiate()
	shell.name = "ShellWalletHoldTest"
	root.add_child(shell)
	frames = 0
	phase = "boot"


func tick(_delta: float) -> bool:
	if _host != null and _host.failed > 0:
		if shell != null and is_instance_valid(shell):
			shell.queue_free()
		return true
	frames += 1
	match phase:
		"boot":
			if frames < 6:
				return false
			phase = "assert_ready"
		"assert_ready":
			catalog = shell.get("catalog") as Catalog
			expect.call(catalog != null and catalog.error == "", "shell catalog loads for wallet hold test")
			_rebind_hold_save()
			var state: FarmState = shell.get("state")
			expect.call(state != null, "shell state is ready after main scene boots")
			if _host.failed > 0:
				return true
			if shell.has_method("_enter_farm"):
				shell.call("_enter_farm")
			phase = "farm_settle"
			frames = 0
			return false
		"farm_settle":
			if frames < 4:
				return false
			phase = "grow_hold"
			frames = 0
			return false
		"grow_hold":
			var grow_state: FarmState = shell.get("state")
			Tutorial.sync_sim_hold(grow_state)
			expect.call(Farm.sim_hold(grow_state), "shell keeps sim hold on fresh grow beat")
			expect.call(grow_state.tutorial_step == 0, "shell starts on grow beat")
			shell.set("_wallet_baseline", LogMoney.parse(grow_state.fertilizer))
			grow_state.fertilizer = LogMoney.larger(grow_state.fertilizer, 100.0)
			shell.call("_process", 0.05)
			expect.call(grow_state.tutorial_step == 0, "shell _process keeps the grow beat while sim hold is on")
			expect.call(str(Tutorial.current(grow_state).get("id", "")) == "grow", "grow beat unchanged after wallet note")
			var grow_time := Farm.grow_duration(catalog, grow_state, str(grow_state.plots[0].crop_id))
			grow_state.plots[0]["elapsed"] = grow_time
			shell.call("_on_collect", 0)
			expect.call(grow_state.tutorial_step == 1, "shell grow tap advances to wallet beat")
			shell.call("_sync_tutorial")
			phase = "wallet_hold"
			frames = 0
			return false
		"wallet_hold":
			var wallet_state: FarmState = shell.get("state")
			Tutorial.sync_sim_hold(wallet_state)
			expect.call(wallet_state.tutorial_step == 1, "wallet beat is step 1")
			expect.call(str(Tutorial.current(wallet_state).get("id", "")) == "wallet_gain", "wallet beat id is wallet_gain")
			var before_step := wallet_state.tutorial_step
			Tutorial.pulse_step_sim(catalog, wallet_state)
			expect.call(wallet_state.tutorial_step == before_step, "pulse sim does not wallet-advance on sim_hold")
			var grow_time := Farm.grow_duration(catalog, wallet_state, str(wallet_state.plots[0].crop_id))
			wallet_state.plots[0]["elapsed"] = grow_time
			expect.call(Farm.is_ready(catalog, wallet_state, 0), "wallet setup ripens plot 0")
			shell.call("_process", 0.2)
			expect.call(wallet_state.tutorial_step == 1, "shell _process stays on the wallet beat during sim hold")
			shell.set("_wallet_baseline", LogMoney.parse(wallet_state.fertilizer))
			shell.call("_on_collect", 0)
			expect.call(wallet_state.tutorial_step == 2, "shell harvest wallet path advances on wallet beat")
			expect.call(str(Tutorial.current(wallet_state).get("id", "")) == "buy_upgrade", "wallet harvest lands on buy_upgrade")
			shell.queue_free()
			return true
	return false


func _fail(msg: String) -> void:
	expect.call(false, msg)


func _rebind_hold_save() -> void:
	var path := "user://shell_wallet_hold_fresh.json"
	OS.set_environment("SPUD_SAVE", path)
	if catalog == null or catalog.error != "":
		return
	var parsed: Variant = SaveGame.read_dict(path)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var rebound := Farm.from_dict(catalog, parsed)
	if rebound == null:
		return
	shell.set("state", rebound)
	Tutorial.sync_sim_hold(rebound)
	shell.set("_wallet_baseline", null)


func _wipe_save_family(path: String) -> void:
	for suffix in ["", ".tmp", ".bak", ".bak.1", ".bak.2", ".unreadable"]:
		var candidate: String = path + suffix
		if FileAccess.file_exists(candidate):
			DirAccess.remove_absolute(candidate)