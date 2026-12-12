# 4.0 复测

使用 Godot 4.8 RC1 的控制台可执行文件，在工程根目录运行。以下命令中的 godot 指该程序。测试脚本不读写玩家正式进度。

```
godot --headless --import
godot --headless --fixed-fps 60 -s qa/acceptance.gd
godot --headless --fixed-fps 60 -s qa/tape_test.gd
godot --headless --fixed-fps 60 -s qa/river_test.gd
godot --headless --fixed-fps 60 -s qa/windows_playthrough.gd
godot --headless --export-release Windows ../NewYearFailed-4.0-Windows/NewYearFailed.exe
```

- acceptance 检查默认捕获、暂停与短信恢复、F2 自由鼠标、窗口缩放、准星、室内碰撞、真实镜面和走廊、事件、道具与三种基础结局。
- tape_test 验证阶段等待、独立临时文件存取、五种正负片变化、失败重试、返回房间、误接电话后的相机补救、第四结局及独立模式隔离。
- river_test 使用键盘事件验证翻照、拍摄次序、错误恢复、读档与第五结局。
- shots 需要图形窗口并可能占用鼠标，不属于后台测试。
- windows_playthrough 以窗口输入模拟鼠标与按键，通过移动、转向、瞄准、操作机关、识别测试局的正确门、走到电梯和守住窗扣完成整局。无界面模式只检查流程和模拟输入，跳过系统鼠标捕获断言。此项检验输入和流程可达性，不评价人类玩家识别异常的难度。

运行前需要安装对应的 Windows 导出模板。发布目录同时附上素材说明与各包的许可。不要把原始模型作为独立资源包再分发。

