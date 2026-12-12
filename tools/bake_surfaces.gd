extends SceneTree

const SIZE := 512
const ROOT := "res://resources/materials/"

func _initialize() -> void:
	for kind: String in ["brick","concrete","worn_wood","dirt_grass"]:
		bake(kind)
	quit()

func bake(kind: String) -> void:
	var base := Image.create(SIZE,SIZE,false,Image.FORMAT_RGB8)
	var height := Image.create(SIZE,SIZE,false,Image.FORMAT_RF)
	var rough := Image.create(SIZE,SIZE,false,Image.FORMAT_L8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 742
	for y in SIZE:
		for x in SIZE:
			var u := x*TAU/SIZE
			var v := y*TAU/SIZE
			var grit := rng.randf()-.5
			var wash := sin(u*3+sin(v*4))*cos(v*2+sin(u*5))
			var h := grit*.035+wash*.03
			var col := Color("87847e")
			match kind:
				"brick":
					var row := y/64
					var bx := (x+64*(row%2))%128
					var edge := minf(mini(bx,127-bx),mini(y%64,63-y%64))+grit*2
					var rise := smoothstep(1,6,edge)
					h += rise*.24
					col = Color("928d82").lerp(Color("904e3c").darkened(.15+.14*sin(row*43+(x+64*(row%2))/128)),rise)
				"worn_wood":
					var grain := sin(v*57+5*sin(u+v*3)+sin(u*4+v*7))
					h += .025*grain-.18*exp(-minf(y%64,64-y%64))
					col = Color("986e4e").darkened(.12+.11*grain+.09*cos(y/64*5))
				"dirt_grass":
					h += grit*.09+.055*sin(17*u+3*sin(v*19))*sin(v*21)
					col = Color("68513d").lerp(Color("505132"),smoothstep(-.4,.7,wash))
				"concrete":
					if grit<-.46:
						h -= .08
					h -= .09*exp(-minf(x%256,256-x%256))
			base.set_pixel(x,y,col.darkened(clampf(.18-h*1.3-grit*.21,-.08,.85)))
			height.set_pixel(x,y,Color(h,0,0))
			rough.set_pixel(x,y,Color(.78-h*.5+grit*.13,0,0))
	height.bump_map_to_normal_map(3.0)
	base.save_png(ROOT+kind+".png")
	height.save_png(ROOT+kind+"_normal.png")
	rough.save_png(ROOT+kind+"_rough.png")
