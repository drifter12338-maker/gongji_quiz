# 公基刷题 · Flutter Android

一个离线可用的「公共基础知识」刷题 App，产品形态参考百词斩：卡片式题干、大按钮、明显答题反馈、进度条，核心是“连续两轮答对才算本次掌握”的反复记忆算法。

题库来自《公共基础知识学霸笔记（推荐）》PDF（184 页），已剔除“需要白菜价网课+V：fq5772”等广告，按 PDF 章节整理为 **500 道**单选题 / 判断题，覆盖 20 个章节。所有题目、解析、页码依据均在本地，不依赖后端。

---

## 一、功能

- **今日任务**：从未掌握题中按权重抽取 N 题（默认 30，可调 5—100）。
- **背题模式**：先选章节，再一屏一题地看题目、正确答案、解析和原文依据；支持左右滑动、上一题/下一题和标记“已背”。
- **应用内更新**：启动时检查 GitHub Releases，发现新版本弹窗提示；支持可选更新和强制更新，下载 APK 后调起系统安装器。详见 [docs/update_guide.md](docs/update_guide.md)。
- **章节练习**：20 个章节，可单章练习，也可“全部章节”。
- **错题本**：按章节分组，显示错误次数、正确答案、解析、原文依据，可重做单题 / 本章 / 全部。
- **学习统计**：累计答题、正确率、连续学习天数、章节掌握度、高频/中频/低频正确率、最近 7 天柱状图。
- **设置**：每日题量、答对自动下一题、清空进度、重置错题本、题库信息。
- **离线持久化**：会话、错题、统计、掌握状态全部保存在本机 shared_preferences。
- **会话恢复**：退出 App 再进入，可继续上次任务；已答未点“下一题”的反馈界面也能恢复。

## 二、项目结构

```text
.
├── assets/
│   └── questions.json              # 内置题库（500 题）
├── lib/
│   ├── main.dart                   # 入口、主题、启动加载
│   ├── models/
│   │   ├── question.dart           # 题目模型、题型/频率枚举
│   │   └── session.dart            # 会话、单题状态、每日任务
│   ├── config/
│   │   └── update_config.dart      # GitHub 仓库/更新开关配置
│   ├── services/
│   │   ├── question_repository.dart# 题库加载、章节索引、加权抽样
│   │   ├── app_update_service.dart # GitHub Release 检查/下载/安装
│   │   ├── quiz_engine.dart        # 核心刷题引擎（纯逻辑）
│   │   └── storage_service.dart    # shared_preferences 持久化与统计
│   ├── screens/
│   │   ├── home_screen.dart        # 首页
│   │   ├── study_screen.dart       # 背题模式（知识点/答案/解析）
│   │   ├── quiz_screen.dart        # 刷题页 / 答题反馈
│   │   ├── result_screen.dart      # 结果页
│   │   ├── chapter_screen.dart     # 章节选择
│   │   ├── wrong_book_screen.dart  # 错题本
│   │   ├── stats_screen.dart       # 学习统计
│   │   └── settings_screen.dart    # 设置
│   ├── widgets/
│   │   ├── common.dart             # 卡片、标签、统计块等通用组件
│   │   └── update_dialog.dart      # 可选/强制更新对话框
│   └── widgets/
│       └── common.dart             # 卡片、标签、统计块等通用组件
├── docs/
│   ├── question_schema.md          # 题库 JSON 规范
│   ├── question_template.json      # 单题/批次模板
│   └── batch_prompt.md             # 批量生成题库提示词
├── test/
│   └── quiz_engine_test.dart       # 刷题引擎单元测试
├── tool/
│   ├── validate_bank.py            # 题库校验
│   └── merge_bank.py               # 分批题库合并
├── third_party/
│   └── github_release_apk_updater/ # 兼容当前 Dart 版本的更新插件源码
├── android/                        # Android 工程（Gradle 8.7 / AGP 8.5.2）
├── release/                        # 可安装 APK（按版本命名）
├── backups/                        # 源码压缩包/旧版归档
├── .github/workflows/build-apk.yml # GitHub Actions 自动构建 APK
├── pubspec.yaml
└── README.md
```

## 三、构建 APK

### 3.1 环境要求

- Flutter **3.24.5**（stable，Dart 3.5）
- JDK 17
- Android SDK（compileSdk 34、targetSdk 34、minSdk 21）
- Gradle 8.7（首次生成 wrapper 用）

> 本项目未附带二进制 `gradle-wrapper.jar`（避免仓库塞入不可审计的二进制）。首次构建前需要生成一次 Gradle Wrapper；之后即可直接使用 `flutter build apk`。GitHub Actions 已包含这一步。

### 3.2 本地构建

```bash
# 1. 安装依赖
flutter pub get

# 2. 准备 android/local.properties（Android Studio 打开 android/ 时会自动生成）
#    手动创建时写入两行（路径替换为本机实际路径）：
#    flutter.sdk=C:/src/flutter
#    sdk.dir=C:/Users/你的用户名/AppData/Local/Android/Sdk

# 3. 首次构建：生成 Gradle Wrapper（二选一）
#    A. 已安装 Gradle 8.7：
cd android && gradle wrapper --gradle-version 8.7 && cd ..
#    B. 用 Android Studio 打开 android/ 目录，等待 Gradle Sync 自动生成

# 4. 构建 release APK
flutter build apk --release
```

APK 输出路径：

```text
build/app/outputs/flutter-apk/app-release.apk
```

安装到手机：

```bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

运行刷题引擎单元测试（可选）：

```bash
flutter test
```

国内网络建议先设置 Flutter 镜像（PowerShell）：

```powershell
$env:PUB_HOSTED_URL="https://pub.flutter-io.cn"
$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"
```

macOS / Linux：

```bash
export PUB_HOSTED_URL=https://pub.flutter-io.cn
export FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn
```

如果 Maven 依赖下载慢，可在 `android/build.gradle` 的 `repositories` 中把阿里云镜像放在最前面：

```gradle
maven { url 'https://maven.aliyun.com/repository/google' }
maven { url 'https://maven.aliyun.com/repository/public' }
```

如果本机没有 Gradle，可从官网安装，或使用包管理器：

```powershell
scoop install gradle@8.7
# 或 choco install gradle --version=8.7
```

国内网络如果下载 Gradle 慢，可把 `android/gradle/wrapper/gradle-wrapper.properties` 中的 `distributionUrl` 换成腾讯云镜像：

```properties
distributionUrl=https\://mirrors.cloud.tencent.com/gradle/gradle-8.7-all.zip
```

### 3.3 GitHub Actions 一键构建

已提供 `.github/workflows/build-apk.yml`：

1. 把项目推到 GitHub 的 `main` 或 `master` 分支；
2. 打开仓库 **Actions → Build Android APK → Run workflow**（或直接 push 触发）；
3. 构建完成后在本次 run 的 **Artifacts** 中下载 `gongji-quiz-apk`；
4. 解压得到 `app-release.apk`，传到手机安装。

Workflow 会自动完成：安装 JDK 17 → 安装 Flutter 3.24.5 → 安装 Gradle 8.7 → 生成 wrapper → `flutter pub get` → `flutter analyze` → `flutter test` → `flutter build apk --release` → 上传 artifact。

### 3.4 正式签名（可选）

当前 release 使用 debug 签名，方便 clone 后直接构建安装，**不适合直接上架应用商店**。正式发布时：

1. 生成 keystore：

```bash
keytool -genkey -v -keystore gongji-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias gongji
```

2. 在 `android/key.properties`（不要提交到 git）中写：

```properties
storePassword=你的密码
keyPassword=你的密码
keyAlias=gongji
storeFile=../gongji-release.jks
```

3. 修改 `android/app/build.gradle`，读取 key.properties 并配置 `signingConfigs.release`，把 release 的 `signingConfig` 指向它。

## 四、刷题算法（核心）

### 4.1 单题状态

每道题在一次“本次任务会话”中有四个状态（`QuestionState`）：

| 字段 | 初始值 | 含义 |
| --- | --- | --- |
| `streak` | 0 | 连续答对轮数 |
| `wrongCount` | 0 | 本次答错次数 |
| `dynamicWeight` | 基础权重 | 高频 3 / 中频 2 / 低频 1；答错 +2 |
| `mastered` | false | 连续两轮答对后为 true |

另外记录 `attempts`、`correctCount`、`lastCorrect`，用于结果页和恢复。

### 4.2 两个待出题池

- `pool`：普通待出题池（新题、答错后回炉的题）。
- `reviewPool`：第二轮复习池（`streak == 1`），**优先于普通池出题**。

抽题时：

1. 先对 `reviewPool` 做加权随机；
2. 若 `reviewPool` 为空，再对 `pool` 做加权随机；
3. 权重取当前 `dynamicWeight`，保证高频题出现概率更高、错题权重更高。

### 4.3 作答状态机

```text
用户提交
  ├─ 答错
  │   ├─ streak = 0
  │   ├─ wrongCount += 1
  │   ├─ dynamicWeight += 2
  │   ├─ 从 reviewPool 移除，重新加入 pool
  │   ├─ 立即显示正确答案 + 解析 + 原文依据
  │   └─ 必须点击“下一题”才切换（永不自动）
  └─ 答对
      ├─ streak += 1
      ├─ streak == 1 → 加入 reviewPool（下一次优先出现）
      └─ streak >= 2 → mastered = true，本次不再出现
          └─ 显示“回答正确”；按设置可 1.1 秒后自动下一题
```

### 4.4 结束条件

`pool` 和 `reviewPool` 都为空时，本次任务结束，进入结果页。

效果：

- 会的题连续两轮答对后本次不再出现；
- 不会的题一直重复，直到连续两轮答对；
- 答错一次会重置 streak，并让该题权重更高、更快再次出现。

### 4.5 每日任务

从所有 **全局未掌握** 题中按基础权重无放回抽取 N 题，N 默认 30、可在设置中调整。每日任务的题目 id 会持久化，当天重复进入不会重新抽题。全局掌握状态在“连续两轮答对”时写入，答错时移除。

### 4.6 会话持久化

`QuizSession` 会序列化 `pool`、`reviewPool`、`states`、`currentId`、`pendingSelection`、`pendingCorrect`、`elapsedSeconds` 等字段。每次提交答案、切题、退出页面都会保存，重新进入时：

- 未作答：继续当前题；
- 已作答未点下一题：恢复反馈界面；
- 已完成：进入结果页。

## 五、题库

### 5.1 来源与规模

- 来源：《公共基础知识学霸笔记（推荐）》，184 页。
- 已剔除广告和无关内容。
- 共 500 题，覆盖 20 章：

| 章节 | 题数 | 章节 | 题数 |
| --- | ---: | --- | ---: |
| 法理学 | 21 | 宪法 | 33 |
| 刑法 | 31 | 行政法与行政诉讼法 | 32 |
| 民法 | 43 | 劳动和社会保障法 | 29 |
| 地理常识 | 27 | 历史常识 | 29 |
| 科技常识 | 28 | 文学常识 | 26 |
| 航天科技成就 | 13 | 经济学 | 22 |
| 管理学 | 22 | 马克思主义原理 | 23 |
| 毛思想概论 | 15 | 中国特色社会主义 | 26 |
| 中共党史 | 23 | 政治名词解释 | 18 |
| 公民道德 | 17 | 公文写作 | 22 |

- 题型：单选 302 题、判断 198 题。
- 频率：高频 184 题、中频 242 题、低频 74 题（约 37% / 48% / 15%）。
- 每题包含：id、章节、知识点、题型、题干、选项、答案、解析、原文依据、高频标签、基础权重、来源页码。

### 5.2 JSON 规范

完整字段表和规则见 [docs/question_schema.md](docs/question_schema.md)，可直接使用的模板见 [docs/question_template.json](docs/question_template.json)。

示例：

```json
{
  "id": "xianfa_002",
  "chapter": "宪法",
  "knowledgePoint": "宪法的核心价值",
  "type": "single",
  "stem": "宪法最主要、最核心的价值是？",
  "options": ["公民权利的保障书", "国家权力的授予书", "社会秩序的维护法", "经济建设的促进法"],
  "answer": "公民权利的保障书",
  "explanation": "依据：宪法第3条……易错点：……",
  "source": "《公共基础知识学霸笔记》宪法 第7页 · 第3条 宪法核心价值",
  "sourcePage": 7,
  "frequency": "high",
  "baseWeight": 3
}
```

判断题：

```json
{
  "id": "xianfa_016",
  "chapter": "宪法",
  "knowledgePoint": "中央军委主席任期",
  "type": "judge",
  "stem": "中央军事委员会主席连续任职不得超过两届。",
  "options": ["正确", "错误"],
  "answer": "错误",
  "explanation": "依据：宪法第186条……易错点：……",
  "source": "《公共基础知识学霸笔记》宪法 第13页 · 第186条 中央军委任期",
  "sourcePage": 13,
  "frequency": "low",
  "baseWeight": 1
}
```

### 5.3 扩充题库

1. 按章节从 PDF 提取原文，剔除广告。
2. 用 [docs/batch_prompt.md](docs/batch_prompt.md) 的提示词让模型生成 20—40 题。
3. 保存为 `assets/questions_part_XX.json`。
4. 校验并合并：

```bash
python tool/validate_bank.py assets/questions_part_01.json
python tool/merge_bank.py assets/questions.json assets/questions_part_*.json
python tool/validate_bank.py assets/questions.json
```

5. 重新运行 App 抽查。

## 六、本地数据

存储键：`gongji_quiz_data_v1`（shared_preferences，JSON 字符串）。

包含：

- `settings`：每日题量、是否自动下一题；
- `stats`：累计答题/正确、每日、章节、频率统计、全局掌握集合、学习日期；
- `wrongBook`：题目 id、章节、错误次数、最近错误时间；
- `session`：当前会话；
- `dailyTask`：当天任务 id 列表与完成状态。

清空进度会重建 `stats`、`wrongBook`、`session`、`dailyTask`，保留设置。卸载 App 会一并删除所有数据。

## 七、验收对照

| 验收项 | 实现位置 |
| --- | --- |
| 答错显示正确答案、解析、原文依据，且必须点“下一题” | `quiz_screen.dart` 的 `_submit` / `_buildFeedback` / `_buildBottomBar`；答错不启动自动跳转 |
| 连续两轮答对本次不再出现 | `quiz_engine.dart` 的 `streak >= 2 → mastered`，并从两个池移除 |
| 答错重置 streak、wrongCount+1、权重+2、回池 | `quiz_engine.dart` 的 `submit` 答错分支 |
| 高频权重高于中低频，错题动态加权 | `question.dart` 的 `Frequency.weight`；`QuestionState.dynamicWeight` |
| streak=1 优先 | `quiz_engine.dart` 的 `_drawNext` 先抽 `reviewPool` |
| 退出重进恢复进度 | `QuizSession.toJson/fromJson` + `storage_service.dart` |
| 错题本、统计、章节选择 | 对应 screen 文件 |
| 题库答案以 PDF 为准、无广告 | `assets/questions.json`；`tool/validate_bank.py` 检查广告关键词 |

## 八、已知限制

- **本机没有安装 Flutter/Dart SDK，因此没有在本地执行 `flutter build apk`**。源码按 Flutter 3.24.5 / Dart 3.5 编写，提供 GitHub Actions 构建；请在本地或 CI 首次构建时留意编译日志。
- 项目不包含 `gradle-wrapper.jar`，首次本地构建需要先执行 `gradle wrapper --gradle-version 8.7`，或用 Android Studio 打开 `android/` 目录。
- 题库由 PDF 提取文本后人工整理。PDF 中存在少量乱码、数字缺失或排版错位的条目，这些条目已跳过；如发现答案或页码错误，以原书为准，并欢迎直接修正 JSON。
- release 默认使用 debug 签名，仅供学习和自测；正式发布请配置自己的签名。

## 九、免责声明

题库仅用于个人学习与记忆训练，来源于用户提供的《公共基础知识学霸笔记》PDF。题目答案和解析以原书表述为准，不构成考试命题依据。若原书内容与现行法律法规、最新政策不一致，请以现行规定为准。
