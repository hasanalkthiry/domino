extends SceneTree
func _init() -> void:
	for cfg in [DominoGame.CLASSIC, DominoGame.YEMENI]:
		var wins := [0, 0]; var rounds := 0; var blocked := 0
		for m in 200:
			var g := DominoGame.new(cfg, m)
			var guard := 0
			while g.status != "finished" and guard < 20000:
				guard += 1
				if g.status == "round_end":
					rounds += 1
					if g.last_result.reason == "blocked": blocked += 1
					g.next_round(); continue
				g.bot_move(g.turn)
			assert(g.status == "finished")
			var total := 0
			for h in g.hands: total += h.size()
			wins[g.match_winner % 2 if cfg.teams else mini(g.match_winner, 1)] += 1
		print(cfg.mode, " matches=200 rounds=", rounds, " blocked=", blocked, " wins=", wins)
	quit()
