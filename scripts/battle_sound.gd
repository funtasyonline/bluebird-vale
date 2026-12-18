extends AudioStreamPlayer
## Short original cues synthesized locally. The two pitches define a glissando
## and the last value mixes in the percussive transient.

const MageCast = preload("res://scripts/mage_cast.gd")
const RATE := 22050
const BELLS := [784., 1174.66, 1568.]
const CUES := {
	"hit": [280, 55, 0.15, 0.45],
	"fire": [390, 65, 0.25, 0.67],
	"seal": [494, 1480, 0.40, 0.01],
	"heal": [523, 784, 0.24, 0.0],
	"guard": [330, 212, 0.13, 0.13],
	"miss": [620, 260, 0.14, 0.65],
	"escape": [840, 165, .62, .015],
	"timeout": [262, 196, 0.25, 0.0]
}
static var samples := {}

func _ready() -> void:
	bus = "Sound"
	volume_db = -12.0
	if samples.is_empty():
		for cue_id in CUES:
			samples[cue_id] = synthesize(CUES[cue_id])
		samples.fireball = _spell_sound(false)
		samples.blizzard = _spell_sound(true)
		samples.prayer = _prayer_chimes()

func synthesize(shape: Array) -> AudioStreamWAV:
	var noise := RandomNumberGenerator.new()
	noise.seed = 412
	var bytes := PackedByteArray()
	var count := int(RATE * shape[2])
	bytes.resize(count * 2)
	var phase := 0.0
	for i in count:
		var t := float(i) / count
		var frequency := lerpf(shape[0], shape[1], t)
		if shape == CUES.escape:
			frequency += 255.*sin(TAU*3.*t) + 90.*sin(TAU*8.*t)
		phase += TAU * frequency / RATE
		var wave := 0.75 * sin(phase) + 0.25 * sin(2.01 * phase)
		var sample := lerpf(wave, noise.randf_range(-1.0, 1.0), shape[3])
		var envelope := minf(1.0, t * 60.0) * pow(1.0 - t, 2)
		if shape == CUES.escape: envelope = sin(PI*pow(t,.66))
		bytes.encode_s16(i * 2, int(32760 * sample * envelope))
	return _wav(bytes)

# A low wind sweep under either a falling rumble or three glassy bells.
# The accent is measured from release, just as it is on MageCast's timeline.
func _spell_sound(ice: bool) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 931
	var bytes := PackedByteArray()
	var count := int((MageCast.FLIGHT + MageCast.DECAY + .12) * RATE)
	bytes.resize(count * 2)
	var phase := 0.0
	var wind := 0.0
	var low := 0.0
	for i in count:
		var t := float(i) / RATE
		var impact := maxf(0., t - MageCast.FLIGHT)
		var rush := smoothstep(0., .14, t) * (1. - smoothstep(MageCast.FLIGHT, MageCast.FLIGHT+.25, t))
		var strike := smoothstep(0., .012, impact) * exp(-5. * impact)
		var noise := rng.randf_range(-1., 1.)
		wind += (noise - wind) * (.07 + .28 * rush)
		low += (wind - low) * .034
		var sample := 0.0
		if ice:
			sample = (wind - low) * (.32 * rush + .68 * strike)
			for note in 3:
				var age := t - .105 * note
				if age <= 0.: continue
				var p: float = age * TAU * BELLS[note]
				sample += (.21 * sin(p) + .08 * sin(p * 2.013)) * smoothstep(0., .025, age) * exp(-4. * age)
			sample += .24 * strike * (sin(impact * 8218.) + sin(impact * 12315.))
		else:
			phase += TAU * (66. + 178. * exp(-5. * t) + 92. * strike) / RATE
			sample = (.44 * wind + 1.1 * low + .13 * sin(phase)) * rush
			sample += (.48 * sin(phase) + 1.8 * low + .23 * noise) * strike
		sample *= 1. - smoothstep(1.11, 1.36, t)
		bytes.encode_s16(i * 2, int(32760 * tanh(sample)))
	return _wav(bytes)

func _prayer_chimes() -> AudioStreamWAV:
	var bytes := PackedByteArray()
	var count := int(2.8 * RATE)
	bytes.resize(count * 2)
	var notes := [523.25,659.25,784.,1046.5]
	for i in count:
		var t := float(i) / RATE
		var sample := 0.
		for j in notes.size():
			var age := t - j * .31
			if age < 0.: break
			var phase: float = age * TAU * notes[j]
			var bell := sin(phase) + .32 * sin(phase * 2.003) + .14 * sin(phase * 3.01)
			sample += bell * smoothstep(0.,.035,age) * exp(-1.9 * age)
		bytes.encode_s16(i*2, int(9600. * sample * (1.-smoothstep(2.1,2.8,t))))
	return _wav(bytes)

func _wav(bytes: PackedByteArray) -> AudioStreamWAV:
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = RATE
	sound.data = bytes
	return sound

func cue(key: String, pace := 1.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	pitch_scale = 1.0 / clampf(pace, .5, 2.0)
	stream = samples[key]
	play()
