# 木兰低空平台 V4（ContiNew Admin v4.2.0 / Spring Boot 3 + PostGIS）后端接口与模块实现清单

> **基线环境**：Zulu JDK 25 (`C:\Program Files\Zulu\zulu-25`) · ContiNew Admin v4.2.0 · ContiNew Starter 2.17.0 · PostgreSQL 16 + PostGIS 3.4 · 虚拟线程已开启  
> **数据模型**：[`mulan_postgis_schema.sql`](../continew-server/src/main/resources/db/changelog/postgresql/mulan/mulan_postgis_schema.sql)  
> **范本模块**：`mulan-modules/mulan-asset`（已完成 CRUD + PostGIS 空间查询 + 单元测试 + 菜单 SQL）

---

## 通用规范约定

1. **标准 CRUD 端点**：标注 **`[标准 CRUD]`** 的 Controller 继承 `BaseController<S, L, D, Q, C>` 并声明 `@CrudRequestMapping(value = "...", api = {...})`，框架自动生成以下 REST 端点与 Sa-Token 权限校验：
   * `GET /`（分页 `PAGE`，权限 `*:list`）
   * `GET /list`（全量 `LIST`，权限 `*:list`）
   * `GET /{id}`（详情 `GET`，权限 `*:get`）
   * `POST /`（新增 `CREATE`，权限 `*:create`）
   * `PUT /{id}`（修改 `UPDATE`，权限 `*:update`）
   * `DELETE /`（批量删除 `BATCH_DELETE`，请求体 `{"ids":[...]}`，权限 `*:delete`）
2. **PostGIS 空间字段读写范式**：Entity 中空间字段标 `@TableField(exist = false)`，在 `ServiceImpl#afterCreate` / `afterUpdate` 中调 Mapper XML 执行 `ST_SetSRID(ST_GeomFromGeoJSON(#{...}), 4326)`，在 `get(id)` 中调 `ST_AsGeoJSON(...)` 回显（参考 `DockServiceImpl` / `RouteServiceImpl` / `LandmarkServiceImpl`）。
3. **代码质量门禁**：每完成一个模块后使用 Zulu JDK 25 运行：
   ```powershell
   .\mvnw.cmd spotless:apply   # 自动格式化与补 License Header
   .\mvnw.cmd test             # Enforcer + Spotless + Checkstyle + 单元测试
   ```

---

## 一、`mulan-asset`（低空资源台账 — 已完成范本）

- [x] **1. `DockController`（`/mulan/asset/dock`，表 `mulan_dock`）**
  - `[标准 CRUD]` `PAGE / LIST / GET / CREATE / UPDATE / BATCH_DELETE`（`mulan:asset:dock:*`）
  - `GET /covering`（`mulan:asset:dock:list`）：基于 PostGIS `ST_DWithin` 检索覆盖目标 `(longitude, latitude)` 的启用机巢并按距离升序返回
- [x] **2. `DroneController`（`/mulan/asset/drone`，表 `mulan_drone`）**
  - `[标准 CRUD]` `PAGE / LIST / GET / CREATE / UPDATE / BATCH_DELETE`（`mulan:asset:drone:*`）
- [x] **3. `PayloadController`（`/mulan/asset/payload`，表 `mulan_payload`）**
  - `[标准 CRUD]` `PAGE / LIST / GET / CREATE / UPDATE / BATCH_DELETE`（`mulan:asset:payload:*`）
- [x] **4. `PilotController`（`/mulan/asset/pilot`，表 `mulan_pilot`）**
  - `[标准 CRUD]` `PAGE / LIST / GET / CREATE / UPDATE / BATCH_DELETE`（`mulan:asset:pilot:*`）
- [x] **5. `RouteController`（`/mulan/asset/route`，表 `mulan_route`）**
  - `[标准 CRUD]` `PAGE / LIST / GET / CREATE / UPDATE / BATCH_DELETE`（`mulan:asset:route:*`），写入 GeoJSON 后由 PostGIS 自动计算 `waypoint_count` 与 `length_m`
  - `POST /intersecting`（`mulan:asset:route:list`）：基于 PostGIS `ST_Intersects` 查询与任务区域相交的启用航线
- [x] **6. `LandmarkController`（`/mulan/asset/landmark`，表 `mulan_landmark`）**
  - `[标准 CRUD]` `PAGE / LIST / GET / CREATE / UPDATE / BATCH_DELETE`（`mulan:asset:landmark:*`）
  - `GET /{id}/clip-by-dock/{dockId}`（`mulan:asset:landmark:get`）：基于 PostGIS `ST_Intersection` + 球面缓冲区裁剪河道/林区覆盖区域

---

## 二、`mulan-airspace`（空域与围栏监管 — 待实现）

> 已有实体与 DTO 起点：`mulan-modules/mulan-airspace/src/main/java/top/continew/admin/mulan/airspace/model/`

### 1. `AirspaceZoneController`（`/mulan/airspace/zone`，表 `mulan_airspace_zone`）

- [ ] **`[标准 CRUD]`** `PAGE / LIST / GET / CREATE / UPDATE / BATCH_DELETE`（`mulan:airspace:zone:*`）
  * 校验：`zoneCode` 唯一、`lowerAltM <= upperAltM`、生效时间窗 `effectiveStart < effectiveEnd`。
  * 联动：增/改/删事务提交后（`TransactionSynchronization.afterCommit`）异步同步大疆飞行区（`DJI_BUILTIN` 不反向推送）。
- [ ] **`GET /viewport`**（`mulan:airspace:zone:list`）
  * Query：`minLng, minLat, maxLng, maxLat`（可选 `zoneType`），使用 `ST_Intersects(geom, ST_MakeEnvelope(..., 4326))` 走 `GIST` 索引。
- [ ] **`POST /check-point`**（`mulan:airspace:zone:list`）
  * Body：`AirspacePointCheckReq(longitude, latitude, altAslM, altRelM)`；平面 `ST_Covers` + 按 `alt_mode` 区分 `AGL(altRelM)` / `ASL(altAslM)` 比对 `[lower_alt_m, upper_alt_m]`。
- [ ] **`POST /check-geometry`**（`mulan:airspace:zone:list`）
  * Body：`AirspaceGeometryCheckReq(geomGeoJson, lowerAltM, upperAltM)`，返回与航线/区域相交的生效禁飞/限飞区。
- [ ] **`POST /{id}/sync-dji`**（`mulan:airspace:zone:update`）
  * 手动重推自定义飞行区至大疆上云，回写 `fh_area_id / fh_sync_status / fh_sync_time`。

### 2. `AirspaceApprovalController`（`/mulan/airspace/approval`，表 `mulan_airspace_approval`）

- [ ] **`[标准 CRUD]`** `PAGE / LIST / GET / CREATE`（`mulan:airspace:approval:*`）
  * 初始状态强制 `PENDING`，校验 `planStartTime < planEndTime`、`lowerAltM <= upperAltM`，PostGIS 存 `apply_geom`。
- [ ] **`POST /{id}/approve`**（`mulan:airspace:approval:review`）：Body `AirspaceReviewReq(comment)`；仅 `PENDING -> APPROVED`。
- [ ] **`POST /{id}/reject`**（`mulan:airspace:approval:review`）：Body `AirspaceReviewReq(comment)`（必填驳回原因）；仅 `PENDING -> REJECTED`。
- [ ] **`POST /{id}/revoke`**（`mulan:airspace:approval:update`）：仅 `PENDING / APPROVED -> REVOKED`。
- [ ] **`GET /task/{taskId}/status`**（`mulan:airspace:approval:get`）：查询任务最新审批单状态（起飞前防黑飞强校验）。

### 3. `AirspaceAlarmController`（`/mulan/airspace/alarm`，表 `mulan_airspace_alarm`）

- [ ] **`[标准 CRUD]`** `PAGE / LIST / GET`（`mulan:airspace:alarm:*`）
- [ ] **`POST /{id}/handle`**（`mulan:airspace:alarm:handle`）：标记 `handled = true`，写 `handledBy / handledAt`，防重复处置。
- [ ] 告警产生时严格遵循：**先落库获取雪花 ID → 按飞机真实 `deptId` 推送 EMQX `mulan/iot/view/dept/{deptId}/alarm`**。

### 4. `FlightTelemetryController`（`/mulan/airspace/telemetry`，分区表 `mulan_flight_telemetry`）

- [ ] **`GET /sortie/{sortieId}`**（`mulan:airspace:telemetry:list`）：Query `primaryOnly=true&dedupBySecond=true`，走分区复合索引 `(sortie_id, is_primary, sample_time_ms)`。
- [ ] **`GET /order/{orderId}`**（`mulan:airspace:telemetry:list`）：Query `primaryOnly=true&dedupBySecond=true`。
- [ ] **`GET /drone/{droneCode}/recent`**（`mulan:airspace:telemetry:list`）：Query `minutes=30`（建议上限 180），**仅按 `sample_time_ms >= sinceMs` 过滤**触发分区裁剪。
- [ ] **内部批量写入 & 分区运维**：`INSERT ... ON CONFLICT (data_source, source_session_id, seq_no, sample_time_ms) DO NOTHING`；定时任务每月提前建下月分区并归档/清理超期冷分区。

---

## 三、`mulan-task`（任务工单与架次 — 待实现）

### 1. `TaskController`（`/mulan/task`，表 `mulan_task`）

- [ ] **`[标准 CRUD]`** `PAGE / LIST / GET / CREATE / UPDATE / BATCH_DELETE`（`mulan:task:*`）
  * 新建默认 `DRAFT`；仅 `DRAFT` 可编辑/删除；`scene_ext (jsonb)` 统一承载水利/林草/通用场景扩展，按 `sceneType` 策略校验（如林草禁 `EMERGENCY`、处置工单禁 `FIXED_DOCK`）。
- [ ] **`POST /{id}/publish`**（`mulan:task:publish`）：`DRAFT -> UNEXECUTED`；`needAirspace=true` 时联动提交空域审批。
- [ ] **`POST /{id}/pause`**（`mulan:task:update`）：`UNEXECUTED / EXECUTING -> PAUSED`。
- [ ] **`POST /{id}/resume`**（`mulan:task:update`）：有在飞实体工单回 `EXECUTING`，否则回 `UNEXECUTED`。
- [ ] **`POST /{id}/terminate`**（`mulan:task:update`）：日常置 `TERMINATED`、专项/应急置 `FINISHED`；取消未执行实体工单、收口在飞架次并撤回空域审批。
- [ ] **`GET /{id}/execution-dates`**（`mulan:task:get`）：返回日常任务已生成的实体工单（`is_template=false`）去重日期列表（倒序）。

### 2. `OrderController`（`/mulan/task/order`，表 `mulan_order`）

- [ ] **`[标准 CRUD]`** `PAGE / LIST / GET`（`mulan:task:order:*`）：支持按 `taskId`、`isTemplate`、`status`、`executeDate` 筛选。
- [ ] **`PUT /{id}/dispatch`**（`mulan:task:order:dispatch`）：仅 `UNEXECUTED` 允许改派机巢/无人机/飞手/载荷/航线及 `customRouteGeoJson`。
- [ ] **`POST /{id}/start`**（`mulan:task:order:execute`）：强校验空域审批 `APPROVED` → 创建 `OrderSortie` → 按需下发大疆真航线 → 推进父任务至 `EXECUTING`。
- [ ] **`POST /{id}/complete`**（`mulan:task:order:execute`）：`EXECUTING -> FINISHED`，收口关联架次；专项/应急全单终态自动推进父任务至 `FINISHED`。
- [ ] **`POST /{id}/cancel`**（`mulan:task:order:execute`）：Body `{"reason":"..."}`，置 `CANCELED` 并触发父任务终态检查。
- [ ] **定时调度任务（SnailJob）**：① 日常周期任务每日克隆实体工单（幂等防重）；② 固定机巢实体工单到点自动起飞。

### 3. `OrderSortieController`（`/mulan/task/sortie`，表 `mulan_order_sortie`）

- [ ] **`[标准 CRUD]`** `PAGE / LIST / GET`（`mulan:task:sortie:*`）
- [ ] **`POST /rc/prepare`**（`mulan:task:sortie:create`）：手飞架次准备，生成唯一 `streamToken` 与 ZLM 推流地址。
- [ ] **`GET /{id}/replay`**（`mulan:task:sortie:get`）：过程回放聚合（权威指标 + 轨迹 + 关联告警 + 媒体列表 + 双源误差摘要）。

### 4. `InspectionAlarmController`（`/mulan/task/alarm`，表 `mulan_inspection_alarm`）

- [ ] **`[标准 CRUD]`** `PAGE / LIST / GET / CREATE`（`mulan:task:alarm:*`）：人工录入先落库再推 EMQX。
- [ ] **`POST /{id}/handle`**（`mulan:task:alarm:handle`）：Body `{"handleNote":"..."}`，写 `handled=true / handledBy / handledAt`。
- [ ] **`GET /stats`**（`mulan:task:alarm:list`）：按时间/部门/类别统计告警总量、处置率与趋势。

### 5. `MediaAssetController`（`/mulan/task/media`，表 `mulan_media_asset`）

- [ ] **`[标准 CRUD]`** `PAGE / LIST / GET / BATCH_DELETE`（`mulan:task:media:*`）
- [ ] **`GET /{id}/preview-url`**（`mulan:task:media:get`）：本地 MinIO 走 S3 预签名，大疆云端文件凭 `fhFileId` 换取 15 分钟签名 URL。

### 6. `TaskReportController`（`/mulan/task/report`，表 `mulan_task_report`）

- [ ] **`[标准 CRUD]`** `PAGE / GET / BATCH_DELETE`（`mulan:task:report:*`）
- [ ] **`POST /generate`**（`mulan:task:report:create`）：按 `reportType(TASK/ORDER/WEEKLY/MONTHLY/CUSTOM)` 汇总生成文档、上传 S3 并落库。

---

## 四、`mulan-iot`（物联接入与流媒体 — 待实现）

### 1. `RealtimeController`（`/mulan/iot/realtime`）

- [ ] **`GET /grant`**（`mulan:iot:realtime:grant`）：签发 10 分钟短期 EMQX `username/password` 写入 Redis，返回 `wsUrl` 与允许订阅的 Topic 列表。
- [ ] **`GET /snapshot`**（`mulan:iot:realtime:grant`）：返回 `highWaterRev` + 当前用户部门权限内近 30 秒在线无人机快照。
- [ ] **`GET /gap-fill`**（`mulan:iot:realtime:grant`）：Query `droneCode & fromRev`，从 Redis 300 点环形列表返回 `rev > fromRev` 的增量帧。

### 2. `EmqxWebhookController`（`/mulan/iot/emqx` — `@SaIgnore`）

- [ ] **`POST /authn`**：校验服务账号、`web_*` Redis 短期凭证、`rc_*` 遥控器哈希密钥；默认 `deny`。
- [ ] **`POST /authz`**：Web 端禁止 `publish`，仅允许订阅授权部门/工单/个人收件箱；遥控器仅允许自身 `rcSn` 前缀；默认 `deny`。

### 3. `RcCredentialController`（`/mulan/iot/rc`，表 `mulan_rc_credential`）

- [ ] **`[标准 CRUD]`** `PAGE / GET / CREATE / UPDATE / BATCH_DELETE`（`mulan:iot:rc:*`）：明文密钥仅签发/重置时返回一次，库内仅存 SHA-256 哈希。
- [ ] **`POST /activate`**（`@SaIgnore`，校验 `rcSn + deviceSecret`）：`dji-app` 启动激活并返回 EMQX 连接参数与绑定无人机。
- [ ] **`POST /telemetry/batch`**（`@SaIgnore`，校验遥控器密钥）：弱网离线遥测批量补传。

### 4. `DjiCloudController`（`/mulan/iot/dji`）

- [ ] **`POST /isv-auth/webhook`**（`@SaIgnore`，校验大疆签名）：司空 ISV 15 分钟短期影子令牌（`VIEWER / OPERATOR`）。
- [ ] **`POST /devices/sync`**（`mulan:iot:dji:sync`）：一键幂等同步大疆机巢/无人机至 `mulan_dock / mulan_drone`。
- [ ] **`POST /waylines/upload-geojson`**（`mulan:iot:dji:wayline`）：GeoJSON 转 DJI WPML 1.0.2 KMZ 上传换取 `fhWaylineId`。
- [ ] **`POST /control/flight`**（`mulan:iot:dji:control`）：飞控指令（起飞/悬停/继续/返航/指点/终止）+ 写 `mulan_device_command_log`。
- [ ] **`POST /control/payload`**（`mulan:iot:dji:control`）：载荷/云台/PSDK 喊话指令 + 写审计日志。
- [ ] **`POST /maintain/dock-cmd`**（`mulan:iot:dji:maintain`）：机场运维指令 + 写审计日志。
- [ ] **`GET /maintain/hms/{deviceSn}`**（`mulan:iot:dji:maintain`）：HMS 历史故障查询。
- [ ] **`GET /maintain/firmware/{deviceSn}` & `POST /maintain/firmware/upgrade`**（`mulan:iot:dji:maintain`）：固件查询与 OTA 升级（强校验无在飞架次）。
- [ ] **`POST /maintain/logs/upload` & `GET /maintain/logs/{deviceSn}`**（`mulan:iot:dji:maintain`）：诊断日志上传触发与下载。
- [ ] **`POST /mapping/create` & `GET /mapping/{taskId}`**（`mulan:iot:dji:mapping`）：云端二维正射建图触发与进度查询。

### 5. `ZlmWebhookController`（`/mulan/iot/zlm/hooks` — `@SaIgnore`，强制校验 `X-ZLM-Hook-Secret`）

- [ ] **`POST /on-publish`**：强校验 `X-ZLM-Hook-Secret`（缺失即拒绝）；`dock_*` 旁路流放行不录像；手飞流强校验 `streamToken` 匹配有效架次并返回 `code=0`（整型）与 300s 切片录像配置。
- [ ] **`POST /on-stream-changed`**：按工单顶层单位配置按需调用洪瑞 AI `add_stream / remove_stream`，断流回写架次 `publishEndTime`。
- [ ] **`POST /on-record-mp4`**：按 `streamToken` 绑定架次，异步流式转存 S3/MinIO、幂等写入 `mulan_media_asset` 并清理本地盘。

### 6. 后台常驻消费管线（无 HTTP 端点，模块内自启）

- [ ] **大疆源头 EMQX 只读订阅 + 通知中心 WS**：Redisson 分布式锁选 Active Leader 单例；动态按 `mulan_dock` 订阅全部机巢事件。
- [ ] **EMQX 长连接异步发布器**：替代 `RestTemplate` 调 HTTP `/api/v5/publish`，避免高并发阻塞。
- [ ] **遥测异步削峰与双源比对管线**：有界队列 + 虚拟线程消费 + 离地入库门禁 + 1s/200 条微批 + `@PreDestroy` 优雅刷盘 + Redis Pipeline 写快照/300 点环（带 TTL）+ 5 秒滑窗插值比对（带定时过期驱逐）。

---

## 五、 跨模块内部解耦接口（定义于 `continew-common`）

为遵循 ContiNew 5.0 架构规范、杜绝业务模块间循环依赖，在 `continew-common` 的 `top.continew.admin.common.api.mulan` 下定义以下纯 Java 接口，由对应模块实现：

1. **`AirspaceInternalApi`**（`mulan-airspace` 实现）：`submitApproval`、`revokeApprovalByTaskId`、`getLatestApprovalStatusByTaskId`、`batchIngestTelemetry`、`checkPointAirspaceConflict`
2. **`TaskSortieInternalApi`**（`mulan-task` 实现）：`listActiveCloudSorties`、`getSortieByStreamToken`、`updateSortieMetrics`、`recordStreamPublishEvent`、`archiveMediaAsset`、`recordDjiAlarm`
3. **`DjiCloudInternalApi`**（`mulan-iot` 实现）：`upsertFlightArea`、`deleteFlightArea`、`dispatchWaylineTask`、`startLiveSync`、`stopLiveSync`、`getSignedMediaUrl`
