extends RefCounted


# Accelerate the customer clock. Player two's purchase crosses the real transport.
static func play_step(game):
	var rules = game.rules
	rules.tick(.75)
	for g in rules.s.guests:
		if g.state != "order":
			continue
		rules.use(0, g.table)
		for id in [0, 1, 2, 3]:
			rules.use(0, id)
		rules.tick(4.1)
		rules.use(0, 1)
		rules.use(0, 3)
		if g.dish == "deluxe":
			rules.use(0, 4)
			rules.use(0, 3)
		for id in [6, 3, 3, g.table]:
			rules.use(0, id)
		rules.tick(5.1)
		rules.use(0, g.table)
		rules.use(0, 7)
		rules.workers[0] = 7
		rules.tick(3.1)
		rules.use(0, 7)
		rules.use(0, 6)
