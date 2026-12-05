# 软件需求说明书

> 项目：智能温室实验室（Smart Greenhouse Laboratory）
> 版本：v1.0.0 · 日期：2026-12-05
> 仓库：https://github.com/zcr119/zcr-flower

## 1. 项目目标

构建一个可独立运行的 HarmonyOS 原生应用，模拟智能温室的植物生长与自动化控制过程，满足课程设计对「多页面、分层架构、真实持久化、真实业务联动、可演示、可测试」的要求。

核心目标：

1. 用一个统一的仿真引擎驱动环境、设备、自动化、灌溉和植物生长，避免各页面各自计时导致数据不一致。
2. 所有关键业务数据落库或写入 Preferences，应用重启后恢复。
3. 自动化规则必须真实控制设备，设备状态反过来影响环境与植物。
4. 统计页面必须基于数据库中的真实历史记录，不使用假数据。
5. 提供三种运行模式，模式切换必须实际影响系统行为。

## 2. 用户与使用场景

目标用户为课程评审教师、学生开发者与实验演示者。典型场景：

- 打开应用查看温室总览，观察环境指标随时间变化。
- 手动开启/关闭设备，验证环境响应。
- 新建自动化规则，例如「温度高于 30℃ 开启风扇」，观察规则命中与设备动作。
- 模拟传感器故障或设备故障，验证规则跳过、告警与恢复流程。
- 调整仿真倍速与目标环境，在生长实验室观察植物健康度与阶段变化。
- 在统计页查看历史曲线、能耗排行与灌溉记录。
- 重启应用，确认植物、设备、规则、设置与历史记录仍然存在。
- 在设置页运行逻辑自检，快速验证核心算法。

## 3. 整体架构

应用采用四层架构，页面不直接访问数据库：

| 层次 | 目录 | 职责 |
| --- | --- | --- |
| 表现层 | `pages/`、`components/` | 16 个页面与通用组件；通过 `@StorageLink('ghSnapshot')` / `ghVersion` 响应状态变化 |
| 业务层 | `services/` | 统一仿真引擎、环境、设备、自动化、灌溉、植物、统计、持久化、启动与自检 |
| 数据访问层 | `repositories/`、`database/` | 4 个仓库、建表与行映射；页面与业务层不直接写 SQL |
| 存储层 | RelationalStore、Preferences | `smart_greenhouse.db` 8 张表；`greenhouse_settings` 轻量设置 |
| 模型层 | `models/` | 实体接口、枚举、植物库、默认种子与纯函数工具，被各层共享 |

关键设计：

- 全局只有一个 `SimulationEngine` 定时器（2 秒 tick），页面不创建业务定时器。
- `GreenhouseStore` 是共享状态单例，所有页面读取同一份快照，避免数据分叉。
- 首页、数字孪生、统计等页面只消费快照与真实服务结果，不使用静态假数据。

更完整的分层图、启动流程、仿真算法与数据表说明见 `ARCHITECTURE.md`。

## 4. 功能模块

### FR-01 总览

- 展示温室名称、运行模式、自动化状态、当前仿真时间与倍速。
- 展示温度、湿度、光照、CO₂、土壤湿度等关键指标及趋势。
- 展示植物、设备、规则、事件摘要，并提供模块快捷入口。
- 数据全部来源于共享状态，实时刷新。

### FR-02 环境监测

- 展示 7 类环境数据：空气温度、空气湿度、光照、CO₂、土壤湿度、土壤温度、营养液温度与 pH。
- 展示环境历史曲线与当前适宜性判断。
- 支持模拟 5 类传感器故障（温度、湿度、光照、CO₂、土壤）；故障期间对应规则不执行。
- 支持恢复传感器并解除告警。

### FR-03 植物管理

- 内置 6 种植物档案：番茄、生菜、草莓、黄瓜、小麦、薄荷。
- 支持新增、编辑、删除植物；记录数量、种植时间、备注。
- 每株/每种植物拥有独立的温湿度、光照、CO₂、土壤温湿度适宜区间。
- 展示生长阶段、整体进度、健康度、环境适宜性与问题清单。
- 支持浇水、施肥、修剪，操作会改变健康度/土壤湿度并写入生长快照与操作日志。

### FR-04 设备控制

- 内置 8 台设备：风扇、加湿器、空调、补光灯、灌溉水泵、循环泵、CO₂ 发生器、营养液供给器。
- 支持手动开/关、功率调整、故障模拟、检修恢复。
- 设备运行消耗电能、累计运行时长、缓慢损耗健康度；健康度过低会触发故障。
- 手动操作后 120 仿真分钟内，自动化规则不覆盖该设备（手动优先保护）。

### FR-05 自动化控制

- 规则字段：名称、监测指标、比较符（>、≥、<、≤）、阈值、目标设备、动作（开/关）、优先级、冷却时间、启用状态。
- 同一仿真周期内，同一设备只允许一条规则生效，按优先级数字从小到大排序。
- 冷却期内同一条规则不得重复触发。
- 传感器故障时跳过依赖该指标的规则；设备故障时规则无法执行并产生告警。
- 规则仅在「自动模式 + 自动化总开关开启」时参与判断。
- 规则触发后更新触发时间与累计次数并持久化。

### FR-06 灌溉与营养

- 展示蓄水量、营养液余量、容量与百分比。
- 支持手动灌溉、定时灌溉、自动灌溉。
- 手动启动条件：水泵无故障且蓄水量 ≥ 5 L；否则拒绝并告警。
- 灌溉过程消耗水、提升土壤湿度、更新植物浇水时间；达到目标土壤湿度或定时结束时自动停泵。
- 自动灌溉条件：自动模式、自动化开启、自动灌溉开启、水泵正常、水量 > 5 L、距上次自动灌溉 ≥ 120 仿真分钟、土壤湿度低于阈值。
- 营养液供给设备运行时消耗营养液，耗尽自动停止并告警。
- 支持一键补水/补充营养液。
- 每次实际灌溉写入 `irrigation_records`。

### FR-07 生长实验室

- 支持 1× / 5× / 30× / 120× 仿真倍速，所有页面共享。
- 实验模式下可调整目标温度、湿度、CO₂、土壤湿度，并暂停自动化规则。
- 展示选中植物的阶段进度、健康度、预计成熟时间。
- 支持两种植物在相同环境下的生长对比。
- 展示最近生长快照。

### FR-08 数据统计

- 支持近 1 小时、近 6 小时、近 24 小时、全部四种时间范围。
- 支持温度、湿度、光照、CO₂、土壤湿度五条历史曲线切换。
- 统计摘要至少包含平均温度、平均湿度、平均 CO₂、平均土壤湿度、温度区间、异常事件数。
- 展示植物进度对比、设备能耗排行、自动化触发次数、最近事件、灌溉记录与生长快照。
- 所有统计必须读取数据库中的历史记录，不允许生成随机假数据。

### FR-09 系统设置

- 修改温室名称（1~20 字符）。
- 三种运行模式：手动、自动、实验。
- 自动化总开关、异常通知开关。
- 仿真速度设置。
- 默认环境目标设置。
- 逻辑自检：运行纯逻辑测试并展示每项结果。
- 数据重置：二次确认后清空数据库与 Preferences，恢复示例数据。
- 展示应用版本、作者信息与数据说明。

## 5. 模块接口

页面只调用业务服务与 `GreenhouseStore`；业务服务通过仓库访问数据库。主要接口如下（均为静态方法或单例方法）：

| 模块 | 主要接口 | 职责 |
| --- | --- | --- |
| 启动与种子 | `AppBootstrap.init(context)`、`reloadFromDatabase()`、`resetData()`；`SeedData.seed()` | 初始化数据库、首次播种、加载状态、启动引擎、重置数据 |
| 仿真引擎 | `SimulationEngine.getInstance()`、`start()`、`pause()`、`resume()`、`isRunning()` | 唯一 2 秒 tick；推进环境、设备、自动化、灌溉、植物与采样 |
| 共享状态 | `GreenhouseStore.getInstance()`、`bump()`、`view()`、`findPlant()`、`findDevice()`、`findDeviceByType()`、`findRule()`、`runningPower()`、`totalEnergyKwh()` | 单例状态、快照刷新、实体查找与派生统计 |
| 环境 | `EnvironmentService.update()`、`checkAnomalies()` | 环境演化、异常检测与告警 |
| 设备 | `DeviceService.setOn()`、`toggleManual()`、`update()`、`simulateFault()`、`repair()`、`setPower()`、`runningPower()` | 设备开关、功率、能耗、健康损耗、故障与检修 |
| 自动化 | `AutomationService.canRun()`、`cooldownElapsed()`、`evaluate()`、`saveRule()`、`removeRule()`、`setRuleEnabled()`、`setAutomationEnabled()` | 规则排序、条件判断、冷却、设备动作与规则维护 |
| 灌溉 | `IrrigationService.canStartManual()`、`startManual()`、`stopManual()`、`update()`、`refillWater()`、`refillNutrient()`、`setAutoIrrigation()` | 手动/自动灌溉、资源消耗、补水与补营养液 |
| 植物 | `PlantService.evaluateHealth()`、`growthIncrement()`、`environmentScore()`、`updateGrowth()`、`recordSnapshot()`、`addPlant()`、`updatePlant()`、`deletePlant()`、`care()`、`estimateDaysToMature()` | 健康评估、生长推进、快照、增删改与养护 |
| 事件与审计 | `EventService.raise()`、`note()`、`resolve()`、`restoreActive()`、`unresolvedEvents()`；`AuditService.log()` | 告警去重/恢复、操作日志 |
| 统计 | `StatisticsService.loadSeries()`、`countEvents()`、`loadIrrigation()`、`loadGrowth()`、`loadLogs()`、`seriesValues()`、`summarize()` | 历史查询、曲线取值、统计摘要 |
| 持久化 | `PersistenceService.persistNow()`；`SettingsService.load()`、`markInitialized()`、`save()`、`reset()` | 周期落库、Preferences 读写与重置 |
| 数据仓库 | `PlantRepository.save/saveAll/remove/loadAll`；`DeviceRepository.save/saveAll/loadAll`；`RuleRepository.save/saveAll/remove/loadAll`；`RecordRepository.insertEnvironment/loadEnvironment/insertGrowth/loadGrowth/insertIrrigation/loadIrrigation/insertEvent/resolveEvent/loadEvents/countEventsSince/insertLog/loadLogs` | 实体与记录 CRUD；SQL 仅存在于仓库与 `DatabaseHelper` |
| 数据库 | `DatabaseHelper.init()`、`getStore()`、`clearAll()`；`SchemaMigrationService.migrate()` | 建库建表、清空数据、版本迁移与升级前备份 |

## 6. 数据结构与存储方式

### 6.1 核心数据结构

| 结构 | 关键字段 | 用途 |
| --- | --- | --- |
| `Plant` | `id`、`name`、`speciesKey`、`category`、`icon`、`quantity`、`plantedAt`、`stage`、`stageIndex`、`progress`、`health`、`needs`、`lastWateredAt`、`lastFertilizedAt`、`lastPrunedAt`、`notes` | 植物档案、生长阶段、健康度与品种阈值 |
| `Device` | `id`、`name`、`type`、`icon`、`isOn`、`state`、`power`、`health`、`fault`、`runMinutes`、`energyKwh`、`faultReason` | 8 类设备的开关、功率、能耗、健康与故障 |
| `AutomationRule` | `id`、`name`、`enabled`、`metric`、`operator`、`threshold`、`deviceId`、`action`、`priority`、`cooldownMinutes`、`lastTriggeredAt`、`triggerCount` | 自动化规则、优先级、冷却与触发统计 |
| `EnvironmentData` | `temperature`、`humidity`、`light`、`co2`、`soilMoisture`、`soilTemp`、`nutrientTemp`、`ph`、`timestamp` | 实时环境快照 |
| 记录类 | `IrrigationRecord`、`GrowthRecord`、`EnvironmentRecord`、`SystemEvent`、`OperationLog` | 灌溉、生长、环境采样、告警与操作审计 |
| 配置类 | `IrrigationConfig`、`ResourceState`、`ClimateTargets`、`SensorFaultState`、`EnvRanges` | 灌溉参数、水肥资源、环境目标、传感器故障与适宜区间 |

### 6.2 关系型数据库

数据库文件：`smart_greenhouse.db`，使用 HarmonyOS RelationalStore。

| 表 | 主要字段 | 写入时机 |
| --- | --- | --- |
| `plants` | 植物档案、数量、阶段、健康度、品种阈值、养护时间 | 新增/编辑/删除、每 15 tick 批量保存、退出保存 |
| `devices` | 设备类型、开关、状态、功率、健康度、故障、运行时长、能耗 | 手动操作、每个 tick 更新、批量保存 |
| `automation_rules` | 规则条件、目标设备、动作、优先级、冷却、触发次数 | 新建/编辑/启停、规则触发后更新 |
| `irrigation_records` | 植物、开始时间、时长、用水量、模式 | 每次实际灌溉结束 |
| `growth_records` | 植物、阶段、健康度、进度、环境快照 | 每 30 tick 或阶段变化 |
| `environment_history` | 温湿度、光照、CO₂、土壤湿度、土壤温度、采样时间 | 每 5 tick 采样 |
| `system_events` | 事件键、名称、级别、描述、处理/恢复时间 | 告警产生与恢复 |
| `operation_logs` | 分类、描述、时间 | 养护、故障、检修、重置等操作 |

### 6.3 Preferences

Preferences 文件：`greenhouse_settings`，保存温室名称、运行模式、自动化/通知开关、仿真速度、环境目标、灌溉配置、水量与营养液余量等 16 项轻量设置；启动时加载，修改后保存。

### 6.4 持久化与恢复策略

- 首次启动自动创建 8 张表，并写入 6 种植物、8 台设备、12 条自动化规则。
- 常规运行每 15 tick 保存一次；切后台、窗口销毁、Ability 销毁时立即保存。
- `SchemaMigrationService` 维护数据库版本，升级前将 v1 数据备份为 `smart_greenhouse_v1_backup.db`。
- 重启后恢复植物、设备、规则、设置、环境历史、灌溉记录、生长快照与告警状态。
- 设置页提供「重置全部数据」，清空 8 张表与 Preferences 后恢复示例数据。

## 7. 运行模式

| 模式 | 自动化规则 | 自动灌溉 | 手动设备控制 | 环境目标调整 | 用途 |
| --- | --- | --- | --- | --- | --- |
| 手动 | 不执行 | 不执行 | 允许 | 设置页可保存默认值 | 演示手动控制 |
| 自动 | 执行 | 执行 | 允许（120 仿真分钟保护期） | 设置页可保存默认值 | 日常自动运行 |
| 实验 | 不执行 | 不执行 | 允许 | 生长实验室可实时调整 | 对照实验 |

## 8. 非功能需求

### NFR-01 架构分层

- 表现层：`pages/`、`components/`
- 业务层：`services/`
- 数据访问层：`repositories/`、`database/`
- 模型层：`models/`
- 禁止页面直接执行 SQL；页面通过服务与仓库访问数据。

### NFR-02 统一仿真

- 全应用只允许存在一个仿真定时器（`SimulationEngine`，2 秒周期）。
- 页面不得自行 `setInterval` 推进业务数据。

### NFR-03 持久化

- 结构化数据使用 RelationalStore；轻量设置使用 Preferences。
- 首次启动自动建表并写入种子数据。
- 常规运行每 15 tick 保存一次；切后台、Ability 销毁时立即保存。
- 重启后植物、设备、规则、设置、历史记录应恢复。

### NFR-04 数据真实性

- 统计页、图表、事件、灌溉记录、能耗均来自实际运行与数据库。
- 不得使用随机数伪造统计结果。
- 构建结果、测试结果必须如实记录，未验证项明确标注。

### NFR-05 健壮性

- 数据库初始化失败时首页展示错误信息，不白屏。
- 输入表单具备长度、范围、类型校验。
- 设备故障、资源不足、传感器故障均有明确提示。
- 异步数据库写入失败时记录日志，不中断仿真。

### NFR-06 可用性

- 中文界面，统一绿色温室主题。
- 关键操作有 Toast/对话框反馈。
- 危险操作（重置数据）二次确认。
- 适配手机竖屏布局，页面可滚动。

## 9. 验收标准

1. 应用可编译、可打包，ArkTS 无错误。
2. 首次启动自动生成示例数据，首页正常展示。
3. 手动开关设备后，环境指标在若干 tick 内发生变化。
4. 新建「温度 > 阈值开风扇」规则后，在自动模式下能观察到规则触发、风扇开启、触发次数增加。
5. 手动开启设备后 120 仿真分钟内，自动化规则不改变该设备状态。
6. 传感器故障时对应规则被跳过；恢复后规则可再次触发。
7. 手动灌溉在水量不足或水泵故障时被拒绝；正常灌溉后水量下降、土壤湿度上升、生成灌溉记录。
8. 植物健康度随环境偏离适宜区间而下降，恢复适宜环境后回升。
9. 统计页曲线与摘要来自数据库历史记录，切换时间范围结果变化。
10. 修改设置并重启应用后设置保留；植物、设备、规则数据保留。
11. 重置数据后恢复初始示例数据。
12. 应用内逻辑自检全部通过（以真机/模拟器实际运行结果为准）。
13. README 提供项目介绍、功能说明、运行截图、开发环境、运行方式与实际运行录屏。

## 10. 成员分工

| 成员 | 学号 | GitHub 账号 | 主要分工 |
| --- | --- | --- | --- |
| 张晨蕊 | 202403136 | `zcr119` | 需求分析、整体架构与数据模型、页面与自定义组件、统一仿真引擎、设备/自动化/灌溉/植物/统计服务、持久化、测试、六份课程文档与 GitHub 仓库维护 |

- 当前仓库的提交记录均来自 `zcr119`（张晨蕊），提交说明按功能或文档分条描述。
- 若课程分组包含其他成员，需由其他成员使用本人 GitHub 账号提交实际代码，并在此表补充姓名、学号、账号与分工；个人贡献以真实代码变更和 Commit 记录为准。

## 11. 范围外

- 真实硬件通信（MQTT、Modbus、串口、继电器）。
- 用户账号、云同步、远程控制、多设备协同。
- 摄像头图像识别、病害诊断。
- 多语言、深色模式、平板/折叠屏专门适配。
- 应用市场发布与签名证书管理。
