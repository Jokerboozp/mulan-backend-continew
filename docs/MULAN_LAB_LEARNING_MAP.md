# 木兰低空平台（ContiNew Admin v4.2.0）× backend-lab 94 课边学边做完整映射手册

> **用途**：将 `backend-lab`（94 个实战课题 + R1–R23 复习联调）与 `mulan-backend-continew`（ContiNew 框架源码 + 木兰低空平台四大业务模块 `mulan-asset` / `mulan-airspace` / `mulan-task` / `mulan-iot`）逐课绑定。  
> **使用原则**：**先在 `backend-lab` 跑通原理并验收，再回到 `mulan-backend-continew` 看懂框架参考实现并落地木兰业务功能**（你的真实业务提交同时构成 `backend-lab` 7 天迁移复现的最硬证据）。  
> **配套蓝图**：[`MULAN_API_DESIGN.md`](./MULAN_API_DESIGN.md) · [`mulan_postgis_schema.sql`](../continew-server/src/main/resources/db/changelog/postgresql/mulan/mulan_postgis_schema.sql)

---

## 0. 联学前必知：两套工程的关键环境差异

在把 `backend-lab` 的知识迁移到 `mulan-backend-continew` 时，以下 5 处底层差异必须记牢，避免照搬踩坑：

| 维度 | `backend-lab` 教学环境 | `mulan-backend-continew` 实战环境 | 迁移注意事项 |
| :--- | :--- | :--- | :--- |
| **数据库引擎** | MySQL 8（InnoDB、RR 隔离级别、Next-Key Lock） | **PostgreSQL 16 + PostGIS 3.4**（默认 RC 隔离级别、原生 `PARTITION BY RANGE`、`GIST`/`GIN` 空间与 JSONB 索引） | 学索引/MVCC/锁时要对照 PG 差异：PG 默认 Read Committed、无间隙锁（防幻读靠 SSI 或显式锁）、幂等写用 `ON CONFLICT ... DO NOTHING` 替代 `INSERT IGNORE`。 |
| **Web 容器与线程** | Tomcat / 平台线程 | **Undertow**（`io: 8, worker: 256, direct-buffers: true`）+ **JDK 虚拟线程开启**（`spring.threads.virtual.enabled: true`） | 虚拟线程下避免在 `synchronized` 块内做长阻塞 IO（容易 pin 住载体线程，优先 `ReentrantLock`），并发限流与连接池上限（Hikari `maximum-pool-size: 20`）反而更关键。 |
| **数据库迁移** | Flyway（W7-D5） | **Liquibase**（`db.changelog-master.yaml` + `mulan_postgis_schema.sql`） | 原理完全相通（版本化迁移、幂等校验和、禁止改已执行变更集）；落木兰库必须走 Liquibase。 |
| **缓存与锁** | 原生 RedisTemplate / Lettuce | **JetCache（Caffeine L1 + Redisson L2 + `broadcastChannel` 失效广播）+ `RedisUtils` + Redisson** | 读多写少元数据用 `@Cached(cacheType = CacheType.BOTH)`；设备高频快照与 300 点环形缓冲直接用 Redisson / `RedisUtils` + Pipeline。 |
| **构建与代码规范** | 独立 Maven 工程，刻意保留红灯测试 | **Enforcer + Spotless + Checkstyle + SpotBugs** 四道门禁 | 凡是落入 `mulan-backend-continew` 的 Java 代码，提交前必须跑 `./mvnw compile -Pformat` 和 `./mvnw verify`。 |

---

## 1. 速查总览：如何配合 AI 每天联动？

完成 `backend-lab` 任意一课验收后，只需对 AI 说：

> **“我刚验收完 `W2-D6`，按《木兰映射手册》带我读对应的 ContiNew 源码，并在木兰项目里落地对应功能。”**

每课的标准三步闭环：
1. **在 `backend-lab` 过关**：跑绿两关单测 + 完成顶部四题答卷并验收。
2. **读 ContiNew 现有参考实现**：打开本手册标注的框架类/配置，看生产框架如何封装同一机制。
3. **在 `mulan-modules` 落地写代码**：对照本手册的“木兰落地功能点”写代码 + 补单元测试，提交通过门禁。

---

## 2. 第一阶段主线精讲（W1 已验收锚点 + S01–S11 核心 45 课）

> 按 `backend-lab/docs/STUDY_CALENDAR.md` 的学习周顺序编排，每一课均标注：**核心知识点与扩展必知 → ContiNew 已有参考位 → 木兰低空平台落地功能点 → 迁移验收动作**。

### 已有基础回顾：W1 Java 核心（已验收 3 课，随时对照复习）

#### [W1-D1] 扩容与遍历删除（已验收）
- **核心知识点**：`ArrayList` 1.5 倍扩容拷贝、`modCount` 与 `fail-fast`、正序索引删除漏元素原因、`Iterator.remove` / `removeIf`。
- **ContiNew 已有参考**：`continew-common` 与 `continew-system` 中大量集合批量组装与过滤（如菜单树构建、角色菜单差集计算）。
- **木兰落地功能点**：
  - `mulan-iot` 后台常驻消费管线：**遥测 1s / 200 条微批缓冲列表**（预分配初始容量 `new ArrayList<>(200)` 减少频繁扩容）与 **5 秒双源滑窗过期点位批量清理**（用 `removeIf` / 迭代器清理，杜绝漏删）。
  - `mulan-airspace`：`AirspaceZoneController#check-geometry` 筛选生效禁飞区时先预设容量再过滤。

#### [W1-D2] HashMap 与 LRU（已验收）
- **核心知识点**：`equals`/`hashCode` 契约、哈希冲突与树化阈值（8/64）、容量上限与 TTL 新鲜度分离、`LinkedHashMap` vs `Caffeine`。
- **ContiNew 已有参考**：
  - `continew-server/src/main/resources/config/application-dev.yml` 中 JetCache L1 `caffeine` 配置（`limit: 1000`、`expireAfterWriteInMillis: 7200000`）。
  - `continew-server/src/main/resources/config/application.yml` 中 `continew-starter.refresh-token.access-session-cache-enabled: true`（2s TTL 本地热路径会话缓存）。
- **木兰落地功能点**：
  - `mulan-iot` **5 秒双源遥测滑窗缓存**（必须同时设最大设备容量上限 + 过期驱逐，防止内存泄漏与读到过期位置）。
  - `mulan-iot` **大疆机巢/无人机 SN 归属映射本地缓存**（带 TTL 与失效刷新，避免每条高频遥测都回查 `mulan_drone`）。

#### [W1-D3] 代理与 NIO（已验收）
- **核心知识点**：JDK 动态代理 vs CGLIB 代理（`@EnableAsync(proxyTargetClass = true)`）、同类自调用绕过代理失效、NIO `ByteBuffer` 读写切换（`flip`/`compact`）与半包残留。
- **ContiNew 已有参考**：
  - `continew-server/src/main/java/top/continew/admin/ContiNewAdminApplication.java`（`@EnableAsync(proxyTargetClass = true)` 强制走 CGLIB 代理）。
  - `continew-server/src/main/resources/config/application.yml` 中 Undertow `buffer-size: 512`、`direct-buffers: true`（NIO 直接内存池化缓冲）。
- **木兰落地功能点**：
  - `mulan-iot` `ZlmWebhookController#on-record-mp4`：**大体积录像 MP4 流式转存 MinIO/S3**（严禁整文件读入字节数组，用缓冲流/NIO 管道边读边传并清理本地盘）。
  - `mulan-airspace` / `mulan-task` 所有 Service 中 `@Transactional` 与 `@Async` 方法调用，严禁 `this.xxx()` 同类自调用导致事务/异步代理失效。

---

### 第 1 学习周（S01）：并发原语、上下文与领域边界

#### [W2-D1 · S01-D1] 可见性与原子性
- **核心知识点**：JMM 内存模型、`volatile` 保证可见性与有序性但不保证复合操作原子性、`AtomicLong`（CAS）vs `LongAdder`（高竞争分段累加）。
- **额外必知**：在 Spring 容器关闭时，后台消费线程如何感知停机信号并完成最后一批数据刷盘（`@PreDestroy` + `volatile boolean running`）。
- **ContiNew 已有参考**：`continew-server/src/main/resources/config/application.yml` 的 `spring.task.execution.shutdown.await-termination: true` 优雅停机机制。
- **木兰落地功能点**（`mulan-iot` 后台遥测消费管线）：
  - 在待建的遥测消费管线组件（如 `TelemetryIngestPipeline`）中，用 `volatile boolean running` 控制消费循环停机开关，并在 `@PreDestroy` 中切换标志位等待刷盘结束。
  - 用 `LongAdder` 统计遥测接收数、离地门禁过滤数、队列满丢弃数、微批入库失败数，暴露给监控端点。

#### [W2-D4 · S01-D2] 并发容器
- **核心知识点**：`ConcurrentHashMap` 复合操作原子性（`putIfAbsent` / `compute` / `merge`），区分“单次方法线程安全”与“check-then-act 竞态条件”。
- **额外必知**：`computeIfAbsent` 内不要做耗时网络 IO（会锁住桶节点，阻塞同桶其他 key）；Java 17+ `ConcurrentHashMap` 读无锁、写 CAS + 桶头 `synchronized`。
- **ContiNew 已有参考**：
  - `continew-common/src/main/java/top/continew/admin/common/config/crud/CrudApiPermissionPrefixCache.java`（用 `ConcurrentHashMap.computeIfAbsent` 缓存 Controller 权限前缀，注释明确解释了并发可见性与安全性）。
- **木兰落地功能点**（`mulan-iot` 实时接入层）：
  - 实现**无人机/机巢活跃连接与最新心跳登记表**：并发上线注册使用 `putIfAbsent` / `compute` 保证唯一胜出；并发遥测计数合并使用 `merge` 不丢计数。
  - 在 `DjiCloudController#devices/sync` 设备同步时，维护内存级去重索引避免并发重复订阅同一机巢 Topic。

#### [W2-D5 · S01-D3] ThreadLocal
- **核心知识点**：`ThreadLocalMap` 弱引用 key 与强引用 value 导致的内存泄漏、线程池复用引发的跨请求/跨租户上下文串号、`try-finally` 清理、父子线程与池化线程透传（`TransmittableThreadLocal`）。
- **额外必知**：ContiNew 同时存在 `UserContextHolder`（用户上下文）和 `TenantContextHolder`（租户上下文），**一旦进入 `@Async` 或 MQTT/Kafka 后台线程，Web 请求的 ThreadLocal 全部丢失**！
- **ContiNew 已有参考**（必读两处经典源码！）：
  1. `continew-common/src/main/java/top/continew/admin/common/context/UserContextHolder.java`（基于阿里 `TransmittableThreadLocal`）。
  2. `continew-server/src/main/java/top/continew/admin/config/satoken/SaExtensionInterceptor.java`（第 79-83 行注释堪称教材：*`preHandle` 返回 `false` 时 `afterCompletion` 不回调，必须手动 `UserContextHolder.clearContext()` 防池化线程串用*）。
  3. `continew-server/src/main/java/top/continew/admin/config/log/DatabaseLogDao.java`（第 95-100 行：`@Async` 方法里丢失租户上下文，显式用 `TenantUtils.execute(tenantId, ...)` 切回租户）。
- **木兰落地功能点**（`mulan-iot` & `mulan-airspace`）：
  - 在 `mulan-iot` 处理 EMQX/大疆上行消息或 ZLM Webhook（`@SaIgnore` 匿名回调，无登录态）写库时，先根据 `deviceSn`/`streamToken` 查出归属 `tenantId`，再显式使用 `TenantUtils.execute(tenantId, () -> ...)` 写入 `mulan_flight_telemetry`、`mulan_airspace_alarm`、`mulan_media_asset`，绝不污染线程上下文或漏掉租户隔离。

#### [W13-D1 · S01-D4] 业务边界
- **核心知识点**：领域边界划分、聚合根与身份标识（业务主键 vs 代理主键）、依赖倒置打破模块间循环依赖。
- **ContiNew 已有参考**：
  - `continew-common/src/main/java/top/continew/admin/common/api/`（`system/*Api.java`、`tenant/*Api.java`）：ContiNew 的跨模块解耦范式。
  - `mulan-backend-continew/docs/MULAN_API_DESIGN.md` 第五章规划的 3 个跨模块内部 API。
- **木兰落地功能点**（`continew-common` + `mulan-modules`）：
  - 在 `continew-common` 新建 `top.continew.admin.common.api.mulan` 包，正式落盘三大解耦接口：
    1. `AirspaceInternalApi`（`mulan-airspace` 实现）
    2. `TaskSortieInternalApi`（`mulan-task` 实现）
    3. `DjiCloudInternalApi`（`mulan-iot` 实现）
  - 明确 4 个模块的依赖边界：`asset`（静态台账）← `airspace`（空间/审批/遥测）← `task`（任务/工单/架次）← `iot`（接入/回调/指令），跨模块严禁直接注入对方 `ServiceImpl` 或 `Mapper`。

#### [R1 / R2 · S01-D1 / S01-D5] 旧题回忆与最小样例设计
- **木兰联动动作**：画出木兰平台 **“遥控器激活 → EMQX 鉴权 → 架次起飞 → 遥测上报 → 指令下发与回执”** 的身份标识图（明确 `tenantId`、`deptId`、`droneSn`/`rcSn`、`sortieId`、`sourceSessionId + seqNo`、`commandLogId` 六大主键的生成方与流转路径）。

---

### 第 2 学习周（S02）：设备会话表与线程池治理

#### [W2-D6 · S02-D1] 设备会话表（4h 核心大课）
- **核心知识点**：连接代次（epoch/generation）防旧连接顶掉新连接、心跳续期与扫描过期剔除的并发竞争、全表锁 vs 读写锁 vs `ConcurrentHashMap` 单键原子更新。
- **ContiNew 已有参考**：
  - `continew-server/src/main/resources/config/application.yml` 中 Sa-Token 多端登录与顶人下线模型（`is-concurrent`、`overflow-logout-mode`）。
- **木兰落地功能点**（`mulan-iot`）：
  - 实现 `DroneSessionRegistry`（无人机/机巢/遥控器在线会话管理）：支持 `open(deviceSn, epoch, channel)`、`heartbeat(deviceSn, ts)`、`close(deviceSn, epoch)`、`evictExpired(timeout)`。
  - 解决真实痛点：无人机弱网闪断重连时，旧连接断线回调（EMQX `client.disconnected`）晚于新连接上线回调到达，通过连接代次/clientId 校验防止误把已重连的无人机标成离线（回写 `mulan_drone.online_status` / `mulan_dock.online_status`）。

#### [W3-D1 · S02-D2] 有界线程池
- **核心知识点**：`ThreadPoolExecutor` 7 大参数、核心线程 → 队列 → 最大线程 → 拒绝策略的执行顺序、无界队列导致 OOM 风险、自定义命名 `ThreadFactory`。
- **额外必知**：木兰开启了 `spring.threads.virtual.enabled: true`，要分清 **IO 密集型（可用虚拟线程 + 并发信号量限流）** 与 **CPU 密集型（PostGIS 几何解析/GeoJSON 转 KMZ，仍需有界平台线程池）**。
- **ContiNew 已有参考**：
  - `continew-server/src/main/resources/config/application.yml`（第 70-96 行）：`spring.task.execution`（`task-pool`）与 `spring.task.scheduling`（`schedule-pool`）。
- **木兰落地功能点**（`mulan-iot`）：
  - 配置木兰专用有界执行器与队列：`mulanTelemetryQueue`（有界阻塞队列，如容量 10,000，承接高频遥测削峰）与 `mulanIoExecutor`（有界线程/命名规范 `mulan-iot-`）。

#### [W3-D2 · S02-D3] 拒绝策略
- **核心知识点**：4 种 JDK 拒绝策略（`AbortPolicy`、`CallerRunsPolicy`、`DiscardPolicy`、`DiscardOldestPolicy`）的适用场景与反压副作用（如 `CallerRunsPolicy` 在 MQTT IO 线程上反压会导致心跳断连！）。
- **ContiNew 已有参考**：
  - `continew-server/src/main/resources/config/application.yml`：`spring.task.execution.rejected-policy: CALLER_RUNS`（后台低频任务可反压，但高频接入层不行）。
- **木兰落地功能点**（`mulan-iot`）：
  - **高频遥测管线**：队列满时采用“自定义丢弃最旧遥测 + 指标计数告警”策略，绝不能用 `CallerRunsPolicy` 拖死 EMQX 接收线程。
  - **关键控制指令/告警落库**：绝不能静默丢弃，队列满时走 `AbortPolicy` 明确返回 503/限流错误或降级落本地消息表。

#### [W3-D3 · S02-D4] 快慢任务隔离（舱壁模式 Bulkhead）
- **核心知识点**：共享线程池被慢 IO（第三方 HTTP、大文件转存）打满导致核心快接口雪崩；按业务 SLA 拆分为独立线程池。
- **ContiNew 已有参考**：`application.yml` 已把 `task-pool` 与 `schedule-pool` 物理隔离，但 `@Async` 默认共用同一个 `task-pool`（`DatabaseLogDao` 也在用！）。
- **木兰落地功能点**（`mulan-iot` & `mulan-task`）：
  - 彻底隔离三大慢任务池，绝不共用默认 `@Async` 池：
    1. `zlmMediaArchiveExecutor`（`ZlmWebhookController#on-record-mp4` 大录像转存 MinIO/S3，极慢 IO）
    2. `djiExternalApiExecutor`（大疆上云飞行区同步、洪瑞 AI `add_stream` 回调，外部弱网可能超时）
    3. `reportGenerateExecutor`（`TaskReportController#generate` 汇总生成巡检报告并上传 S3）

#### [W3-D4 · S02-D5] 并行查询与超时
- **核心知识点**：`CompletableFuture` 编排（`supplyAsync` / `allOf` / `orTimeout` / `completeOnTimeout` / `exceptionally`）、禁止使用默认 `ForkJoinPool.commonPool()` 执行阻塞 IO、总预算超时控制。
- **ContiNew 已有参考**（极佳反面+正面教材！）：
  - `continew-system/src/main/java/top/continew/admin/auth/service/impl/AuthTokenServiceImpl.java`（第 250-264 行）：登录时用 `CompletableFuture.supplyAsync` 并行查权限、角色、密码过期天数，再 `allOf().join()`。**注意观察它的潜在改进点**：未传自定义线程池（走了公共 ForkJoinPool）且未设单个任务超时！
- **木兰落地功能点**（`mulan-task`）：
  - 实现 `OrderSortieController#replay`（`GET /mulan/task/sortie/{id}/replay` 过程回放聚合）：使用专用查询池并行拉取 ① 架次权威指标、② 分区遥测轨迹、③ 关联空域/巡检告警、④ 关联媒体列表，并设置整接口超时预算与非核心项（如媒体签名 URL）降级返回。

---

### 第 3 学习周（S03）：限流停机、诊断与联合索引

#### [W3-D5 · S03-D1] 并发限制与停机
- **核心知识点**：`Semaphore` 限制外部依赖最大并发度（即使开启虚拟线程也必须用信号量保护数据库连接池和外部 API）、两阶段优雅停机（`shutdown` → `awaitTermination` → `shutdownNow`）。
- **ContiNew 已有参考**：`application.yml` 中 `await-termination: true`、`await-termination-period: 30s`。
- **木兰落地功能点**（`mulan-iot`）：
  - 对洪瑞 AI 旁路接口（`add_stream`/`remove_stream`）和大疆云端 API 调用加 `Semaphore` 并发上限，防止瞬时多架次起飞打爆第三方服务。
  - 实现遥测消费管线 `@PreDestroy` 优雅刷盘：停机时先停止接入新消息 → 排空有界队列最后一批遥测 → 刷盘入 PG 后再退出。

#### [R3 · S03-D2] 准备服务与数据库联调
- **木兰联动动作**：使用 `mulan-backend-continew/docker/docker-compose-postgis.yml` 启动 PostgreSQL 16 + PostGIS 3.4 与 Redis，启动 `ContiNewAdminApplication` 验证 Liquibase 自动建完 `mulan_*` 全部 14 张表及分区表，调通 `GET /mulan/asset/dock`。

#### [W4-D4 · S03-D3] Arthas 诊断
- **核心知识点**：`trace` 定位慢方法耗时分布、`watch` 观测入参/返回值/异常、`thread -n 3` / `thread -b` 找高 CPU 与阻塞线程、`jad` 反编译确认线上生效代码。
- **ContiNew 已有参考**：`application-dev.yml` 配置了 `p6spy` SQL 日志打印，与 Arthas 结合可快速区分“慢在 Java 逻辑还是慢在 PostGIS SQL”。
- **木兰落地功能点**（全模块通用排障）：
  - 启动 `ContiNewAdminApplication`，用 Arthas `trace` 实测 `DockController#covering`（PostGIS `ST_DWithin`）或 `AirspaceZoneController#check-point` 的逐层耗时，建立基线记录。

#### [W3-D6 · S03-D4] 设备详情聚合（4h 核心大课）
- **核心知识点**：多源并行聚合（DB 台账 + Redis 在线快照 + 实时遥测/最新告警）、部分失败容错（主数据强依赖，附属数据降级标注 `degraded=true`）、整体 deadline 控制。
- **ContiNew 已有参考**：`AuthTokenServiceImpl.java` 第 250-264 行 + `BaseServiceImpl.java`。
- **木兰落地功能点**（`mulan-iot` & `mulan-asset`）：
  - 实现 `RealtimeController#snapshot`（`GET /mulan/iot/realtime/snapshot`）：聚合当前用户部门权限内的 `mulan_drone` 台账 + Redis 近 30 秒在线状态 + 最新遥测帧与 `highWaterRev`。
  - 同步优化 `OrderSortieController#replay` 聚合接口，演练当 Redis 或 MinIO 人为延迟 3 秒时，接口仍能在 800ms 内返回主数据并优雅降级。

#### [W5-D1 · S03-D5] 联合索引
- **核心知识点**：B+ 树最左前缀原则、等值列在前范围列在后、覆盖索引（Index-Only Scan）减少回表、区分度与排序字段选择。
- **ContiNew / 木兰已有参考**（直接对照 `mulan_postgis_schema.sql`！）：
  - `idx_mulan_telemetry_sortie_time (sortie_id, is_primary, sample_time_ms)`
  - `idx_mulan_telemetry_drone_time (drone_code, sample_time_ms)`
  - `idx_mulan_task_dept_scene (dept_id, scene_type, status)`
  - `idx_mulan_air_alarm_dept_time (dept_id, create_time)`
- **木兰落地功能点**（`mulan-airspace`）：
  - 实现 `FlightTelemetryController#sortie/{sortieId}` 与 `#drone/{droneCode}/recent`，并在 PostgreSQL 中执行 `EXPLAIN (ANALYZE, BUFFERS)` 验证是否命中 `idx_mulan_telemetry_sortie_time`、`idx_mulan_telemetry_drone_time` 以及分区裁剪（Partition Pruning）。

---

### 第 4 学习周（S04）：MVCC、AOP、事务、迁移/TraceId 与 Redis 结构

#### [W5-D3 · S04-D1] MVCC 与隔离级别
- **核心知识点**：ReadView / 快照读 vs 当前读、RC（每条语句新快照）vs RR（事务首次读固定快照）、幻读与不可重复读。
- **额外必知（PG 关键差异）**：PostgreSQL 默认隔离级别是 **Read Committed**（MySQL 默认 RR），依靠元组头 `xmin`/`xmax` 实现 MVCC。
- **ContiNew 已有参考**：`continew-system` 各 ServiceImpl 的 `@Transactional` 默认使用数据库默认隔离级别。
- **木兰落地功能点**（`mulan-airspace` & `mulan-task`）：
  - 实现 `AirspaceApprovalController#approve` / `reject` / `revoke` 与 `AirspaceAlarmController#handle`：在并发审批/并发处置场景下，单纯先 `SELECT status` 再 `UPDATE` 存在丢失更新，必须改用 **条件乐观更新** `UPDATE ... SET approval_status = 'APPROVED' WHERE id = ? AND approval_status = 'PENDING'` 并校验影响行数 `== 1`。

#### [W7-D3 · S04-D2] AOP 与生命周期
- **核心知识点**：Spring Bean 生命周期（实例化 → 属性填充 → Aware → `BeanPostProcessor` → 初始化 → 代理包装 → 销毁）、`@Aspect` 切面顺序、`@Around` 环绕通知与异常透传。
- **ContiNew 已有参考**（极佳生产代码！）：
  - `@Log` 操作日志切面 + `continew-server/src/main/java/top/continew/admin/config/log/DatabaseLogDao.java`（拦截 Controller 异步落库 `sys_log`）。
  - `continew-common/src/main/java/top/continew/admin/common/base/controller/BaseController.java`（CRUD 前置权限校验）。
- **木兰落地功能点**（`mulan-iot`）：
  - 为 `DjiCloudController` 的三大控制端点（`/control/flight`、`/control/payload`、`/maintain/dock-cmd`）设计自定义切面（如 `@DeviceCommandAudit`），自动记录指令类型、请求载荷、响应载荷、耗时 `duration_ms`、成功/失败状态并落库 `mulan_device_command_log`，避免在每个控制方法里重复写审计样板代码。

#### [W7-D2 · S04-D3] 事务回滚
- **核心知识点**：默认仅回滚 `RuntimeException`/`Error`（必须显式写 `@Transactional(rollbackFor = Exception.class)`）、同类自调用失效、`try-catch` 吞异常不回滚、事务传播行为（`REQUIRED` vs `REQUIRES_NEW`）、**事务提交后事件（`TransactionSynchronization.afterCommit`）避免外部 HTTP 慢调用拖长事务或回滚后发出去收不回**。
- **ContiNew 已有参考**：
  - `continew-system/src/main/java/top/continew/admin/system/service/impl/RoleServiceImpl.java`、`UserServiceImpl.java`（全部标 `@Transactional(rollbackFor = Exception.class)`）。
- **木兰落地功能点**（`mulan-airspace` & `mulan-task` — 直接对应 `MULAN_API_DESIGN.md` 硬要求！）：
  - `AirspaceZoneServiceImpl`：增/改/删空域后，**必须通过 `TransactionSynchronization.afterCommit` 异步调用 `DjiCloudInternalApi` 同步大疆飞行区**（绝不在事务内做大疆 HTTP 调用）。
  - `AirspaceAlarmController` / `InspectionAlarmController`：告警严格遵循 **先落库拿雪花 ID → 事务提交后再推送 EMQX `mulan/iot/view/dept/{deptId}/alarm`**。
  - `OrderController#start`：强校验审批 → 创建架次 → 推进父任务状态在同一事务提交，提交后再触发下发大疆真航线。

#### [W7-D5 · S04-D4 上] Flyway 与 TraceId
- **核心知识点**：数据库 Schema 版本化迁移原理（历史表、checksum 校验、禁止修改已上线脚本）、MDC / `X-Trace-Id` 全链路日志关联与跨线程透传。
- **ContiNew 已有参考**：
  - 数据库迁移：`continew-server/src/main/resources/db/changelog/db.changelog-master.yaml` 与 `mulan_postgis_schema.sql`（Liquibase 与 Flyway 思想同源）。
  - 链路追踪：`continew-server/src/main/resources/config/application.yml` 第 194-200 行 `continew-starter.trace`（`trace-id-name: X-Trace-Id`、TLog）+ `DatabaseLogDao.java` 中的 `TraceProperties`。
- **木兰落地功能点**（`continew-server` & `mulan-iot`）：
  - 后续木兰任何新增表/字段/索引（如本地消息表 `mulan_outbox_event`），按 Liquibase 规范追加 `-- changeset mulan:6` 到变更集。
  - 在 `mulan-iot` 处理 MQTT 回调或异步遥测/指令线程时，手动注入并清理 `traceId`（或用消息自带的 `tid`/`bid`），让一条无人机指令从 HTTP 下发 → MQTT 发出 → 异步回执在日志中可一键串查。

#### [W5-D5 · S04-D4 下] 深分页
- **核心知识点**：`OFFSET 100000 LIMIT 20` 导致回表扫描并丢弃大量行；改用 **游标分页 / Seek Pagination**（`WHERE (sample_time_ms, id) > (?, ?) ORDER BY sample_time_ms, id LIMIT 200`）或延迟关联。
- **ContiNew 已有参考**：`application.yml` 中 `mybatis-plus.extension.pagination` 默认走 `LIMIT/OFFSET` 分页（适合后台千级台账，不适合百万级遥测/告警表）。
- **木兰落地功能点**（`mulan-airspace` & `mulan-task`）：
  - 为 `FlightTelemetryController` 轨迹分页导出、`mulan_airspace_alarm` / `mulan_device_command_log` 历史记录查询提供基于 `(create_time, id)` 或 `(sample_time_ms, id)` 的游标分页接口，实测对比 `OFFSET 50000` 与游标查询的 `EXPLAIN ANALYZE` 耗时。

#### [W6-D1 · S04-D5] Redis 数据结构
- **核心知识点**：String / Hash / List / Set / ZSet 底层编码与复杂度、过期键惰性+定期删除、用 ZSet 做延迟/到期任务队列、用 List/Stream 做定长环形缓冲。
- **ContiNew 已有参考**：`continew-server/src/main/java/top/continew/admin/controller/CaptchaController.java`、`AccountLoginHandler.java` 中 `RedisUtils` 的常规 KV 与 TTL 用法。
- **木兰落地功能点**（`mulan-iot` — 直接对应 `MULAN_API_DESIGN.md`！）：
  - **List 定长环形缓冲**：为每台在线无人机维护 300 点遥测环形列表（`RPUSH` + `LTRIM -300 -1` + `EXPIRE`），支撑 `RealtimeController#gap-fill`（断线补帧查询 `rev > fromRev`）。
  - **Hash / String**：存无人机最新状态快照（`mulan:iot:snapshot:{droneCode}`，带 30s~60s TTL）与前端 10 分钟短期 EMQX 凭证（`mulan:iot:emqx:web:{username}`）。
  - **ZSet**：维护“指令下发超时待巡检队列”（score 为超时时间戳），定时扫描超时未回执的控制指令置为 `TIMEOUT`。

---

### 第 5 学习周（S05）：缓存高并发与分布式一致性

#### [W6-D2 · S05-D1] 穿透与击穿
- **核心知识点**：缓存穿透（查不存在 key，布隆过滤器 / 缓存短 TTL 空值）、缓存击穿（热点 key 过期瞬间并发回源，互斥锁 / 逻辑过期）、缓存雪崩（随机 TTL 抖动）。
- **ContiNew 已有参考**：
  - `continew-system/src/main/java/top/continew/admin/system/api/UserApiImpl.java`（`@Cached(cacheType = CacheType.BOTH)`）
  - `continew-system/src/main/java/top/continew/admin/system/service/impl/OptionServiceImpl.java`
- **木兰落地功能点**（`mulan-iot` & `mulan-airspace`）：
  - `EmqxWebhookController#authn`：恶意伪造大量不存在的 `rc_sn` 发起 EMQX 连接认证会打穿 PostgreSQL `mulan_rc_credential`！落地 **短 TTL 空值缓存（如 60s）** 防穿透。
  - `AirspaceZoneServiceImpl`：高频遥测围栏碰撞检测读取生效禁飞区列表，用本地+Redis 二级缓存 + 互斥加载防击穿。

#### [W6-D4 · S05-D2] 分布式锁过期
- **核心知识点**：锁超时续期（Redisson Watchdog 看门狗机制）、防误删他人锁（校验锁持有者 token + Lua 原子解锁）、锁粒度最小化、主从切换锁失效边界认知。
- **ContiNew 已有参考**：`application-dev.yml` 已启用 `spring.data.redisson.enabled: true`，可直接注入 `RedissonClient`。
- **木兰落地功能点**（`mulan-iot` & `mulan-task` — 直接对应 `MULAN_API_DESIGN.md`！）：
  - **Active Leader 选主**（`mulan-iot` 后台消费管线）：多实例部署时用 Redisson 分布式锁（含看门狗续期）保证同一时刻仅有一个 Leader 节点订阅大疆源头 EMQX 机巢事件，防止告警和遥测被重复消费。
  - **机巢/无人机起飞互斥锁**（`mulan-task` `OrderController#start`）：按 `droneId`/`dockId` 加锁，防止两张工单同时对同一架无人机并发下发起飞指令。

#### [R4 · S05-D3] 事务回滚与并发缓存回归验证（4h）
- **木兰联动动作**：在 `mulan-backend-continew` 中针对 `AirspaceZoneServiceImpl` 与 `RcCredentialServiceImpl` 写并发集成测试，实测“DB 事务回滚时不污染 Redis 缓存”以及“并发更新围栏时的缓存最终一致性”。

#### [W6-D7 · S05-D4 / S05-D5] 缓存一致性（4h 核心大课）
- **核心知识点**：Cache-Aside（先更新 DB 再删缓存）、延迟双删局限、版本号/单调递增 `rev` 防旧值覆盖新值、多 JVM 本地缓存失效广播。
- **ContiNew 已有参考**：
  - `continew-server/src/main/resources/config/application-dev.yml`：`jetcache.remote.default.broadcastChannel: ${spring.application.name}`（Redis Pub/Sub 通知其他 JVM 失效本地 Caffeine）。
  - `continew-system/src/main/java/top/continew/admin/system/service/impl/RoleServiceImpl.java`（第 155-156 行 `@Transactional` + `@CacheInvalidate`）与 `UserServiceImpl.java`（第 233-234 行）。
- **木兰落地功能点**（`mulan-iot` & `mulan-airspace`）：
  - `mulan-iot` **设备最新遥测快照缓存**：严格比较 `sample_time_ms` / `rev` 单调递增，用 Redis Lua 脚本保证**只允许更新时间戳更大的帧覆盖快照**，彻底消除并发乱序写旧值覆盖新值。
  - `mulan-airspace` **生效禁飞区缓存**：修改 `mulan_airspace_zone` 后在 `afterCommit` 触发 JetCache `@CacheInvalidate` 广播失效全部节点本地缓存。

---

### 第 6 学习周（S06）：EMQX 与双向设备控制（`mulan-iot` 黄金核心周！）

#### [W9-D1 · S06-D1] EMQX 与 MQTT
- **核心知识点**：MQTT Publish/Subscribe、QoS 0/1/2 投递语义与开销取舍（高频遥测用 QoS 0，控制指令与告警用 QoS 1 + 业务幂等）、Clean Session、Retained 消息、LWT 遗嘱消息。
- **ContiNew / 木兰已有参考**：
  - `mulan-modules/mulan-iot/src/main/java/top/continew/admin/mulan/iot/config/MulanIotProperties.java`（已定义 `Emqx` 与 `Dji` 配置项）。
- **木兰落地功能点**（`mulan-iot`）：
  - 建立 **EMQX 长连接异步发布客户端**（替代 HTTP `/api/v5/publish`），规划并固化木兰 Topic 体系与 QoS 分级：
    - 遥测推送（`mulan/iot/view/dept/{deptId}/telemetry`）：QoS 0
    - 告警推送（`mulan/iot/view/dept/{deptId}/alarm`）：QoS 1
    - 设备控制指令与回执：QoS 1 + `tid`/`bid` 幂等键

#### [W9-D3 · S06-D2] 设备认证与权限
- **核心知识点**：EMQX HTTP AuthN/AuthZ Webhook、Fail-Closed（默认拒绝）安全原则、密钥哈希存储（明文不落库）、按部门/设备归属的最小权限 Topic ACL。
- **ContiNew / 木兰已有参考**（骨架已就位！）：
  - `mulan-modules/mulan-iot/src/main/java/top/continew/admin/mulan/iot/controller/IotGatewayController.java`（已有 `/realtime/grant`、`/emqx/authn`、`/emqx/authz` 占位）。
  - `mulan-modules/mulan-iot/src/main/java/top/continew/admin/mulan/iot/service/impl/RcCredentialServiceImpl.java` + 表 `mulan_rc_credential`。
- **木兰落地功能点**（`mulan-iot`）：
  - 完整实现 `RcCredentialController`（签发 SHA-256 摘要密钥、`/activate` 遥控器激活）。
  - 完整实现 `RealtimeController#grant`（签发 10 分钟短期 `web_*` 凭证写 Redis）。
  - 完整实现 `EmqxWebhookController#authn` & `#authz`（区分服务账号、`web_*` 只读订阅本部门、`rc_*` 仅发自身 `rcSn` 遥测，异常一律 `deny`）。

#### [W9-D4 · S06-D3] 断线重连
- **核心知识点**：长连接心跳 KeepAlive、自动重连退避（指数退避 + 随机抖动）、重连后自动重新订阅 Topic、断线期间数据补齐。
- **ContiNew 已有参考**：`MulanIotProperties.java` 的 EMQX/DJI Broker 配置。
- **木兰落地功能点**（`mulan-iot`）：
  - 实现**大疆源头 EMQX 只读订阅客户端**的自动重连 + 重连后自动重新遍历 `mulan_dock` 重新订阅全部机巢事件。
  - 实现 `RealtimeController#gap-fill`（`GET /mulan/iot/realtime/gap-fill?droneCode=&fromRev=`），前端 WebSocket/MQTT 闪断重连后从 Redis 300 点环形缓冲无损补帧。

#### [W9-D5 · S06-D4] 设备影子与回执
- **核心知识点**：Desired（期望状态）vs Reported（上报状态）vs Delta（差异）、版本号冲突校验、区分“网络层 PUBACK 确认”与“业务层设备执行回执”。
- **木兰落地功能点**（`mulan-iot`）：
  - 在 Redis + `mulan_device_command_log` 基础上设计无人机/机巢轻量级状态影子（记录期望飞行模式/载荷状态与最新上报状态），并将大疆/遥控器上报回执匹配回对应的 `command_log` 更新 `exec_status`（`SENT -> ACKED -> SUCCEEDED / FAILED / TIMEOUT`）和 `duration_ms`。

#### [W9-D6 · S06-D5] 双向设备控制（4h 核心大课）
- **核心知识点**：控制闭环（下发 → 幂等键 → 传输确认 → 设备防重执行 → 乱序/错设备/迟到回执过滤 → 终态状态机不可逆）。
- **木兰落地功能点**（`mulan-iot` — 完整打通 `DjiCloudController`！）：
  - 实现 `/control/flight`（起飞/悬停/继续/返航/指点/终止）、`/control/payload`（云台/载荷/喊话）、`/maintain/dock-cmd`（机场运维指令）。
  - 严格落地：指令先落 `mulan_device_command_log`（状态 `SENT`）→ 经长连接发布 → 校验回执里的 `deviceSn` + `commandId`（拦截错设备回执与已终态后的迟到回执）→ 推进至终态。

---

### 第 7 学习周（S07）：高频遥测入库流水线（Kafka / 异步削峰）

#### [W10-D1 · S07-D1] Kafka 分区
- **核心知识点**：Topic 与 Partition 并发模型、按业务 Key（`droneCode`）哈希路由保证**单机有序**、分区数与消费组并发度关系、热点 Key 倾斜识别。
- **木兰落地功能点**（`mulan-iot` → `mulan-airspace`）：
  - 设计遥测异步管道的分区路由策略：无论是本地多桶有界队列（单机版）还是接入 Kafka Topic `mulan.flight.telemetry`（集群版），均按 **`droneCode`（无人机 SN）分片路由**，保证同一架无人机的连续轨迹点按序经过 5 秒滑窗比对与围栏检测。

#### [W10-D2 · S07-D2] 消费可靠性
- **核心知识点**：At-Least-Once（至少一次）+ **消费端业务幂等** = 端到端精确一次效果；先业务落库再提交 Offset（防漏写），禁止自动提交引发丢数据。
- **木兰已有参考**：
  - `mulan_postgis_schema.sql` 已提前建好唯一约束：`uk_mulan_telemetry_session_seq (data_source, source_session_id, seq_no, sample_time_ms)`！
- **木兰落地功能点**（`mulan-airspace`）：
  - 在 `AirspaceInternalApi#batchIngestTelemetry` 实现中落地幂等批量写入：`INSERT INTO mulan_flight_telemetry (...) VALUES ... ON CONFLICT (data_source, source_session_id, seq_no, sample_time_ms) DO NOTHING`，彻底保证重复投递/消费重启不产生重复轨迹点。

#### [W10-D4 · S07-D3] 批量写入与死信
- **核心知识点**：微批聚合（按条数阈值 OR 时间窗口触发刷盘）、批量中单条脏数据隔离（逐条降级 + 投递死信队列 DLQ，不阻塞正常数据）。
- **木兰落地功能点**（`mulan-iot` + `mulan-airspace` — 直接对应 `MULAN_API_DESIGN.md`！）：
  - 实现 **1 秒 / 200 条微批刷盘器**：正常批次一次批量入 PG；若批次中出现非法经纬度/畸形 JSON 导致批量失败，拆分为单条重试，将毒丸消息写入死信表/死信 Topic 并告警，保障其余 199 条正常轨迹顺利落库。

#### [W10-D5 · S07-D4] 遥测积压
- **核心知识点**：Consumer Lag 监控、消费积压根因排查（慢 DB / 外部同步调用 / 分区不足）、应急恢复策略（降级非核心计算、扩并发、跳过过期快照更新但保历史入库）。
- **木兰落地功能点**（`mulan-iot`）：
  - 在遥测消费管线中区分 **实时热路径（Redis 快照 + EMQX 推前端）** 与 **历史冷路径（微批写 PG）**：当 PG 入库出现积压时，通过独立队列隔离保证前端地图实时轨迹不卡顿；并提供积压指标（队列深度 / Lag）与动态降采样开关。

#### [W10-D6 · S07-D5] 遥测全链路（4h 里程碑大课）
- **核心知识点**：端到端串联（接入 → 校验 → 离地入库门禁 → 实时快照 & 300 点环 → 电子围栏实时碰撞告警 → 异步微批入分区表 → 重启对账）。
- **木兰落地功能点**（`mulan-iot` + `mulan-airspace` + `mulan-task`）：
  - 完整打通木兰**高频遥测全链路**，并用真实模拟无人机按 `A:3, B:3, A:3, A:1` 乱序+重复场景做端到端集成测试：核对 `mulan_flight_telemetry` 精确行数、Redis 快照版本与 300 点环、以及闯入禁飞区触发 `mulan_airspace_alarm` 的完整证据。

---

### 第 8 学习周（S08）：容量、补偿与行锁

#### [W13-D2 · S08-D1] 容量估算
- **核心知识点**：从业务规模反推 QPS / 带宽 / 磁盘增量 / Redis 内存 / 连接池与分区大小（含峰值系数 3x~5x）。
- **木兰落地功能点**：
  - 为木兰平台产出《低空遥测与视频台账容量测算表》：按 N 架无人机并发飞行 × 5Hz 上报频率，精确估算 ① `mulan_flight_telemetry` 单月分区磁盘占用、② Redis 300 点环形缓冲内存占用、③ HikariCP 20 连接配额与微批写入 TPS 余量。

#### [R5 / R6 / R7 · S08-D2 / S08-D4] 消息去向核对与故障补偿演练
- **木兰联动动作**：在木兰本地联调环境中模拟“PG 临时重启 / EMQX 断连 / 应用强杀”，核对未刷盘批次、幂等重试与最终对账结果。

#### [W12-D3 · S08-D3] 本地消息表（Transactional Outbox）
- **核心知识点**：解决“写 DB + 发 MQ/调第三方 HTTP”双写不一致；在同一本地事务内写业务表 + Outbox 表，后台定时任务（带锁/幂等）扫描推送并重试至成功。
- **ContiNew 已有参考**：
  - `continew-server/src/main/java/top/continew/admin/job/NoticePublishJob.java`（定时扫描待发布记录）
  - `continew-plugin/continew-plugin-schedule`（Snail Job 分布式定时任务）
- **木兰落地功能点**（`mulan-airspace` & `mulan-iot`）：
  - 新增 `mulan_outbox_event` 表（走 Liquibase）：为 **自定义禁飞区同步大疆**（`AirspaceZoneController`）、**ZLM 录像转存 S3 失败补偿**（`ZlmWebhookController#on-record-mp4`）、**告警推 EMQX 失败补偿** 提供可靠的最终一致性兜底，彻底告别“进程崩溃后 `afterCommit` 异步任务丢失”。

#### [W5-D4 · S08-D5] 行锁与死锁
- **核心知识点**：排他锁（`FOR UPDATE`）、锁等待图与死锁检测、**按固定顺序加锁**避免 AB-BA 死锁、尽量缩小事务范围避免长事务持锁。
- **ContiNew / 木兰落地功能点**（`mulan-task`）：
  - 在 `TaskController#terminate`（终止任务同时取消多张未执行工单 + 收口架次 + 撤回审批）以及 `OrderController#dispatch`（批量锁定/改派无人机与机巢）中，统一按 `ORDER BY id ASC` 固定顺序更新行记录，防止并发操作引发 PostgreSQL 死锁（`40P01 deadlock detected`）。

---

### 第 9 学习周（S09）：JVM 内存、堆泄漏与可观测性

#### [W4-D2 · S09-D1] 内存异常辨别
- **核心知识点**：区分 `Heap space`、`Metaspace`、`Direct buffer memory`、`unable to create native thread`、`StackOverflowError` 五类错误特征与触发路径。
- **ContiNew 已有参考**：`application.yml` 中 Undertow 开启 `direct-buffers: true`（使用堆外直接内存）。
- **木兰落地功能点**（`mulan-iot`）：
  - 检查 `ZlmWebhookController#on-record-mp4`（流式转存防堆 OOM）、`DjiCloudController#waylines/upload-geojson`（大航线 KMZ 打包防堆峰值）及 Undertow/Netty 直接内存上限配置（`-XX:MaxDirectMemorySize`）。

#### [W4-D7 · S09-D2] 堆内存泄漏（4h）
- **核心知识点**：GC Roots 可达性分析、`jmap -dump` / `-XX:+HeapDumpOnOutOfMemoryError`、用 MAT/VisualVM 看 Dominator Tree 与 Retained Heap、静态集合/未清理 ThreadLocal/无上限缓存三大经典泄漏源。
- **木兰落地功能点**（`mulan-iot`）：
  - 专项审计并压测 `mulan-iot` 内的三大内存数据结构：① **5 秒双源遥测滑窗 Map**（验证离线无人机记录是否被定时驱逐）、② **设备会话注册表**（验证断线后引用是否彻底释放）、③ **EMQX/ZLM 回调线程中的 `TenantContextHolder`/`UserContextHolder`**（验证 100% 清理无残留）。

#### [W7-D7 · S09-D3 / S09-D4] 监控与日志（4h）
- **核心知识点**：Spring Boot Actuator（`health`/`metrics`/`prometheus`）、Micrometer 自定义指标（Counter/Gauge/Timer）、结构化日志与敏感字段脱敏。
- **ContiNew 已有参考**：
  - `continew-server/src/main/resources/config/application-dev.yml`（`logging.level`、`access-log`）
  - `continew-system/src/main/java/top/continew/admin/auth/controller/AuthController.java`（`@Log(excludes = ...)` 排除敏感体）
- **木兰落地功能点**（`continew-server` & `mulan-iot`）：
  - 为 `mulan-iot` 暴露 Micrometer 业务指标：在线无人机数（Gauge）、遥测吞吐/丢弃数（Counter）、指令下发到回执延迟 P95/P99（Timer）、EMQX 连接健康探针（`HealthIndicator`）。
  - 审计 `RcCredentialController` 与 `EmqxWebhookController` 日志，确保 `deviceSecret`、`X-ZLM-Hook-Secret` 绝不打印明文。

#### [W3-D7 · S09-D5 / S10-D1] 线程池监控（4h）
- **核心知识点**：活跃线程数、队列堆积量、拒绝次数、任务排队等待时间 vs 实际执行时间分离观测。
- **木兰落地功能点**（`mulan-iot` & `mulan-task`）：
  - 为木兰自定义的所有隔离线程池（遥测消费、ZLM 录像转存、大疆外部 API、巡检报告生成）绑定 Micrometer `ExecutorServiceMetrics`（或自定义监控包装器），输出队列使用率与拒绝告警日志。

---

### 第 10 学习周（S10）：性能压测、慢 SQL 与弱网控制

#### [W10-D7 · S10-D2] 可靠性与性能报告（4h）
- **核心知识点**：基准测试三要素（硬件/参数环境、稳定样本量、P50/P95/P99 与错误率）、预热后采样、优化前后同条件 A/B 对比。
- **木兰落地功能点**（`mulan-iot` + `mulan-airspace`）：
  - 对木兰遥测入库管线做基准压测：对比“逐条写 PG + 单条写 Redis” vs “200 条微批写 PG + Redis Pipeline 写快照/300 点环”，产出带 P95/P99 与 DB CPU 曲线的真实性能对比报告。

#### [W5-D6 · S10-D3 / S10-D4] 慢 SQL（4h）
- **核心知识点**：慢查询日志、`EXPLAIN (ANALYZE, BUFFERS)` 读懂 Seq Scan / Index Scan / Bitmap Heap Scan / Nested Loop、统计信息过期（PG `ANALYZE`）、空间索引 GIST 失效排查。
- **ContiNew 已有参考**：`application-dev.yml` 已接入 `p6spy`，可直接观察每条 SQL 真实耗时。
- **木兰落地功能点**（`mulan-airspace` & `mulan-task`）：
  - 造 10 万条 `mulan_airspace_alarm` 与 100 万条 `mulan_flight_telemetry` 测试数据，逐一用 `EXPLAIN (ANALYZE, BUFFERS)` 调优：
    1. `AirspaceZoneController#viewport`（`ST_Intersects` 是否走 GIST `idx_mulan_zone_geom`）
    2. `FlightTelemetryController#drone/{droneCode}/recent`（是否触发 `mulan_flight_telemetry` 分区裁剪）
    3. `InspectionAlarmController#stats`（按时间/部门/类别聚合是否需补复合索引）

#### [W14-D2 · S10-D5] 弱网控制设计
- **核心知识点**：弱网环境下的断点续传、离线缓存批量补传、固件 OTA 分批灰度与安全门禁（防飞行中误升级坠机）、幂等状态机。
- **木兰落地功能点**（`mulan-iot` — 直接对应 `MULAN_API_DESIGN.md` 两处核心接口！）：
  1. `RcCredentialController#telemetry/batch`（`POST /mulan/iot/rc/telemetry/batch`）：弱网断连恢复后，遥控器批量补传离线遥测，后端按 `(data_source, source_session_id, seq_no, sample_time_ms)` 幂等落库，且**不覆盖 Redis 中更新的实时快照**。
  2. `DjiCloudController#maintain/firmware/upgrade`（`POST /mulan/iot/dji/maintain/firmware/upgrade`）：固件 OTA 升级**强校验目标无人机当前无在飞架次**（通过 `TaskSortieInternalApi` 检查），并记录升级任务状态支持失败回滚/重试。

---

### 第 11 学习周（S11 · R8–R13）：独立重建、排障与答辩

- **R8（盲查慢接口）**：在木兰项目中随机注入慢点（如关闭 Redis Pipeline、去掉分区裁剪条件或给大疆同步加 2s 延迟），30 分钟内用 p6spy + Arthas + `EXPLAIN ANALYZE` 定位并修复。
- **R9 / R10 / R13（架构白板与模拟面试）**：直接以 **“木兰低空平台 V4（ContiNew Admin + PostGIS + EMQX + 高频遥测/指令闭环）”** 作为核心简历项目进行 3 分钟概述 + 15 分钟架构白板 + 30 分钟追问。
- **R11（空环境闭卷重建）**：用干净的新库（如 `mulan_cloud_verify`）跑通 Liquibase 全量初始化 → 建资产 → 审批空域 → 激活遥控器 → 上报遥测 → 触发围栏告警 → 下发控制指令并收口回执。
- **R12（限时排障）**：演练“遥测入库积压 / 告警未推送前端 / 重复工单起飞”三类真实故障。

---

## 3. 第二阶段进阶全覆盖（S12–S24，其余 49 课 1 对 1 映射表）

> 第 12–24 学习周将补齐深层 JVM、存储运维、Netty 底层协议、Spring 工程化、分布式微服务治理与架构答辩。**每一课同样绑定到 ContiNew / 木兰的真实位置**（注：单机 ContiNew 暂未拆微服务时，W11–W12 对应“ContiNew 现有单机等价机制 + 未来拆分 `mulan-iot` 独立微服务的演进设计”）。

### 模块 2 进阶：锁、GC 与 JVM 深度诊断（S12–S13）

| 课号与周序 | 核心知识点 | ContiNew 已有参考位 | 木兰低空平台落地 / 观测点 |
| :--- | :--- | :--- | :--- |
| **W2-D2** (S12-D2) | JOL 对象头 Mark Word、偏向/轻量/重量级锁膨胀 | `CrudApiPermissionPrefixCache` 等高频读取场景 | 用 JOL 分析 `FlightTelemetryDO` / 滑窗帧对象内存布局，评估 10 万条缓存对象的堆内存开销与压缩指针影响 |
| **W2-D3** (S12-D3) | `ReentrantLock`、AQS CLH 同步队列、公平/非公平锁与超时中断 | 虚拟线程配置 `spring.threads.virtual.enabled: true` | **重要落地**：在虚拟线程环境下，`mulan-iot` 会话与滑窗临界区优先用 `ReentrantLock`（`tryLock` 超时）替代 `synchronized`，避免载体线程 Pinning |
| **W2-D7** (S12-D4) | 线程死锁复现、`jstack` / Arthas `thread -b` 定位死锁链 | `ContiNewAdminApplication` 运行态线程转储 | 审查 `mulan-iot` 会话表 + 滑窗表双锁操作，编写锁顺序规范并用 `jstack` 演练死锁检测 |
| **W4-D1** (S12-D5) | 分代回收、对象晋升老年代、大对象直进老年代、Survivor 空间 | `application.yml` 中 `mulan-iot` 高频对象分配场景 | 压测高频遥测反序列化（JSON → DTO），通过 `-Xlog:gc*` 观测 Young GC 频率与大报文（KMZ/GeoJSON）直接晋升老年代现象 |
| **W4-D3** (S13-D1) | G1 vs ZGC 停顿特征与吞吐取舍（JDK 17/25） | `MULAN_API_DESIGN.md` 基线为 Zulu JDK 25 | 对比 `ContiNewAdminApplication` 在 G1GC 与 Generational ZGC（`-XX:+UseZGC -XX:+ZGenerational`）下高频遥测推送的 P99 延迟抖动 |
| **W4-D5** (S13-D2) | 双亲委派机制、SPI 打破双亲委派（JDBC 驱动加载）、类加载器隔离 | `spring-boot-maven-plugin` fat-jar 的 `LaunchedClassLoader`、PostGIS/p6spy 驱动 SPI | 排查 `continew-server` 瘦包/胖包启动时 `P6SpyDriver` 与 PostgreSQL JDBC 驱动的类加载链路 |
| **W4-D6** (S13-D3/D4) | CPU 热点定位（`top -Hp` → 16 进制线程 ID → `jstack` / async-profiler 火焰图） | `ContiNewAdminApplication` 压测态 | 对 `mulan-airspace` 高频点位围栏检测（`check-point`）与 GeoJSON 解析生成火焰图，找出 CPU 热点（如重复解析几何对象，改为缓存预编译几何） |

### 模块 3 进阶：MySQL/PG 存储运维与 Redis 深入（S14–S15）

| 课号与周序 | 核心知识点 | ContiNew 已有参考位 | 木兰低空平台落地 / 观测点 |
| :--- | :--- | :--- | :--- |
| **W5-D2** (S14-D1) | 索引失效场景（对索引列用函数/表达式、隐式类型转换、前置 `%`、`OR` 不当） | `mulan_postgis_schema.sql` 所有索引定义 | 审计 `mulan-airspace` / `mulan-task` MyBatis XML 查询：确保对 `sample_time_ms` 不做时间函数包裹（如禁写 `to_timestamp(sample_time_ms/1000) >= ...`），保证分区裁剪与 B-Tree 索引生效 |
| **W5-D7** (S14-D2) | 按月范围分区、提前建未来分区、冷数据归档与 `DETACH/DROP PARTITION` | `mulan_postgis_schema.sql` 中 `mulan_flight_telemetry`（已有 `2026_12`、`2027_01` 与 `default` 分区！） | **直接落地 `MULAN_API_DESIGN.md` 要求**：在 `mulan-airspace` 编写 SnailJob/定时任务，每月自动提前创建下 2 个月的 `mulan_flight_telemetry_yyyy_MM` 分区，并支持将超期冷分区 `DETACH` 归档清理 |
| **W6-D3** (S14-D3) | Redis Pipeline 合并 RTT、BigKey 危害与拆分（监控 `MEMORY USAGE`） | `application-dev.yml` Redisson 配置 | **直接落地 `MULAN_API_DESIGN.md` 要求**：遥测微批消费时用 Redisson `RBatch`（Pipeline）一次性写入多台无人机快照与 300 点环；严控单列表上限 300 防止演化成 BigKey |
| **W6-D5** (S14-D4) | Redis RDB vs AOF 持久化与数据丢失窗口、重启缓存预热 | `docker/redis/` 配置文件 | 检视 `mulan-backend-continew/docker/redis` 持久化策略；设计 Redis 重启后木兰零停机降级方案（短期 EMQX 凭证重新 `/grant`、在线快照由下一秒遥测自愈、禁飞区回源 PG 重建） |
| **W6-D6** (S15-D3/D4) | 幂等 Token / 分布式防重拦截（AOP + Redis `SET NX EX`） | `continew-server` `CaptchaController` 与 `RedisUtils` | **直接落地**：为 `TaskController#publish`、`OrderController#start`、`DjiCloudController#control/flight`、以及 SnailJob 每日克隆工单任务加上防重拦截，防止前端双击或定时任务重入导致重复起飞/重复建工单 |

### 模块 4 进阶：Spring 工程化（S15）

| 课号与周序 | 核心知识点 | ContiNew 已有参考位 | 木兰低空平台落地 / 观测点 |
| :--- | :--- | :--- | :--- |
| **W7-D1** (S15-D1) | Spring 三级缓存解决 Setter/字段循环依赖、构造器注入循环依赖无法解决、如何重构根治 | `application.yml` 第 55 行 `allow-circular-references: true` + `continew-common/api/` | 用 `AirspaceInternalApi`/`TaskSortieInternalApi`/`DjiCloudInternalApi` + 领域事件彻底消除 `mulan-modules` 间的循环依赖，目标是在木兰模块层面即使关闭循环依赖也能零报错启动 |
| **W7-D4** (S15-D2) | Spring Boot AutoConfiguration、`@ConditionalOnProperty`/`@ConditionalOnMissingBean`、`@ConfigurationProperties` | `continew-starter` 体系、`MulanIotProperties.java`（`@ConfigurationProperties(prefix = "mulan")`） | 为 `mulan-iot` 的 EMQX 客户端、DJI 客户端、ZLM 客户端加上 `@ConditionalOnProperty(prefix = "mulan.emqx", name = "enabled", havingValue = "true")`，实现无外设本地开发时各组件按开关优雅降级/可插拔 |
| **W7-D6** (S15-D5) | 统一响应体、全局异常映射、参数校验、契约测试与工程脚手架规范 | `GlobalExceptionHandler.java`、`BaseController.java`、`R.java`、`DockServiceImplTest.java` | 补齐 `mulan-airspace`、`mulan-task`、`mulan-iot` 的 DTO `@Valid` 参数校验、业务错误码契约与 MockMvc/Service 单元测试（对齐 `mulan-asset` 范本质量） |

### 模块 5 进阶：Netty、TCP 底层协议与网关抗压（S16–S18）

| 课号与周序 | 核心知识点 | ContiNew 已有参考位 | 木兰低空平台落地 / 观测点 |
| :--- | :--- | :--- | :--- |
| **W8-D1** (S16-D1 上) | TCP 三次握手/四次挥手、`TIME_WAIT`、`SO_BACKLOG`、连接生命周期事件 | Undertow `io: 8, worker: 256` + EMQX 长连接 | 排查木兰后端与 EMQX/ZLM/大疆云端之间频繁建短连接产生大量 `TIME_WAIT` 的问题，统一替换为 HTTP 连接池与 EMQX 长连接复用 |
| **W8-D2** (S16-D1 下) | TCP 流式传输、粘包与拆包、定长/分隔符/长度域解码器 | `mulan-iot` 流式通信与 WebSocket（`continew-starter.messaging.websocket`） | 若木兰后续接入非大疆自定义二进制飞控/气象传感器 TCP 协议，在 `mulan-iot` 预留基于 `LengthFieldBasedFrameDecoder` 的帧边界解析能力；同时理解 MQTT 固定头+剩余长度编码如何解决粘拆包 |
| **W8-D3** (S16-D2) | Netty `EventLoop` 单线程无锁模型、严禁在 IO 线程做阻塞操作、`IdleStateHandler` 心跳 | `application.yml` Undertow IO 线程与 Worker 线程分离配置 | 严守准则：EMQX 客户端的 `messageArrived` 回调线程只做最轻量解析并投递 `mulanTelemetryQueue`，严禁在回调线程里直接调 PG/Redis/大疆 HTTP |
| **W8-D4** (S16-D3) | Netty `ByteBuf` 引用计数（`retain`/`release`）、池化堆外内存泄漏检测 | `application.yml` Undertow `direct-buffers: true` | 若引入 Netty/Reactor Netty/Lettuce 客户端，开启 `-Dio.netty.leakDetection.level=PARANOID` 在测试环境压测验证无直接内存泄漏 |
| **W8-D5** (S16-D4) | 二进制字节序（大端/小端）、CRC 校验、位运算解包 | `mulan-iot` 传感器/遥测协议解析 | 为 `mulan-iot` 扩展自定义硬件协议适配器（如 RTK/机巢气象站二进制报文）做好字节解码与校验和防御（防脏字节导致 `IndexOutOfBoundsException`） |
| **W8-D6** (S17-D1) | Netty 接入网关完整搭建（编解码 + 心跳 + 会话表 + 业务分发） | `mulan-iot` 网关架构 | 将 W2-D6 会话表与 W8-D1~D5 组合成 `mulan-iot` 可选的 TCP/二进制设备接入适配器骨架（与 EMQX MQTT 接入并列，共用同一套遥测削峰管线） |
| **W8-D7** (S17-D2/D3) | 批量断线风暴处理（防瞬间千级离线写库打爆 DB） | `mulan-iot` `mulan_drone.online_status` 状态维护 | 机房网络抖动导致多台机巢/无人机同时触发 EMQX 断线事件时，在 `mulan-iot` 做**离线状态批量合并更新 + 延迟确认窗口（如 5s 宽限期）**，防止瞬间刷爆 DB 与误报大量离线告警 |
| **W9-D2** (S17-D4) | MQTT 共享订阅（`$share/{group}/{topic}`）与多实例水平负载均衡 | `mulan-iot` 大疆源头 EMQX 消费 | 对比“Redisson Active Leader 单例订阅” vs “EMQX `$share/mulan-backend/...` 共享订阅”两种方案，为 `mulan-iot` 后续多实例水平扩容做好路由切换设计 |
| **W9-D7** (S18-D1) | 集中重连风暴（惊群效应）、连接限流与认证缓存抗压 | `EmqxWebhookController#authn` / `#authz` + `RcCredentialServiceImpl` | 压测 500 台遥控器同时重连 `/mulan/iot/emqx/authn`：通过 **Redis 缓存凭证哈希 + 限流 + 随机退避重连指引** 防止认证回调把 PG 连接池打满 |

### 模块 6 & 7 进阶：Kafka 重平衡与分布式微服务演进（S18–S21）

| 课号与周序 | 核心知识点 | ContiNew 已有参考位 | 木兰低空平台落地 / 观测点 |
| :--- | :--- | :--- | :--- |
| **W10-D3** (S18-D2) | Kafka 消费组 Rebalance 触发条件（`max.poll.interval.ms` 超时）、增量协同重平衡 | `mulan-iot` 遥测消费者 | 设定合理的微批大小（200 条）与单批处理上限，确保消费处理耗时远小于 `max.poll.interval.ms`，避免因偶发 PG 慢查询引发反复 Rebalance 停顿 |
| **W11-D1** (S18-D3) | Nacos 服务注册与发现、临时实例心跳、本地缓存兜底 | `mulan-modules` 模块边界 + `continew-extension` 独立扩展模式 | 演进设计：当 `mulan-iot` 需要独立扩缩容时，如何将其从 `continew-server` 单体拆分为独立服务注册到 Nacos |
| **W11-D2** (S18-D4) | 配置中心动态刷新、环境/Namespace/Group 隔离、敏感配置加密 | `application.yml` / `application-dev.yml` / `application-prod.yml`（环境变量无默认值强约束）+ `MulanIotProperties` | 梳理 `mulan.*` 与数据库/Redis/JWT/ZLM Hook 密钥的配置分级：哪些可热更新（告警阈值、降采样开关），哪些必须重启/环境变量强注入 |
| **W11-D3** (S18-D5) | HTTP/Feign 连接超时 vs 读超时、超时预算逐层递减 | `mulan-iot` 调用大疆上云 API 2、ZLM API、洪瑞 AI API | **立即落地**：为 `mulan-iot` 中所有外部 HTTP 客户端显式配置 `connectTimeout`（如 2s）与 `readTimeout`（如 5s），彻底杜绝无限等待拖死线程 |
| **W11-D4** (S19-D1) | 统一网关路由、认证鉴权前置、可信代理与真实 IP 防伪造 | `SaExtensionInterceptor.java`、`OpenApiSignTemplate.java`、`application.yml` 中 `trusted-proxy-addresses` 配置 + `docker/nginx/` | 核对 `docker/nginx/` 反向代理配置与 ContiNew `trusted-proxy-addresses` / `trusted-proxy-hops`，确保 `/auth/refresh` 限流不因代理头误伤全站，同时为 `/mulan/iot/emqx/*` 与 `/mulan/iot/zlm/hooks/*` 加内网白名单 + 签名校验 |
| **W11-D5** (S19-D2) | 优雅下线与实例摘流（先注销注册中心/停接新请求 → 等在途完成 → 关资源） | `application.yml` `shutdown.await-termination: true` | 为 `ContiNewAdminApplication` 开启 `server.shutdown: graceful`，并与 `mulan-iot` 遥测刷盘 `@PreDestroy` 串联，验证 `SIGTERM` 发布零丢遥测、零 502 |
| **W11-D6** (S19-D3/D4) | 跨服务调用与分布式链路追踪（TraceId/SpanId 透传） | `continew-starter.trace`（`X-Trace-Id`、TLog） | 验证 `mulan-task` → `AirspaceInternalApi` → `DjiCloudInternalApi` 全链路 `X-Trace-Id` 贯穿，及未来拆分微服务时通过 HTTP Header 透传 `X-Trace-Id` 与 `X-Tenant-Id` |
| **W11-D7** (S20-D1) | 重试风暴放大效应、仅对幂等操作重试、指数退避 + 重试预算 | `mulan-iot` 大疆同步与 ZLM/AI 回调 | 规范木兰所有外部调用重试策略：只对幂等写（如带 `idempotencyKey` 的飞行区同步、S3 上传）做最多 2 次退避重试；**起飞/返航等非幂等飞控指令严禁自动重试** |
| **W12-D1** (S20-D2) | 限流算法（令牌桶/滑动窗口）、Sentinel/Redis 限流与降级响应 | `continew-server/src/main/java/top/continew/admin/controller/CaptchaController.java`（已落地 `@RateLimiters` 多级限流！）+ `application.yml` `continew-starter.rate-limiter` | **直接复用 ContiNew 现成能力**：为 `/mulan/iot/realtime/grant`、`/mulan/iot/rc/telemetry/batch`、`/mulan/task/report/generate` 加上 `@RateLimiter` 防刷保护 |
| **W12-D2** (S20-D3) | 熔断器三态（Closed → Open → Half-Open）与自动探测恢复 | `mulan-iot` 外部依赖（洪瑞 AI、大疆云端） | 当洪瑞 AI 旁路识别连续失败/超时达到阈值时，快速熔断跳过 `add_stream` 避免拖慢 `ZlmWebhookController#on-stream-changed` 推流主链路，半开探测恢复后自动切回 |
| **W12-D4** (S20-D4) | Seata AT 两阶段与 `undo_log` 原理、与最终一致性（Outbox/Saga）的选型取舍 | `mulan-task` + `mulan-airspace` 跨领域事务 | 对比分析：木兰单体部署内靠同库 ACID 事务；未来若拆库，工单起飞 + 扣减/锁定审批状态优先选 **Outbox / 状态机补偿** 而非强锁 Seata AT，形成面试选型依据 |
| **W12-D5** (S20-D5) | 分布式 ID（Snowflake 雪花算法、时钟回拨处理、号段模式、单调递增与 B+ 树写入友好） | **ContiNew 已内置 CosID！** 见 `application.yml` 第 325-355 行（`cosid.snowflake` + Redis 分配机器号 + `clock-sync: true` 时钟回拨同步 + `tenant-code` 编码生成器） | 深度读懂 ContiNew 的 CosID 配置，理解为什么 `mulan_*` 所有表主键均为 `int8`（`ASSIGN_ID`）且 `application.yml` 开启 `big-number-serialize-mode: FLEXIBLE` 防止 JS 精度丢失 |
| **W12-D6** (S21-D1) | 依赖故障注入演练（DB 慢/Redis 挂/第三方超时/MQ 断开） | `mulan-iot` + `mulan-airspace` + `mulan-task` | 在本地用故障开关或代理延迟依次演练 4 个场景：① 洪瑞 AI 宕机不影响手飞推流录像；② Redis 闪断时接口降级不崩溃；③ 大疆 API 超时不回滚本地空域建表；④ EMQX 重启后自动重订阅 |
| **W12-D7** (S21-D2/D3) | 生产排障手册（症状 → 指标 → 日志 → 止血 → 根因） | `continew-server` 日志与监控 | 产出《木兰低空平台故障应急手册》：覆盖飞控指令无回执、前端地图无轨迹、推流未录像、空域审批卡死四大一线故障 SOP |

### 模块 8 进阶：木兰平台架构终稿与面试答辩（S21–S24）

| 课号与周序 | 核心知识点 | ContiNew 已有参考位 | 木兰低空平台落地 / 产出 |
| :--- | :--- | :--- | :--- |
| **W13-D3** (S21-D4) | 关键指令安全门禁与发布部署检查清单 | `application-prod.yml`（凭据无默认值强校验）、`docker/docker-compose.yml` | 完善木兰生产发布清单：环境变量密钥核查、ZLM `X-ZLM-Hook-Secret` 强校验、EMQX fail-closed 回归、Liquibase 干跑检查 |
| **W13-D4** (S22-D1) | 架构设计上篇（上下文图、模块分解、数据流与存储选型） | `MULAN_API_DESIGN.md`、`mulan_postgis_schema.sql` | 绘制木兰低空平台 V4 系统架构图（ContiNew 底座 + PostGIS 空间层 + EMQX 实时总线 + ZLM 流媒体 + 异步遥测管线） |
| **W13-D5** (S22-D2) | 架构设计下篇（高可用预算、瓶颈识别、降级与扩展路径） | `mulan-modules` + `continew-plugin-schedule` | 编写木兰高可用与演进说明：从“单机模块化单体（当前）”到“高吞吐 `mulan-iot` 独立拆出 + Kafka 集群 + PostgreSQL 读写分离”的平滑演进路径 |
| **W13-D6** (S22-D3/D4) | 整合演示平台端到端冒烟验证 | `mulan-backend-continew` + `mulan-frontend-continew` | 全栈联调冒烟脚本：串联前端大屏 + 资产台账 + 空域审批 + 模拟无人机遥测推流 + 围栏告警 + 指令下发回执 + 轨迹回放 |
| **W13-D7** (S23-D1) | 架构评审与取舍终稿（Trade-off 分析） | 全仓库真实决策点 | 沉淀 5 个高含金量技术取舍（如：为什么选 PostgreSQL+PostGIS+原生分区而非 MySQL+TSDB？为什么遥测用有界微批+Pipeline？为什么选 Modular Monolith 而非起步硬拆微服务？） |
| **W14-D1** (S23-D2) | 告警系统设计（分级、去重抑制、防告警风暴、闭环处置） | `mulan_airspace_alarm` & `mulan_inspection_alarm` | 优化木兰空域禁飞闯入/防碰撞告警：**同一无人机在同一禁飞区内 10 秒内聚合防风暴**，实现告警状态机闭环与部门精准推送 |
| **W14-D3** (S23-D3) | 综合故障盲排（跨 JVM / SQL / Redis / MQTT 复合故障） | 木兰全链路 | 复盘一次综合故障排查案例（结合指标、线程栈、`EXPLAIN ANALYZE` 与 EMQX 日志形成证据链） |
| **W14-D4** (S23-D4) | 简历提炼与可验证证据打包 | 本手册 + 木兰 Git 提交 + 压测报告 | 把木兰项目里亲手完成的 3~4 个硬核亮点（高频遥测分区微批管线、EMQX 双向控制与会话治理、PostGIS 空域校验与深分页优化、多租户上下文与并发缓存治理）写成带量化数据的 STAR 简历条目 |
| **W14-D5/D6/D7** (S23-D5 ~ S24-D5) | 高频技术追问、模拟面试与 94 课总复盘 | 全仓库代码与实测记录 | 结合木兰真实代码与 `backend-lab` 复测记录完成全套模拟面试与错题清零 |

---

## 4. 按模块倒查索引（想写某个木兰功能时，先去学哪几课？）

如果你某天想优先推进木兰某个业务模块，也可以反向按此表去 `backend-lab` 提前补课：

- **开发 `mulan-airspace`（空域围栏、审批、告警、分区遥测）**  
  先看：`W5-D1`（联合索引）→ `W5-D3`（MVCC 乐观审批）→ `W7-D2`（事务与 `afterCommit` 同步大疆）→ `W5-D5`（深分页）→ `W5-D7`（按月分区与清理）→ `W10-D2`/`D4`（幂等微批入库）
- **开发 `mulan-task`（任务工单、架次、过程回放、媒体与报告）**  
  先看：`W13-D1`（内部 API 边界）→ `W3-D3`/`D4`/`D6`（慢任务隔离 + `replay` 并行聚合超时）→ `W6-D4`/`D6`（起飞锁与防重）→ `W5-D4`（批量终止防死锁）→ `W12-D3`（Outbox 补偿）
- **开发 `mulan-iot`（EMQX 鉴权、会话、遥测削峰、大疆双向控制、ZLM Hook）**  
  先看：`W2-D1`/`D4`/`D5`/`D6`（并发/ThreadLocal 租户透传/设备会话表）→ `W3-D1`/`D2`/`D5`（有界队列/拒绝策略/优雅停机）→ `W6-D1`/`D2`/`D3`/`D7`（300 点环/穿透/Pipeline/快照一致性）→ `W9-D1`~`D6`（EMQX 全套）→ `W14-D2`（弱网补传与 OTA 门禁）
