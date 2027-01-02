extends RefCounted
## Small repeatable albedo maps. Periodic sampling keeps the moss continuous.
static func make(kind: String) -> ImageTexture:
	var image := Image.create(128,128,false,Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 923
	noise.frequency = 0.048
	var rng := RandomNumberGenerator.new()
	rng.seed = 2521
	for y in 128:
		for x in 128:
			var u := x/128.0
			var v := y/128.0
			var n := lerpf(lerpf(noise.get_noise_2d(x,y),noise.get_noise_2d(x-128,y),u),lerpf(noise.get_noise_2d(x,y-128),noise.get_noise_2d(x-128,y-128),u),v)
			var grain := rng.randf_range(-0.11,0.11)
			var color: Color
			if kind=="stone":
				var t := y+1.9*n+grain*3
				var row := floori(t/16)
				var w := x+row*12+3*n+grain*4
				var dx := fposmod(w,32)
				var dy := fposmod(t,16)
				var edge := minf(minf(dx,32-dx),minf(dy,16-dy))
				var block := sin(floorf(w/32)*PI/2+row*PI*0.75)
				color = Color("635952").lerp(Color("b6aa92"),clampf(0.5+block*0.21+n+grain,0,1))
				color = color.lerp(Color("46502b"),smoothstep(0.12,0.49,n+grain)*0.87)
				color *= (0.43+smoothstep(0.55,1.95,edge)*0.57)*(1+grain)
				if dy>1.2 and dy<2.4:
					color *= 1.18
			elif kind=="bark":
				var groove := sin(x*PI/4+6*n+sin(v*TAU))
				color = Color("261f1c").lerp(Color("82674a"),clampf(0.45+0.23*groove+n+grain,0,1))
				color = color.lerp(Color("43492c"),smoothstep(0.17,0.47,n+grain))
			else:
				color = Color("283623").lerp(Color("899152"),clampf(0.49+1.12*n+grain,0,1))
				color *= 1+grain*1.35
			color.a = 1
			image.set_pixel(x,y,color)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
