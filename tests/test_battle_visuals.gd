extends TestBase

const Stage = preload("res://scripts/battle_stage.gd")
const Art = preload("res://scripts/hero_art.gd")

func make_stage() -> Control:
	var stage = Stage.new()
	stage.size = Vector2(1000, 300)
	stage.configure(CardData.get_card("sniper"), 1, CardData.get_card("artillery"), 1, &"player", 20.0, 18.0)
	return stage

func test_anchors_follow_current_actor_transform_and_seek() -> void:
	var stage = make_stage()
	if not check(stage.has_method("skill_anchor") and stage.has_method("skill_target"), "stage exposes current actor anchors"):
		stage.free()
		return
	for t in [0.9, 1.4, 2.3, 3.1]:
		stage.set_elapsed(t)
		for side in [true, false]:
			var art: Control = stage._player_art if side else stage._enemy_art
			var expected: Vector2 = art.get_transform() * art.visual_anchor("muzzle")
			check(stage.skill_anchor(side).is_equal_approx(expected), "muzzle follows actor at %.1f" % t)
			var other: Control = stage._enemy_art if side else stage._player_art
			check(stage.skill_target(side).is_equal_approx(other.get_transform() * other.visual_anchor("body")), "target follows opposing actor")
		var first: Vector2 = stage.skill_anchor(true)
		stage.set_elapsed(0.0)
		stage.set_elapsed(t)
		check(first.is_equal_approx(stage.skill_anchor(true)), "seeking is deterministic, including clash")
	stage.skip()
	check(stage.finished, "skip settles timeline")
	var settled: Vector2 = stage.skill_anchor(true)
	stage.set_elapsed(Stage.TOTAL_TIME)
	check(settled.is_equal_approx(stage.skill_anchor(true)), "skip matches final seek")
	stage.free()

func test_all_eight_skills_have_distinct_directional_visual_contracts() -> void:
	var stage = make_stage()
	var fx: Control = stage._fx
	if not check(fx.has_method("skill_geometry"), "effects expose render geometry for verification"):
		stage.free()
		return
	var silhouettes := {}
	for card in CardData.CARDS:
		for side in [true, false]:
			stage.configure(card, 1, card, 1, &"player", 20.0, 18.0)
			fx = stage._fx
			stage.set_elapsed(1.4)
			var g: Dictionary = fx.skill_geometry(str(card.skill), side, 0.6)
			eq(g.source, stage.skill_anchor(side), "source follows muzzle")
			eq(g.target, stage.skill_target(side), "target follows opponent")
			check(g.direction.dot((g.target - g.source).normalized()) > 0.99, "all skills face source to target")
			check(g.color.is_equal_approx(Color(HeroArt.LOOKS[card.id].primary)), "hero identity keeps palette")
			check(g.floor_radii.x > g.floor_radii.y * 2.0, "floor rings are perspective ellipses")
			check(g.points.size() >= 3, "distinct effect has visible geometry")
			silhouettes[g.silhouette] = true
			if card.skill == "barrage":
				var a: Vector2 = fx.projectile_point(g.source, g.target, 0.0, 60.0)
				var b: Vector2 = fx.projectile_point(g.source, g.target, 1.0, 60.0)
				check(a.is_equal_approx(g.source) and b.is_equal_approx(g.target), "shell parabola connects actual actors")
	eq(silhouettes.size(), 8, "eight skills have different silhouettes")
	stage.free()


func test_stage_assigns_drawable_size_to_both_hero_art_nodes() -> void:
	var stage = make_stage()
	check(stage._player_art.size.x > 1.0 and stage._player_art.size.y > 1.0, "player stage art has drawable size")
	check(stage._enemy_art.size.x > 1.0 and stage._enemy_art.size.y > 1.0, "enemy stage art has drawable size")
	stage.free()


func test_portrait_configure_preserves_explicit_minimum() -> void:
	var art = Art.new()
	art.custom_minimum_size = Vector2(148, 132)
	art.configure(CardData.get_card("drone"), 1, "player")
	eq(art.custom_minimum_size, Vector2(148, 132), "caller owns portrait minimum")
	art.free()
