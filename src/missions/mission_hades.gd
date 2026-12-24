extends SeaMission
## The House of the Dead.

const START := Vector3(30.0, 0.0, 900.0)

var land: Erebus
var pit: BloodPit


func _init() -> void:
	super()
	id = "hades"
	preset = "erebus"
	music = [&"sea"]
	ambience = [&"sea"]
	outfits = ["odysseus", "achaean", "oarsman"]


func build_islands() -> void:
	land = Erebus.new()
	sea_world.add_child(land)
	land.raise(sea_world)
	pit = BloodPit.new()
	land.add_child(pit)
	pit.position = Vector3(Erebus.GLADE.x, Erebus.GLADE_Y, Erebus.GLADE.y)
	pit.build(land.isle.material)
	sea_world.bake_navigation(AABB(Vector3(-32.0, -2.0, 34.0), Vector3(64.0, 20.0, 128.0)))


func prepare() -> void:
	Shade.set_mist(Color(0.22, 0.27, 0.29))
	ship.place(Vector3(0, 0, 164), PI)
	ship.moored = true
	go_ashore(Vector3(0, 1.4, 146), 0.0)


func run() -> void:
	land.gathered = 1.0
	pit.dig(1.0)
	pit.blood = 0.9
	await wait(0.2)
	mark("look")
	await wait(1000.0)
