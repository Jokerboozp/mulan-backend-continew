# 木兰低空平台 V4 后端（Java / ContiNew Admin v4.2.0）

基于 **ContiNew Admin v4.2.0 正式版（ContiNew Starter 2.17.0 / Spring Boot 3 / Zulu JDK 25）** 构建的木兰低空无人机综合管理平台后端工程，采用 **PostgreSQL 16 + PostGIS 3.4** 空间数据库，完整复用底座的认证（Sa-Token + Refresh Token）、RBAC 权限、部门数据权限、多租户、多级缓存、S3/MinIO 对象存储、任务调度与审计日志能力。

---

## 技术栈

- **运行时**：Azul Zulu JDK 25 LTS（已开启虚拟线程 `spring.threads.virtual.enabled=true`，字节码兼容 Java 17）
- **核心框架**：ContiNew Admin v4.2.0 · ContiNew Starter 2.17.0 · Spring Boot 3 · MyBatis-Plus · Sa-Token
- **数据库与空间引擎**：PostgreSQL 16 + PostGIS 3.4（Liquibase 自动管理变更集）
- **中间件**：Redis · EMQX 5.x · ZLMediaKit · MinIO / S3
- **代码质量门禁**：Maven Enforcer · Spotless · Checkstyle · JUnit 5

---

## 模块结构

| 模块 | 包路径 | 说明 | 状态 |
| :--- | :--- | :--- | :--- |
| `continew-server` | `top.continew.admin` | 启动入口、配置文件、Liquibase PostGIS DDL 与菜单脚本 | 已就绪 |
| `continew-system` | `top.continew.admin.system` | 内置底座：认证、用户、角色、部门、菜单、字典、文件、审计 | 已就绪 |
| `continew-plugin` | `top.continew.admin.*` | 插件模块：多租户、AK/SK 开放能力、任务调度、代码生成 | 已就绪 |
| `mulan-modules/mulan-asset` | `top.continew.admin.mulan.asset` | 低空资源台账（机巢/无人机/载荷/飞手/航线/地标 + PostGIS 空间查询） | 已完成（范本） |
| `mulan-modules/mulan-airspace` | `top.continew.admin.mulan.airspace` | 空域围栏、飞行审批、越界告警、月度分区遥测表 | 待实现 |
| `mulan-modules/mulan-task` | `top.continew.admin.mulan.task` | 巡检任务、执行工单、飞行架次、巡检告警、媒体与报告 | 待实现 |
| `mulan-modules/mulan-iot` | `top.continew.admin.mulan.iot` | EMQX AuthN/AuthZ、大疆上云 API 2、ZLM Hook、实时态势 | 待实现 |

详细功能与接口开发清单见：[docs/MULAN_API_DESIGN.md](docs/MULAN_API_DESIGN.md)  
配套前端仓库：[mulan-frontend-continew](https://github.com/Jokerboozp/mulan-frontend-continew)（ContiNew Admin UI v4.2.0 / Vue 3 + Arco Design）

---

## 快速开始

### 1. 启动基础设施（PostGIS + Redis + EMQX）

```powershell
docker compose -f docker/docker-compose-postgis.yml up -d
```

### 2. 编译与测试（支持 Zulu JDK 17 / JDK 25）

```powershell
# 自动格式化与补全 License Header
.\mvnw.cmd spotless:apply

# 全量编译、Enforcer/Spotless/Checkstyle 门禁与单元测试
.\mvnw.cmd test
```

### 3. 启动服务

```powershell
.\mvnw.cmd -pl continew-server spring-boot:run
```

---

## 数据库与配置

- **数据库配置**：`continew-server/src/main/resources/config/application-dev.yml`（默认连接 `mulan_cloud`）
- **PostGIS 业务表 DDL**：`continew-server/src/main/resources/db/changelog/postgresql/mulan/mulan_postgis_schema.sql`
- **菜单与权限初始化**：`continew-server/src/main/resources/db/changelog/postgresql/mulan/mulan_menu_data.sql`

## 致谢

本项目基于开源项目 [ContiNew Admin v4.2.0](https://github.com/continew-org/continew-admin/releases/tag/v4.2.0) 二次开发，遵循原项目开源协议（见 [LICENSE](LICENSE)）。
