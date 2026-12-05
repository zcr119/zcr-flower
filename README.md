# 智能温室实验室

> Smart Greenhouse Laboratory · 植物生长与自动化控制系统
> HarmonyOS NEXT 原生应用（ArkTS / ArkUI）· v1.0.0 · 第二版阶段 3 · 2026-12-05

智能温室实验室是一款面向课程设计与实验演示的 HarmonyOS 原生应用。应用通过统一仿真引擎模拟温室环境、设备运行、自动化规则、灌溉施肥与植物生长，所有业务数据保存在本机关系型数据库与 Preferences 中，重启应用后可继续使用。

> 作者：张晨蕊 · 学号：202403136
> 项目形式：单人小组，全部代码、文档与提交均由本人完成
> GitHub 仓库：https://github.com/zcr119/zcr-flower

## 一、功能模块

| 模块 | 页面 | 主要能力 |
| --- | --- | --- |
| 总览 | `DashboardPage` | 渐变主卡与综合评分、环境/植物/设备/资源四项评分、待处理异常、实时环境指标、水肥与电力、自动化状态、快捷入口 |
| 数字孪生温室 | `DigitalTwinPage` | 二维剖面温室场景：玻璃屋顶与墙体、种植架、灌溉管道、水箱、风机、补光灯、传感器、控制柜；设备/植物/环境实时联动与点击跳转 |
| 环境监测 | `EnvironmentPage` | 温度/湿度/光照/CO₂/土壤温湿度/营养液温度/pH 实时值、趋势图、传感器故障模拟 |
| 植物管理 | `PlantsPage` / `PlantDetailPage` / `PlantEditPage` | 6 种植物档案、增删改查、品种阈值、生长阶段、健康评估、浇水/施肥/修剪 |
| 设备控制 | `DevicesPage` / `DeviceDetailPage` | 8 类设备手动开关、功率调整、运行状态、能耗统计、故障模拟与检修 |
| 自动化控制 | `AutomationPage` / `RuleEditPage` | 规则增删改查、阈值条件、目标设备、优先级、冷却时间、启用开关 |
| 灌溉与营养 | `IrrigationPage` | 手动/定时/自动灌溉、水量与营养液余量、补充资源、灌溉记录 |
| 生长实验室 | `GrowthLabPage` | 仿真倍速、环境目标实验、植物响应观察、生长预测、双植物对比、历史快照 |
| 数据统计 | `StatisticsPage` | 环境历史曲线、统计摘要、植物进度、设备能耗排行、事件与实验记录 |
| 系统设置 | `SettingsPage` | 温室名称、运行模式、自动化/通知开关、仿真速度、默认环境参数、逻辑自检、数据重置 |

底部导航为「总览 / 环境 / 植物 / 设备 / 更多」，「更多」页提供自动化、灌溉、生长实验室、数据统计、系统设置等入口。

## 二、技术栈

- HarmonyOS NEXT，ArkTS，ArkUI 声明式 UI（V1 状态管理）
- HarmonyOS SDK 5.0.5（API 17）
- 关系型数据库：`@kit.ArkData` RelationalStore，数据库文件 `smart_greenhouse.db`
- 键值存储：Preferences，文件名 `greenhouse_settings`
- Canvas 自绘趋势曲线
- hvigor 构建，产出 HAP

## 三、项目结构

```text
.
├── AppScope/                         # 应用级配置与图标
├── entry/
│   ├── build-profile.json5
│   └── src/main/
│       ├── module.json5
│       ├── ets/
│       │   ├── entryability/         # UIAbility 生命周期与启动引导
│       │   ├── pages/                # 16 个页面（含 5 个底部 Tab 与数字孪生页）
│       │   ├── components/           # 通用 UI 组件、Canvas 折线图
│       │   ├── models/               # 数据模型、植物库、默认种子数据
│       │   ├── database/             # 数据库初始化与行映射
│       │   ├── repositories/         # 4 个数据仓库
│       │   ├── services/             # 仿真、业务、持久化、自检服务
│       │   └── utils/                # 主题、格式化
│       └── resources/                # 字符串、颜色、图标、页面路由
├── build-output/
│   ├── entry-default-unsigned.hap             # v1 已验证产物（未签名）
│   ├── entry-default-unsigned-v2-stage2.hap   # 第二版阶段 2 产物（未签名）
│   ├── entry-default-unsigned-v2-stage3.hap   # 第二版阶段 3 产物（未签名）
│   └── entry-default-unsigned-v2-stage3-author.hap # 课程交付重建（含作者信息，未签名）
├── docs/
│   ├── screenshots/                           # 实际运行截图（10 张）
│   └── demo/demo.mp4                          # 实际运行录屏
├── README.md
├── REQUIREMENTS.md
├── ARCHITECTURE.md
├── TEST_PLAN.md
├── PROJECT_PROGRESS.md
├── CHANGELOG.md
├── build-profile.json5
├── hvigorfile.ts
└── oh-package.json5
```

> 说明：六份课程文档均放在项目根目录，便于直接查看与提交。

## 四、快速开始

### 4.1 环境要求

- DevEco Studio 5.0 或兼容版本
- HarmonyOS SDK 5.0.5（API 17）
- Node.js / JBR 使用 DevEco Studio 自带版本即可
- 模拟器或 HarmonyOS NEXT 真机（安装 HAP 需要签名）

### 4.2 重要：项目路径必须为纯英文

已验证：hvigor 在包含中文的项目路径下会直接报错：

```text
Invalid project path. Please move the project to a valid path
```

因此请不要直接在 `E:\移动应用开发` 下执行命令行构建。建议复制到纯英文路径后再构建，例如：

```powershell
Copy-Item -Recurse -Force "E:\移动应用开发" "D:\SmartGreenhouseLab"
```

### 4.3 使用 DevEco Studio

1. 将项目复制到纯英文路径（见上）。
2. DevEco Studio 打开该目录，等待工程同步完成。
3. 配置签名：`File > Project Structure > Signing Configs`，使用自动签名或导入已有签名。
4. 连接模拟器/真机，点击 Run 运行 `entry` 模块。

### 4.4 命令行构建（已实测）

在纯英文路径下执行：

```powershell
$env:DEVECO_SDK_HOME = "E:\yidongyingyong\DevEco Studio\sdk"
$env:JAVA_HOME = "E:\yidongyingyong\DevEco Studio\jbr"
$env:Path = "$env:JAVA_HOME\bin;" + $env:Path
Set-Location "D:\SmartGreenhouseLab"
& "E:\yidongyingyong\DevEco Studio\tools\node\node.exe" `
  "E:\yidongyingyong\DevEco Studio\tools\hvigor\bin\hvigorw.js" `
  --mode module -p product=default -p buildMode=debug assembleHap --no-daemon
```

构建产物：

```text
entry/build/default/outputs/default/entry-default-unsigned.hap
```

本次交付保留四份产物：v1 的 `build-output/entry-default-unsigned.hap`、阶段 2 的 `build-output/entry-default-unsigned-v2-stage2.hap`、阶段 3 的 `build-output/entry-default-unsigned-v2-stage3.hap`，以及课程交付重建的 `build-output/entry-default-unsigned-v2-stage3-author.hap`。由于未配置 `signingConfig`，构建日志会提示 `No signingConfig found for product default`。未签名产物均已在本地 HarmonyOS 模拟器上通过 `hdc install` 安装验证；安装到真机仍需在 DevEco Studio 配置签名后重新构建。

## 五、数据与持久化

- 首次启动：创建 8 张数据表，写入 6 种示例植物、8 台设备与 12 条默认自动化规则。
- 环境采样：仿真引擎每 5 个 tick 写入一条环境历史（约 10 秒真实时间）。
- 生长快照：每 30 个 tick 为所有植物写入一条生长记录，阶段变化时额外写入。
- 定期持久化：每 15 个 tick 保存植物、设备、规则与设置；切后台/退出时也会立即保存。
- 数据库表：`plants`、`devices`、`automation_rules`、`irrigation_records`、`growth_records`、`environment_history`、`system_events`、`operation_logs`。
- Preferences 保存温室名称、运行模式、自动化总开关、通知开关、仿真速度、环境目标、灌溉配置、水量/营养液余量等。
- 设置页提供「重置全部数据」，会清空数据库与 Preferences 并恢复初始示例数据。
- 第二版已加入 `SchemaMigrationService` 版本基座：数据库首次升级前自动备份为 `smart_greenhouse_v1_backup.db`，当前版本为 1，尚未改变 v1 表结构。

## 六、仿真机制

- 全局只有一个 `SimulationEngine` 定时器，周期 2 秒；所有页面共享同一份状态与仿真时间，不使用页面级定时器。
- 每个周期推进的仿真时间为 `speed × 60` 分钟，速度可选 1× / 5× / 30× / 120×。
- 每个 tick 依次执行：环境演化 → 设备运行/能耗/健康 → 自动化规则 → 灌溉 → 植物健康与生长 → 异常检测 → 历史采样。
- 植物按品种拥有独立适宜区间（温度、湿度、光照、CO₂、土壤湿度、土壤温度），健康度按偏离幅度扣分，生长速度受健康度与光照影响。
- 自动化规则仅在「自动模式 + 自动化总开关开启」时执行；同一设备同周期只执行优先级最高的一条规则；冷却期内不重复触发；传感器故障、设备故障、手动操作保护期内跳过；灌溉进行中不会被其他规则误关水泵。
- UI 刷新使用 `ghVersion` 计数与 `ghSnapshot` 轻量状态视图：引擎每个 tick 更新快照，页面通过 `@StorageLink` 与带版本号的列表键实时刷新，不依赖页面级定时器。

## 七、运行截图与演示录屏

以下画面均来自 HarmonyOS 模拟器（API 17）实际运行；环境、设备、植物与统计数据由应用内仿真引擎生成并持久化。

| 总览 | 环境监测 |
| --- | --- |
| <img src="docs/screenshots/01-dashboard.jpeg" width="320" /> | <img src="docs/screenshots/02-environment.jpeg" width="320" /> |

| 植物管理 | 设备控制 |
| --- | --- |
| <img src="docs/screenshots/03-plants.jpeg" width="320" /> | <img src="docs/screenshots/04-devices.jpeg" width="320" /> |

| 数字孪生温室 | 自动化控制 |
| --- | --- |
| <img src="docs/screenshots/05-digital-twin.jpeg" width="320" /> | <img src="docs/screenshots/06-automation.jpeg" width="320" /> |

| 灌溉与营养 | 数据统计 |
| --- | --- |
| <img src="docs/screenshots/07-irrigation.jpeg" width="320" /> | <img src="docs/screenshots/08-statistics.jpeg" width="320" /> |

| 系统设置 | 关于应用 |
| --- | --- |
| <img src="docs/screenshots/09-settings.jpeg" width="320" /> | <img src="docs/screenshots/10-about.jpeg" width="320" /> |

### 7.1 实际运行录屏

- [播放/下载演示录屏（MP4，约 2 分钟，6.3 MB）](docs/demo/demo.mp4)
- 录屏内容：总览 → 环境监测 → 植物管理 → 设备控制 → 数字孪生温室 → 自动化控制 → 灌溉与营养 → 生长实验室 → 数据统计 → 系统设置与关于。
- 录屏包含环境指标切换、设备开关、30× 倍速、统计时间范围切换、17 项逻辑自检等实际操作；由模拟器逐帧采集并合成，未使用静态图片冒充运行过程。

## 八、验证状态

已在 ASCII 路径下完成真实编译与 HAP 打包。课程交付版本（含作者信息）最新构建结果：

```text
BUILD SUCCESSFUL in 16 s 197 ms
```

- 49 个 ArkTS 源文件（11,090 行）全部通过 ArkTS 编译。
- 课程交付 HAP 2,223,318 字节（约 2.2 MB），包含 `module.json`、`resources.index`、`ets/modules.abc` 等 9 个文件。
- 课程交付 SHA-256：`9f3b14cae740cc17ca3f684ad9dc70214107742b7cd6b894d02c4234c2fb554b`。
- 阶段 3 原始 HAP `entry-default-unsigned-v2-stage3.hap` 保留，2,222,328 字节，SHA-256 `81f7fd7af357f8183ebf5e48b6b816e47151ad833edaec1e5e4b8a6e24c6b7c1`。
- 唯一告警为未配置签名（`No signingConfig found for product default`）。
- v1 与阶段 2 产物及哈希保留在 `build-output/` 与 `CHANGELOG.md` 中，未被覆盖。
- 已在本地 HarmonyOS 模拟器（API 17，`127.0.0.1:5555`）完成运行验证：应用启动、5 个 Tab、自动化、灌溉、生长实验室、数据统计、系统设置页面均可进入；环境/植物/设备数据实时刷新；传感器故障模拟、手动开关设备、手动灌溉、统计曲线与摘要、重启后设置与数据保留、数据重置均正常。
- 阶段 2 首页已验证与真实数据联动：补水 0→200 L 后资源保障 50%→100%、综合评分 83→85、待处理异常 2→1→0；环境、植物、设备、更多、灌溉、系统设置页面回归正常；系统设置页实际运行逻辑自检显示 17 / 17 项通过。
- 阶段 3 数字孪生已验证：风机/补光灯/灌溉泵状态与场景同步；植物新增后 7 种/141 株、删除后恢复 6 种/140 株；植物健康变化、环境异常提示、设备故障标识与 6 类点击跳转均通过；反复进出页面无重复定时器或订阅。
- 应用内逻辑自检已实际执行：**17 / 17 项全部通过**。
- 重启持久化验证：强制停止并重新启动后，水量 99%（198.2 L）等资源数据恢复，证明 Preferences 持久化生效。
- 运行截图与录屏已归档：`docs/screenshots` 10 张，`docs/demo/demo.mp4` 约 2 分钟（354 帧，720×1554），覆盖总览、环境、植物、设备、数字孪生、自动化、灌溉、生长实验室、统计与设置。
- 尚未在真机验证；仍有部分边界用例待执行，详见 `TEST_PLAN.md`。

## 九、已知限制

1. **中文路径无法构建**：需复制到纯英文路径；项目源码本身不依赖路径。
2. **HAP 未签名**：本地模拟器可通过 `hdc install` 安装，但安装真机需要开发者证书与 Profile。
3. **真机与完整回归尚未执行**：模拟器已验证主要链路，真机适配、极端长时间运行及其余边界用例仍需按测试计划补测。
4. **纯本地仿真**：不连接真实传感器、继电器、水泵；环境数据与设备状态均由仿真引擎生成。
5. **单机应用**：无账号、云同步、远程控制与多端协同。
6. **本次交付止于阶段 3**：阶段 4 及后续按用户要求未实施；自动化升级、水肥一体化、生长仿真、灾害模拟与实验报告不在当前仓库范围内。
7. **数字孪生为二维剖面场景**：按阶段要求优先保证稳定与数据联动，未使用三维模型或 3D 引擎。

## 十、文档

- [软件需求说明书](REQUIREMENTS.md)
- [架构设计](ARCHITECTURE.md)
- [测试计划](TEST_PLAN.md)
- [项目进度](PROJECT_PROGRESS.md)
- [变更日志](CHANGELOG.md)
