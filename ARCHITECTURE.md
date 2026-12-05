# 架构设计

> 项目：智能温室实验室 · v1.0.0
> 技术栈：HarmonyOS NEXT / ArkTS / ArkUI / RelationalStore / Preferences

## 1. 总体架构

应用采用四层结构，页面不直接访问数据库：

```text
┌──────────────────────────────────────────────────────────┐
│ 表现层 Presentation                                       │
│ pages/*.ets（16 个页面） + components/*.ets（通用组件）    │
│ 通过 @StorageLink('ghSnapshot') / 'ghVersion' 响应状态变化 │
└───────────────────────────┬──────────────────────────────┘
                            │ 调用业务方法 / 读取 Store
┌───────────────────────────▼──────────────────────────────┐
│ 业务层 Services                                           │
│ SimulationEngine  EnvironmentService  DeviceService       │
│ AutomationService IrrigationService   PlantService        │
│ EventService      AuditService        StatisticsService   │
│ PersistenceService SettingsService    SeedData            │
│ AppBootstrap      SelfTestService                         │
│ DashboardService  SchemaMigrationService                  │
└───────────────────────────┬──────────────────────────────┘
                            │ 读写实体 / 查询记录
┌───────────────────────────▼──────────────────────────────┐
│ 数据访问层 Repositories + Database                        │
│ PlantRepository  DeviceRepository  RuleRepository         │
│ RecordRepository  DatabaseHelper  RowUtil                 │
└───────────────────────────┬──────────────────────────────┘
                            │
┌───────────────────────────▼──────────────────────────────┐
│ 存储层 Storage                                            │
│ RelationalStore: smart_greenhouse.db（8 张表）             │
│ Preferences: greenhouse_settings                          │
└──────────────────────────────────────────────────────────┘
```

模型层 `models/` 被所有层共享，包含实体接口、枚举、纯函数工具、植物库与默认种子数据。

## 2. 目录与职责

| 目录 | 职责 |
| --- | --- |
| `entryability/EntryAbility.ets` | Ability 生命周期；启动 `AppBootstrap`；前后台暂停/恢复引擎与持久化 |
| `pages/` | 页面与交互；读取 `GreenhouseStore`，调用服务方法 |
| `components/` | `ScreenHeader`、`AppCard`、`StatusTag`、`MetricTile`、`ActionTile`、`EmptyState`、`LoadingView`、`InfoRow`、`LineChart`；首页 `ScoreRing`、`DashboardStat`、`ResourceMeter`、`DeviceStatusDot`、`AlertBanner`；数字孪生 `TwinDeviceBadge`、`PlantSceneTile`、`TankGauge`、`TwinDeviceListRow`、`TwinMetricCell` |
| `models/Models.ets` | 枚举、实体接口、比较函数、指标取值、ID 生成、格式化标签 |
| `models/PlantLibrary.ets` | 6 种植物档案、阶段定义、`stageInfoFor` |
| `models/Defaults.ets` | 初始环境、资源、灌溉配置、6 株植物、8 台设备、12 条规则 |
| `database/DatabaseHelper.ets` | 建库建表、清空数据 |
| `database/RowUtil.ets` | ResultSet 字段安全读取 |
| `repositories/PlantRepository.ets` | 植物 CRUD 与批量保存 |
| `repositories/DeviceRepository.ets` | 设备 CRUD 与批量保存 |
| `repositories/RuleRepository.ets` | 规则 CRUD 与批量保存 |
| `repositories/RecordRepository.ets` | 环境/生长/灌溉/事件/日志写入与查询 |
| `services/GreenhouseStore.ets` | 单例共享状态、查找辅助、派生统计、版本号刷新 |
| `services/SimulationEngine.ets` | 唯一仿真定时器，编排全部 tick 逻辑 |
| `services/EnvironmentService.ets` | 环境演化、异常检测 |
| `services/DeviceService.ets` | 设备开关、故障、检修、功率、能耗 |
| `services/AutomationService.ets` | 规则排序、条件判断、冷却、设备动作 |
| `services/IrrigationService.ets` | 手动/定时/自动灌溉、资源消耗、营养液 |
| `services/PlantService.ets` | 健康度评估、生长推进、快照、养护 |
| `services/EventService.ets` | 告警去重、写入、恢复、通知 |
| `services/AuditService.ets` | 操作日志写入 |
| `services/SettingsService.ets` | Preferences 读写 |
| `services/PersistenceService.ets` | 周期性批量落库 |
| `services/SeedData.ets` | 首次启动种子数据 |
| `services/StatisticsService.ets` | 历史查询、统计摘要、曲线取值 |
| `services/DashboardService.ets` | 首页汇总：四项评分、加权综合评分、告警 Top 3、自动化状态与建议 |
| `services/SchemaMigrationService.ets` | 数据库版本基座：升级前备份、按版本迁移 |
| `services/SelfTestService.ets` | 17 项纯逻辑自检 |
| `services/AppBootstrap.ets` | 初始化数据库、首次种子、加载状态、启动引擎、重置数据 |
| `utils/Theme.ets` | 统一配色 |
| `utils/Formatter.ets` | 时间、数值、光照格式化 |

## 3. 共享状态

`GreenhouseStore` 是进程内单例，保存：

- 设置：温室名称、模式、自动化开关、通知开关、速度、环境目标、灌溉配置、资源余量
- 实体集合：`plants`、`devices`、`rules`
- 实时环境：`env`
- 历史缓存：`envHistory`、`growthHistory`、`irrigationHistory`、`events`、`operations`
- 运行态：`ready`、`simTimeMs`、`tickCount`、采样计数、灌溉状态、传感器故障
- 保护/去重：`activeAnomalies`、`manualOverrideAt`

页面使用 `@StorageLink('ghSnapshot')` 获取可替换的轻量状态视图，并用 `@StorageLink('ghVersion')` 作为版本号。每次业务变更调用 `store.bump()`：`ghVersion` 自增，同时把 `store.view()` 生成的新快照写入 `AppStorage('ghSnapshot')`。页面因快照对象替换而重新渲染；动态 `ForEach` 的键追加 `this.version`，确保列表行内容也会刷新。统计类数值通过 `StatCell` 组件以 `@Prop` 接收，避免 `@Builder` 参数不响应的问题。该机制避免每个页面注册自己的定时器。

首页在此机制之上使用单一汇总状态：页面以 `@StorageLink('ghSnapshot')` + `@Watch('onStoreChanged')` 监听快照，每次变化调用一次 `DashboardService.summary(snapshot)`，结果写入 `@State dashboard`。所有区域只读这一份 `DashboardSummary`，避免同一次渲染内多次计算导致评分、告警数量与设备状态互相不一致。`DashboardService` 是纯函数，不持有状态、不写数据库，输入 `GreenhouseStore` 快照即可得到展示结果。

### 3.1 数字孪生场景

`DigitalTwinPage` 复用同一套 `ghSnapshot` / `ghVersion` 机制，不创建页面定时器。场景是 ArkUI 原生布局构成的二维剖面：

- 设备节点通过 `store.findDeviceByType` 读取真实设备，状态、故障、开关直接来自设备中心；点击节点按类型跳转设备详情、灌溉页或自动化页。
- 植物卡片直接遍历 `store.plants`，健康度、数量、缺水告警来自植物模块与 `store.env.soilMoisture`；新增、删除、编辑后随快照刷新。
- 传感器节点与参数面板读取 `store.env` 与 `sensorFault`，报警状态取自未处理事件。
- 水箱/营养液罐读取 `store.resources`，灌溉泵运行或灌溉会话进行中时管道高亮。
- 页面退出时 `@StorageLink` 自动解除绑定；没有自定义订阅、定时器或需要手动释放的原生资源。

## 4. 启动流程

```text
EntryAbility.onWindowStageCreate
  └─ loadContent('pages/Index')
       └─ AppBootstrap.init(context)
            ├─ DatabaseHelper.init：打开 smart_greenhouse.db，建 8 张表
            ├─ SchemaMigrationService.migrate：读取数据库版本；低于当前版本时先备份再迁移
            ├─ SettingsService.load：读取 Preferences，返回 initialized
            ├─ initialized == false
            │    ├─ SeedData.seed：写入 6 植物 / 8 设备 / 12 规则
            │    └─ markInitialized + save
            ├─ reloadFromDatabase：加载实体与历史，恢复活动告警，复位传感器状态
            ├─ store.ready = true；AppStorage('ghReady') = true；bump
            └─ SimulationEngine.start
```

失败时写入 `AppStorage('ghError')`，首页展示错误界面，不进入白屏。`initializing` 标志防止并发重复初始化。首页另以 `@StorageLink('ghReady')` 监听就绪状态，初始化完成前显示加载视图。

生命周期：

- `onForeground`：`SimulationEngine.resume()`；未就绪时 `start` 内部直接返回，初始化完成后会再次启动。
- `onBackground` / `onWindowStageDestroy` / `onDestroy`：暂停引擎并 `PersistenceService.persistNow()`。

## 5. 仿真引擎

`SimulationEngine` 单例，`setInterval` 周期 2000 ms，`speed ∈ {1,5,30,120}`。每 tick：

```text
simTimeMs += speed × 60 分钟；tickCount++
EnvironmentService.update()           // 环境演化
DeviceService.update(minutes)         // 设备运行、能耗、健康损耗、故障
if (自动模式 && 自动化总开关) AutomationService.evaluate()
IrrigationService.update(minutes)     // 灌溉/营养液/资源告警
PlantService.updateGrowth(minutes)    // 健康度、进度、阶段、快照
EnvironmentService.checkAnomalies()   // 环境/植物胁迫告警
sampleHistory()                       // 每 5 tick 环境采样、每 30 tick 生长快照
每 15 tick PersistenceService.persistNow()
store.bump()
```

异常被 `try/catch` 捕获并记录，单个 tick 异常不会终止定时器。

## 6. 环境模型

- 温度向「目标温度 + 昼夜偏移」缓慢靠拢，叠加随机噪声；风扇降温除湿，空调回拉到 24℃，加湿器增湿。
- 光照按仿真时间 6:00~18:00 生成日照正弦曲线，补光灯提供固定光照，夜间为 0。
- CO₂ 受光合作用消耗、CO₂ 发生器补充与目标值回归影响。
- 土壤湿度每 tick 因植物蒸腾下降；灌溉提升。
- 营养液温度受循环泵影响；pH 在营养液供给器开启时向 6.2 回归。
- 所有指标被限制在物理合理区间，避免数值发散。

异常检测按固定安全阈值生成事件：高温 > 35℃、低温 < 12℃、湿度 > 92% 或 < 25%、CO₂ > 1600 或 < 350 ppm、土壤湿度 < 20%、植物环境评分 < 70。事件按 `eventKey` 去重，条件恢复后自动标记已处理。

## 7. 自动化算法

```text
if mode != AUTO or !automationEnabled: return
rules = enabled rules sorted by priority asc
handledDevices = {}
for rule in rules:
    if rule.deviceId in handledDevices: continue       // 同设备只执行一条
    if sensorFault(rule.metric): continue              // 传感器故障跳过
    device = findDevice(rule.deviceId); if null: continue
    if device.type == 灌溉水泵 && 灌溉会话进行中: continue // 不打断手动/自动灌溉
    if !compare(metricValue(env, rule.metric), rule.operator, rule.threshold): continue
    if !cooldownElapsed(lastTriggeredAt, simTimeMs, cooldownMinutes): continue
    if manualOverrideActive(device.id): continue       // 手动操作后 120 仿真分钟
    if device.fault:
        raise '自动化受阻' 告警; continue
    if device.isOn == desiredOn: continue
    DeviceService.setOn(device.id, desiredOn, 'automation')
    rule.lastTriggeredAt = simTimeMs; rule.triggerCount++
    handledDevices.add(device.id)
    EventService.note('规则触发：...', INFO, detail)
    持久化规则
```

要点：

- 优先级数字越小越优先。
- 规则触发后若设备已经是目标状态，不重复计数。
- 冷却时间按仿真时间计算，倍速越高冷却推进越快。
- 手动操作保护期为 120 仿真分钟；手动操作也会写入操作日志。
- 灌溉会话（`irrigationRunning` 或倒计时未结束）期间，自动化不会操作灌溉水泵，避免默认的「土壤湿润停灌溉」规则打断手动灌溉。

## 8. 植物健康与生长

健康度：

- 六项指标（空气温度、空气湿度、光照、CO₂、土壤湿度、土壤温度）分别计算区间偏离惩罚；最大惩罚分别为 24、14、18、10、20、8。
- 光照只在仿真时间 6:00~20:00 参与惩罚。
- 总分 = `100 - 总惩罚`，限制在 0~100；≥ 70 视为适宜。
- 展示层给出具体问题清单（哪项指标超出哪个区间）。

生长：

```text
dayFraction = minutes / 1440
healthFactor = 0.15 + 0.85 × health / 100
lightFactor = light < 3000 ? 0.3 : 1.0
增量 = dayFraction / totalDays × 100 × healthFactor × lightFactor
```

健康度以 6% 的比例向当前环境评分靠拢（平滑变化）。进度达到阶段边界时记录 INFO 事件并写入生长快照。预计成熟时间按剩余进度、品种周期与当前健康度估算。

## 9. 灌溉与资源

- 手动启动校验：水泵故障优先提示；水量 < 5 L 拒绝。
- 运行中每 tick 按植物数量消耗水（`0.15 × 植物数`），提升土壤湿度，更新所有植物浇水时间。
- 定时灌溉按 2 秒周期递减剩余秒数；归零自动停泵。
- 手动模式达到目标土壤湿度自动停泵。
- 自动灌溉有 120 仿真分钟冷却，防止频繁启停。
- 停止后若实际用水 > 0，写入灌溉记录。
- 水量 < 20 L / 营养液 < 3 L 触发低量告警；耗尽触发危险告警；补充后自动解除。

## 10. 持久化设计

### 10.1 数据库表

| 表 | 关键字段 | 用途 |
| --- | --- | --- |
| `plants` | id, name, species_key, stage, progress, health, 六类 needs, last_*_at | 植物档案 |
| `devices` | id, type, is_on, state, power, health, fault, run_minutes, energy_kwh | 设备状态 |
| `automation_rules` | id, metric, operator, threshold, device_id, action, priority, cooldown_minutes, trigger_count | 自动化规则 |
| `irrigation_records` | id, started_at, duration_sec, water_used, mode | 灌溉历史 |
| `growth_records` | id, plant_id, stage, health, progress, 环境快照, created_at | 生长历史 |
| `environment_history` | id, temperature, humidity, light, co2, soil_moisture, soil_temp, created_at | 环境采样 |
| `system_events` | id, event_key, level, description, handled, resolved_at | 系统事件 |
| `operation_logs` | id, category, description, created_at | 操作日志 |

数据库版本：`SchemaMigrationService.CURRENT_VERSION = 1`。`DatabaseHelper` 使用 `CREATE TABLE IF NOT EXISTS` 建表；`AppBootstrap` 在建表后读取 `RdbStore.version`，低于当前版本时先 `backup('smart_greenhouse_v1_backup.db')`，再按版本追加迁移并写回版本号。阶段 2 仅建立基座，未改变 v1 表结构；后续阶段新增表或字段时在 `migrate` 内按版本追加。数据库名固定为 `smart_greenhouse.db`，安全级别 S1。

### 10.2 Preferences 键

`greenhouse_settings` 中保存：`initialized`、`greenhouseName`、`mode`、`automationEnabled`、`speed`、`notificationsEnabled`、`waterLiters`、`nutrientLiters`、`irrigationDuration`、`irrigationTarget`、`autoIrrigation`、`autoIrrigationThreshold`、`targetTemperature`、`targetHumidity`、`targetCo2`、`targetSoil`。

### 10.3 写入时机

- 实体增删改：对应 Repository 立即异步写入。
- 规则触发：立即写规则。
- 环境/生长/灌溉/事件/日志：发生时异步插入。
- 周期保存：每 15 tick 批量保存植物、设备、规则与设置。
- 生命周期：切后台、窗口销毁、Ability 销毁时立即保存。
- 应用重启：`reloadFromDatabase` 恢复实体与历史，`SettingsService.load` 恢复设置与资源余量。

## 11. 统计模块

`StatisticsService.loadSeries(rangeMs)` 按 `created_at` 过滤 `environment_history`，`summarize` 计算样本数、平均温度、温度极值、平均湿度、平均光照、平均 CO₂、平均土壤湿度。`RecordRepository.countEventsSince` 只统计 `level <> 'info'` 的异常事件。趋势图由 `LineChart` 使用 Canvas 绘制，数据来自真实查询结果。

## 12. 错误处理与日志

- 数据库未初始化时抛错由 `AppBootstrap` 捕获并展示。
- 所有异步写入均 `.catch` 并 `console.error`，不产生未处理 Promise。
- 仿真 tick 包裹 `try/catch`。
- 设备故障、资源不足、传感器故障、规则受阻均有事件与 UI 提示。
- `hilog` 记录 Ability 生命周期关键节点。

## 13. 设计取舍

1. **单例 Store + 版本号**：ArkUI V1 跨页面状态共享成本低，避免引入复杂状态框架；适合课程规模。
2. **单一引擎**：保证各页面看到同一时刻的数据，避免多定时器漂移。
3. **仿真时间与真实时间分离**：环境历史 `created_at` 使用真实时间供统计筛选；规则冷却使用仿真时间以体现倍速。
4. **快照式 UI 刷新**：`ghSnapshot` 每次 bump 生成浅拷贝视图，配合版本化 `ForEach` 键触发 ArkUI V1 的可靠重渲染；比逐页监听多字段更简单，也避免页面定时器。
5. **版本化建表 + 迁移基座**：v1 表结构通过 `CREATE TABLE IF NOT EXISTS` 保持兼容；第二版加入 `SchemaMigrationService`，升级前备份、按版本追加迁移，避免删除或重命名既有字段。
6. **Canvas 自绘图表**：减少第三方依赖，满足离线与轻量要求。
7. **数字孪生采用二维剖面而非 3D**：用原生布局即可稳定映射设备、植物与环境状态，避免引入 3D 引擎、额外渲染资源与页面生命周期风险；后续如需 3D 可在不改变数据层的前提下替换表现层。
