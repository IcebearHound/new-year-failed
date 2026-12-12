extends RefCounted

const PHASE_NAMES := ["等一个人", "慢半拍", "门里门外", "最后七秒"]
const CLOCK_MARKS_TEXT := ["23:50","23:53","23:56","23:59"]
const CLOCK_MARKS := [0, 180, 360, 540, 600]
const MIN_PHASE := [17.0, 24.0, 47.0, 13.0]
const MAX_PHASE := [42.0, 86.0, 115.0, 48.0]
const FINALE_COUNT := 7.0
const BREAKER_SETTLE := 1.6
const BREAKER_ACTIONS: Array[StringName] = [&"isolate", &"feed", &"light"]

# Required beats have a deadline. Looking at their source can start them sooner.
# Optional beats never replace an essential clue.
const EVENTS := [
	{ "id": &"breach", "phase": 3, "at": 13.0, "duration": 3.0, "priority": 100 },
	{ "id": &"knock", "phase": 2, "at": 34.0, "fallback": 51.0, "duration": 4.0, "priority": 94 },
	{ "id": &"blackout", "phase": 2, "at": 16.0, "fallback": 36.0, "duration": 3.0, "priority": 90 },
	{ "id": &"final_tv", "phase": 3, "at": 2.0, "duration": 4.0, "priority": 87 },
	{ "id": &"mirror_point", "phase": 3, "at": 7.0, "duration": 3.0, "priority": 85 },
	{ "id": &"last_voice", "phase": 3, "at": 11.0, "duration": 3.0, "priority": 83 },
	{ "id": &"last_tick", "phase": 3, "at": 31.0, "duration": 2.0, "priority": 78 },
	{ "id": &"self_call", "phase": 2, "at": 7.0, "fallback": 20.0, "duration": 2.5, "priority": 82 },
	{ "id": &"tv_double", "phase": 2, "at": 2.0, "fallback": 12.0, "gaze": &"tv", "duration": 3.0, "priority": 80 },
	{ "id": &"self_message", "phase": 1, "at": 0.5, "duration": 1.2, "priority": 75 },
	{ "id": &"tv_stare", "phase": 1, "at": 2.0, "fallback": 12.0, "gaze": &"tv", "duration": 2.5, "priority": 72 },
	{ "id": &"mirror_delay", "phase": 1, "at": 4.0, "fallback": 15.0, "gaze": &"mirror", "duration": 2.0, "priority": 70 },
	{ "id": &"door_feet", "phase": 1, "at": 8.0, "fallback": 24.0, "gaze": &"door", "duration": 3.5, "priority": 67 },
	{ "id": &"across", "phase": 2, "at": 22.0, "fallback": 45.0, "gaze": &"window", "duration": 3.3, "priority": 70 },
	{ "id": &"window_shape", "phase": 1, "at": 6.0, "gaze": &"window", "duration": 3.8, "priority": 66 },
	{ "id": &"bed_phone", "phase": 2, "at": 8.0, "fallback": 42.0, "gaze": &"bed", "duration": 3.0, "priority": 53 },
	{ "id": &"corner", "phase": 2, "at": 20.0, "fallback": 66.0, "gaze": &"corner", "duration": 2.6, "priority": 50 },
	{ "id": &"warm_signal", "phase": 0, "at": 9.0, "duration": 2.4, "priority": 25 },
]

const TEXT := {
	&"memory": ["阿遥 · 十月十七日", "记得桥上那张合照吗？我把暗号写在了背面。卧室床头正中间那张。按 G 找它。"],
	&"lamp_code": ["相纸背面", "左、右、中。拉开窗帘，对着江边那三盏灯，等红灯走到对应位置时各拍一次。Tab 举起手机，C 取景，R 拍摄。按 G 转向窗户。"],
	&"harbor": ["阿遥 · 嘉陵路", "我看到信号了！原来桥还在。等你把我从录像背面带出来，咱们就走过去。"],

	&"echo": ["本机 · 断线", "它接走了你的声音。举起手机按 C，走开再回头，拍下七秒前的自己。还能把电话挂断。"],
	&"exposure": ["照片 · 负片", "它一直在走我走过的路。只有我停下来回头看它的那一瞬，它做不出同样的事。"],
	&"side_b": ["阿遥 · 断续录音", "我一直在三楼，怎么走也走不到你家。恢复供电后，按 B 播放背面。窗扣一响，带子就会洗掉。"],
	&"window_photo": ["影像 · 窗外", "玻璃上有两道白气。一道来自屋里，另一道在窗外。我们住在三楼。"],
	&"mirror_photo": ["影像 · 镜面", "照片的背面写着：这张合照明明是她拿着相机拍的。是谁站得那么远，替我们按下了快门？"],
	&"home": ["阿遥", "你回头找我的那一段，我偷偷留下了。等烟花响的时候，一起按住那扇窗。"],
	&"hello": ["阿遥", "我下楼买点喝的。你先开电视，我赶在零点前回来。"],
	&"opening": ["阿遥", "听见烟花了吗？楼下已经有人等不及了。"],
	&"self_warning": ["本机 · 0317", "这段录像拍在七秒之后。我又听见自己开门了。"],
	&"tv_warning": ["本机 · 0317", "对准电视，手机会自动录下倒数。等它从零跳回十，再去桌边按电子钟校时。"],
	&"mirror_rule": ["本机 · 0317", "如果倒影慢半拍，背对镜面走开。等脚步声停下来再回头。"],
	&"tv_rule": ["本机 · 0317", "第二个影子会接过你做了一半的动作。关掉电视，按录像机左边的退带键。"],
	&"door_rule": ["本机 · 0317", "我接了本机来电，门外就学会了我的声音。这次别接。看猫眼，扣上反锁。"],
	&"false_rules": ["未知号码", "是我，阿遥。就算看到你自己的号码也要接，只有这样我才能回来。"],
	&"duplicate": ["草稿 · 第二部手机", "屏幕摔裂在同一个地方。录音里，你说：我这次把带子退出来。"],
	&"last": ["阿遥", "窗上的那个人会来敲玻璃。只剩最后七秒的时候，把窗扣按紧。"],
	&"last_loop": ["本机 · 0317", "本次录制结束。请重复上一位住户的动作。"],
}
