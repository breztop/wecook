extends SceneTree
const Monitor := preload("res://game/performance_monitor.gd")
var completed := false
var success := false
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var monitor := Monitor.new()
	root.add_child(monitor)
	assert(not monitor.enabled and not monitor.is_processing())
	var args := OS.get_cmdline_user_args()
	assert(not args.is_empty())
	monitor.uploaded.connect(func(ok, _code):
		completed = true
		success = ok
	)
	monitor.configure(true, "http://127.0.0.1:" + args[0], func(): return {"tag":"kitchen","role":"local","mode":"practice","level":1,"protocol":29}, true)
	assert(monitor.enabled and monitor._label.visible)
	monitor.set_process(false)
	var mem := Monitor._resident_memory()
	print("Process RSS MiB=", mem.x, " peak=", mem.y)
	if OS.has_feature("linux"):
		assert(mem.x > 0, "Linux process RSS should be available")
	for i in range(1801):
		monitor._sample_step(1.0 / 60.0)
	var until := Time.get_ticks_msec() + 10000
	while not completed and Time.get_ticks_msec() < until:
		await process_frame
	assert(completed and success, "diagnostic upload to loopback receiver")
	monitor.configure(false, "http://127.0.0.1:" + args[0], Callable(), true)
	assert(not monitor.enabled and not monitor._label.visible and monitor._events.is_empty())
	print("Performance monitor tests: passed")
	quit()
