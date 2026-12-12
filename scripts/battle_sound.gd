extends AudioStreamPlayer
## Short original cues synthesized locally. The two pitches define a glissando
## and the last value mixes in the percussive transient.

const RATE := 22050
const CUES := {
	"hit": [280, 55, 0.15, 0.45],
	"fire": [390, 65, 0.25, 0.67],
	"seal": [494, 1480, 0.40, 0.01],
	"heal": [523, 784, 0.24, 0.0],
	"guard": [330, 212, 0.13, 0.13],
	"miss": [620, 260, 0.14, 0.65],
	"timeout": [262, 196, 0.25, 0.0]
}
static var samples := {}

func _ready() -> void:
	volume_db = -12.0
	if samples.is_empty():
		for cue in CUES:
			samples[cue] = synthesize(CUES[cue])

func synthesize(shape: Array) -> AudioStreamWAV:
	var noise := RandomNumberGenerator.new()
	noise.seed = 412
	var bytes := PackedByteArray()
	var count := int(RATE * shape[2])
	bytes.resize(count * 2)
	var phase := 0.0
	for i in count:
		var t := float(i) / count
		phase += TAU * lerpf(shape[0], shape[1], t) / RATE
		var wave := 0.75 * sin(phase) + 0.25 * sin(2.01 * phase)
		var sample := lerpf(wave, noise.randf_range(-1.0, 1.0), shape[3])
		var envelope := minf(1.0, t * 60.0) * pow(1.0 - t, 2)
		bytes.encode_s16(i * 2, int(32760 * sample * envelope))
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = RATE
	sound.data = bytes
	return sound

func cue(key: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	stream = samples[key]
	play()
