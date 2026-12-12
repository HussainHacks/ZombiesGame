extends AudioStreamPlayer

func cue(notes: Array, step: float, repeat: bool = false) -> void:
	bus = &"Music"
	var wave := AudioStreamWAV.new()
	wave.mix_rate = 22050
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	var frames := int(step*wave.mix_rate)
	var pcm := PackedByteArray()
	pcm.resize(frames*notes.size()*2)
	for index in notes.size():
		var freq := 110.0*pow(2.0, float(notes[index])/12)
		for i in frames:
			var t := float(i)/wave.mix_rate
			var phase := TAU*t*freq
			var env := smoothstep(0,.02,t)*(1.0-smoothstep(step*.54,step,t))
			var chord := sin(phase)*.32+sin(phase*1.501)*.19+sin(phase*3.008)*exp(-5*t)*.24
			var bass := sin(TAU*t*55)*.29
			pcm.encode_s16((index*frames+i)*2,int((bass+chord)*env*11200))
	wave.data = pcm
	if repeat:
		wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wave.loop_end = frames*notes.size()
	stream = wave
	play()
