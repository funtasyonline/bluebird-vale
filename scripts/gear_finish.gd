extends RefCounted
## The workshops use the same materials in the bag and on the traveler.
const PALETTES := {
	1: {
		"plate":Color("#82919c"), "edge":Color("#b2bfc5"), "trim":Color("#bf7544"),
		"cloth":Color("#a66039"), "lining":Color("#f5dab2"), "plume":Color("#884333"),
		"leather":Color("#975833"), "wood":Color("#b57942"), "gem":Color("#ef922e")
	},
	5: {
		"plate":Color("#387584"), "edge":Color("#8ddce5"), "trim":Color("#c5d8e9"),
		"cloth":Color("#177d83"), "lining":Color("#c6f3ec"), "plume":Color("#239da5"),
		"leather":Color("#305465"), "wood":Color("#704535"), "gem":Color("#29d5ee")
	},
	10: {
		"plate":Color("#394584"), "edge":Color("#c5cafa"), "trim":Color("#ffbe45"),
		"cloth":Color("#4c388b"), "lining":Color("#ffedc3"), "plume":Color("#d4294a"),
		"leather":Color("#492e53"), "wood":Color("#4c2836"), "gem":Color("#f02254")
	}
}

static func palette(level: int) -> Dictionary:
	return PALETTES.get(level,{})

# These names are the swatches exported by the character and clothing kits.
static func swatches(visual: String, level: int) -> Dictionary:
	var colors := palette(level)
	var dyes := {
		"Gold":colors.trim, "Antique":colors.trim.darkened(.37), "Gilt":colors.trim.lightened(.38),
		"Jade":colors.gem, "Walnut":colors.wood, "Sole":colors.leather.darkened(.48),
		"Hide":colors.leather, "Cordovan":colors.leather.darkened(.3), "Honey":colors.leather.lightened(.14),
		"Pigment_ab6233":colors.leather, "Pigment_97522b":colors.leather, "Pigment_ab7447":colors.leather.lightened(.22),
		"Trim":colors.cloth, "Linen":colors.lining, "Cream":colors.lining.lightened(.4), "Seam":colors.cloth.darkened(.35),
		"Pigment_6555a8":colors.cloth, "Pigment_44377c":colors.cloth.darkened(.22), "Pigment_291f51":colors.cloth.darkened(.45),
		"Pigment_98b6c2":colors.plate.lightened(.32), "Pigment_7899b6":colors.plate, "Pigment_425775":colors.plate.darkened(.28),
		"Pigment_426588":colors.plate.darkened(.18), "Pigment_314f74":colors.plate.darkened(.36),
		"Pigment_283552":colors.plate.darkened(.5), "Pigment_293e58":colors.plate.darkened(.42), "Pigment_234a79":colors.plate,
		"Pigment_a72731":colors.plume, "Pigment_922033":colors.plume.darkened(.27),
		"Pigment_b52336":colors.plume.darkened(.1), "Pigment_c43338":colors.plume.lightened(.12)
	}
	match visual:
		"hat":
			# The cap's two feathers use the lining materials from the doublet.
			dyes.Linen = colors.plume
			dyes.Cream = colors.trim
		"trail_gloves","trail_boots":
			if level >= 5: dyes.Cordovan = colors.trim
		"jerkin":
			if level >= 5: dyes.Pigment_ab7447 = colors.trim
		"robe":
			if level == 10: dyes.Linen = colors.trim.lightened(.34)
	return dyes

# Mount the ornament on the same pivot as the piece so it follows every pose.
static func decorate(figure, part: Node3D, visual: String, level: int) -> void:
	if level < 5: return
	var colors := palette(level)
	match visual:
		"armour":
			for side in [-1,1]:
				figure.stripe(part,Vector3(0,.207,.32),Vector3(.213*side,.317,.267),.032,colors.trim)
				var arm: Node3D = figure.chest.get_node("ArmL" if side < 0 else "ArmR")
				figure.oval(arm,0,-.026,0,.355,.279,.355,colors.plate)
				figure.taper(arm,Vector3.DOWN*.076,Vector3(.35,.043,.35),.51,.48,colors.trim)
			if level == 10:
				figure.oval(part,0,.273,.327,.158,.159,.047,colors.trim)
				figure.oval(part,0,.273,.352,.101,.117,.044,colors.gem)
		"ring":
			var diameter := .088 if level == 10 else .066
			figure.oval(part,-.051,0,.012,.041,diameter,diameter,colors.trim)
			figure.oval(part,-.069,0,.018,.031,diameter*.73,diameter*.73,colors.gem)
		"necklace":
			if level == 10:
				for side in [-1,1]:
					figure.taper(part,Vector3(.086*side,.208,.284),Vector3(.069,.14,.038),0,.55,colors.trim,5).rotation.z = -side*.94
		"soldier_gloves","trail_gloves":
			if level == 10:
				figure.oval(part,0,-.133,.138,.109,.105,.043,colors.trim)
				figure.oval(part,0,-.133,.155,.07,.076,.04,colors.gem)
		"trail_boots":
			if level == 10:
				figure.oval(part,0,-.27,.185,.081,.061,.04,colors.gem)
		"sword","blade","axe":
			var y := .63 if visual == "axe" else .16
			figure.oval(part,0,y,0,.12,.14,.21,colors.gem)
			if level == 10:
				for side in [-1,1]:
					figure.taper(part,Vector3(.17*side,y+.043,0),Vector3(.13,.26,.11),0,.55,colors.trim,5).rotation.z = -.94*side
		"staff","wayfarer_staff":
			figure.taper(part,Vector3.UP*.5,Vector3(.12,.073,.12),.56,.48,colors.trim,8)
			if level == 10:
				for side in [-1,1]:
					figure.taper(part,Vector3(.158*side,.89,0),Vector3(.105,.34,.095),0,.57,colors.trim,5).rotation.z = -.61*side
		"helm":
			for side in [-1,1]:
				figure.oval(part,.55*side,.51,.12,.1,.135,.136,colors.trim)
				if level == 10:
					for i in 2:
						var feather: MeshInstance3D = figure.taper(part,Vector3(.627*side,.65-i*.09,.1),
							Vector3(.146,.39-i*.08,.065),0,.52,colors.trim,5)
						feather.rotation.z = -side*(.41+i*.43)
		"shield":
			for i in 4:
				var a := TAU*(i+.5)/4
				var x := .192*cos(a)
				var y := .192*sin(a)
				figure.oval(part,x,y,.079,.062,.062,.051,colors.gem)
				if level == 10:
					figure.taper(part,Vector3(x*.8,y*.8,.088),Vector3(.074,.198,.05),0,.5,colors.trim,4).rotation.z = a-PI/2
