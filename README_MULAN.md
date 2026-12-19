# Mulan Backend (ContiNew Admin 5.0 / Spring Boot 4.1 + PostgreSQL/PostGIS)

本仓库是基于 **ContiNew Admin 5.0.0-SNAPSHOT（ContiNew Starter 3.0.0 / Spring Boot 4.1.1 / Java 17 字节码基线）** 搭建的木兰低空平台 Java 后端工程（已移除同仓 React 前端 `continew-ui/`，保持纯后端仓库），完整保留了 ContiNew 5.0 的认证（Sa-Token + Refresh Token）、RBAC、部门树行级数据权限、多租户、多级缓存（Caffeine L1 + Redis L2）、国际化、S3/MinIO 对象存储与审计日志底座，并将数据源切换为 **PostgreSQL 16 + PostGIS 3.4**。

## 模块划分

| 模块 | 包路径 | 职责 |
| :--- | :--- | :--- |
| `continew-server` | `top.continew.admin` | 启动入口、配置文件、Liquibase PostgreSQL + PostGIS 变更集 |
| `continew-system` | `top.continew.admin.system` | 内置底座：登录认证、用户、角色、部门、菜单、字典、文件、审计日志 |
| `continew-plugin` | `top.continew.admin.*` | 可插拔插件：多租户、能力开放 AK/SK、SnailJob 调度 |
| `mulan-modules/mulan-asset` | `top.continew.admin.mulan.asset` | 低空资源台账：机巢、无人机、载荷、飞手、PostGIS 航线、空间地标与覆盖裁剪 |
| `mulan-modules/mulan-airspace` | `top.continew.admin.mulan.airspace` | 空域与围栏监管：PostGIS 空间围栏、审批、空域告警、按月分区遥测表 |
| `mulan-modules/mulan-task` | `top.continew.admin.mulan.task` | 任务工单与架次：多场景 JSONB 任务底座、工单、架次、巡检告警、媒体与报告 |
| `mulan-modules/mulan-iot` | `top.continew.admin.mulan.iot` | 物联与流媒体：大疆上云 API 2、EMQX 实时总线 AuthN/AuthZ、ZLM Hook、AI 旁路 |

## 本地快速启动基础设施与构建

```powershell
# 1. 启动 PostGIS + Redis + EMQX
docker compose -f docker/docker-compose-postgis.yml up -d

# 2. 编译与全量质量门禁（Enforcer + Spotless + Checkstyle + 单元测试）
.\mvnw.cmd test-compile

# 如被 Spotless 格式门禁拦截，先执行自动格式化
.\mvnw.cmd compile -Pformat
```
