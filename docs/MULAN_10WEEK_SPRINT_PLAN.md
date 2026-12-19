# 木兰低空平台（ContiNew Admin v4.2.0）10 周高强度同步开发计划（2026-12-20 ～ 2027-02-28）

> **硬截止日期**：**2027-03-01 前全部收官**（2026-12-20 至 2027-02-28，共 **54 个实战日 / 344 小时**）。  
> **作息约束（严格遵守）**：
> - **周一 ～ 周五**：每天 **6 小时**（建议：`2h Lab 闯关验收 + 3.5h 木兰 ContiNew 落地与单测 + 0.5h 复盘提交`）
> - **周六**：**固定全休（0 任务）**
> - **周日**：**8 小时**（建议：`3h Lab 大课/双课验收 + 4.5h 木兰核心攻坚 + 0.5h 本周复盘推送`）
> - **春节假期**：**2027-02-05（除夕）～ 2027-02-11（初六）共 7 天全休**，不排硬任务。
>
> **配套文件**：
> - 滴答清单直接导入：[`dida365_mulan_10week_plan.csv`](./dida365_mulan_10week_plan.csv)
> - 纯文本日程总览：[`study_plan_mulan_10week_plain.txt`](./study_plan_mulan_10week_plain.txt)
> - 单课知识点 × ContiNew 源码字典：[`MULAN_LAB_LEARNING_MAP.md`](./MULAN_LAB_LEARNING_MAP.md)
> - 接口与字段契约蓝图：[`MULAN_API_DESIGN.md`](./MULAN_API_DESIGN.md)

---

## 0. 节奏与阶段里程碑（每周 38 小时，过年前后端准生产封板！）

| 阶段 / 周次 | 日期（周六全休） | 有效时长 | 木兰后端硬交付里程碑 | 覆盖 Lab 核心课 |
| :---: | :---: | :---: | :--- | :--- |
| **W01** | 12/20(日) – 12/25(五) | 38h | PG/PostGIS/Redis 跑通 + 3 个跨模块 API + `mulan-iot` 会话/隔离线程池底座 + `OrderSortie` 起步 | `R1`、`W2-D1/D4/D5/D6`、`W3-D1/D2/D3/D5`、`W13-D1` |
| **W02** | 12/27(日) – 01/01(五) | 38h | **`mulan-airspace` 全部 4 个 Controller 100% 完工** + `@DeviceCommandAudit` AOP + `TraceId` 贯通 | `W5-D1/D2/D3/D5`、`W7-D2/D3/D5` |
| **W03** | 01/03(日) – 01/08(五) | 38h | **`mulan-task` 任务/工单/媒体/`replay` 聚合** + `RcCredential` + 锁/防重/二级缓存/Lua 防乱序 | `W3-D4/D6`、`W5-D4`、`W6-D1/D2/D4/D6/D7` |
| **W04** | 01/10(日) – 01/15(五) | 38h | **`mulan-iot` EMQX 鉴权/实时总线 + 大疆双向控制回执** + 500 遥控器重连抗压 + 批量断线合并 | `W8-D7`、`W9-D1~D7`（全套 MQTT 实战） |
| **W05** | 01/17(日) – 01/22(五) | 38h | **高频遥测削峰全链路 + 幂等微批 + Redis Pipeline + ZLM 3 Hook + Outbox + 巡检告警与报告** | `W6-D3`、`W10-D1/D2/D4/D5/D6`、`W12-D3` |
| **W06** | 01/24(日) – 01/29(五) | 38h | **🎯 01/27 代码 100% 封板**：大疆 KMZ/OTA/HMS/建图 + 弱网补传 + 自动建清分区 + SnailJob + 全套单测门禁 + Micrometer 监控 | `W3-D7`、`W5-D7`、`W7-D1/D4/D6/D7`、`W12-D1/D5`、`W14-D2` |
| **W07** | 01/31(日) – 02/04(四) | 32h | **过年前准生产封存**：虚拟线程锁/火焰图/ZGC 调优 + 百万遥测慢 SQL 压测 + 熔断/告警防风暴/优雅下线/Nginx 内网安全 | `W2-D3`、`W4-D3/D4/D6/D7`、`W5-D6`、`W10-D7`、`W11-D3/D4/D5`、`W12-D2`、`W14-D1` |
| **春节休假** | **02/05(五) – 02/11(四)** | **0h** | **🧨 除夕至初六完整休假 7 天，安心过年，不排硬任务** | — |
| **W08** | 02/12(五) – 02/19(五) | 44h | **前后端全栈联调**（资产/空域/实时大屏/推流录像/控机回放）+ 微服务演进/容量选型文档 + 4 类故障注入演练 + 空库闭卷重建 | `W11-D1/D2/D6/D7`、`W12-D4/D6/D7`、`W13-D2`、`R11` |
| **W09** | 02/21(日) – 02/28(日) | 40h | **🎯 02/28 正式收官**：Docker Compose 独立部署 + 架构终稿 + 量化 STAR 简历包 + 全真模拟面试 + `./mvnw verify` 终检打 Tag | `W13-D3/D4/D5/D7`、`W14-D3/D4/D5/D6/D7`、`R13` |

> **关键亮点**：借助每周 38 小时的高效窗口，不仅 **2027-01-27（过年前）即实现木兰 100% 业务代码封板**、**02-04 达成后端准生产态**，还能在 2 月底前同步吃透 **`backend-lab` 70+ 节核心实战课**（覆盖并发、JVM 诊断、PG/Redis、Spring 工程化、EMQX/MQTT、Kafka 遥测、分布式高可用治理与架构答辩全谱系）！

---

## 1. 过年前核心冲刺明细（W01–W07：2026-12-20 ～ 2027-02-04）

### W01（12/20 周日 ～ 12/25 周五，38h，周六休）：底座、会话与线程池隔离
- [ ] **12/20 (日 8h)** `R1 + W2-D1`：启动 `docker-compose-postgis.yml` 跑通 Liquibase 全量建表与 `mulan-asset` 单测；搭建 `mulan-iot` `TelemetryIngestPipeline` 骨架（`volatile` 停机开关 + `LongAdder` 计数器）
- [ ] **12/21 (一 6h)** `W13-D1`：在 `continew-common` 定义 `AirspaceInternalApi`、`TaskSortieInternalApi`、`DjiCloudInternalApi` 3 个跨模块解耦接口
- [ ] **12/22 (二 6h)** `W2-D4 + W2-D5`：精读 `CrudApiPermissionPrefixCache` / `UserContextHolder` / `SaExtensionInterceptor` / `DatabaseLogDao`；实现 `mulan-iot` 设备 SN 并发索引与匿名回调 `TenantUtils.execute` 切租户工具
- [ ] **12/23 (三 6h)** `W2-D6`：实现 `DroneSessionRegistry`（`open`/`heartbeat`/`close`/`evictExpired`，连接代次防旧断线覆盖新连接）+ 并发单测
- [ ] **12/24 (四 6h)** `W3-D1/D2/D3`：配置木兰 4 大隔离执行器（`mulanTelemetryQueue`、`zlmMediaArchiveExecutor`、`djiExternalApiExecutor`、`reportGenerateExecutor`）
- [ ] **12/25 (五 6h)** `W3-D5`：落地 `OrderSortieController`（CRUD + `/rc/prepare`）+ `TaskSortieInternalApi` 骨架 + `@PreDestroy` 停机刷盘

### W02（12/27 周日 ～ 01/01 周五，38h，周六休）：`mulan-airspace` 100% 完工
- [ ] **12/27 (日 8h)** `W5-D1`：`AirspaceZoneController`（CRUD + `/viewport` GIST + `/check-point` AGL/ASL + `/check-geometry`）
- [ ] **12/28 (一 6h)** `W5-D2 + W5-D5`：`FlightTelemetryController` 3 大分区查询（`/sortie/{id}`、`/order/{id}`、`/drone/{code}/recent`）+ 游标深分页 + `EXPLAIN ANALYZE` 验证分区裁剪
- [ ] **12/29 (二 6h)** `W5-D3`：`AirspaceApprovalController`（CRUD + `approve`/`reject`/`revoke` 乐观条件更新 + `/task/{taskId}/status`）+ `AirspaceInternalApi` 审批实现
- [ ] **12/30 (三 6h)** `W7-D2`：`AirspaceAlarmController`（CRUD + `/handle` 先落库后推）+ `AirspaceZoneController` `afterCommit` 异步同步大疆与 `POST /{id}/sync-dji`
- [ ] **12/31 (四 6h)** `W7-D3`：编写 `@DeviceCommandAudit` AOP 切面自动落库 `mulan_device_command_log`；补齐 `mulan-airspace` 单元测试
- [ ] **01/01 (五 6h)** `W7-D5`：验证 `X-Trace-Id` 跨异步/MQTT 线程透传与清理，全仓库 `./mvnw verify` 绿灯

### W03（01/03 周日 ～ 01/08 周五，38h，周六休）：`mulan-task` 核心与缓存治理
- [ ] **01/03 (日 8h)** `W6-D1 + W6-D2`：封装 Redis 300 点环/快照 KV/超时 ZSet；落地 `RcCredentialController`（CRUD + `/activate` + 短 TTL 空值防穿透）
- [ ] **01/04 (一 6h)** `W6-D6`：落地通用 `@Idempotent` 防重；交付 `TaskController` 全套端点（CRUD + `scene_ext` 策略校验 + `publish`/`pause`/`resume`/`terminate`/`execution-dates`）
- [ ] **01/05 (二 6h)** `W6-D4`：交付 `OrderController` 全套端点（CRUD + `dispatch`/`start`/`complete`/`cancel` + Redisson 按无人机/机巢起飞互斥锁）
- [ ] **01/06 (三 6h)** `W6-D7`：禁飞区 JetCache 二级缓存失效广播 + 遥测快照 Redis Lua 按 `sample_time_ms`/`rev` 单调递增防乱序覆盖
- [ ] **01/07 (四 6h)** `W5-D4`：终止任务与批量改派按 `id ASC` 固定顺序加锁防 PG 死锁；交付 `MediaAssetController`（CRUD + `/preview-url`）
- [ ] **01/08 (五 6h)** `W3-D4 + W3-D6`：交付 `OrderSortieController#replay` 多源并行聚合与超时降级；补齐 `mulan-task` 单元测试

### W04（01/10 周日 ～ 01/15 周五，38h，周六休）：EMQX 实时总线与大疆双向控制
- [ ] **01/10 (日 8h)** `W9-D1 + W9-D3`：实现 EMQX 长连接异步发布器、`RealtimeController#grant`（10 分钟短期凭证）及 `EmqxWebhookController` `/authn` & `/authz`（fail-closed）
- [ ] **01/11 (一 6h)** `W9-D4`：实现大疆源头 EMQX 只读订阅（Redisson Active Leader + 自动重订阅）+ `RealtimeController` `/snapshot` & `/gap-fill`
- [ ] **01/12 (二 6h)** `W9-D5`：实现设备轻量状态影子与回执匹配引擎（拦截错设备与终态迟到回执，更新 `mulan_device_command_log`）
- [ ] **01/13 (三 6h)** `W9-D6`：交付 `DjiCloudController` 核心端点（`/isv-auth/webhook`、`/devices/sync`、`/control/flight`、`/control/payload`、`/maintain/dock-cmd`）与 `DjiCloudInternalApi`
- [ ] **01/14 (四 6h)** `W9-D2 + W9-D7`：500 遥控器集中重连压测与缓存抗压 + 预留 EMQX `$share` 共享订阅多实例切换开关
- [ ] **01/15 (五 6h)** `W8-D7`：落地批量断线 5s 宽限防抖合并写库，防止网络抖动刷爆 DB

### W05（01/17 周日 ～ 01/22 周五，38h，周六休）：遥测削峰全链路、ZLM 流媒体与 Outbox
- [ ] **01/17 (日 8h)** `W10-D1 + W10-D2`：按 `droneCode` 分片保序投递 + `AirspaceInternalApi#batchIngestTelemetry`（`ON CONFLICT DO NOTHING` 幂等落库）
- [ ] **01/18 (一 6h)** `W10-D4 + W6-D3`：离地门禁 + 1s/200 条微批刷盘 + 毒丸死信隔离 + Redisson `RBatch` Pipeline 批量写快照与 300 点环
- [ ] **01/19 (二 6h)** `W10-D5`：落地 5 秒滑窗双源插值比对（定时驱逐、回写 `reconcile_summary_json`）+ 热路径与历史写库队列隔离
- [ ] **01/20 (三 6h)** `W10-D6`：串通遥测闯入禁飞区实时落库告警推 EMQX + 补齐 `TaskSortieInternalApi` + `A:3,B:3,A:3,A:1` 全链路重启对账
- [ ] **01/21 (四 6h)** `W12-D3`：交付 `ZlmWebhookController` 全套 3 Hook（`/on-publish`、`/on-stream-changed`、`/on-record-mp4` 流式转存 S3）+ Liquibase 新增 `mulan_outbox_event` 本地消息表补偿
- [ ] **01/22 (五 6h)** `mulan-task` 收口：交付 `InspectionAlarmController`（CRUD + `/handle` + `/stats`）与 `TaskReportController`（CRUD + `/generate`）

### W06（01/24 周日 ～ 01/29 周五，38h，周六休）：🎯 全部业务代码 100% 封板 + 全套单测监控
- [ ] **01/24 (日 8h)** `W14-D2`：交付 `RcCredentialController#telemetry/batch`（弱网补传）+ `DjiCloudController` 全部剩余端点（KMZ 上传、HMS、OTA 强校验无在飞架次、日志、正射建图）
- [ ] **01/25 (一 6h)** `W5-D7`：实现 `mulan_flight_telemetry` 按月自动建未来分区 + 超期冷分区 `DETACH` 归档清理定时任务
- [ ] **01/26 (二 6h)** `W7-D1 + W7-D4`：交付 SnailJob 2 大定时任务（每日幂等克隆实体工单 + 机巢到点自动起飞）+ `mulan-iot` `@ConditionalOnProperty` 条件装配 + 校验零循环依赖
- [ ] **01/27 (三 6h)** `W12-D1 + W12-D5`：全平台接入 `@RateLimiter` 限流 + 精读 CosID 雪花配置 → **🎯 `MULAN_API_DESIGN.md` 100% 代码封板！**
- [ ] **01/28 (四 6h)** `W7-D6`：补齐 `mulan-airspace`/`mulan-task`/`mulan-iot` 全套 JUnit 单元测试，`./mvnw verify` 四道门禁全绿
- [ ] **01/29 (五 6h)** `W7-D7 + W3-D7`：接入 Micrometer 业务与线程池全套监控指标 + 敏感密钥脱敏审计

### W07（01/31 周日 ～ 02/04 周四，32h，准备过年）：JVM/SQL 压测调优与高可用封存
- [ ] **01/31 (日 8h)** `W4-D4 + W4-D7 + W2-D3`：Arthas `trace` 耗时基线 + 虚拟线程临界区改 `ReentrantLock` 防 Pinning + 5s 滑窗/会话表堆泄漏审计
- [ ] **02/01 (一 6h)** `W4-D6 + W4-D3`：`check-point` CPU 火焰图优化（JTS `PreparedGeometry` 缓存）+ JDK 25 G1 vs Generational ZGC 停顿对比
- [ ] **02/02 (二 6h)** `W5-D6 + W10-D7`：百万遥测 + 十万告警慢 SQL 调优 + 产出《遥测微批 + Redis Pipeline 量化压测报告》
- [ ] **02/03 (三 6h)** `W11-D3 + W11-D5 + W12-D2 + W14-D1`：外部 HTTP 超时配齐 + 洪瑞 AI 熔断器 + 10s 告警防风暴聚合 + `server.shutdown: graceful` 优雅停机
- [ ] **02/04 (四 6h)** `W11-D4`：完善 `docker/nginx/` 与 `trusted-proxy-addresses`、限定 Webhook 内网白名单 + 全后端回归封存 → **🧨 02/05–02/11 安心过春节！**

---

## 2. 年后收官冲刺明细（W08–W09：2027-02-12 ～ 2027-02-28）

### W08（02/12 周五 ～ 02/19 周五，44h，周六 02/13 & 02/20 休）：前后端全栈联调与故障演练
- [ ] **02/12 (五 6h)** 前后端联调（资产台账与 PostGIS 空域绘制/校验/审批）
- [ ] **02/14 (日 8h)** 前后端联调（EMQX 实时大屏轨迹、`/gap-fill` 补帧与实时禁飞告警）
- [ ] **02/15 (一 6h)** 前后端联调（任务起飞、ZLM 推流录像、控机回执、过程回放 `replay` 与巡检报告）
- [ ] **02/16 (二 6h)** `W11-D1/D2/D6/D7`：微服务演进认知补强（`mulan-iot` 拆独立服务 Nacos/配置/TraceId/重试治理方案）
- [ ] **02/17 (三 6h)** `W12-D4 + W13-D2`：产出《木兰容量估算表》与《Seata AT vs Outbox 选型取舍》
- [ ] **02/18 (四 6h)** `W12-D6 + W12-D7`：4 类依赖故障注入演练 + 《木兰低空平台生产排障手册》
- [ ] **02/19 (五 6h)** `R11`：空库 `mulan_cloud_verify` 闭卷重建全链路冒烟

### W09（02/21 周日 ～ 02/28 周日，40h，周六 02/27 休）：容器化部署与正式收官
- [ ] **02/21 (日 8h)** `W13-D3`：`application-prod.yml` 凭据强注入核查 + `./mvnw package` + Docker Compose 独立部署验证
- [ ] **02/22 (一 6h)** `W13-D4/D5/D7`：《木兰低空平台 V4 架构设计与 5 大技术取舍终稿》
- [ ] **02/24 (三 6h)** `W14-D3 + W14-D4`：打包压测/火焰图/SQL 证据 + 提炼 4 条量化 STAR 简历亮点
- [ ] **02/25 (四 6h)** `W14-D5 + W14-D6 (R13)`：3 分钟介绍 + 15 分钟架构白板 + 30 分钟深度模拟面试
- [ ] **02/26 (五 6h)** `W14-D7`：前后端门禁终检（`./mvnw verify` + `pnpm lint/typecheck/build`）与文档清扫
- [ ] **02/28 (日 8h)** 🎯 **正式收官**：核对 `MULAN_API_DESIGN.md` 100% 打勾，打 `v4.2.0-mulan` Tag 并推送！
