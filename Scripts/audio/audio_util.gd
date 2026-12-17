extends RefCounted
class_name AudioUtil
## Utilidades de audio compartidas entre sistemas.

## Volumen de fondo durante los minijuegos: muy bajo, pero audible.
const MINIGAME_VOLUME_DB: float = -40.0

## Activa el bucle continuo de un WAV. Godot necesita loop_end explicito:
## con loop_end = 0 el stream deja de sonar al terminar la primera vuelta.
static func enable_loop(stream: AudioStream) -> void:
	if stream is AudioStreamWAV:
		var wav: AudioStreamWAV = stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = maxi(1, int(round(wav.get_length() * float(wav.mix_rate))))
