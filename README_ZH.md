# Korda

[![许可证](https://img.shields.io/github/license/marodriguezd/Korda?style=flat)](LICENSE) [![CI](https://img.shields.io/github/actions/workflow/status/marodriguezd/Korda/ci.yml?style=flat&label=CI)](https://github.com/marodriguezd/Korda/actions/workflows/ci.yml)

离线优先、多平台的沉思念珠计数器与祈祷/咒语引擎。
**Linux · Windows · macOS · Android**，使用 Flutter 构建。

[English](README.md) · [Español](README_ES.md) · [Deutsch](README_DE.md) · [Français](README_FR.md) · [Italiano](README_IT.md) · **中文**

Korda 数的不是整数，而是*法器图*。印度 japa 念珠在 Guru 珠处折返而不是越过它；
天主教玫瑰经从垂饰十字分叉为五端奥迹，奥迹随星期而变；tasbih 走完三个 33 次
dhikr 阶段；斯多葛专注绳循环四个各含五段反思的区块。

## 下载

预构建的二进制文件在 [releases 页面](https://github.com/marodriguezd/Korda/releases)：
签名的 Android APK、Windows x64 zip、macOS arm64 zip 和 Linux x64 tar.gz，
每个都附有自己的 `.sha256`。桌面版二进制未签名，因此 Windows SmartScreen 和
macOS Gatekeeper 会在首次启动时发出警告。迄今发布的所有版本都标记为预发布版。

## 截图

![计数会话（桌面）](docs/screenshots/desktop-session-counting.png)

## 从源码构建

需要 Flutter SDK（CI 固定 Flutter 3.47.7；pubspec 要求 Dart ^3.13.5）。

```bash
flutter pub get
flutter analyze          # 必须 100% 干净
flutter test             # 完整测试套件
flutter run -d linux     # 或 windows / macos / android
```

### 桌面 Linux 前置条件

`audioplayers_linux` 链接 GStreamer，因此桌面构建需要它的开发头文件
（默认未安装）：

```bash
sudo dnf install gstreamer1-devel gstreamer1-plugins-base-devel   # Fedora
sudo apt install libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev  # Debian/Ubuntu
```

`flutter test` 和 `flutter analyze` **不**需要它。

## 设计约束

1. **零代码生成。** 没有 `build_runner`、没有 `freezed`、没有
   `json_serializable`、没有 `riverpod_generator`、没有 `drift`。每个模型都是
   手写的不可变类，带显式的 `toMap` / `fromMap` 序列化；状态是朴素的
   `flutter_riverpod` `Notifier` / `AsyncNotifier`；持久化是通过 `sqflite`
   （桌面端加 `sqflite_common_ffi`）的原始 SQL。
2. **零外部二进制资源。** 没有任何 `.png` 或 `.mp3` 作为应用内容发布；仓库中
   唯一的栅格文件是各平台的启动器图标。
   * 念珠（rudraksha 的瓣、檀香木/橄榄木的纹理、珍珠母的珠光、琥珀的刻面、
     哑光玄武岩的麻点、青金石的黄铁矿斑点、Guru 流苏、斜切的十字、细长的
     Imam 珠、斯多葛拱心石）都用 `CustomPainter` 程序化绘制。
   * 点击声、铃声和钟声在内存中合成为合法的 44.1 kHz 16 位单声道 RIFF/WAVE
     字节缓冲，并通过 `BytesSource` 从内存播放。
3. **图/状态机序列引擎**，而不是 `count++`。规范的遍历规则见
   `lib/domain/services/sequence_engine.dart`。

## 目录结构

```
lib/
├── main.dart                    启动：FFI 工厂 → 架构+种子 → ProviderScope
├── app.dart                     MaterialApp + 三目的地外壳
├── domain/                      契约层（模型 + 引擎 + 存储接口）
├── data/                        SQLite 仓库、六语言种子目录、JSON 备份
├── theme/                       Chameleon 主题 + ES/EN/DE/FR/IT/ZH 词汇引擎
├── canvas/                      念珠物理、程序化念珠画笔、拓扑小地图
├── sensory/                     PCM WAV 合成、触觉、硬件输入、语音节奏 VAD
└── presentation/                Riverpod 图、界面、共享组件
```

## 规范遍历语义

### `circularLoop`（japa 念珠、tasbih、专注绳）

节点 `0` 是头部终端（Guru / Imam / 十字）；计数珠是 `1 … lastIndex`。
完成 `lastIndex` 即闭合一轮并递增 `currentRound`。

* 当 `reverseOnLoop: true` 时，引擎**不**越过头部珠：它翻转
  `isReversedDirection`，退回 `lastIndex - 1`，并发出 `GuruTurnaroundEvent`
  （*Sumeru 折返*）。回到第一颗计数珠时再次向前翻转，于是绳子来回往复，
  头部珠永远不会被重复计数。
* 当 `reverseOnLoop: false` 时，一轮从第一颗计数珠重新开始。
* 无头循环（33 珠的 misbaha）让修行者坐在第 1 珠上，因此完整的 33 珠
  一轮是 32 次触摸。

### `branchedRosary`（玫瑰经、chotki）

严格线性遍历。落到最终节点时设置 `isCompleted` 并发出 `instrumentCompleted`。

`totalBeadsInSession` 每过渡到一个新节点递增一，每次 `stepBack` 递减一
（下限为零）。

## 说明与偏差

* 原始草图中的 `lib/canvas/bead_Physics_controller.dart` 名为
  `bead_physics_controller.dart`：开头的 capital 会触发分析器的 `file_names`
  lint，而本项目要求 `flutter analyze` 100% 干净。
* 加入了 `flutter_localizations`（Flutter **SDK** 依赖，不是第三方包）。
  没有它的 delegate，任何非英语 `locale` 都会让每个 Material 组件断言
  `No MaterialLocalizations found`。本应用按设计以六种语言发布
  （ES/EN/DE/FR/IT/ZH），因此它是必需的，不是可选的。Korda 自己的文案仍
  手写在 `lib/theme/localization_strings.dart` 中。
* 未捆绑任何麦克风插件（那会增加约定最小集合之外的原生依赖）。
  `VoiceCadenceDetector` 消费一个可插拔的 RMS dB 值 `Stream<double>`，
  会话界面用确定性的 `CadenceSimulator` 喂给它，使该功能在任何地方都可
  校准、可测试。接入真实的麦克风适配器只是一行 `attachSource` 调用。
* `StorageRepository.loadCompletionLogs(limit: 0)` 表示*无限制*；JSON 导出
  依赖于此。记录在 `lib/domain/services/storage_repository.dart` 中。

## 测试套件

| 套件 | 覆盖范围 |
| --- | --- |
| `sequence_engine_test.dart` | 108 珠 mala + 折返、反向轮、`stepBack` 反转、玫瑰经引言/五端/奥迹标题、tasbih 33×3 阶段、chotki、斯多葛绳 |
| `seed_catalog_test.dart` | 目录完整性、每个被引用的祈祷文都能解析、六种发布语言的完备性、原始文字 |
| `json_portability_test.dart` | 包编解码往返、畸形文档拒绝、导出/导入、`replaceExisting` |
| `sqlite_storage_repository_test.dart` | 真实的 `sqflite_common_ffi` 数据库：架构、播种、upsert、游标恢复、历史限制、设置、JSON 导出、种子刷新与玫瑰经奥迹轮换 |
| `sensory_test.dart` | RIFF/WAVE 头有效性 + 时长、VAD 状态机确定性、实时重调与 attach 竞态 |
| `presentation_smoke_test.dart` | 应用启动、目录浏览、传统切换、念珠前进/后退持久化、目标计入、真实 SQLite 上的 provider 图 |
| `guardrails_test.dart` | 家规护栏：应用身份标准、签名卫生、零捆绑资源、gauntlet 与 CI 是同一个脚本 |

## 许可证

Korda 是 GNU 通用公共许可证 v3.0 下的自由软件。全文见 [LICENSE](LICENSE)。
