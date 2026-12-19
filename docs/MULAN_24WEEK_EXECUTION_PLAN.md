# 木兰低空平台（ContiNew Admin v4.2.0）24 周同步开发总计划

> **目标**：严格对齐 `backend-lab` 的 **S01–S24（24 个学习周）**，把 [`MULAN_API_DESIGN.md`](./MULAN_API_DESIGN.md) 中 **100% 的接口、跨模块 API、后台消费管线、定时调度、性能调优与全栈联调** 拆解到每周落地。**当你走完第 24 周学习计划时，整个木兰后端项目也同步达到生产级收官。**
>
> **配套手册**：按单课查知识点与 ContiNew 参考源码见 [`MULAN_LAB_LEARNING_MAP.md`](./MULAN_LAB_LEARNING_MAP.md) · 接口与字段细则见 [`MULAN_API_DESIGN.md`](./MULAN_API_DESIGN.md)

---

## 0. 三大阶段里程碑（与 `backend-lab` 检查点 100% 同频）

| 阶段 | 学习周 | 木兰项目交付里程碑 | 完成度 |
| :--- | :---: | :--- | :---: |
| **第一阶段：核心主链路成型** | **S01–S07** | 完成跨模块 API、`mulan-airspace` 全量接口、`mulan-task` 核心任务/工单/架次、`mulan-iot` EMQX 鉴权/双向控制/高频遥测削峰全链路。**结果：平台可真实跑通“空域审批 → 工单起飞 → 遥测入库与告警 → 控制指令回执”闭环。** | 0% → 65% |
| **第二阶段：全接口闭环与性能锤炼** | **S08–S11** | 补齐 ZLM 流媒体录像转存、媒体成果、巡检告警与报告、过程回放聚合、弱网补传、大疆 KMZ 航线/OTA/HMS/正射建图、Outbox 本地消息表、Micrometer 监控、慢 SQL 调优与压测。**结果：`MULAN_API_DESIGN.md` 所有业务接口 100% 落地完毕。** | 65% → 90% |
| **第三阶段：工程化、高可用与全栈交付** | **S12–S24** | 补齐 SnailJob 周期调度与自动起飞、按月自动建/清分区、虚拟线程锁与火焰图优化、幂等防重/限流/熔断、自定义二进制协议扩展、集中重连/断线风暴治理、全套单测门禁、前后端全栈联调与部署交付。**结果：项目 100% 收官，可直接作为硬核生产作品与简历项目。** | 90% → 100% |

---

## 1. 第一阶段：核心主链路成型（S01–S07）

### S01（第 1 周）：模块边界解耦与物联基础底座
- **对应课程**：`R1`、`W2-D1`（可见性与原子性）、`W2-D4`（并发容器）、`W2-D5`（ThreadLocal）、`W13-D1`（业务边界）、`R2`
- **本周木兰开发清单**：
  - [ ] **跨模块内部 API 落盘**（`continew-common`：`top.continew.admin.common.api.mulan`）：
    - [ ] 定义 `AirspaceInternalApi`（`submitApproval`、`revokeApprovalByTaskId`、`getLatestApprovalStatusByTaskId`、`batchIngestTelemetry`、`checkPointAirspaceConflict`）
    - [ ] 定义 `TaskSortieInternalApi`（`listActiveCloudSorties`、`getSortieByStreamToken`、`updateSortieMetrics`、`recordStreamPublishEvent`、`archiveMediaAsset`、`recordDjiAlarm`）
    - [ ] 定义 `DjiCloudInternalApi`（`upsertFlightArea`、`deleteFlightArea`、`dispatchWaylineTask`、`startLiveSync`、`stopLiveSync`、`getSignedMediaUrl`）
  - [ ] **`mulan-iot` 并发与多租户底座**：
    - [ ] 搭建 `TelemetryIngestPipeline` 基础骨架：`volatile boolean running` 停机标志 + `LongAdder` 接收/过滤/丢弃指标计数器
    - [ ] 搭建设备 SN → `tenantId / deptId / droneId` 并发缓存索引（`ConcurrentHashMap`）与 `TenantUtils.execute` 匿名回调写库封装工具
  - [ ] **范本复查**：确认 `mulan-asset` 已有 6 个 Controller（`Dock`/`Drone`/`Payload`/`Pilot`/`Route`/`Landmark`）全部单测与 `./mvnw verify` 绿灯。
- **本周交付验证**：`./mvnw verify` 全绿；画出木兰 6 大主键（`tenantId`/`deptId`/`droneSn`/`sortieId`/`sourceSessionId+seqNo`/`commandLogId`）流转图。

### S02（第 2 周）：设备会话表、线程池隔离与架次起点
- **对应课程**：`W2-D6`（设备会话表）、`W3-D1`（有界线程池）、`W3-D2`（拒绝策略）、`W3-D3`（快慢隔离）、`W3-D4`（并行查询与超时）
- **本周木兰开发清单**：
  - [ ] **`mulan-iot` 会话与执行器配置**：
    - [ ] 实现 `DroneSessionRegistry`（`open`/`heartbeat`/`close`/`evictExpired`，带连接代次防旧断线误标离线）
    - [ ] 定义有界遥测队列（容量 10,000 + 满队列自定义丢弃计数策略）
    - [ ] 配置 3 个独立慢任务隔离线程池：`zlmMediaArchiveExecutor`、`djiExternalApiExecutor`、`reportGenerateExecutor`（与默认 `task-pool` 物理隔离）
  - [ ] **`mulan-task` `OrderSortieController`（`/mulan/task/sortie`）基础交付**：
    - [ ] `[标准 CRUD]` `PAGE / LIST / GET`（`mulan:task:sortie:*`）
    - [ ] `POST /rc/prepare`（手飞架次准备，生成唯一 `streamToken` 与 ZLM 推流地址）
    - [ ] 落盘 `TaskSortieInternalApi` 实现骨架（`getSortieByStreamToken`、`listActiveCloudSorties`）
- **本周交付验证**：并发单元测试验证旧连接迟到关闭不会覆盖新连接；手飞 `/rc/prepare` 可稳定生成唯一 `streamToken`。

### S03（第 3 周）：空域围栏空间服务与分区遥测查询
- **对应课程**：`W3-D5`（并发限制与停机）、`R3`（本地环境联调）、`W4-D4`（Arthas 诊断）、`W3-D6`（设备详情聚合）、`W5-D1`（联合索引）
- **本周木兰开发清单**：
  - [ ] **本地基础设施就绪**：用 `docker-compose-postgis.yml` 跑起 PostgreSQL 16 + PostGIS + Redis，启动 `ContiNewAdminApplication` 跑通 Liquibase 全量建表。
  - [ ] **`mulan-airspace` `AirspaceZoneController`（`/mulan/airspace/zone`）**：
    - [ ] `[标准 CRUD]` `PAGE / LIST / GET / CREATE / UPDATE / BATCH_DELETE`（校验 `zoneCode` 唯一、`lowerAltM <= upperAltM`、`effectiveStart < effectiveEnd`，PostGIS 读写 `geom`）
    - [ ] `GET /viewport`（`ST_Intersects(geom, ST_MakeEnvelope(..., 4326))` 走 GIST 索引）
    - [ ] `POST /check-point`（`ST_Covers` + 按 `alt_mode` 区分 `AGL`/`ASL` 比对高度区间）
    - [ ] `POST /check-geometry`（返回与航线/区域相交的生效禁飞/限飞区）
  - [ ] **`mulan-airspace` `FlightTelemetryController`（`/mulan/airspace/telemetry`）**：
    - [ ] `GET /sortie/{sortieId}`（`primaryOnly=true&dedupBySecond=true`）
    - [ ] `GET /order/{orderId}`（`primaryOnly=true&dedupBySecond=true`）
    - [ ] `GET /drone/{droneCode}/recent`（`minutes=30`，上限 180，严格按 `sample_time_ms >= sinceMs` 触发分区裁剪）
  - [ ] **`mulan-iot` 限流与刷盘底座**：为外部 API 接入 `Semaphore` 并发保护；补上遥测管线 `@PreDestroy` 优雅刷盘逻辑。
- **本周交付验证**：用 `EXPLAIN (ANALYZE, BUFFERS)` 验证 `viewport` 走 `idx_mulan_zone_geom`、`telemetry` 触发分区裁剪；用 Arthas `trace` 测出 `check-point` 耗时基线。

### S04（第 4 周）：空域审批/告警状态机、事务联动与 Redis 实时缓存结构
- **对应课程**：`W5-D3`（MVCC 隔离级别）、`W7-D3`（AOP 生命周期）、`W7-D2`（事务回滚）、`W7-D5`（迁移与 TraceId）、`W5-D5`（深分页）、`W6-D1`（Redis 数据结构）
- **本周木兰开发清单**：
  - [ ] **`mulan-airspace` `AirspaceApprovalController`（`/mulan/airspace/approval`）**：
    - [ ] `[标准 CRUD]` `PAGE / LIST / GET / CREATE`（初始 `PENDING`、校验时间与高度、存 `apply_geom`）
    - [ ] `POST /{id}/approve`（条件更新 `PENDING -> APPROVED`）
    - [ ] `POST /{id}/reject`（条件更新 `PENDING -> REJECTED`，必填驳回原因）
    - [ ] `POST /{id}/revoke`（条件更新 `PENDING / APPROVED -> REVOKED`）
    - [ ] `GET /task/{taskId}/status`（起飞前防黑飞强校验）
    - [ ] 完整实现 `AirspaceInternalApi`（`submitApproval`、`revokeApprovalByTaskId`、`getLatestApprovalStatusByTaskId`、`checkPointAirspaceConflict`）
  - [ ] **`mulan-airspace` `AirspaceAlarmController`（`/mulan/airspace/alarm`）**：
    - [ ] `[标准 CRUD]` `PAGE / LIST / GET`
    - [ ] `POST /{id}/handle`（条件更新防重复处置，写 `handledBy`/`handledAt`）
    - [ ] 固化告警链路：事务内先落库拿雪花 ID → `afterCommit` 触发推送事件
  - [ ] **`mulan-airspace` 事务联动补齐**：
    - [ ] `AirspaceZoneController` 增/改/删接入 `TransactionSynchronization.afterCommit` 异步同步大疆（`DJI_BUILTIN` 跳过）
    - [ ] `POST /mulan/airspace/zone/{id}/sync-dji` 手动重推大疆并回写 `fh_area_id / fh_sync_status / fh_sync_time`
  - [ ] **`mulan-iot` AOP 审计与 Redis 数据结构**：
    - [ ] 编写 `@DeviceCommandAudit` AOP 切面，自动将控制指令请求/响应/耗时落库 `mulan_device_command_log`
    - [ ] 封装 Redis 实时存储：300 点遥测环形列表（`RPUSH + LTRIM -300 -1 + EXPIRE`）、设备最新状态快照 KV、指令超时扫描 ZSet
    - [ ] 为遥测/告警表补上基于 `(sample_time_ms, id)` / `(create_time, id)` 的游标深分页查询方法
- **本周交付验证**：并发审批只允许 1 次成功；事务回滚时不会误推大疆/EMQX；`mulan-airspace` 4 个 Controller 接口主体全部完工！

### S05（第 5 周）：任务工单状态机、遥控器凭证与缓存一致性
- **对应课程**：`W6-D2`（穿透与击穿）、`W6-D4`（分布式锁）、`R4`（事务与缓存回归）、`W6-D7`（缓存一致性）
- **本周木兰开发清单**：
  - [ ] **`mulan-task` `TaskController`（`/mulan/task`）全量交付**：
    - [ ] `[标准 CRUD]` `PAGE / LIST / GET / CREATE / UPDATE / BATCH_DELETE`（默认 `DRAFT`、仅 `DRAFT` 可改删、`scene_ext` 按 `sceneType` 策略校验）
    - [ ] `POST /{id}/publish`（`DRAFT -> UNEXECUTED`；`needAirspace=true` 调 `AirspaceInternalApi#submitApproval`）
    - [ ] `POST /{id}/pause` & `POST /{id}/resume`
    - [ ] `POST /{id}/terminate`（置终态、取消未执行实体工单、收口在飞架次、调 `AirspaceInternalApi#revokeApprovalByTaskId`）
    - [ ] `GET /{id}/execution-dates`（日常任务已生成实体工单去重日期倒序）
  - [ ] **`mulan-task` `OrderController`（`/mulan/task/order`）全量交付**：
    - [ ] `[标准 CRUD]` `PAGE / LIST / GET`（支持 `taskId`/`isTemplate`/`status`/`executeDate` 筛选）
    - [ ] `PUT /{id}/dispatch`（仅 `UNEXECUTED` 改派资产与 `customRouteGeoJson`）
    - [ ] `POST /{id}/start`（**Redisson 按 `droneId`/`dockId` 加分布式锁** → 强校验空域 `APPROVED` → 创建 `OrderSortie` → 下发真航线 → 推进父任务 `EXECUTING`）
    - [ ] `POST /{id}/complete` & `POST /{id}/cancel`（含专项/应急全单终态自动推进父任务）
  - [ ] **`mulan-iot` `RcCredentialController`（`/mulan/iot/rc`）主体交付**：
    - [ ] `[标准 CRUD]` `PAGE / GET / CREATE / UPDATE / BATCH_DELETE`（SHA-256 哈希落库，明文仅签发/重置返回一次）
    - [ ] `POST /activate`（`@SaIgnore`，校验 `rcSn + deviceSecret`，返回 EMQX 连接参数与绑定无人机）
    - [ ] 为凭证查询加短 TTL 空值缓存防穿透
  - [ ] **缓存一致性落地**：
    - [ ] 生效禁飞区列表接入 JetCache 二级缓存（`@Cached(cacheType = CacheType.BOTH)` + `afterCommit` 广播失效）
    - [ ] 遥测快照更新改用 Redis Lua 脚本，强制按 `sample_time_ms` / `rev` 单调递增防旧帧覆盖新帧
- **本周交付验证**：跑通“建任务 → 发布自动提空域审批 → 审批通过 → 工单加锁起飞创建架次 → 完工收口”完整业务流；`R4` 回归验证缓存无脏写。

### S06（第 6 周）：EMQX 实时总线、设备鉴权与大疆双向控制（`mulan-iot` 核心攻坚周）
- **对应课程**：`W9-D1`（EMQX 与 MQTT）、`W9-D3`（设备认证与权限）、`W9-D4`（断线重连）、`W9-D5`（设备影子与回执）、`W9-D6`（双向设备控制）
- **本周木兰开发清单**：
  - [ ] **`mulan-iot` `RealtimeController`（`/mulan/iot/realtime`）全量交付**：
    - [ ] `GET /grant`（签发 10 分钟短期 EMQX `web_*` 凭证写 Redis，返回 `wsUrl` 与部门级允许订阅 Topic 列表）
    - [ ] `GET /snapshot`（聚合部门权限内近 30 秒在线无人机快照与 `highWaterRev`）
    - [ ] `GET /gap-fill`（按 `droneCode & fromRev` 从 Redis 300 点环返回增量帧）
  - [ ] **`mulan-iot` `EmqxWebhookController`（`/mulan/iot/emqx`，替换原骨架 `IotGatewayController`）全量交付**：
    - [ ] `POST /authn`（校验服务账号、`web_*` Redis 短期凭证、`rc_*` SHA-256 摘要；异常/未知一律 fail-closed `deny`）
    - [ ] `POST /authz`（Web 禁 `publish` 仅订阅授权部门/工单/个人收件箱；遥控器仅允许自身 `rcSn` 前缀；默认 `deny`）
  - [ ] **`mulan-iot` 后台长连接基础设施**：
    - [ ] 实现 **EMQX 长连接异步发布器**（替代 HTTP `/api/v5/publish`，支撑遥测与告警推送）
    - [ ] 实现 **大疆源头 EMQX 只读订阅 + 通知中心 WS**（Redisson 分布式锁选 Active Leader 单例 + 自动重连后动态按 `mulan_dock` 重订阅）
  - [ ] **`mulan-iot` `DjiCloudController`（`/mulan/iot/dji`）接入与控制核心交付**：
    - [ ] `POST /isv-auth/webhook`（`@SaIgnore`，校验大疆签名，签发 15 分钟短期影子令牌）
    - [ ] `POST /devices/sync`（一键幂等同步大疆机巢/无人机至 `mulan_dock` / `mulan_drone`）
    - [ ] `POST /control/flight`（起飞/悬停/继续/返航/指点/终止 + `@DeviceCommandAudit` 写日志 + 双向回执匹配）
    - [ ] `POST /control/payload`（云台/载荷/PSDK 喊话 + 回执闭环）
    - [ ] `POST /maintain/dock-cmd`（机场运维指令 + 回执闭环）
    - [ ] 落盘 `DjiCloudInternalApi` 实现（`upsertFlightArea`、`deleteFlightArea`、`dispatchWaylineTask`、`startLiveSync`、`stopLiveSync`）
- **本周交付验证**：接通本地 EMQX 5.x，验证 Web 端越权发布被 `deny`、合法遥控器连接放行、错设备/迟到回执被过滤、控制指令终态不可逆。

### S07（第 7 周 · 第一阶段里程碑）：高频遥测削峰全链路闭环
- **对应课程**：`W10-D1`（Kafka 分区）、`W10-D2`（消费可靠性）、`W10-D4`（批量写入与死信）、`W10-D5`（遥测积压）、`W10-D6`（遥测全链路）
- **本周木兰开发清单**：
  - [ ] **`mulan-airspace` 幂等微批落库**：
    - [ ] 完整实现 `AirspaceInternalApi#batchIngestTelemetry`：`INSERT INTO mulan_flight_telemetry ... ON CONFLICT (data_source, source_session_id, seq_no, sample_time_ms) DO NOTHING`
    - [ ] 批量失败时自动降级逐条写入，隔离毒丸脏数据并落死信记录
  - [ ] **`mulan-iot` 完整遥测异步削峰与双源比对管线**：
    - [ ] 按 `droneCode` 分片有序投递有界消费通道（支持单机分片队列 / 后续平滑切换 Kafka Topic）
    - [ ] 落地 **离地入库门禁** + **1 秒 / 200 条微批刷盘** + `@PreDestroy` 停机排空
    - [ ] 落地 **5 秒滑窗双源插值比对**（带定时过期驱逐，产出 `reconcile_summary_json` 回写架次）
    - [ ] 串通实时围栏碰撞检测：遥测点闯入生效禁飞区 → 落库 `mulan_airspace_alarm` → 推 EMQX `mulan/iot/view/dept/{deptId}/alarm`
    - [ ] 补齐 `TaskSortieInternalApi#updateSortieMetrics`、`recordDjiAlarm`
- **阶段一验收标准（S07 检查点）**：模拟两台无人机按 `A:3, B:3, A:3, A:1` 发送重复/乱序遥测 + 一次禁飞闯入 + 一次控制指令下发与回执，重启进程后对账无漏写、无重复轨迹点、状态快照与指令终态全部准确。

---

## 2. 第二阶段：全接口闭环与性能锤炼（S08–S11）

### S08（第 8 周）：流媒体 ZLM Hook、媒体台账与 Outbox 本地消息表
- **对应课程**：`W13-D2`（容量估算）、`R5`/`R6`/`R7`（故障补偿演练）、`W12-D3`（本地消息表）、`W5-D4`（行锁与死锁）
- **本周木兰开发清单**：
  - [ ] **`mulan-iot` `ZlmWebhookController`（`/mulan/iot/zlm/hooks`）全量交付**：
    - [ ] `POST /on-publish`（强校验 `X-ZLM-Hook-Secret`；`dock_*` 旁路流放行不录像；手飞校验 `streamToken` 返回整型 `code=0` 与 300s 切片录像配置）
    - [ ] `POST /on-stream-changed`（按工单顶层单位配置按需调洪瑞 AI `add_stream`/`remove_stream`，断流通过 `TaskSortieInternalApi#recordStreamPublishEvent` 回写 `publishEndTime`）
    - [ ] `POST /on-record-mp4`（投入 `zlmMediaArchiveExecutor` 异步流式转存 S3/MinIO、调 `TaskSortieInternalApi#archiveMediaAsset` 幂等写入 `mulan_media_asset` 并清理本地盘）
  - [ ] **`mulan-task` `MediaAssetController`（`/mulan/task/media`）全量交付**：
    - [ ] `[标准 CRUD]` `PAGE / LIST / GET / BATCH_DELETE`
    - [ ] `GET /{id}/preview-url`（本地 MinIO 走 S3 预签名；大疆云端文件调 `DjiCloudInternalApi#getSignedMediaUrl` 换 15 分钟签名 URL）
  - [ ] **高可靠补偿与防死锁加固**：
    - [ ] Liquibase 新增 `mulan_outbox_event` 本地消息表，接入“空域同步大疆 / ZLM 录像转存失败 / 告警推 EMQX 失败”的异步扫描重试补偿
    - [ ] 审查并加固 `TaskController#terminate` 与 `OrderController#dispatch`，按 `id ASC` 固定顺序更新行锁防 PG 死锁
    - [ ] 产出《木兰低空平台容量估算表》（遥测月分区体积 / Redis 内存 / Hikari 连接池配额）

### S09（第 9 周）：巡检告警、巡检报告、过程回放聚合与全链路监控
- **对应课程**：`W4-D2`（内存异常辨别）、`W4-D7`（堆内存泄漏）、`W7-D7`（监控与日志）、`W3-D7`（线程池监控）
- **本周木兰开发清单**：
  - [ ] **`mulan-task` `InspectionAlarmController`（`/mulan/task/alarm`）全量交付**：
    - [ ] `[标准 CRUD]` `PAGE / LIST / GET / CREATE`（人工录入先落库再推 EMQX）
    - [ ] `POST /{id}/handle`（写 `handled=true / handledBy / handledAt / handleNote`）
    - [ ] `GET /stats`（按时间/部门/类别统计告警总量、处置率与趋势）
  - [ ] **`mulan-task` `TaskReportController`（`/mulan/task/report`）全量交付**：
    - [ ] `[标准 CRUD]` `PAGE / GET / BATCH_DELETE`
    - [ ] `POST /generate`（使用 `reportGenerateExecutor` 按 `TASK/ORDER/WEEKLY/MONTHLY/CUSTOM` 汇总生成报告、上传 S3 并落库）
  - [ ] **`mulan-task` `OrderSortieController` 过程回放交付**：
    - [ ] `GET /{id}/replay`（使用并行查询编排 + 超时降级，聚合权威指标 + 轨迹 + 关联告警 + 媒体列表 + 双源误差摘要）
  - [ ] **可观测性与内存审计**：
    - [ ] 接入 Micrometer 指标：在线无人机数、遥测吞吐/丢弃数、指令回执延迟、全部隔离线程池活跃度与队列深度、EMQX `HealthIndicator`
    - [ ] 堆内存专项审计：压测验证 5 秒滑窗 Map、会话表过期驱逐无内存泄漏，所有密钥/Secret 日志脱敏不打印明文

### S10（第 10 周）：弱网补传、大疆航线/OTA/建图全能力与性能调优
- **对应课程**：`W3-D7-下`（线程池监控）、`W10-D7`（可靠性与性能报告）、`W5-D6`（慢 SQL）、`W14-D2`（弱网控制设计）
- **本周木兰开发清单**：
  - [ ] **`mulan-iot` `RcCredentialController` 收尾**：
    - [ ] `POST /telemetry/batch`（`@SaIgnore`，校验遥控器密钥，弱网离线遥测批量幂等补传且不覆盖更新的实时快照）
  - [ ] **`mulan-iot` `DjiCloudController` 全部剩余端点交付**：
    - [ ] `POST /waylines/upload-geojson`（GeoJSON 转 DJI WPML 1.0.2 KMZ 上传换取 `fhWaylineId`）
    - [ ] `GET /maintain/hms/{deviceSn}`（HMS 历史故障查询）
    - [ ] `GET /maintain/firmware/{deviceSn}` & `POST /maintain/firmware/upgrade`（固件查询与 OTA 升级，**强校验无在飞架次**）
    - [ ] `POST /maintain/logs/upload` & `GET /maintain/logs/{deviceSn}`（诊断日志上传触发与下载）
    - [ ] `POST /mapping/create` & `GET /mapping/{taskId}`（云端二维正射建图触发与进度查询）
  - [ ] **基准压测与慢 SQL 调优**：
    - [ ] 灌入百万级 `mulan_flight_telemetry` 与十万级 `mulan_airspace_alarm` 数据，用 `EXPLAIN (ANALYZE, BUFFERS)` 调优 `viewport`、`recent`、`alarm/stats` 并补足缺失索引
    - [ ] 产出《木兰遥测微批 + Redis Pipeline 压测对比报告》（P50/P95/P99 与错误率）
- **里程碑达成**：至此，[`MULAN_API_DESIGN.md`](./MULAN_API_DESIGN.md) 中的 **全部 15 个新增 Controller、全部 REST 接口、3 个跨模块 API 与 3 大后台管线** 已 100% 写完！

### S11（第 11 周 · 第二阶段里程碑）：空库闭卷重建、盲排障与阶段复盘
- **对应课程**：`R8`、`R9`、`R10`、`R11`、`R12`、`R13`
- **本周木兰验收清单**：
  - [ ] 用全新空库 `mulan_cloud_verify` 完整跑通 Liquibase → 建资产 → 空域审批 → 激活遥控器 → 手飞准备 → ZLM 推流录像 → 遥测上报与围栏告警 → 指令下发回执 → 过程回放与报告生成。
  - [ ] 完成 1 次盲注入慢接口排障演练与 1 次木兰架构 15 分钟白板答辩。

---

## 3. 第三阶段：工程化、高可用与全栈交付（S12–S24）

> 业务接口在 S10 已全部跑通；第 12–24 周结合 `backend-lab` 进阶课题，把木兰后端从“能跑通”打磨到 **“自动化运维、抗风暴高可用、单测全绿、可独立生产部署、能扛住高级面试深挖”**。

### S12–S13（第 12–13 周）：虚拟线程锁、GC 调优与火焰图
- **对应课程**：`R14`、`W2-D2`、`W2-D3`、`W2-D7`、`W4-D1`、`W4-D3`、`W4-D5`、`W4-D6`、`R15`
- **本周木兰打磨清单**：
  - [ ] 将 `mulan-iot` 虚拟线程热路径中的 `synchronized` 临界区审计并替换为 `ReentrantLock`（避免载体线程 Pinning）
  - [ ] 用 JOL + `-Xlog:gc*` 观测遥测高频反序列化对象分配，对比 G1GC 与 JDK 25 Generational ZGC 停顿表现
  - [ ] 用火焰图定位 `AirspaceZoneServiceImpl#check-point` CPU 热点，将生效禁飞区 GeoJSON 预解析为 JTS `PreparedGeometry` 缓存，大幅压低空间判断 CPU 占用

### S14（第 14 周）：分区自动运维与 Redis Pipeline 终版优化
- **对应课程**：`W5-D2`（索引失效）、`W5-D7`（分区与归档）、`W6-D3`（Pipeline 与 BigKey）、`W6-D5`（Redis 恢复）、`R16`
- **本周木兰打磨清单**：
  - [ ] **`mulan-airspace` 分区自动运维任务**：定时提前创建未来 2 个月的 `mulan_flight_telemetry_yyyy_MM` 分区，并提供超期冷分区 `DETACH` 归档与清理机制
  - [ ] **`mulan-iot` Redis Pipeline 终版**：遥测微批全面使用 Redisson `RBatch` 合并写入快照与 300 点环，审查无 BigKey
  - [ ] 审计 `mulan-airspace`/`mulan-task` 所有 XML/Wrapper 查询无索引失效写法；演练 Redis 重启后的自动降级与自愈

### S15（第 15 周）：SnailJob 定时调度、幂等防重与全套单测契约
- **对应课程**：`W7-D1`（循环依赖）、`W7-D4`（自定义 Starter）、`W6-D6`（重复提交拦截）、`W7-D6`（服务脚手架）
- **本周木兰打磨清单**：
  - [ ] **`mulan-task` SnailJob 两大定时任务交付**（补齐 `MULAN_API_DESIGN.md` 最后 2 项任务！）：
    - [ ] ① 日常周期任务每日克隆实体工单（带 Redis + DB 唯一键双重幂等防重）
    - [ ] ② 固定机巢实体工单到点自动起飞（强校验空域审批与机巢在线）
  - [ ] 落地通用 `@Idempotent` 防重拦截（覆盖任务发布、工单起飞、飞控指令下发）
  - [ ] 为 `mulan-iot` EMQX/DJI/ZLM/AI 客户端补齐 `@ConditionalOnProperty` 条件装配，支持零外设本地启动
  - [ ] 校验 `mulan-modules` 零循环依赖；补齐 `mulan-airspace`、`mulan-task`、`mulan-iot` 全套 JUnit 单元测试并通过 `./mvnw verify` 四道门禁

### S16–S17（第 16–17 周）：硬件二进制扩展、断线风暴治理与共享订阅
- **对应课程**：`W8-D1`~`W8-D7`、`W9-D2`、`R17`、`R18`
- **本周木兰打磨清单**：
  - [ ] 审计 `mulan-iot` 外部 HTTP 客户端全部复用连接池，杜绝短连接 `TIME_WAIT` 堆积
  - [ ] 落地 **批量断线宽限合并写库**：EMQX 瞬时大批量离线事件经 5s 防抖窗口合并后批量更新 `mulan_drone.online_status` / `mulan_dock.online_status`
  - [ ] 为 `mulan-iot` 设计并预留可选的二进制/TCP 硬件协议解码适配器（`LengthFieldBasedFrameDecoder` + CRC 校验）及 EMQX `$share` 共享订阅多实例切换开关

### S18–S19（第 18–19 周）：重连抗压、Nginx 网关安全与优雅摘流
- **对应课程**：`W9-D7`、`W10-D3`、`W11-D1`~`W11-D6`、`R19`
- **本周木兰打磨清单**：
  - [ ] 压测 500 台遥控器同时重连 `/mulan/iot/emqx/authn`，验证 Redis 凭证缓存抗压能力
  - [ ] 为大疆/ZLM/洪瑞 AI 所有客户端显式配齐 `connectTimeout` / `readTimeout`
  - [ ] 完善 `docker/nginx/` 反向代理配置与 `trusted-proxy-addresses`，将 `/mulan/iot/emqx/*` 与 `/mulan/iot/zlm/hooks/*` 限定内网调用
  - [ ] 配置 `server.shutdown: graceful`，串联 `@PreDestroy` 遥测刷盘，验证 `SIGTERM` 重启零丢数据、全链路 `X-Trace-Id` 透传

### S20–S21（第 20–21 周）：限流熔断、故障注入与生产门禁
- **对应课程**：`W11-D7`、`W12-D1`、`W12-D2`、`W12-D4`、`W12-D5`、`W12-D6`、`W12-D7`、`W13-D3`、`R20`
- **本周木兰打磨清单**：
  - [ ] 复用 ContiNew `@RateLimiter` 为 `/mulan/iot/realtime/grant`、`/mulan/iot/rc/telemetry/batch`、`/mulan/task/report/generate` 加多级限流
  - [ ] 为洪瑞 AI 旁路识别接入熔断器（连续超时自动开路，绝不阻塞 ZLM 推流与录像主链路）；规范非幂等飞控指令禁止自动重试
  - [ ] 深度复盘 ContiNew CosID 雪花配置与 Seata AT vs Outbox 选型文档
  - [ ] 执行 4 类依赖故障注入演练，产出《木兰低空平台生产部署检查单 & 故障排障手册》，核查 `application-prod.yml` 所有密钥无默认值强注入

### S22–S24（第 22–24 周 · 终极收官）：告警防风暴、前后端全栈验收与简历答辩
- **对应课程**：`W13-D4`~`W13-D7`、`R21`、`W14-D1`、`W14-D3`~`W14-D7`、`R22`、`R23`
- **本周木兰收官清单**：
  - [ ] 落地空域/巡检告警防风暴聚合（同一无人机同一围栏 10 秒内合并抑制）
  - [ ] 对接 `mulan-frontend-continew` 完成前后端全栈端到端冒烟验收（大屏实时轨迹 + 审批 + 推流录像 + 指令控制 + 过程回放 + 巡检报告）
  - [ ] 验证 Docker Compose 独立部署与瘦包/胖包启动（`./mvnw package` + `./mvnw verify` 全部门禁零警告通过）
  - [ ] 沉淀《木兰低空平台 V4 架构设计与技术取舍终稿》+ 量化压测证据包 + 简历 STAR 亮点与模拟面试通关

---

## 4. 全项目 100% 完工核对表（与 `MULAN_API_DESIGN.md` 一一对应）

| 模块 | 目标项 | 对应落地周 | 状态 |
| :--- | :--- | :---: | :---: |
| `mulan-asset` | 6 个台账 Controller + PostGIS 空间查询 + 单测 | 已有范本（S01 复查） | [x] |
| `continew-common` | `AirspaceInternalApi` / `TaskSortieInternalApi` / `DjiCloudInternalApi` | S01 | [ ] |
| `mulan-airspace` | `AirspaceZoneController`（CRUD + `viewport` + `check-point` + `check-geometry` + `sync-dji`） | S03–S04 | [ ] |
| `mulan-airspace` | `AirspaceApprovalController`（CRUD + `approve` + `reject` + `revoke` + `task/{taskId}/status`） | S04 | [ ] |
| `mulan-airspace` | `AirspaceAlarmController`（CRUD + `handle` + 先落库推 EMQX） | S04、S07、S23 | [ ] |
| `mulan-airspace` | `FlightTelemetryController`（3 查询接口 + 幂等微批写 + 按月分区自动运维） | S03、S07、S14 | [ ] |
| `mulan-task` | `TaskController`（CRUD + `publish` + `pause` + `resume` + `terminate` + `execution-dates`） | S05、S08 | [ ] |
| `mulan-task` | `OrderController`（CRUD + `dispatch` + `start` + `complete` + `cancel`）+ 2 个 SnailJob 定时任务 | S05、S15 | [ ] |
| `mulan-task` | `OrderSortieController`（CRUD + `rc/prepare` + `{id}/replay` 聚合回放） | S02、S09 | [ ] |
| `mulan-task` | `InspectionAlarmController`（CRUD + `handle` + `stats`） | S09、S23 | [ ] |
| `mulan-task` | `MediaAssetController`（CRUD + `preview-url`） | S08 | [ ] |
| `mulan-task` | `TaskReportController`（CRUD + `generate`） | S09 | [ ] |
| `mulan-iot` | `RealtimeController`（`grant` + `snapshot` + `gap-fill`） | S06 | [ ] |
| `mulan-iot` | `EmqxWebhookController`（`authn` + `authz`） | S06、S18 | [ ] |
| `mulan-iot` | `RcCredentialController`（CRUD + `activate` + `telemetry/batch`） | S05、S10 | [ ] |
| `mulan-iot` | `DjiCloudController`（ISV 鉴权 + 设备同步 + 3 类控制 + 航线 KMZ + HMS + OTA + 日志 + 正射建图） | S06、S10 | [ ] |
| `mulan-iot` | `ZlmWebhookController`（`on-publish` + `on-stream-changed` + `on-record-mp4`） | S08、S20 | [ ] |
| `mulan-iot` | 3 大后台管线（源头 EMQX Leader 订阅 + 长连接异步发布器 + 遥测削峰/微批/Pipeline/5s 滑窗） | S01–S07、S14 | [ ] |
| 全平台工程化 | Outbox 补偿 + 监控/压测 + 限流/熔断 + 全套单测门禁 + 前后端联调与独立部署 | S08–S24 | [ ] |
