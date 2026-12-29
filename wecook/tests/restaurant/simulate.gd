extends RefCounted

# Real controller interactions, accelerated guest clock.
static func play_step(game):
	var rules = game.rules
	rules.tick(.75)
	for g in rules.s.guests:
		if g.state != "order": continue
		rules.use(0,g.table)
		rules.use(0,0) # lettuce
		rules.use(0,1) # board
		rules.workers[0]=1
		rules.tick(4.7)
		rules.workers[0]=-1
		rules.use(0,3) # rack
		rules.use(0,1)
		rules.use(0,g.table)
		rules.tick(5.1)
		rules.use(0,g.table)
		rules.use(0,4) # sink
		rules.workers[0]=4
		rules.tick(1.9)
		rules.workers[0]=-1
