# 变更日志

本项目遵循「一个版本一组变更」的记录方式。日期格式：YYYY-MM-DD。

## [1.0.0] - 2026-12-05

首个完整版本。完成 HarmonyOS 原生应用「智能温室实验室」的架构、9 大功能模块、持久化、仿真引擎、文档与真实构建。

### 新增

#### 工程与架构

- 创建 HarmonyOS NEXT / ArkTS 工程，bundleName `com.smartgreenhouse.lab`，版本 1.0.0，SDK 5.0.5（API 17）。
- 建立表现层、业务层、仓库层、存储层四层结构。
- 添加应用图标、启动图标、主题、字符串资源与 10 个路由页面配置。
- 实现 `EntryAbility` 生命周期：启动初始化、前后台暂停/恢复、退出持久化。
- 实现 `AppBootstrap`：数据库初始化、首次播种、状态加载、错误兜底、数据重置。

#### 数据与持久化

- 使用 RelationalStore 创建 `smart_greenhouse.db`，包含 8 张表：
  `plants`、`devices`、`automation_rules`、`irrigation_records`、`growth_records`、`environment_history`、`system_events`、`operation_logs`。
- 使用 Preferences `greenhouse_settings` 保存温室名称、运行模式、自动化/通知开关、仿真速度、环境目标、灌溉配置、水量与营养液余量等 16 项设置。
- 实现植物、设备、规则、记录四类仓库与行映射工具。
- 首次启动播种 6 种植物、8 台设备、12 条自动化规则。
- 实现每 15 tick 周期保存，以及切后台、窗口销毁、Ability 销毁时立即保存。
- 实现「重置全部数据」：清空 8 张表与 Preferences，恢复示例数据。

#### 仿真与业务

- 实现全局唯一 `SimulationEngine`（2 秒 tick，1×/5×/30×/120× 倍速）。
- 实现昼夜光照、温度、湿度、CO₂、土壤湿度、土壤温度、营养液温度、pH 的环境演化与边界限制。
- 实现 8 类环境/植物异常检测、事件去重与恢复。
- 实现 8 台设备的开关、功率、能耗、运行时长、健康损耗、故障模拟与检修。
- 实现自动化规则：阈值比较、优先级排序、同设备冲突处理、冷却时间、传感器故障跳过、设备故障告警、手动操作 120 仿真分钟保护期。
- 实现手动/定时/自动灌溉、水量与营养液消耗、低量与耗尽告警、灌溉记录。
- 实现 6 种植物独立环境阈值、健康度评分、生长推进、阶段变化事件、养护操作、预计成熟时间。
- 实现基于数据库的环境趋势查询、统计摘要、异常事件计数。
- 实现 17 项应用内逻辑自检。

#### 页面与交互

- 总览：温室状态、环境指标、设备/植物/规则摘要、活动事件、快捷入口。
- 环境监测：7 类指标、趋势曲线、传感器故障模拟与恢复。
- 植物管理：列表、详情、新增、编辑、删除、浇水/施肥/修剪。
- 设备控制：列表、详情、手动开关、功率调整、故障模拟、检修。
- 自动化：规则列表、新建/编辑、启用/停用、删除。
- 灌溉与营养：资源展示、手动/定时/自动灌溉、补水/补营养液、记录。
- 生长实验室：倍速、实验模式环境目标、植物观察、生长预测、双植物对比、历史快照。
- 数据统计：4 种时间范围、5 条指标曲线、统计摘要、植物对比、能耗排行、事件/灌溉/实验记录。
- 系统设置：温室名称、运行模式、自动化/通知开关、仿真速度、默认环境参数、逻辑自检、数据重置、关于。
- 通用组件：页面头部、卡片、状态标签、指标块、动作块、空状态、加载视图、信息行、Canvas 折线图。

#### 文档

- 新增 `README.md`、`REQUIREMENTS.md`、`ARCHITECTURE.md`、`TEST_PLAN.md`、`PROJECT_PROGRESS.md`、`CHANGELOG.md`。
- 记录构建环境、命令、产物哈希、已验证项与未验证项。

### 修复

构建阶段修复以下 ArkTS 编译问题：

- `FontWeight.Light` 在当前 SDK 不存在，改为 `FontWeight.Normal`。
- `DashboardPage` 的 `eventLevelLabel` 从错误模块导入，改为从 `models/Models` 导入。
- `StatusTag` 的颜色参数要求 `string`，将 `Color.White` 改为 `'#FFFFFF'`。
- `Index` 的 `tabIndex` 与组件基类成员冲突，重命名为 `currentTab`。
- `RuleEditPage` 的 `enabled` 与组件基类成员冲突，重命名为 `ruleEnabled`。
- ArkTS 不允许 `throw` 任意类型，移除 `AppBootstrap` catch 中的 `throw error`，改为错误界面兜底。
- hvigor 拒绝中文项目路径，改为在 ASCII 路径副本中构建。

运行时验收阶段修复以下问题：

- 启动后停留在加载页：`ready` 改为同时写入 `AppStorage('ghReady')`，首页通过 `@StorageLink` 监听。
- 页面数据停留在初值：新增 `GreenhouseStore.view()` 快照并写入 `ghSnapshot`，页面改用 `@StorageLink('ghSnapshot')`；动态列表键追加 `ghVersion`。
- 统计摘要显示 0：新增 `StatCell` 组件，用 `@Prop` 传递数值，替代不响应的 `@Builder` 参数。
- 设备总功率显示 0 W：新增 `GreenhouseStore.runningPower()`，页面基于快照计算。
- 手动灌溉被「土壤湿润停灌溉」规则提前关闭：自动化执行时跳过灌溉中的水泵。
- 传感器故障开关状态显示滞后：`sensorRow` 内部通过 `sensorFaultValue(key)` 实时读取。

### 构建

- 2026-12-05 干净构建：`BUILD SUCCESSFUL in 16 s 755 ms`。
- 产出 `entry-default-unsigned.hap`，1,802,221 字节，SHA-256 `86180fc200a6ac0dd702e0be0da718968fd9de7c8c060e1c39194f48657c83b0`。
- 唯一告警：`No signingConfig found for product default`。
- 产物归档至 `build-output/entry-default-unsigned.hap`。

### 运行时验收

- 未签名 HAP 通过 `hdc install` 安装到 HarmonyOS 模拟器（API 17，`127.0.0.1:5555`）。
- 启动、建库播种、5 个 Tab、环境/植物/设备实时刷新、传感器故障模拟、手动风扇控制、统计摘要与曲线、手动灌溉记录、生长实验室 120×、设置持久化、数据重置均完成实测。
- 应用内逻辑自检 17 / 17 项通过。

### 已知问题

- 未配置签名，HAP 不能直接安装真机。
- 真机与部分 P0/P1 边界用例尚未执行；120× 长时间稳定性未验证。
- 项目位于中文路径时无法命令行构建，需要复制到 ASCII 路径。
- 数据库暂无版本迁移机制。
- 作者姓名、学号、GitHub 仓库链接待作者补充；按要求尚未上传 GitHub（后续已于 2026-12-05 上传并补充作者信息，见 [未发布] 仓库发布）。

## [未发布]

### 第二版升级 · 阶段 1（2026-12-05）

- 完成第一版工程结构、页面功能、数据层、仓库层、业务服务与统一仿真引擎检查。
- 对照第二版需求梳理 7 个升级模块的已实现/未实现/待优化项、涉及文件、兼容性风险与推荐实施顺序。
- 完成基线干净构建：`BUILD SUCCESSFUL in 16 s 233 ms`，0 error；唯一告警为未配置签名。
- 未修改业务代码，未新增或删除源文件；仅更新 `PROJECT_PROGRESS.md` 与 `CHANGELOG.md`。
- 阶段 1 结束，等待用户确认后再进入阶段 2。

### 第二版升级 · 阶段 2（2026-12-05）

整体 UI 与首页视觉升级。未新增页面、未删除既有模块、未提前实现后续阶段功能。

#### 新增

- `services/DashboardService.ets`：首页汇总服务。按植物健康 45%、环境适宜度 30%、设备健康 15%、资源保障 10% 计算综合评分；输出四项明细、等级与建议、未处理告警 Top 3、自动化运行状态。
- `components/DashboardWidgets.ets`：`ScoreRing`、`DashboardStat`、`ResourceMeter`、`DeviceStatusDot`、`AlertBanner` 五个首页组件。
- `services/SchemaMigrationService.ets`：数据库版本基座。首次迁移前备份为 `smart_greenhouse_v1_backup.db`，设置版本 1；本阶段不改变 v1 表结构。

#### 改进

- 首页重构为渐变主卡、综合评分环、四项评分卡、环境指标卡、水肥与电力、植物健康、自动化状态、实时异常与快捷入口。
- 首页统一使用单个 `@State DashboardSummary`，在 `ghSnapshot` 变化时刷新，保证同帧数值一致。
- `AppCard` 圆角提升至 20，增加柔和描边与阴影；全局既有页面同步获得新卡片样式。
- `Theme` 增加 `primaryDeep`、`primaryGlow`、`surface`、`surfaceAlt`、`borderSoft`。
- `AppBootstrap` 在数据库初始化后调用迁移服务。
- 首页新增进入自动化页的「管理」入口，其余快捷入口沿用既有路由。

#### 修复

- `ScoreRing` 的 `size` 与 `CustomComponent.size` 冲突，重命名为 `ringSize`。
- 首页遗漏 `StatCell` 导入，补齐。
- 半透明白色误用 `#FFFFFF22` 等格式，被 ArkUI 按 AARRGGBB 解析为不透明黄色；统一改为 `#22FFFFFF`、`#26FFFFFF`、`#33FFFFFF`、`#1AFFFFFF`、`#24FFFFFF`、`#2EFFFFFF`、`#80FFFFFF`。
- `@Builder` 参数不响应导致设备状态点与「运行设备」数量不一致，改为 `DeviceStatusDot` 组件 + `@Prop`。
- 同一次渲染多次计算汇总导致数值跳动，改为单一状态对象。

#### 构建

- 干净构建：`BUILD SUCCESSFUL in 16 s 839 ms`，0 error，唯一告警为未配置签名。
- 产物：`build-output/entry-default-unsigned-v2-stage2.hap`，1,918,423 字节。
- SHA-256：`782572c77c431b735cefb79c518710fe3c584dc621e116e2352eba03c90b0fb9`。
- v1 产物 `entry-default-unsigned.hap` 保持原样，未覆盖。

#### 验收

- `hdc install -r` 覆盖安装成功，v1 数据保留。
- 首页评分、四项明细、资源百分比、告警数量随真实数据变化：补水 0→200 L 后资源 50%→100%、综合评分 83→85、告警 2→1→0。
- 环境、植物、设备、更多、灌溉页面回归正常，既有数据刷新与功能未受影响。
- 在最终安装包的系统设置页实际运行逻辑自检，17 / 17 项通过；设置页与既有页面样式正常。

#### 说明

- 阶段 2 仅涉及 UI、首页汇总与新迁移基座，不包含数字孪生、规则执行记录、EC/自动施肥、灾害模拟与实验报告。
- 部分详情/编辑页未在最终包逐一点测，留待阶段 9 综合回归。

### 第二版升级 · 阶段 3（2026-12-05）

数字孪生温室模块。在现有工程上新增二维剖面式实时场景，不引入 3D 引擎或第三方依赖。

#### 新增

- `pages/DigitalTwinPage.ets`：数字孪生温室页面。包含玻璃屋顶与墙体、种植架/水培槽、植物滚动区、灌溉管道、水箱与营养液罐、风机、补光灯、环境传感器、控制柜、环境异常状态条。
- `components/DigitalTwinWidgets.ets`：`TwinDeviceBadge`、`PlantSceneTile`、`TankGauge`、`TwinDeviceListRow`、`TwinMetricCell`。
- 场景设备节点读取现有 8 台设备状态；植物读取 `store.plants`；环境读取 `store.env`；资源读取 Preferences 恢复的水量与营养液。
- 点击植物进入植物详情；风机/补光灯进入设备详情；灌溉泵/水箱进入灌溉页；传感器展开环境参数面板；控制柜进入自动化页；设备状态列表支持逐行跳转。

#### 改进

- `main_pages.json` 注册 `pages/DigitalTwinPage`。
- `MorePage` 功能模块新增「数字孪生温室」入口。
- `DashboardPage` 快捷入口新增「数字孪生温室」，保留原有生长实验室与数据统计。
- 传感器参数面板展开后自动滚动到可视区域，并提供「收起参数」。
- 植物卡片在缺水告警时同时显示警示与健康值。

#### 修复

- 8 位白色误用 `#FFFFFFB8` / `#FFFFFFCC` 导致卡片淡黄，统一改为 `#B8FFFFFF` / `#CCFFFFFF`。
- 场景高度由 520 调整为 470，减少种植架下方空白。
- 首页快捷入口调整时误覆盖生长实验室入口，已恢复并新增独立数字孪生行。

#### 构建

- 首轮构建：`BUILD SUCCESSFUL in 15 s 709 ms`。
- 交互完善后重建：`BUILD SUCCESSFUL in 12 s 646 ms`。
- 产物：`build-output/entry-default-unsigned-v2-stage3.hap`，2,222,328 字节。
- SHA-256：`81f7fd7af357f8183ebf5e48b6b816e47151ad833edaec1e5e4b8a6e24c6b7c1`。
- 源码规模：49 个 `.ets` 文件，11,089 行。
- v1 与阶段 2 产物保留，未覆盖。

#### 验收

- 风机开启/关闭、补光灯开启/待机、灌溉泵运行均与场景同步；灌溉时管道变蓝并显示水流。
- 模拟风机故障后场景显示「故障」红色状态，检修后恢复待机。
- 新增植物后场景由 6 种/140 株变为 7 种/141 株，删除后恢复。
- 植物施肥后场景健康值与告警状态更新。
- 环境异常时页头与场景显示异常提示；传感器面板可查看 6 项环境参数。
- 植物、风机、补光灯、水泵、传感器、控制柜点击跳转均通过。
- 多次退出/进入数字孪生页无重复定时器、无重复订阅、无崩溃。
- 既有植物、设备、灌溉、自动化与首页页面回归正常。

#### 说明

- 数字孪生为二维剖面场景，不是三维模型；按阶段要求优先保证稳定与数据联动。
- 阶段 4 自动化规则引擎升级及后续阶段按用户要求未实施。

### 仓库发布（2026-12-05）

- 代码与文档已推送至 GitHub：https://github.com/zcr119/zcr-flower ，默认分支 `main`。
- 初始提交 `981d0e2`，包含 v1 与第二版阶段 1~3，共 72 个受版本控制文件；后续文档状态更新单独提交。
- 通过 GitHub API 核对：远端提交作者为 `zcr119`，仓库默认分支为 `main`，文件树未截断。
- `.gitignore` 排除 `*.hap`，HAP 构建产物仅保留在本地 `build-output/`，未上传仓库。
- 作者信息已补充：张晨蕊，学号 202403136。

### 课程交付补充（2026-12-05）

#### 新增

- `docs/screenshots/`：10 张模拟器实际运行截图，覆盖总览、环境、植物、设备、数字孪生、自动化、灌溉、统计、设置与关于。
- `docs/demo/demo.mp4`：约 2 分钟实际运行录屏（354 帧，720×1554），由模拟器逐帧采集并合成。
- `README.md` 新增「运行截图与演示录屏」章节，并补充重启持久化验证记录。

#### 改进

- `REQUIREMENTS.md` 升级为《软件需求说明书》，补充整体架构、模块接口、数据结构、存储方式与成员分工。
- `AppScope/app.json5`、`entry/oh-package.json5` 与系统设置「关于应用」补回作者信息（张晨蕊 / 202403136），与截图一致。

#### 构建

- 纯英文路径干净重建：`BUILD SUCCESSFUL in 16 s 197 ms`，0 error。
- 产物：`build-output/entry-default-unsigned-v2-stage3-author.hap`，2,223,318 字节。
- SHA-256：`9f3b14cae740cc17ca3f684ad9dc70214107742b7cd6b894d02c4234c2fb554b`。
- 已通过 `hdc install -r` 安装到模拟器并启动验证。

#### 说明

- 截图与录屏均来自实际运行的 HarmonyOS 模拟器（API 17），未使用静态假数据。
- 本项目为单人小组，全部代码、文档与提交均由张晨蕊使用本人账号 `zcr119` 完成。

计划在后续阶段补充：

- 真机签名、安装与运行验证。
- 自动化规则、植物增删改、自动灌溉、故障检修等剩余用例结果。
- 水肥一体化、灾害模拟与实验报告功能（阶段 4 及后续按用户要求未实施）。
