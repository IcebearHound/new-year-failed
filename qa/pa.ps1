$ErrorActionPreference = "Stop"
$voice = New-Object -ComObject SAPI.SpVoice
$voice.Voice = $voice.GetVoices("Language=804").Item(0)
$voice.Rate=-2
$dir = (Resolve-Path "$PSScriptRoot/../art/audio").Path
$records = @{
  welcome="嘉陵客运站。本站已于，一九九九年十二月三十一日，永久停航。请各位旅客，依次登船。"
  dial="许川。你那边，还是十二月吗？别告诉它，你叫什么。"
  channel0="接到通报。三十一名乘客，已全部上岸。重复，全部上岸。"
  channel1="老陆，你先上去。我的花篮呢？琴姐，别回去，水，已经漫过门了。"
  channel2="小川。别关广播。底下还剩三个人。你听得见我吗？敲三下，听见了吗？"
  channel3="爸说，把这七秒剪掉，停航以后，大家还有退休金。弟弟，你，真的剪了？"
  boarding="检票开始。绿灯通行。红灯，请原地站好。"
  listen="这位旅客，请别动。让我，听听你的名字。"
  midnight="零点报时。接下来，请许川同志，宣读当年的名单。"
  last="陆秋生。冯素琴。许遥。你们的家属，已经在岸边等了十三年了。"
  mine="许川。应到一人。实到，一人。"
  sigh="我没怪过你。我只是，想让妈妈知道，我那天，去上班了。"
}
foreach ($id in $records.Keys) {
  $stream=New-Object -ComObject SAPI.SpFileStream
  $stream.Open("$dir/pa_$id.wav",3,$false)
  $voice.AudioOutputStream=$stream
  [void] $voice.Speak($records[$id])
  $stream.Close()
}

