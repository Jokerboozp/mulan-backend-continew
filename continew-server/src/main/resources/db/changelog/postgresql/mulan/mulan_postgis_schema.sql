-- liquibase formatted sql

-- changeset mulan:1
-- comment 启用 PostGIS 空间地理扩展（木兰低空平台 V4 底座）
CREATE EXTENSION IF NOT EXISTS postgis;

-- changeset mulan:2
-- comment 1. 低空资源台账域（mulan-asset）：机巢、无人机、载荷、飞手、航线、空间地标
CREATE TABLE IF NOT EXISTS "mulan_dock" (
    "id"                int8                    NOT NULL,
    "tenant_id"         int8                    NOT NULL DEFAULT 0,
    "dept_id"           int8                    NOT NULL DEFAULT 0,
    "dock_sn"           varchar(64)             NOT NULL,
    "dock_name"         varchar(100)            NOT NULL,
    "dock_type"         varchar(16)             NOT NULL DEFAULT 'FIXED',
    "model_code"        varchar(64)             DEFAULT NULL,
    "fh_workspace_id"   varchar(64)             DEFAULT NULL,
    "location"          geometry(Point, 4326)   DEFAULT NULL,
    "altitude_asl_m"    double precision        DEFAULT NULL,
    "coverage_radius_m" double precision        NOT NULL DEFAULT 5000,
    "online_status"     int2                    NOT NULL DEFAULT 0,
    "status"            int2                    NOT NULL DEFAULT 1,
    "ext_json"          jsonb                   NOT NULL DEFAULT '{}'::jsonb,
    "description"       varchar(500)            DEFAULT NULL,
    "create_user"       int8                    NOT NULL,
    "create_time"       timestamp               NOT NULL,
    "update_user"       int8                    DEFAULT NULL,
    "update_time"       timestamp               DEFAULT NULL,
    "deleted"           int8                    NOT NULL DEFAULT 0,
    PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX IF NOT EXISTS "uk_mulan_dock_sn" ON "mulan_dock" ("tenant_id", "dock_sn", "deleted");
CREATE INDEX IF NOT EXISTS "idx_mulan_dock_dept"     ON "mulan_dock" ("dept_id");
CREATE INDEX IF NOT EXISTS "idx_mulan_dock_location" ON "mulan_dock" USING GIST ("location");
COMMENT ON TABLE "mulan_dock" IS '机巢台账表（PostGIS 点位与服务半径）';

CREATE TABLE IF NOT EXISTS "mulan_drone" (
    "id"              int8         NOT NULL,
    "tenant_id"       int8         NOT NULL DEFAULT 0,
    "dept_id"         int8         NOT NULL DEFAULT 0,
    "drone_sn"        varchar(64)  NOT NULL,
    "drone_code"      varchar(64)  NOT NULL,
    "drone_name"      varchar(100) NOT NULL,
    "model_code"      varchar(64)  DEFAULT NULL,
    "dock_id"         int8         DEFAULT NULL,
    "pilot_id"        int8         DEFAULT NULL,
    "control_id"      varchar(64)  DEFAULT NULL,
    "fh_workspace_id" varchar(64)  DEFAULT NULL,
    "online_status"   int2         NOT NULL DEFAULT 0,
    "status"          int2         NOT NULL DEFAULT 1,
    "ext_json"        jsonb        NOT NULL DEFAULT '{}'::jsonb,
    "description"     varchar(500) DEFAULT NULL,
    "create_user"     int8         NOT NULL,
    "create_time"     timestamp    NOT NULL,
    "update_user"     int8         DEFAULT NULL,
    "update_time"     timestamp    DEFAULT NULL,
    "deleted"         int8         NOT NULL DEFAULT 0,
    PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX IF NOT EXISTS "uk_mulan_drone_sn"   ON "mulan_drone" ("tenant_id", "drone_sn", "deleted");
CREATE UNIQUE INDEX IF NOT EXISTS "uk_mulan_drone_code" ON "mulan_drone" ("tenant_id", "drone_code", "deleted");
CREATE INDEX IF NOT EXISTS "idx_mulan_drone_dept"       ON "mulan_drone" ("dept_id");
CREATE INDEX IF NOT EXISTS "idx_mulan_drone_dock"       ON "mulan_drone" ("dock_id");
CREATE INDEX IF NOT EXISTS "idx_mulan_drone_control"    ON "mulan_drone" ("control_id");
COMMENT ON TABLE "mulan_drone" IS '无人机台账表';

CREATE TABLE IF NOT EXISTS "mulan_payload" (
    "id"           int8         NOT NULL,
    "tenant_id"    int8         NOT NULL DEFAULT 0,
    "dept_id"      int8         NOT NULL DEFAULT 0,
    "payload_sn"   varchar(64)  NOT NULL,
    "payload_name" varchar(100) NOT NULL,
    "payload_type" varchar(32)  NOT NULL,
    "drone_id"     int8         DEFAULT NULL,
    "status"       int2         NOT NULL DEFAULT 1,
    "spec_json"    jsonb        NOT NULL DEFAULT '{}'::jsonb,
    "description"  varchar(500) DEFAULT NULL,
    "create_user"  int8         NOT NULL,
    "create_time"  timestamp    NOT NULL,
    "update_user"  int8         DEFAULT NULL,
    "update_time"  timestamp    DEFAULT NULL,
    "deleted"      int8         NOT NULL DEFAULT 0,
    PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX IF NOT EXISTS "uk_mulan_payload_sn" ON "mulan_payload" ("tenant_id", "payload_sn", "deleted");
CREATE INDEX IF NOT EXISTS "idx_mulan_payload_drone"    ON "mulan_payload" ("drone_id");
COMMENT ON TABLE "mulan_payload" IS '挂载载荷台账表';

CREATE TABLE IF NOT EXISTS "mulan_pilot" (
    "id"                  int8         NOT NULL,
    "tenant_id"           int8         NOT NULL DEFAULT 0,
    "dept_id"             int8         NOT NULL DEFAULT 0,
    "user_id"             int8         DEFAULT NULL,
    "pilot_name"          varchar(64)  NOT NULL,
    "license_no"          varchar(64)  DEFAULT NULL,
    "license_level"       varchar(32)  DEFAULT NULL,
    "license_expire_date" date         DEFAULT NULL,
    "phone"               varchar(32)  DEFAULT NULL,
    "status"              int2         NOT NULL DEFAULT 1,
    "description"         varchar(500) DEFAULT NULL,
    "create_user"         int8         NOT NULL,
    "create_time"         timestamp    NOT NULL,
    "update_user"         int8         DEFAULT NULL,
    "update_time"         timestamp    DEFAULT NULL,
    "deleted"             int8         NOT NULL DEFAULT 0,
    PRIMARY KEY ("id")
);
CREATE INDEX IF NOT EXISTS "idx_mulan_pilot_dept" ON "mulan_pilot" ("dept_id");
CREATE INDEX IF NOT EXISTS "idx_mulan_pilot_user" ON "mulan_pilot" ("user_id");
COMMENT ON TABLE "mulan_pilot" IS '飞手台账表';

CREATE TABLE IF NOT EXISTS "mulan_route" (
    "id"                     int8                         NOT NULL,
    "tenant_id"              int8                         NOT NULL DEFAULT 0,
    "dept_id"                int8                         NOT NULL DEFAULT 0,
    "route_code"             varchar(64)                  NOT NULL,
    "route_name"             varchar(128)                 NOT NULL,
    "route_source"           varchar(24)                  NOT NULL DEFAULT 'DJI_CLOUD',
    "fh_workspace_id"        varchar(64)                  DEFAULT NULL,
    "fh_wayline_id"          varchar(64)                  DEFAULT NULL,
    "kmz_object_key"         varchar(500)                 DEFAULT NULL,
    "geom"                   geometry(LineStringZ, 4326)  DEFAULT NULL,
    "waypoint_count"         int4                         NOT NULL DEFAULT 0,
    "length_m"               double precision             NOT NULL DEFAULT 0,
    "estimated_duration_sec" int4                         NOT NULL DEFAULT 0,
    "status"                 int2                         NOT NULL DEFAULT 1,
    "ext_json"               jsonb                        NOT NULL DEFAULT '{}'::jsonb,
    "description"            varchar(500)                 DEFAULT NULL,
    "create_user"            int8                         NOT NULL,
    "create_time"            timestamp                    NOT NULL,
    "update_user"            int8                         DEFAULT NULL,
    "update_time"            timestamp                    DEFAULT NULL,
    "deleted"                int8                         NOT NULL DEFAULT 0,
    PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX IF NOT EXISTS "uk_mulan_route_code"    ON "mulan_route" ("tenant_id", "route_code", "deleted");
CREATE UNIQUE INDEX IF NOT EXISTS "uk_mulan_route_wayline" ON "mulan_route" ("fh_workspace_id", "fh_wayline_id", "deleted") WHERE "fh_wayline_id" IS NOT NULL;
CREATE INDEX IF NOT EXISTS "idx_mulan_route_geom"          ON "mulan_route" USING GIST ("geom");
COMMENT ON TABLE "mulan_route" IS '航线台账表（PostGIS 3D LineStringZ + 大疆 KMZ 映射）';

CREATE TABLE IF NOT EXISTS "mulan_landmark" (
    "id"              int8                     NOT NULL,
    "tenant_id"       int8                     NOT NULL DEFAULT 0,
    "dept_id"         int8                     NOT NULL DEFAULT 0,
    "landmark_code"   varchar(64)              NOT NULL,
    "landmark_name"   varchar(128)             NOT NULL,
    "category"        varchar(32)              NOT NULL,
    "geom"            geometry(Geometry, 4326) DEFAULT NULL,
    "properties_json" jsonb                    NOT NULL DEFAULT '{}'::jsonb,
    "status"          int2                     NOT NULL DEFAULT 1,
    "description"     varchar(500)             DEFAULT NULL,
    "create_user"     int8                     NOT NULL,
    "create_time"     timestamp                NOT NULL,
    "update_user"     int8                     DEFAULT NULL,
    "update_time"     timestamp                DEFAULT NULL,
    "deleted"         int8                     NOT NULL DEFAULT 0,
    PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX IF NOT EXISTS "uk_mulan_landmark_code" ON "mulan_landmark" ("tenant_id", "landmark_code", "deleted");
CREATE INDEX IF NOT EXISTS "idx_mulan_landmark_geom"       ON "mulan_landmark" USING GIST ("geom");
COMMENT ON TABLE "mulan_landmark" IS '空间地标与行业对象表（河道、林区、起降点等 PostGIS 要素）';

-- changeset mulan:3
-- comment 2. 空域与围栏监管域（mulan-airspace）：空域/电子围栏、空域审批、空域告警、按月分区遥测轨迹表
CREATE TABLE IF NOT EXISTS "mulan_airspace_zone" (
    "id"              int8                     NOT NULL,
    "tenant_id"       int8                     NOT NULL DEFAULT 0,
    "dept_id"         int8                     NOT NULL DEFAULT 0,
    "zone_code"       varchar(64)              NOT NULL,
    "zone_name"       varchar(128)             NOT NULL,
    "zone_type"       varchar(32)              NOT NULL,
    "source_type"     varchar(24)              NOT NULL DEFAULT 'CUSTOM',
    "geom"            geometry(Geometry, 4326) DEFAULT NULL,
    "lower_alt_m"     double precision         NOT NULL DEFAULT 0,
    "upper_alt_m"     double precision         NOT NULL DEFAULT 120,
    "alt_mode"        varchar(16)              NOT NULL DEFAULT 'AGL',
    "enter_alert"     bool                     NOT NULL DEFAULT true,
    "leave_alert"     bool                     NOT NULL DEFAULT false,
    "fh_area_id"      varchar(64)              DEFAULT NULL,
    "fh_sync_status"  int2                     NOT NULL DEFAULT 0,
    "fh_sync_time"    timestamp                DEFAULT NULL,
    "effective_start" timestamp                DEFAULT NULL,
    "effective_end"   timestamp                DEFAULT NULL,
    "status"          int2                     NOT NULL DEFAULT 1,
    "description"     varchar(500)             DEFAULT NULL,
    "create_user"     int8                     NOT NULL,
    "create_time"     timestamp                NOT NULL,
    "update_user"     int8                     DEFAULT NULL,
    "update_time"     timestamp                DEFAULT NULL,
    "deleted"         int8                     NOT NULL DEFAULT 0,
    PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX IF NOT EXISTS "uk_mulan_zone_code" ON "mulan_airspace_zone" ("tenant_id", "zone_code", "deleted");
CREATE INDEX IF NOT EXISTS "idx_mulan_zone_fh_area"    ON "mulan_airspace_zone" ("fh_area_id");
CREATE INDEX IF NOT EXISTS "idx_mulan_zone_geom"       ON "mulan_airspace_zone" USING GIST ("geom");
COMMENT ON TABLE "mulan_airspace_zone" IS '空域与电子围栏表（PostGIS 空间索引 + 大疆硬件飞行区同步）';

CREATE TABLE IF NOT EXISTS "mulan_airspace_approval" (
    "id"              int8                     NOT NULL,
    "tenant_id"       int8                     NOT NULL DEFAULT 0,
    "dept_id"         int8                     NOT NULL DEFAULT 0,
    "approval_code"   varchar(64)              NOT NULL,
    "task_id"         int8                     DEFAULT NULL,
    "applicant_id"    int8                     NOT NULL,
    "drone_id"        int8                     DEFAULT NULL,
    "pilot_id"        int8                     DEFAULT NULL,
    "apply_geom"      geometry(Geometry, 4326) DEFAULT NULL,
    "lower_alt_m"     double precision         NOT NULL DEFAULT 0,
    "upper_alt_m"     double precision         NOT NULL DEFAULT 120,
    "plan_start_time" timestamp                NOT NULL,
    "plan_end_time"   timestamp                NOT NULL,
    "approval_status" varchar(24)              NOT NULL DEFAULT 'PENDING',
    "reviewer_id"     int8                     DEFAULT NULL,
    "review_comment"  varchar(500)             DEFAULT NULL,
    "reviewed_at"     timestamp                DEFAULT NULL,
    "create_user"     int8                     NOT NULL,
    "create_time"     timestamp                NOT NULL,
    "update_user"     int8                     DEFAULT NULL,
    "update_time"     timestamp                DEFAULT NULL,
    "deleted"         int8                     NOT NULL DEFAULT 0,
    PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX IF NOT EXISTS "uk_mulan_approval_code" ON "mulan_airspace_approval" ("tenant_id", "approval_code", "deleted");
CREATE INDEX IF NOT EXISTS "idx_mulan_approval_task"       ON "mulan_airspace_approval" ("task_id");
CREATE INDEX IF NOT EXISTS "idx_mulan_approval_geom"       ON "mulan_airspace_approval" USING GIST ("apply_geom");
COMMENT ON TABLE "mulan_airspace_approval" IS '空域飞行计划审批表';

CREATE TABLE IF NOT EXISTS "mulan_airspace_alarm" (
    "id"              int8                   NOT NULL,
    "tenant_id"       int8                   NOT NULL DEFAULT 0,
    "dept_id"         int8                   NOT NULL DEFAULT 0,
    "alarm_code"      varchar(64)            NOT NULL,
    "alarm_type"      varchar(32)            NOT NULL,
    "zone_id"         int8                   DEFAULT NULL,
    "drone_code"      varchar(64)            NOT NULL,
    "peer_drone_code" varchar(64)            DEFAULT NULL,
    "sortie_id"       int8                   DEFAULT NULL,
    "location"        geometry(PointZ, 4326) DEFAULT NULL,
    "distance_3d_m"   double precision       DEFAULT NULL,
    "severity"        int2                   NOT NULL DEFAULT 2,
    "alarm_message"   varchar(500)           NOT NULL,
    "handled"         bool                   NOT NULL DEFAULT false,
    "handled_by"      int8                   DEFAULT NULL,
    "handled_at"      timestamp              DEFAULT NULL,
    "create_user"     int8                   NOT NULL,
    "create_time"     timestamp              NOT NULL,
    "update_user"     int8                   DEFAULT NULL,
    "update_time"     timestamp              DEFAULT NULL,
    "deleted"         int8                   NOT NULL DEFAULT 0,
    PRIMARY KEY ("id")
);
CREATE INDEX IF NOT EXISTS "idx_mulan_air_alarm_dept_time" ON "mulan_airspace_alarm" ("dept_id", "create_time");
CREATE INDEX IF NOT EXISTS "idx_mulan_air_alarm_drone"     ON "mulan_airspace_alarm" ("drone_code", "create_time");
CREATE INDEX IF NOT EXISTS "idx_mulan_air_alarm_location"  ON "mulan_airspace_alarm" USING GIST ("location");
COMMENT ON TABLE "mulan_airspace_alarm" IS '空域安全告警表（禁飞闯入、电子围栏、双机防碰撞）';

-- 高频遥测轨迹表：PostgreSQL 原生 RANGE 分区（按 sample_time_ms 毫秒时间戳），彻底解决单表膨胀
CREATE TABLE IF NOT EXISTS "mulan_flight_telemetry" (
    "id"                 int8                   NOT NULL,
    "tenant_id"          int8                   NOT NULL DEFAULT 0,
    "dept_id"            int8                   NOT NULL DEFAULT 0,
    "drone_id"           int8                   DEFAULT NULL,
    "drone_code"         varchar(64)            NOT NULL,
    "order_id"           int8                   DEFAULT NULL,
    "sortie_id"          int8                   DEFAULT NULL,
    "data_source"        varchar(24)            NOT NULL DEFAULT 'DJI_CLOUD_V2',
    "is_primary"         bool                   NOT NULL DEFAULT true,
    "source_session_id"  int8                   NOT NULL,
    "seq_no"             int4                   NOT NULL,
    "sample_time_ms"     int8                   NOT NULL,
    "geom"               geometry(PointZ, 4326) NOT NULL,
    "altitude_asl_m"     double precision       DEFAULT NULL,
    "altitude_ellip_m"   double precision       DEFAULT NULL,
    "altitude_rel_m"     double precision       DEFAULT NULL,
    "speed_horizontal_m" double precision       DEFAULT NULL,
    "speed_vertical_m"   double precision       DEFAULT NULL,
    "azimuth_deg"        double precision       DEFAULT NULL,
    "pitch_deg"          double precision       DEFAULT NULL,
    "roll_deg"           double precision       DEFAULT NULL,
    "battery_pct"        double precision       DEFAULT NULL,
    "is_flying"          bool                   NOT NULL DEFAULT true,
    "create_time"        timestamp              NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY ("id", "sample_time_ms")
) PARTITION BY RANGE ("sample_time_ms");

CREATE UNIQUE INDEX IF NOT EXISTS "uk_mulan_telemetry_session_seq"
    ON "mulan_flight_telemetry" ("data_source", "source_session_id", "seq_no", "sample_time_ms");
CREATE INDEX IF NOT EXISTS "idx_mulan_telemetry_sortie_time"
    ON "mulan_flight_telemetry" ("sortie_id", "is_primary", "sample_time_ms");
CREATE INDEX IF NOT EXISTS "idx_mulan_telemetry_drone_time"
    ON "mulan_flight_telemetry" ("drone_code", "sample_time_ms");
CREATE INDEX IF NOT EXISTS "idx_mulan_telemetry_geom"
    ON "mulan_flight_telemetry" USING GIST ("geom");
COMMENT ON TABLE "mulan_flight_telemetry" IS '高频飞控遥测轨迹表（按 sample_time_ms 原生范围分区 + PostGIS PointZ）';

CREATE TABLE IF NOT EXISTS "mulan_flight_telemetry_2026_12"
    PARTITION OF "mulan_flight_telemetry"
    FOR VALUES FROM (1796083200000) TO (1798761600000);
CREATE TABLE IF NOT EXISTS "mulan_flight_telemetry_2027_01"
    PARTITION OF "mulan_flight_telemetry"
    FOR VALUES FROM (1798761600000) TO (1801440000000);
CREATE TABLE IF NOT EXISTS "mulan_flight_telemetry_default"
    PARTITION OF "mulan_flight_telemetry" DEFAULT;

-- changeset mulan:4
-- comment 3. 任务工单与架次域（mulan-task）：多场景任务、工单、架次、巡检告警、媒体成果、报告
CREATE TABLE IF NOT EXISTS "mulan_task" (
    "id"                   int8                     NOT NULL,
    "tenant_id"            int8                     NOT NULL DEFAULT 0,
    "dept_id"              int8                     NOT NULL DEFAULT 0,
    "task_code"            varchar(64)              NOT NULL,
    "task_name"            varchar(128)             NOT NULL,
    "scene_type"           varchar(32)              NOT NULL,
    "task_type"            varchar(32)              NOT NULL,
    "status"               varchar(24)              NOT NULL DEFAULT 'DRAFT',
    "need_airspace"        bool                     NOT NULL DEFAULT false,
    "airspace_approval_id" int8                     DEFAULT NULL,
    "demand_dept_ids"      jsonb                    NOT NULL DEFAULT '[]'::jsonb,
    "plan_start_time"      timestamp                DEFAULT NULL,
    "plan_end_time"        timestamp                DEFAULT NULL,
    "actual_start_time"    timestamp                DEFAULT NULL,
    "actual_end_time"      timestamp                DEFAULT NULL,
    "schedule_rule_json"   jsonb                    NOT NULL DEFAULT '{}'::jsonb,
    "region_geom"          geometry(Geometry, 4326) DEFAULT NULL,
    "scene_ext"            jsonb                    NOT NULL DEFAULT '{}'::jsonb,
    "description"          varchar(500)             DEFAULT NULL,
    "create_user"          int8                     NOT NULL,
    "create_time"          timestamp                NOT NULL,
    "update_user"          int8                     DEFAULT NULL,
    "update_time"          timestamp                DEFAULT NULL,
    "deleted"              int8                     NOT NULL DEFAULT 0,
    PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX IF NOT EXISTS "uk_mulan_task_code" ON "mulan_task" ("tenant_id", "task_code", "deleted");
CREATE INDEX IF NOT EXISTS "idx_mulan_task_dept_scene" ON "mulan_task" ("dept_id", "scene_type", "status");
CREATE INDEX IF NOT EXISTS "idx_mulan_task_region"     ON "mulan_task" USING GIST ("region_geom");
CREATE INDEX IF NOT EXISTS "idx_mulan_task_scene_ext"  ON "mulan_task" USING GIN ("scene_ext");
COMMENT ON TABLE "mulan_task" IS '多场景巡检任务主表（JSONB scene_ext 统一承载水利/林草/通用场景扩展）';

CREATE TABLE IF NOT EXISTS "mulan_order" (
    "id"                    int8                        NOT NULL,
    "tenant_id"             int8                        NOT NULL DEFAULT 0,
    "dept_id"               int8                        NOT NULL DEFAULT 0,
    "task_id"               int8                        NOT NULL,
    "order_code"            varchar(64)                 NOT NULL,
    "order_name"            varchar(128)                NOT NULL,
    "order_category"        varchar(24)                 NOT NULL DEFAULT 'STANDARD',
    "is_template"           bool                        NOT NULL DEFAULT false,
    "inspect_type"          varchar(24)                 NOT NULL,
    "dock_id"               int8                        DEFAULT NULL,
    "drone_id"              int8                        DEFAULT NULL,
    "pilot_id"              int8                        DEFAULT NULL,
    "route_id"              int8                        DEFAULT NULL,
    "payload_ids"           jsonb                       NOT NULL DEFAULT '[]'::jsonb,
    "custom_route_geom"     geometry(LineStringZ, 4326) DEFAULT NULL,
    "target_anomalies_json" jsonb                       NOT NULL DEFAULT '[]'::jsonb,
    "status"                varchar(24)                 NOT NULL DEFAULT 'UNEXECUTED',
    "actual_start_time"     timestamp                   DEFAULT NULL,
    "actual_end_time"       timestamp                   DEFAULT NULL,
    "description"           varchar(500)                DEFAULT NULL,
    "create_user"           int8                        NOT NULL,
    "create_time"           timestamp                   NOT NULL,
    "update_user"           int8                        DEFAULT NULL,
    "update_time"           timestamp                   DEFAULT NULL,
    "deleted"               int8                        NOT NULL DEFAULT 0,
    PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX IF NOT EXISTS "uk_mulan_order_code" ON "mulan_order" ("tenant_id", "order_code", "deleted");
CREATE INDEX IF NOT EXISTS "idx_mulan_order_task"       ON "mulan_order" ("task_id", "is_template");
CREATE INDEX IF NOT EXISTS "idx_mulan_order_status"     ON "mulan_order" ("dept_id", "status");
COMMENT ON TABLE "mulan_order" IS '巡检工单表（区分日常模板工单与实体执行工单）';

CREATE TABLE IF NOT EXISTS "mulan_order_sortie" (
    "id"                     int8           NOT NULL,
    "tenant_id"              int8           NOT NULL DEFAULT 0,
    "dept_id"                int8           NOT NULL DEFAULT 0,
    "task_id"                int8           NOT NULL,
    "order_id"               int8           NOT NULL,
    "sortie_no"              int4           NOT NULL DEFAULT 1,
    "drone_id"               int8           NOT NULL,
    "drone_code"             varchar(64)    NOT NULL,
    "dock_id"                int8           DEFAULT NULL,
    "rc_sn"                  varchar(64)    DEFAULT NULL,
    "fh_flight_task_id"      varchar(64)    DEFAULT NULL,
    "fh_live_sync_uuid"      varchar(64)    DEFAULT NULL,
    "stream_token"           varchar(64)    DEFAULT NULL,
    "stream_id"              varchar(128)   DEFAULT NULL,
    "primary_source"         varchar(24)    NOT NULL DEFAULT 'DJI_CLOUD_V2',
    "status"                 varchar(24)    NOT NULL DEFAULT 'PREPARING',
    "prepare_time"           timestamp      NOT NULL,
    "takeoff_time"           timestamp      DEFAULT NULL,
    "land_time"              timestamp      DEFAULT NULL,
    "publish_start_time"     timestamp      DEFAULT NULL,
    "publish_end_time"       timestamp      DEFAULT NULL,
    "flight_duration_sec"    int4           NOT NULL DEFAULT 0,
    "flight_distance_m"      numeric(12, 2) NOT NULL DEFAULT 0,
    "max_rel_alt_m"          numeric(8, 2)  DEFAULT NULL,
    "start_battery_pct"      numeric(5, 2)  DEFAULT NULL,
    "end_battery_pct"        numeric(5, 2)  DEFAULT NULL,
    "reconcile_summary_json" jsonb          DEFAULT NULL,
    "description"            varchar(500)   DEFAULT NULL,
    "create_user"            int8           NOT NULL,
    "create_time"            timestamp      NOT NULL,
    "update_user"            int8           DEFAULT NULL,
    "update_time"            timestamp      DEFAULT NULL,
    "deleted"                int8           NOT NULL DEFAULT 0,
    PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX IF NOT EXISTS "uk_mulan_sortie_order_no"     ON "mulan_order_sortie" ("order_id", "sortie_no", "deleted");
CREATE UNIQUE INDEX IF NOT EXISTS "uk_mulan_sortie_stream_token" ON "mulan_order_sortie" ("stream_token", "deleted") WHERE "stream_token" IS NOT NULL;
CREATE INDEX IF NOT EXISTS "idx_mulan_sortie_drone_status"       ON "mulan_order_sortie" ("drone_id", "status");
CREATE INDEX IF NOT EXISTS "idx_mulan_sortie_fh_task"            ON "mulan_order_sortie" ("fh_flight_task_id");
COMMENT ON TABLE "mulan_order_sortie" IS '飞行架次台账表（权威三维里程、滞空时长与上云/推流绑定）';

CREATE TABLE IF NOT EXISTS "mulan_inspection_alarm" (
    "id"                  int8                   NOT NULL,
    "tenant_id"           int8                   NOT NULL DEFAULT 0,
    "dept_id"             int8                   NOT NULL DEFAULT 0,
    "alarm_code"          varchar(64)            NOT NULL,
    "task_id"             int8                   DEFAULT NULL,
    "order_id"            int8                   DEFAULT NULL,
    "sortie_id"           int8                   DEFAULT NULL,
    "source_type"         varchar(24)            NOT NULL,
    "alarm_category"      varchar(64)            DEFAULT NULL,
    "severity"            int2                   NOT NULL DEFAULT 2,
    "content"             varchar(1000)          NOT NULL,
    "location"            geometry(PointZ, 4326) DEFAULT NULL,
    "snapshot_object_key" varchar(500)           DEFAULT NULL,
    "handled"             bool                   NOT NULL DEFAULT false,
    "handled_by"          int8                   DEFAULT NULL,
    "handled_at"          timestamp              DEFAULT NULL,
    "handle_note"         varchar(500)           DEFAULT NULL,
    "create_user"         int8                   NOT NULL,
    "create_time"         timestamp              NOT NULL,
    "update_user"         int8                   DEFAULT NULL,
    "update_time"         timestamp              DEFAULT NULL,
    "deleted"             int8                   NOT NULL DEFAULT 0,
    PRIMARY KEY ("id")
);
CREATE INDEX IF NOT EXISTS "idx_mulan_insp_alarm_order"    ON "mulan_inspection_alarm" ("order_id", "create_time");
CREATE INDEX IF NOT EXISTS "idx_mulan_insp_alarm_location" ON "mulan_inspection_alarm" USING GIST ("location");
COMMENT ON TABLE "mulan_inspection_alarm" IS '巡检业务与 AI/HMS 告警表';

CREATE TABLE IF NOT EXISTS "mulan_media_asset" (
    "id"              int8                   NOT NULL,
    "tenant_id"       int8                   NOT NULL DEFAULT 0,
    "dept_id"         int8                   NOT NULL DEFAULT 0,
    "order_id"        int8                   DEFAULT NULL,
    "sortie_id"       int8                   DEFAULT NULL,
    "media_source"    varchar(32)            NOT NULL,
    "media_type"      varchar(24)            NOT NULL DEFAULT 'VIDEO',
    "file_unique_key" varchar(255)           NOT NULL,
    "object_key"      varchar(500)           DEFAULT NULL,
    "fh_file_id"      varchar(128)           DEFAULT NULL,
    "duration_sec"    double precision       DEFAULT NULL,
    "shoot_location"  geometry(PointZ, 4326) DEFAULT NULL,
    "captured_at"     timestamp              DEFAULT NULL,
    "create_user"     int8                   NOT NULL,
    "create_time"     timestamp              NOT NULL,
    "update_user"     int8                   DEFAULT NULL,
    "update_time"     timestamp              DEFAULT NULL,
    "deleted"         int8                   NOT NULL DEFAULT 0,
    PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX IF NOT EXISTS "uk_mulan_media_file_key" ON "mulan_media_asset" ("tenant_id", "file_unique_key", "deleted");
CREATE INDEX IF NOT EXISTS "idx_mulan_media_sortie"         ON "mulan_media_asset" ("sortie_id", "captured_at");
COMMENT ON TABLE "mulan_media_asset" IS '统一媒体成果台账表（录像、航拍原片、全景、正射建图）';

CREATE TABLE IF NOT EXISTS "mulan_task_report" (
    "id"              int8         NOT NULL,
    "tenant_id"       int8         NOT NULL DEFAULT 0,
    "dept_id"         int8         NOT NULL DEFAULT 0,
    "report_type"     varchar(24)  NOT NULL,
    "scene_type"      varchar(32)  DEFAULT NULL,
    "task_id"         int8         DEFAULT NULL,
    "order_ids"       jsonb        NOT NULL DEFAULT '[]'::jsonb,
    "report_title"    varchar(200) NOT NULL,
    "file_object_key" varchar(500) NOT NULL,
    "period_start"    timestamp    DEFAULT NULL,
    "period_end"      timestamp    DEFAULT NULL,
    "create_user"     int8         NOT NULL,
    "create_time"     timestamp    NOT NULL,
    "update_user"     int8         DEFAULT NULL,
    "update_time"     timestamp    DEFAULT NULL,
    "deleted"         int8         NOT NULL DEFAULT 0,
    PRIMARY KEY ("id")
);
CREATE INDEX IF NOT EXISTS "idx_mulan_report_dept_type" ON "mulan_task_report" ("dept_id", "report_type", "create_time");
COMMENT ON TABLE "mulan_task_report" IS '巡检报告台账表';

-- changeset mulan:5
-- comment 4. 物联接入与流媒体域（mulan-iot）：遥控器动态鉴权凭证、设备指令审计日志
CREATE TABLE IF NOT EXISTS "mulan_rc_credential" (
    "id"                 int8         NOT NULL,
    "tenant_id"          int8         NOT NULL DEFAULT 0,
    "dept_id"            int8         NOT NULL DEFAULT 0,
    "rc_sn"              varchar(64)  NOT NULL,
    "drone_id"           int8         DEFAULT NULL,
    "device_secret_hash" varchar(128) NOT NULL,
    "app_version"        varchar(32)  DEFAULT NULL,
    "last_active_at"     timestamp    DEFAULT NULL,
    "status"             int2         NOT NULL DEFAULT 1,
    "description"        varchar(500) DEFAULT NULL,
    "create_user"        int8         NOT NULL,
    "create_time"        timestamp    NOT NULL,
    "update_user"        int8         DEFAULT NULL,
    "update_time"        timestamp    DEFAULT NULL,
    "deleted"            int8         NOT NULL DEFAULT 0,
    PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX IF NOT EXISTS "uk_mulan_rc_sn" ON "mulan_rc_credential" ("tenant_id", "rc_sn", "deleted");
CREATE INDEX IF NOT EXISTS "idx_mulan_rc_dept"     ON "mulan_rc_credential" ("dept_id");
COMMENT ON TABLE "mulan_rc_credential" IS '遥控器设备动态鉴权凭证表（密文摘要存储，明文不落库）';

CREATE TABLE IF NOT EXISTS "mulan_device_command_log" (
    "id"               int8         NOT NULL,
    "tenant_id"        int8         NOT NULL DEFAULT 0,
    "dept_id"          int8         NOT NULL DEFAULT 0,
    "device_sn"        varchar(64)  NOT NULL,
    "command_type"     varchar(64)  NOT NULL,
    "channel"          varchar(24)  NOT NULL,
    "request_payload"  jsonb        NOT NULL DEFAULT '{}'::jsonb,
    "response_payload" jsonb        DEFAULT NULL,
    "exec_status"      varchar(24)  NOT NULL DEFAULT 'SENT',
    "error_message"    varchar(500) DEFAULT NULL,
    "duration_ms"      int4         DEFAULT NULL,
    "create_user"      int8         NOT NULL,
    "create_time"      timestamp    NOT NULL,
    PRIMARY KEY ("id")
);
CREATE INDEX IF NOT EXISTS "idx_mulan_cmd_device_time" ON "mulan_device_command_log" ("device_sn", "create_time");
COMMENT ON TABLE "mulan_device_command_log" IS '无人机与机巢控制指令审计日志表';
