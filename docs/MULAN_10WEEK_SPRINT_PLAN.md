# 木兰低空平台（ContiNew Admin v4.2.0）10 周冲刺同步开发计划（2026-12-20 ～ 2027-02-28）

> **硬截止日期**：**2027-03-01 前全部收官**（共 **71 天 / 10 周**，从 2026-12-20 至 2027-02-28）。  
> **压缩策略**：保留 [`MULAN_API_DESIGN.md`](./MULAN_API_DESIGN.md) **100% 的业务接口、跨模块 API、后台管线、定时调度、监控压测与前后端联调**；从 `backend-lab` 94 课中精选 **48 节木兰强相关核心课** 边学边写（其余 43 节微服务拆分/底层延展课移入“3 月后选修池”，绝不拖慢交付）。  
> **节奏估算**：每周学习 + 开发合计约 **18–22 小时**（例如工作日每天 2.5h + 周末各 4–5h）。第 7 周（2 月 6 日）全部业务接口写完，预留最后 3 周做单测、压测、前后端联调与春节弹性缓冲。
>
> **配套手册**：按单课查知识点与 ContiNew 源码见 [`MULAN_LAB_LEARNING_MAP.md`](./MULAN_LAB_LEARNING_MAP.md) · 接口契约见 [`MULAN_API_DESIGN.md`](./MULAN_API_DESIGN.md)

---

## 0. 10 周总览里程碑

| 周次 | 日期范围 | 对应核心课题（48 课） | 木兰后端本周硬交付 | 累计完工 |
| :---: | :---: | :--- | :--- | :---: |
| **W01** | 12/20 – 12/26 | `W2-D1/D4/D5/D6`、`W13-D1` | 3 个跨模块内部 API + `mulan-iot` 并发/会话底座 + `OrderSortie` 起步 | 15% |
| **W02** | 12/27 – 01/02 | `W3-D1~D5`、`W5-D1/D3`、`W7-D2/D3` | **`mulan-airspace` 全部 4 个 Controller 100% 完工** + 指令审计 AOP | 32% |
| **W03** | 01/03 – 01/09 | `W5-D5`、`W6-D1/D2/D4/D6/D7` | **`mulan-task` 任务/工单状态机** + `RcCredential` + 缓存与分布式锁 | 48% |
| **W04** | 01/10 – 01/16 | `W9-D1/D3/D4/D5/D6` | **`mulan-iot` EMQX 鉴权/实时总线 + 大疆双向控制与回执闭环** | 64% |
| **W05** | 01/17 – 01/23 | `W10-D1/D2/D4/D5/D6`、`W6-D3` | **高频遥测削峰全链路 + 幂等微批 + Redis Pipeline + 围栏告警闭环** | 76% |
| **W06** | 01/24 – 01/30 | `W12-D3`、`W5-D4`、`W3-D6`、`W7-D5` | **ZLM 3 Hook + 媒体成果 + 巡检告警/报告 + `replay` 聚合 + Outbox** | 88% |
| **W07** | 01/31 – 02/06 | `W14-D2`、`W5-D7`、`W7-D4`、`W12-D1/D5` | **大疆 KMZ/OTA/HMS/建图 + 弱网补传 + SnailJob + 自动建清分区** | **100% 代码** |
| **W08** | 02/07 – 02/13 | `W3-D7`、`W4-D4/D7`、`W5-D6`、`W7-D7`、`W10-D7` | 全套单测 + `./mvnw verify` 全绿 + Micrometer 监控 + 慢 SQL 与压测 | 质量达标 |
| **W09** | 02/14 – 02/20 | `W8-D7`、`W11-D3/D5`、`W12-D2`、`W14-D1` | 熔断/限流/断线合并/优雅下线/防告警风暴 + **前后端全栈联调** | 联调通过 |
| **W10** | 02/21 – 02/28 | `R11/R12/R13`、`W13-D3`、`W14-D4` | 空库闭卷重建 + 故障演练 + Docker 独立部署 + 架构与简历终稿 | **正式收官** |

---

## 1. 逐周可执行任务清单

### 第 1 周（2026-12-20 ～ 2026-12-26）：领域边界、并发会话与架次起点
- **必学课题（5 课）**：`W2-D1`（可见性与原子性）、`W2-D4`（并发容器）、`W2-D5`（ThreadLocal）、`W2-D6`（设备会话表）、`W13-D1`（业务边界）
- **木兰落地清单**：
  - [ ] 在 `continew-common`（`top.continew.admin.common.api.mulan`）定义 3 个跨模块内部接口：`AirspaceInternalApi`、`TaskSortieInternalApi`、`DjiCloudInternalApi`
  - [ ] 搭起 `mulan-iot` 遥测管线骨架（`volatile` 停机开关 + `LongAdder` 计数器 + `TenantUtils.execute` 匿名回调租户切换封装）
  - [ ] 实现 `DroneSessionRegistry`（`open`/`heartbeat`/`close`/`evictExpired`，带连接代次防旧连接误标离线）
  - [ ] 实现 `mulan-task` `OrderSortieController` 基础接口：`[标准 CRUD]` `PAGE/LIST/GET` + `POST /rc/prepare`（生成 `streamToken` 与 ZLM 推流地址）
  - [ ] 启动 `docker-compose-postgis.yml`（PG 16 + PostGIS + Redis），跑通 Liquibase 全量建表与 `mulan-asset` 既有单测

### 第 2 周（2026-12-27 ～ 2027-01-02）：`mulan-airspace` 全量交付 + 线程池隔离
- **必学课题（6 课）**：`W3-D1/D2/D3`（有界线程池/拒绝策略/快慢隔离）、`W5-D1`（联合索引）、`W5-D3`（MVCC 乐观更新）、`W7-D2/D3`（事务 `afterCommit` 与 AOP）
- **木兰落地清单**：
  - [ ] 配置木兰隔离执行器组：`mulanTelemetryQueue`（有界队列 + 丢弃计数）、`zlmMediaArchiveExecutor`、`djiExternalApiExecutor`、`reportGenerateExecutor` + 外部 API `Semaphore` 并发保护
  - [ ] **`AirspaceZoneController`（`/mulan/airspace/zone`）**：`[标准 CRUD]` + `GET /viewport`（GIST）+ `POST /check-point`（`ST_Covers` + AGL/ASL）+ `POST /check-geometry` + `POST /{id}/sync-dji` + `TransactionSynchronization.afterCommit` 异步同步大疆
  - [ ] **`AirspaceApprovalController`（`/mulan/airspace/approval`）**：`[标准 CRUD]` + `POST /{id}/approve` / `reject` / `revoke`（条件乐观更新）+ `GET /task/{taskId}/status`
  - [ ] **`AirspaceAlarmController`（`/mulan/airspace/alarm`）**：`[标准 CRUD]` + `POST /{id}/handle` + 先落库拿雪花 ID 再推 EMQX 机制
  - [ ] **`FlightTelemetryController`（`/mulan/airspace/telemetry`）**：`GET /sortie/{sortieId}`、`GET /order/{orderId}`、`GET /drone/{droneCode}/recent`（验证分区裁剪与复合索引）
  - [ ] 完整实现 `AirspaceInternalApi`；在 `mulan-iot` 编写 `@DeviceCommandAudit` 指令审计 AOP 切面

### 第 3 周（2027-01-03 ～ 2027-01-09）：`mulan-task` 核心状态机 + 遥控器凭证 + 缓存治理
- **必学课题（6 课）**：`W5-D5`（深分页）、`W6-D1`（Redis 数据结构）、`W6-D2`（穿透击穿）、`W6-D4`（分布式锁）、`W6-D6`（防重拦截）、`W6-D7`（缓存一致性）
- **木兰落地清单**：
  - [ ] **`TaskController`（`/mulan/task`）**：`[标准 CRUD]`（`scene_ext` 按 `sceneType` 策略校验）+ `publish`（联动提空域审批）+ `pause` + `resume` + `terminate`（收口工单/架次/撤回审批）+ `GET /{id}/execution-dates`
  - [ ] **`OrderController`（`/mulan/task/order`）**：`[标准 CRUD]` + `PUT /{id}/dispatch` + `POST /{id}/start`（**Redisson 起飞互斥锁** + 空域强校验 + 建架次）+ `complete` + `cancel`
  - [ ] **`RcCredentialController`（`/mulan/iot/rc`）**：`[标准 CRUD]`（SHA-256 哈希落库）+ `POST /activate` + 短 TTL 空值缓存防穿透
  - [ ] 落地通用 `@Idempotent` 防重注解（覆盖发布任务/工单起飞/控制指令）
  - [ ] 封装 Redis 300 点遥测环形缓冲、设备状态快照（Lua 脚本按 `sample_time_ms`/`rev` 单调递增防旧值覆盖）、生效禁飞区 JetCache 二级缓存失效广播 + 遥测/告警游标深分页

### 第 4 周（2027-01-10 ～ 2027-01-16）：EMQX 实时总线、设备鉴权与大疆双向控制
- **必学课题（5 课）**：`W9-D1`（EMQX/MQTT）、`W9-D3`（设备认证与权限）、`W9-D4`（断线重连）、`W9-D5`（设备影子与回执）、`W9-D6`（双向设备控制）
- **木兰落地清单**：
  - [ ] **`RealtimeController`（`/mulan/iot/realtime`）**：`GET /grant`（10 分钟 Redis 短期凭证）、`GET /snapshot`（部门权限内近 30s 快照 + `highWaterRev`）、`GET /gap-fill`（300 点环补帧）
  - [ ] **`EmqxWebhookController`（`/mulan/iot/emqx`）**：`POST /authn`（服务账号/`web_*`/`rc_*`，fail-closed `deny`）、`POST /authz`（Web 禁 publish、遥控器限自身 `rcSn`、默认 `deny`）
  - [ ] 实现 **EMQX 长连接异步发布器** + **大疆源头 EMQX 只读订阅 & 通知中心 WS**（Redisson Active Leader 单例 + 断线自动重订阅）
  - [ ] **`DjiCloudController` 核心端点**：`POST /isv-auth/webhook`、`POST /devices/sync`、`POST /control/flight`、`POST /control/payload`、`POST /maintain/dock-cmd`（落 `mulan_device_command_log` + 过滤错设备/迟到回执 + 状态机终态闭环）
  - [ ] 落地 `DjiCloudInternalApi` 实现

### 第 5 周（2027-01-17 ～ 2027-01-23）：高频遥测削峰全链路 + Redis Pipeline
- **必学课题（6 课）**：`W10-D1`（分区有序）、`W10-D2`（消费可靠性）、`W10-D4`（批量写入与死信）、`W10-D5`（遥测积压）、`W10-D6`（遥测全链路）、`W6-D3`（Redis Pipeline 与 BigKey）
- **木兰落地清单**：
  - [ ] `AirspaceInternalApi#batchIngestTelemetry`：`INSERT ... ON CONFLICT (data_source, source_session_id, seq_no, sample_time_ms) DO NOTHING` + 单条降级死信隔离
  - [ ] 完整交付 **遥测异步削峰与双源比对管线**：按 `droneCode` 分片保序 → 离地入库门禁 → 1s/200 条微批刷盘 + `@PreDestroy` 优雅排空 → Redisson `RBatch` Pipeline 写快照/300 点环 → 5 秒滑窗插值比对（带定时过期驱逐）→ 闯入禁飞区实时落库 `mulan_airspace_alarm` 并推 EMQX
  - [ ] 补齐 `TaskSortieInternalApi#updateSortieMetrics`、`recordDjiAlarm`
  - [ ] **阶段验证**：跑通 `A:3, B:3, A:3, A:1` 乱序重复上报 + 围栏告警 + 指令回执重启对账

### 第 6 周（2027-01-24 ～ 2027-01-30）：ZLM 流媒体、媒体/告警/报告与 Outbox 补偿
- **必学课题（4 课）**：`W12-D3`（本地消息表 Outbox）、`W5-D4`（行锁与死锁）、`W3-D4/D6`（并行聚合与超时降级）、`W7-D5`（Liquibase 与 TraceId）
- **木兰落地清单**：
  - [ ] **`ZlmWebhookController`（`/mulan/iot/zlm/hooks`）**：`POST /on-publish`（强校验 `X-ZLM-Hook-Secret`、`dock_*` 旁路、手飞 `streamToken` 返回整型 `code=0` + 300s 切片）、`POST /on-stream-changed`（洪瑞 AI `add_stream`/`remove_stream` + 写 `publishEndTime`）、`POST /on-record-mp4`（异步流式转存 S3 + 写 `mulan_media_asset` + 删本地盘）
  - [ ] **`MediaAssetController`（`/mulan/task/media`）**：`[标准 CRUD]` + `GET /{id}/preview-url`（MinIO S3 预签名 / 大疆 15 分钟签名 URL）
  - [ ] **`InspectionAlarmController`（`/mulan/task/alarm`）**：`[标准 CRUD]` + `POST /{id}/handle` + `GET /stats`
  - [ ] **`TaskReportController`（`/mulan/task/report`）**：`[标准 CRUD]` + `POST /generate`（异步汇总上传 S3 并落库）
  - [ ] **`OrderSortieController` 补齐**：`GET /{id}/replay`（多源并行查询 + 超时降级聚合指标/轨迹/告警/媒体/双源误差）
  - [ ] Liquibase 新增 `mulan_outbox_event` 本地消息表（覆盖大疆同步/录像转存/告警推 EMQX 补偿）；`TaskController#terminate` 按 `id ASC` 加锁防死锁

### 第 7 周（2027-01-31 ～ 2027-02-06）：全部剩余接口 + 定时调度 + 分区运维（🎯 代码 100% 封板）
- **必学课题（5 课）**：`W14-D2`（弱网控制与 OTA）、`W5-D7`（分区与归档）、`W7-D4`（条件装配 Starter）、`W12-D1`（限流）、`W12-D5`（CosID 分布式 ID）
- **木兰落地清单**：
  - [ ] **`RcCredentialController` 补齐**：`POST /telemetry/batch`（弱网离线遥测批量幂等补传，不覆盖更新的实时快照）
  - [ ] **`DjiCloudController` 剩余全部端点**：`POST /waylines/upload-geojson`（KMZ 转换上传）、`GET /maintain/hms/{deviceSn}`、`GET /maintain/firmware/{deviceSn}` & `POST /maintain/firmware/upgrade`（**强校验无在飞架次**）、`POST /maintain/logs/upload` & `GET /maintain/logs/{deviceSn}`、`POST /mapping/create` & `GET /mapping/{taskId}`
  - [ ] **SnailJob 两大定时任务**：① 日常周期任务每日克隆实体工单（幂等防重）；② 固定机巢实体工单到点自动起飞
  - [ ] **分区自动运维任务**：每月提前自动创建下 2 个月 `mulan_flight_telemetry_yyyy_MM` 分区并支持超期冷分区归档清理
  - [ ] 接入 `@RateLimiter` 保护 `/realtime/grant`、`/rc/telemetry/batch`、`/report/generate`；为 `mulan-iot` 外部客户端补齐 `@ConditionalOnProperty` 条件装配
- **🎯 硬里程碑（2027-02-06）**：[`MULAN_API_DESIGN.md`](./MULAN_API_DESIGN.md) **100% 接口、跨模块 API、后台管线、定时任务全部开发完成！**

### 第 8 周（2027-02-07 ～ 2027-02-13）：单测全绿、监控指标、慢 SQL 调优与压测（含春节机动）
- **必学课题（6 课）**：`W3-D7`（线程池监控）、`W4-D4`（Arthas）、`W4-D7`（堆泄漏）、`W5-D6`（慢 SQL）、`W7-D7`（监控日志）、`W10-D7`（性能报告）
- **木兰落地清单**：
  - [ ] 补齐 `mulan-airspace`、`mulan-task`、`mulan-iot` 核心 Service 单元测试，执行 `./mvnw compile -Pformat && ./mvnw verify` 四道门禁 100% 通过
  - [ ] 接入 Micrometer 指标（在线无人机数、遥测吞吐/丢弃、指令延迟、全部线程池监控、EMQX 健康探针）与敏感密钥日志脱敏审计
  - [ ] 审计 5 秒滑窗与会话表无堆内存泄漏；造百万级遥测与十万级告警用 `EXPLAIN (ANALYZE, BUFFERS)` 调优慢 SQL
  - [ ] 产出《木兰遥测微批 + Redis Pipeline 基准压测报告》

### 第 9 周（2027-02-14 ～ 2027-02-20）：高可用加固与前后端全栈联调
- **必学课题（5 课）**：`W8-D7`（批量断线）、`W11-D3`（外部 HTTP 超时）、`W11-D5`（优雅摘流）、`W12-D2`（熔断恢复）、`W14-D1`（告警防风暴）
- **木兰落地清单**：
  - [ ] 为大疆/ZLM/洪瑞 AI 客户端显式配齐 `connectTimeout`/`readTimeout`；洪瑞 AI 接入熔断器不阻塞推流主链路
  - [ ] 落地批量断线 5s 宽限合并写库 + 同一无人机同围栏 10s 告警防风暴抑制 + `server.shutdown: graceful` 优雅停机验证
  - [ ] 核对 `docker/nginx/` 代理与 `trusted-proxy-addresses`，将 EMQX/ZLM Webhook 限制内网访问
  - [ ] **对接 `mulan-frontend-continew` 完成前后端全栈联调**（资产、空域审批、实时大屏轨迹、推流录像、控制指令、过程回放、巡检报告）

### 第 10 周（2027-02-21 ～ 2027-02-28）：闭卷验收、生产部署与终稿收官
- **必学课题**：`R11`（空库重建）、`R12`（故障演练）、`R13`（模拟答辩）、`W13-D3`（部署门禁）、`W14-D4`（简历证据）
- **木兰收官清单**：
  - [ ] 在全新空库 `mulan_cloud_verify` 闭卷跑通 Liquibase 与全链路冒烟
  - [ ] 演练 4 类故障（洪瑞 AI 宕机 / Redis 闪断 / 大疆超时 / EMQX 重启），核对 `application-prod.yml` 凭据环境变量无默认值强注入
  - [ ] 验证 Docker Compose 独立部署与 `./mvnw package` 打包启动，最终 `./mvnw verify` 零警告通过
  - [ ] 沉淀《木兰低空平台 V4 架构设计与技术取舍终稿》+ 量化压测证据 + STAR 简历亮点 → **2027-02-28 提前收官！**

---

## 2. 移入“3 月后按需选修池”的 43 节扩展课（不阻塞 3 月 1 日交付）

以下课程对木兰当前单体/PostGIS/EMQX 交付非刚需，留待 2027 年 3 月项目收官后按面试或进阶需求挑着刷：
- **底层 JVM 深度实验（6 课）**：`W2-D2`（JOL）、`W2-D3`（AQS）、`W2-D7`（死锁）、`W4-D1/D3/D5/D6`（GC/类加载/CPU 热点）
- **从零手写 Netty 二进制 TCP 协议（7 课）**：`W8-D1`~`W8-D6`、`W9-D2`、`W9-D7`（木兰当前走 EMQX + HTTP/WS，后续接入自定义二进制硬件时再补）
- **Spring Cloud Alibaba 微服务拆分（11 课）**：`W11-D1/D2/D4/D6/D7`、`W12-D4/D6/D7`、`W10-D3`（当前模块化单体，拆微服务时再补）
- **架构与模拟面试扩展练习（19 课）**：`W5-D2`、`W6-D5`、`W7-D1/D6`、`W13-D2/D4/D5/D6/D7`、`W14-D3/D5/D6/D7` 及部分复习卡
