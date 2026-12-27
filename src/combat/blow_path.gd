class_name BlowPath
extends RefCounted
## The way the hero's weapon travels in each blow, seen through his own eyes
## (camera space: x right, y up, -z ahead). A blow is a path through four
## places: drawn back (WIND), as it lands (LAND), carried past (PAST) and
## spent (SPENT). It starts from wherever the hand is, so a blow that follows
## another flows out of it, and each chain is laid out so that one blow ends
## near where the next is drawn. Pure functions, unit-tested in
## tests/unit/combat/blow_path_test.gd; drawn by [Viewmodel].

enum { WIND, LAND, PAST, SPENT }

## The share of the strike after which it lands (Player resolves it there),
## and the share of the recovery in which the weapon still swings on.
const LANDS_AT := 0.55
const SWING_ON := 0.4

## Each blow: four places, each [the hand, the way the blade points, the way
## its edge leads], then how the body goes with it, as the eye feels it:
## [pitch, yaw, roll, push] drawn back, and the same as it lands (radians and
## metres; yaw + to the left, roll + leans left, pitch + looks up).
const PATHS := {
	# --- cuts: sword and dagger ---
	&"slash": [
		[Vector3(0.40, 0.02, -0.24), Vector3(0.55, 0.85, 0.15), Vector3(-0.7, 0.1, -0.7)],
		[Vector3(0.11, -0.13, -0.46), Vector3(-0.05, 0.28, -1.0), Vector3(-1.0, -0.3, 0.0)],
		[Vector3(-0.13, -0.24, -0.36), Vector3(-0.85, -0.02, -0.55), Vector3(-0.55, -0.2, 0.8)],
		[Vector3(-0.17, -0.27, -0.26), Vector3(-0.9, 0.25, -0.2), Vector3(-0.2, -0.2, 0.95)],
		[0.006, -0.03, -0.014, -0.02], [-0.008, 0.045, 0.026, 0.05]],
	&"backhand": [
		[Vector3(-0.15, -0.12, -0.26), Vector3(-0.8, 0.6, -0.05), Vector3(0.6, -0.1, -0.8)],
		[Vector3(0.10, -0.14, -0.47), Vector3(0.02, 0.24, -1.0), Vector3(1.0, -0.15, 0.0)],
		[Vector3(0.36, -0.18, -0.36), Vector3(0.88, 0.02, -0.5), Vector3(0.5, -0.1, 0.86)],
		[Vector3(0.42, -0.24, -0.22), Vector3(0.9, -0.2, -0.1), Vector3(0.1, -0.2, 0.95)],
		[0.004, 0.034, 0.016, -0.01], [-0.006, -0.042, -0.026, 0.05]],
	&"undercut": [
		[Vector3(0.43, -0.34, -0.18), Vector3(0.7, -0.55, -0.15), Vector3(-0.3, 0.6, -0.75)],
		[Vector3(0.14, -0.19, -0.46), Vector3(0.0, 0.1, -1.0), Vector3(-0.6, 0.8, 0.0)],
		[Vector3(-0.05, -0.02, -0.42), Vector3(-0.45, 0.85, -0.35), Vector3(-0.4, 0.2, 0.9)],
		[Vector3(-0.02, 0.05, -0.30), Vector3(-0.3, 0.95, 0.1), Vector3(-0.2, 0.0, 1.0)],
		[-0.022, -0.026, -0.018, -0.02], [0.026, 0.022, 0.024, 0.045]],
	&"chop": [
		[Vector3(0.15, 0.10, -0.26), Vector3(0.05, 0.85, 0.5), Vector3(0.0, 0.5, -0.86)],
		[Vector3(0.09, -0.08, -0.47), Vector3(0.0, 0.38, -0.92), Vector3(-0.45, -0.8, -0.35)],
		[Vector3(0.04, -0.29, -0.43), Vector3(-0.12, -0.2, -1.0), Vector3(-0.6, -0.8, 0.1)],
		[Vector3(0.10, -0.36, -0.32), Vector3(-0.2, -0.1, -0.95), Vector3(-0.6, -0.8, 0.1)],
		[0.03, 0.0, -0.006, -0.03], [-0.05, 0.004, 0.006, 0.06]],
	&"cleave": [
		[Vector3(0.33, 0.12, -0.18), Vector3(0.45, 0.7, 0.55), Vector3(-0.4, 0.5, -0.75)],
		[Vector3(0.11, -0.08, -0.47), Vector3(-0.02, 0.25, -1.0), Vector3(-0.7, -0.7, 0.0)],
		[Vector3(-0.14, -0.31, -0.36), Vector3(-0.75, -0.45, -0.5), Vector3(-0.4, -0.6, 0.7)],
		[Vector3(-0.17, -0.37, -0.24), Vector3(-0.85, -0.45, -0.15), Vector3(-0.2, -0.5, 0.85)],
		[0.028, -0.05, -0.03, -0.04], [-0.045, 0.06, 0.045, 0.08]],
	&"behead": [
		[Vector3(0.43, 0.02, -0.18), Vector3(0.95, 0.25, 0.15), Vector3(-0.2, 0.0, -1.0)],
		[Vector3(0.11, -0.06, -0.47), Vector3(0.0, 0.16, -1.0), Vector3(-1.0, 0.0, 0.0)],
		[Vector3(-0.17, -0.08, -0.36), Vector3(-0.92, 0.06, -0.4), Vector3(-0.35, 0.0, 0.93)],
		[Vector3(-0.20, -0.14, -0.24), Vector3(-0.92, 0.2, -0.1), Vector3(-0.1, 0.0, 0.98)],
		[0.0, -0.07, -0.03, -0.03], [-0.01, 0.08, 0.04, 0.08]],
	&"throat": [
		[Vector3(0.40, -0.03, -0.26), Vector3(0.85, 0.35, -0.3), Vector3(-0.3, 0.0, -0.95)],
		[Vector3(0.10, -0.06, -0.47), Vector3(-0.05, 0.2, -1.0), Vector3(-1.0, 0.0, 0.0)],
		[Vector3(-0.14, -0.08, -0.36), Vector3(-0.9, 0.15, -0.4), Vector3(-0.4, 0.0, 0.9)],
		[Vector3(-0.16, -0.16, -0.26), Vector3(-0.85, 0.3, -0.3), Vector3(-0.3, 0.0, 0.93)],
		[0.0, -0.045, -0.02, -0.02], [-0.006, 0.05, 0.03, 0.06]],
	# --- thrusts: sword and dagger ---
	&"lunge": [
		[Vector3(0.31, -0.24, -0.10), Vector3(-0.08, 0.1, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.13, -0.11, -0.48), Vector3(-0.12, 0.1, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.12, -0.10, -0.50), Vector3(-0.12, 0.1, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.20, -0.18, -0.36), Vector3(-0.06, 0.2, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[0.0, -0.03, -0.012, -0.05], [-0.012, 0.022, 0.012, 0.11]],
	&"stab": [
		[Vector3(0.30, -0.18, -0.20), Vector3(-0.08, 0.15, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.12, -0.12, -0.48), Vector3(-0.14, 0.12, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.10, -0.11, -0.50), Vector3(-0.16, 0.12, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.10, -0.17, -0.38), Vector3(-0.4, 0.3, -0.9), Vector3(-1.0, -0.2, 0.0)],
		[0.0, -0.016, -0.008, -0.02], [-0.008, 0.018, 0.01, 0.05]],
	&"upstab": [
		[Vector3(0.28, -0.42, -0.20), Vector3(-0.05, 0.2, -1.0), Vector3(0.0, -1.0, -0.2)],
		[Vector3(0.12, -0.22, -0.46), Vector3(-0.08, 0.6, -0.8), Vector3(0.0, -0.8, -0.6)],
		[Vector3(0.10, -0.08, -0.47), Vector3(-0.08, 0.8, -0.6), Vector3(0.0, -0.6, -0.8)],
		[Vector3(0.14, 0.0, -0.34), Vector3(-0.05, 0.9, -0.4), Vector3(0.0, -0.4, -0.9)],
		[-0.025, -0.01, -0.006, -0.02], [0.03, 0.012, 0.01, 0.05]],
	&"overstab": [
		[Vector3(0.20, 0.08, -0.26), Vector3(-0.05, 0.6, -0.6), Vector3(-0.4, -0.6, -0.6)],
		[Vector3(0.10, -0.05, -0.48), Vector3(-0.12, -0.05, -1.0), Vector3(-0.8, -0.6, 0.1)],
		[Vector3(0.08, -0.20, -0.46), Vector3(-0.14, -0.4, -0.9), Vector3(-0.85, -0.5, 0.3)],
		[Vector3(0.16, -0.28, -0.36), Vector3(-0.1, -0.1, -1.0), Vector3(-0.5, -0.85, 0.1)],
		[0.03, -0.008, -0.006, -0.03], [-0.045, 0.006, 0.008, 0.06]],
	&"plunge": [
		[Vector3(0.18, 0.04, -0.30), Vector3(-0.1, -0.5, -0.85), Vector3(-1.0, -0.1, 0.1)],
		[Vector3(0.10, -0.22, -0.46), Vector3(-0.12, -0.85, -0.5), Vector3(-1.0, 0.0, 0.1)],
		[Vector3(0.10, -0.29, -0.45), Vector3(-0.12, -0.88, -0.45), Vector3(-1.0, 0.0, 0.1)],
		[Vector3(0.14, -0.24, -0.42), Vector3(-0.1, -0.8, -0.6), Vector3(-1.0, 0.0, 0.1)],
		[0.02, 0.0, 0.0, -0.02], [-0.06, 0.0, 0.0, 0.07]],
	# --- the spear ---
	&"thrust": [
		[Vector3(0.33, -0.24, -0.04), Vector3(-0.06, 0.06, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.18, -0.16, -0.46), Vector3(-0.11, 0.07, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.17, -0.15, -0.49), Vector3(-0.11, 0.07, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.24, -0.20, -0.36), Vector3(-0.09, 0.05, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[0.0, -0.03, -0.012, -0.04], [-0.008, 0.026, 0.012, 0.09]],
	&"low_thrust": [
		[Vector3(0.34, -0.12, -0.06), Vector3(-0.06, -0.12, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.18, -0.24, -0.44), Vector3(-0.11, -0.28, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.17, -0.25, -0.47), Vector3(-0.11, -0.3, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.28, -0.24, -0.34), Vector3(0.1, -0.12, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[0.012, -0.024, -0.01, -0.03], [-0.03, 0.022, 0.012, 0.08]],
	&"high_thrust": [
		[Vector3(0.31, 0.08, -0.06), Vector3(-0.07, -0.08, -1.0), Vector3(-0.8, 0.6, 0.0)],
		[Vector3(0.20, 0.0, -0.40), Vector3(-0.11, -0.05, -1.0), Vector3(-0.8, 0.6, 0.0)],
		[Vector3(0.19, -0.02, -0.42), Vector3(-0.11, -0.06, -1.0), Vector3(-0.8, 0.6, 0.0)],
		[Vector3(0.26, -0.10, -0.34), Vector3(-0.08, 0.0, -1.0), Vector3(-0.8, 0.6, 0.0)],
		[0.026, -0.02, -0.008, -0.03], [-0.028, 0.02, 0.012, 0.08]],
	&"sweep": [
		[Vector3(0.46, -0.16, -0.24), Vector3(0.9, 0.1, -0.35), Vector3(-0.35, 0.0, -0.93)],
		[Vector3(0.16, -0.17, -0.44), Vector3(0.0, 0.06, -1.0), Vector3(-1.0, 0.0, 0.0)],
		[Vector3(-0.08, -0.19, -0.38), Vector3(-0.85, 0.05, -0.5), Vector3(-0.5, 0.0, 0.85)],
		[Vector3(-0.06, -0.22, -0.30), Vector3(-0.7, 0.05, -0.7), Vector3(-0.7, 0.0, 0.7)],
		[0.0, -0.06, -0.02, -0.03], [-0.008, 0.07, 0.03, 0.06]],
	&"drive": [
		[Vector3(0.34, -0.26, 0.0), Vector3(-0.05, 0.05, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.16, -0.15, -0.48), Vector3(-0.11, 0.07, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.15, -0.14, -0.50), Vector3(-0.11, 0.07, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.22, -0.20, -0.36), Vector3(-0.09, 0.05, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[0.0, -0.045, -0.02, -0.06], [-0.014, 0.034, 0.018, 0.13]],
	&"charge": [
		[Vector3(0.32, -0.24, -0.04), Vector3(-0.06, 0.05, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.17, -0.14, -0.48), Vector3(-0.11, 0.07, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.16, -0.13, -0.50), Vector3(-0.11, 0.07, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.24, -0.20, -0.36), Vector3(-0.09, 0.05, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[0.0, -0.03, -0.012, -0.05], [-0.014, 0.026, 0.014, 0.12]],
	&"impale": [
		[Vector3(0.33, -0.34, -0.02), Vector3(-0.06, 0.14, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.16, -0.18, -0.48), Vector3(-0.11, 0.1, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.16, -0.06, -0.47), Vector3(-0.11, 0.34, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.20, -0.16, -0.38), Vector3(-0.09, 0.2, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[-0.012, -0.03, -0.012, -0.05], [0.02, 0.02, 0.014, 0.12]],
	# --- the long pike, in both hands (the other hand guides the shaft) ---
	&"pike_thrust": [
		[Vector3(0.20, -0.30, 0.12), Vector3(-0.08, 0.05, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.11, -0.19, -0.35), Vector3(-0.05, 0.05, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.10, -0.18, -0.39), Vector3(-0.05, 0.05, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.14, -0.24, -0.20), Vector3(-0.07, 0.05, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[0.0, -0.03, -0.014, -0.06], [-0.012, 0.028, 0.014, 0.11]],
	&"pike_low": [
		[Vector3(0.21, -0.15, 0.10), Vector3(-0.08, -0.08, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.11, -0.22, -0.34), Vector3(-0.05, -0.16, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.10, -0.23, -0.38), Vector3(-0.05, -0.18, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.14, -0.26, -0.18), Vector3(-0.05, -0.05, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[0.012, -0.026, -0.012, -0.05], [-0.034, 0.024, 0.014, 0.10]],
	&"pike_high": [
		[Vector3(0.21, -0.03, 0.08), Vector3(-0.08, -0.05, -1.0), Vector3(-0.8, 0.6, 0.0)],
		[Vector3(0.13, -0.07, -0.33), Vector3(-0.06, -0.02, -1.0), Vector3(-0.8, 0.6, 0.0)],
		[Vector3(0.12, -0.08, -0.36), Vector3(-0.06, -0.03, -1.0), Vector3(-0.8, 0.6, 0.0)],
		[Vector3(0.16, -0.17, -0.18), Vector3(-0.06, 0.0, -1.0), Vector3(-0.8, 0.6, 0.0)],
		[0.026, -0.022, -0.01, -0.05], [-0.03, 0.022, 0.014, 0.10]],
	&"pike_sweep": [
		[Vector3(0.12, -0.25, -0.04), Vector3(0.55, 0.06, -0.83), Vector3(-0.8, 0.0, -0.55)],
		[Vector3(0.12, -0.23, -0.20), Vector3(-0.04, 0.05, -1.0), Vector3(-1.0, 0.0, 0.0)],
		[Vector3(0.07, -0.24, -0.20), Vector3(-0.62, 0.04, -0.78), Vector3(-0.78, 0.0, 0.62)],
		[Vector3(0.08, -0.27, -0.16), Vector3(-0.5, 0.05, -0.86), Vector3(-0.86, 0.0, 0.5)],
		[0.0, -0.075, -0.03, -0.03], [-0.008, 0.08, 0.036, 0.07]],
	&"pike_drive": [
		[Vector3(0.22, -0.32, 0.18), Vector3(-0.09, 0.06, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.10, -0.17, -0.40), Vector3(-0.05, 0.05, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.09, -0.16, -0.43), Vector3(-0.05, 0.05, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.14, -0.24, -0.22), Vector3(-0.07, 0.05, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[0.0, -0.05, -0.024, -0.09], [-0.018, 0.04, 0.022, 0.17]],
	&"pike_impale": [
		[Vector3(0.20, -0.33, 0.14), Vector3(-0.08, 0.10, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.11, -0.20, -0.38), Vector3(-0.05, 0.08, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.11, -0.09, -0.36), Vector3(-0.05, 0.28, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[Vector3(0.14, -0.20, -0.22), Vector3(-0.06, 0.14, -1.0), Vector3(-1.0, -0.2, 0.0)],
		[-0.014, -0.034, -0.014, -0.07], [0.024, 0.022, 0.016, 0.15]],
	&"pike_plunge": [
		[Vector3(0.17, 0.02, 0.02), Vector3(-0.08, -0.5, -0.86), Vector3(-1.0, -0.1, 0.1)],
		[Vector3(0.11, -0.14, -0.33), Vector3(-0.06, -0.72, -0.7), Vector3(-1.0, 0.0, 0.1)],
		[Vector3(0.11, -0.19, -0.35), Vector3(-0.06, -0.76, -0.66), Vector3(-1.0, 0.0, 0.1)],
		[Vector3(0.14, -0.18, -0.24), Vector3(-0.07, -0.5, -0.86), Vector3(-1.0, 0.0, 0.1)],
		[0.02, 0.0, 0.0, -0.03], [-0.06, 0.0, 0.0, 0.08]],
	&"throw": [
		[Vector3(0.36, 0.12, 0.02), Vector3(-0.04, 0.12, -1.0), Vector3(-0.8, 0.6, 0.0)],
		[Vector3(0.22, 0.09, -0.40), Vector3(-0.05, -0.02, -1.0), Vector3(-0.8, 0.6, 0.0)],
		[Vector3(0.18, 0.0, -0.46), Vector3(-0.05, -0.12, -1.0), Vector3(-0.8, 0.6, 0.0)],
		[Vector3(0.10, -0.22, -0.40), Vector3(-0.1, -0.3, -1.0), Vector3(-0.8, 0.6, 0.0)],
		[0.025, -0.05, -0.02, -0.05], [-0.03, 0.045, 0.024, 0.1]],
}


## One place of [param blow] as {"pos", "rot"}: where the hand is and how the
## weapon is turned in it (its blade along -Z, its leading edge -Y).
static func place(blow: StringName, at: int) -> Dictionary:
	var p: Array = PATHS.get(blow, PATHS[&"slash"])[at]
	return {"pos": p[0], "rot": turned(p[1], p[2])}


## A weapon whose blade points along [param dir], its edge leading along
## [param lead].
static func turned(dir: Vector3, lead: Vector3) -> Quaternion:
	return Basis.looking_at(dir.normalized(), -lead).get_rotation_quaternion()


## Where the hand and the weapon are [param t] seconds into [param blow],
## struck with [param times] (wind-up, strike, recovery in seconds) from
## [param from] and coming home to [param rest] (each {"pos", "rot"}).
## Smooth throughout: drawn back from wherever the hand was, through where it
## lands, on past it, and home.
static func at(blow: StringName, t: float, times: Vector3, from: Dictionary, rest: Dictionary) -> Dictionary:
	var wind := place(blow, WIND)
	if t < times.x:
		return _mix(from, wind, ease_both(t / maxf(times.x, 0.001)))
	var land := place(blow, LAND)
	var past := place(blow, PAST)
	t -= times.x
	if t < times.y:
		# Through the strike, along the curve that passes all three.
		var s := t / maxf(times.y, 0.001)
		var out := {}
		if s < LANDS_AT:
			var k := s / LANDS_AT
			out["rot"] = (wind["rot"] as Quaternion).slerp(land["rot"], k)
			out["pos"] = _curve(wind["pos"], land["pos"], past["pos"], k, false)
		else:
			var k := (s - LANDS_AT) / (1.0 - LANDS_AT)
			out["rot"] = (land["rot"] as Quaternion).slerp(past["rot"], k)
			out["pos"] = _curve(wind["pos"], land["pos"], past["pos"], k, true)
		return out
	t -= times.y
	var spent := place(blow, SPENT)
	var r := clampf(t / maxf(times.z, 0.001), 0.0, 1.0)
	if r < SWING_ON:
		# Its own weight carries it on, slowing.
		var k := 1.0 - pow(1.0 - r / SWING_ON, 2.2)
		return _mix(past, spent, k)
	return _mix(spent, rest, ease_both((r - SWING_ON) / (1.0 - SWING_ON)))


## How the body goes with [param blow] [param t] seconds into it: [pitch,
## yaw, roll, push] (see [constant PATHS]).
static func body(blow: StringName, t: float, times: Vector3) -> PackedFloat32Array:
	var p: Array = PATHS.get(blow, PATHS[&"slash"])
	var back: Array = p[4]
	var into: Array = p[5]
	var a := 0.0
	var b := 0.0
	if t < times.x:
		a = ease_both(t / maxf(times.x, 0.001))
	elif t < times.x + times.y:
		b = clampf((t - times.x) / maxf(times.y * LANDS_AT, 0.001), 0.0, 1.0)
		a = 1.0 - b
	else:
		b = 1.0 - ease_both((t - times.x - times.y) / maxf(times.z * 0.75, 0.001))
	var out := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	for i in 4:
		out[i] = float(back[i]) * a + float(into[i]) * b
	return out


## True for a blow that cuts through the air rather than along its own line.
static func is_cut(blow: StringName) -> bool:
	return blow in [&"slash", &"backhand", &"undercut", &"chop", &"cleave", &"behead", &"throat", &"sweep", &"pike_sweep"]


## Slow, fast, slow, over 0 to 1.
static func ease_both(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


static func _mix(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	return {"pos": (a["pos"] as Vector3).lerp(b["pos"], k), "rot": (a["rot"] as Quaternion).slerp(b["rot"], k)}


## A point on the smooth curve through three places, [param k] along its
## first half or its [param second].
static func _curve(a: Vector3, b: Vector3, c: Vector3, k: float, second: bool) -> Vector3:
	return b.cubic_interpolate(c, a, c + (c - b), k) if second else a.cubic_interpolate(b, a - (b - a), c, k)
