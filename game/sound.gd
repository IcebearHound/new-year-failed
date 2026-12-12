extends Node3D

const TvMouthOpen = preload("res://art/audio/tv_mouth_open.tres")
const TvMouthRound = preload("res://art/audio/tv_mouth_round.tres")

const IDS := [
	&"spool", &"transmission", &"pulse", &"buoy", &"last_ferry",
	&"ambience", &"music", &"vibrate", &"static", &"knock", &"handle", &"steps",
	&"footstep", &"footstep_alt", &"mirror", &"power_off", &"power_on", &"breath",
	&"firework", &"button", &"cloth", &"resolve", &"clock", &"voice_tv", &"voice_door", &"voice_double",
	&"voice_final", &"creak", &"follow", &"footstep_three", &"footstep_four", &"shadow_step", &"surge", &"relay",
	&"peephole_tap",
	&"voicemail", &"voicemail_warning", &"warning_tape", &"outside_step", &"glass_hit",
]
const ITCH_STREAMS := {
	&"footstep": "step_wood_01", &"footstep_alt": "step_wood_02",
	&"footstep_three": "step_wood_03", &"footstep_four": "step_wood_04",
	&"knock": "door_knock_3x", &"handle": "lock_latch_01", &"creak": "door_creak_slow_01",
	&"follow": "presence_pass_by", &"shadow_step": "creature_step_heavy", &"surge": "glitch_sting",
	&"power_off": "light_flicker_buzz", &"relay": "metal_clank", &"peephole_tap": "glass_tap",
	&"outside_step": "creature_step_heavy", &"glass_hit": "door_slam_02",
}
const TIMBRE_STEPS := [&"footstep", &"footstep_three", &"footstep_alt", &"footstep_four"]
const LOCATIONS := {
	&"buoy": Vector3(2.52,1.51,.17),
	&"vibrate": Vector3(-1.72, 0.82, 0.03),
	&"static": Vector3(1.38, 1.24, -1.56),
	&"knock": Vector3(-0.64, 1.19, -2.12),
	&"handle": Vector3(-0.30, 1.04, -1.79),
	&"steps": Vector3(-0.64, 0.05, -1.78),
	&"mirror": Vector3(0.21, 1.42, -1.73),
	&"power_off": Vector3(-1.48, 1.48, -1.75),
	&"power_on": Vector3(-1.48, 1.48, -1.75),
	&"firework": Vector3(2.9, 1.55, 0.27),
	&"cloth": Vector3(2.03, 1.42, 0.16),
	&"clock": Vector3(-1.96, 0.86, -0.40),
	&"voice_tv": Vector3(1.38, 1.24, -1.56),
	&"voice_door": Vector3(-0.64, 1.55, -2.03),
	&"voice_double": Vector3(1.38, 1.24, -1.56),
	&"voice_final": Vector3(-0.64, 1.55, -2.03),
	&"creak": Vector3(-0.64, 1.14, -1.97),
	&"follow": Vector3(0.21, 0.17, -1.65),
	&"surge": Vector3(1.38, 1.24, -1.57),
	&"relay": Vector3(-1.48, 1.47, -1.77),
	&"peephole_tap": Vector3(-0.64, 1.55, -1.82),
	&"outside_step": Vector3(3.72, 1.12, 0.66),
	&"glass_hit": Vector3(2.23, 1.50, 0.12),
}

var voices: Dictionary = {}
var ambience: AudioStreamPlayer
var music: AudioStreamPlayer
var ear: AudioListener3D
var next_footstep := 0
var last_buoy := -1
var last_clock_second := -1
var last_ringing := -12.0
var breath_timer := 0.0
var door_voice_timer := -1.0
var pulse_left := 0.0
var last_ambience := -34.0
var last_music := -42.0
var step_source: AudioStreamPlayer3D
var step_distance := 0.0


func setup(camera: Camera3D) -> void:
	for bus_name in [&"Music", &"Effects"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
	ear = AudioListener3D.new()
	camera.add_child(ear)
	ear.make_current()
	for id in IDS:
		var path := "res://art/audio/%s.wav" % id
		if ITCH_STREAMS.has(id):
			path = "res://art/audio/itch/%s.ogg" % ITCH_STREAMS[id]
		var sound: AudioStream = load(path)
		if id in [&"music",&"ambience",&"transmission"]:
			var loop := sound as AudioStreamWAV
			loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
			loop.loop_end = roundi(loop.get_length() * loop.mix_rate)
		if LOCATIONS.has(id):
			var spot := AudioStreamPlayer3D.new()
			spot.position = LOCATIONS[id]
			spot.max_distance = 9.0
			spot.unit_size = 1.65
			spot.max_db = -2.0
			spot.bus = &"Effects"
			spot.stream = sound
			add_child(spot)
			voices[id] = spot
		else:
			var full := AudioStreamPlayer.new()
			full.stream = sound
			full.bus = &"Music" if id in [&"music", &"transmission",&"last_ferry"] else &"Effects"
			add_child(full)
			voices[id] = full
	ambience = voices[&"ambience"]
	music = voices[&"music"]
	ambience.volume_db = last_ambience
	music.volume_db = last_music
	ambience.play()
	music.play()
	step_source = AudioStreamPlayer3D.new()
	step_source.stream = voices[&"shadow_step"].stream
	step_source.bus = &"Effects"
	step_source.max_distance = 7.0
	step_source.unit_size = 1.5
	step_source.volume_db = -3.0
	add_child(step_source)


func apply_settings(settings: Dictionary) -> void:
	for item in [[&"Master", &"master"], [&"Music", &"music"], [&"Effects", &"effects"]]:
		var index := AudioServer.get_bus_index(item[0])
		var volume: float = settings[item[1]]
		AudioServer.set_bus_mute(index, volume <= 0.0)
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.0001)))


func play(id: StringName, volume := 0.0, pitch := 1.0) -> void:
	if not voices.has(id):
		return
	var source: Node = voices[id]
	source.volume_db = volume
	source.pitch_scale = pitch
	source.play()
	if id == &"knock" and volume == 0.0:
		door_voice_timer = 1.24


func stop(id: StringName) -> void:
	if voices.has(id):
		voices[id].stop()


func set_tv_broadcast_paused(paused: bool) -> void:
	for id in IDS:
		if id not in [&"last_ferry",&"music",&"ambience",&"spool",&"transmission",&"resolve",&"surge",&"firework",&"button",&"mirror"]:
			voices[id].stream_paused = paused
	step_source.stream_paused = paused


func tv_mouth_pose() -> Vector2:
	var speaker: AudioStreamPlayer3D = voices[&"voice_tv"]
	if not speaker.playing or speaker.stream_paused:
		return Vector2.ZERO
	var audible_position := speaker.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	return Vector2(TvMouthOpen.sample(audible_position), TvMouthRound.sample(audible_position))


func reset() -> void:
	for id in IDS:
		if id not in [&"ambience", &"music"]:
			stop(id)
	last_buoy = -1
	last_clock_second = -1
	last_ringing = -12.0
	breath_timer = 0.0
	door_voice_timer = -1.0
	step_distance = 0.0
	next_footstep = 0
	step_source.stop()


func silence() -> void:
	reset()
	ambience.stop()
	music.stop()


func shadow_step(delta: float, at: Vector3) -> void:
	step_source.position = at
	step_distance += delta
	if step_distance >= 0.40:
		step_distance -= 0.40
		step_source.pitch_scale = 0.73 + 0.12 * sin(Time.get_ticks_msec() * 0.034)
		step_source.play()


func footstep(quiet: bool) -> void:
	play(TIMBRE_STEPS[next_footstep], -29.0 if quiet else -21.0, [0.97, 1.01, 0.94, 1.03][next_footstep])
	next_footstep = (next_footstep + 1) % TIMBRE_STEPS.size()


func update_mix(delta: float, game: Node) -> void:
	var run: RefCounted = game.run
	var panel: StringName = game.panel
	var frozen := panel not in [&"",&"peephole"]
	var deck: AudioStreamPlayer = voices[&"transmission"]
	var tape: Node = game.tape
	if not deck.playing:
		play(&"transmission",-34)
	var hum := -24.0 if panel in [&"main", &"gallery"] else -66.0
	var pressure: float = 1.0 if run.entity == run.Entity.CHASE else run.threat
	if tape.active:
		hum = -34.0 if frozen else -18.0
		pressure = tape.danger
	deck.volume_db = move_toward(deck.volume_db,hum,delta*22)
	deck.pitch_scale = 0.92+pressure*0.26 if tape.active else 0.84
	if not frozen and pressure >= 0.18:
		pulse_left -= delta
		if pulse_left <= 0:
			play(&"pulse",-17.0+pressure*12.0,0.87+pressure*0.23)
			pulse_left = 1.24-0.68*pressure
	var finished: bool = run.ending != &""
	var quiet: bool = run.phase == 3
	var duck := -3.5 if game.phone_raised else 0.0
	var bus_target := -55.0 if quiet or finished else -18.0 + duck
	var music_target := -59.0 if quiet or finished else -29.0 + float(run.threat) * 8.0 + duck
	if frozen or tape.active:
		bus_target = -38.0
		music_target = -40.0
	last_ambience = move_toward(last_ambience, bus_target, delta * 11.0)
	last_music = move_toward(last_music, music_target, delta * 9.0)
	ambience.volume_db = last_ambience
	music.volume_db = last_music
	if frozen or finished or tape.active:
		return
	if game.lanterns_visible():
		var lit: int = game.views.courtyard.lit
		if last_buoy != lit:
			last_buoy = lit
			voices[&"buoy"].position.z = -.36+.5*lit
			play(&"buoy",-11.0,[1.,1.26,1.498][lit])
	else:
		last_buoy = -1
	if door_voice_timer >= 0.0:
		door_voice_timer -= delta
		if door_voice_timer <= 0.0:
			voice_door()
			door_voice_timer = -1.0
	if run.call_pending and run.live_seconds - last_ringing >= 9.0:
		last_ringing = run.live_seconds
		play(&"vibrate", -13.0 if game.phone_raised else -7.0)
	var seconds: int = run.remaining_seconds()
	if quiet and seconds > 0 and seconds != last_clock_second:
		last_clock_second = seconds
		play(&"clock", -2.0)
		if seconds in [2,1]:
			play(&"glass_hit",-10.0,0.94 if seconds == 2 else 0.72)
	if run.entity == run.Entity.CHASE:
		breath_timer += delta
		if breath_timer >= 1.9:
			breath_timer = 0.0
			play(&"breath", -5.0)


func voice_door() -> void:
	play(&"voice_door", -4.0, 0.83)
