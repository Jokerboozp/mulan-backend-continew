-- liquibase formatted sql

-- changeset mulan:101
-- comment 初始化木兰低空平台 - 低空资源台账菜单与权限码（适配 ContiNew 5.0）
INSERT INTO "sys_menu" ("id", "title", "parent_id", "type", "path", "name", "component", "redirect", "icon", "is_external", "is_cache", "is_hidden", "permission", "sort", "status", "create_user", "create_time", "deleted")
VALUES
    (50000, '低空资源台账', 0, 1, '/mulan/asset', 'MulanAsset', 'Layout', '/mulan/asset/dock', 'apps', false, false, false, NULL, 10, 1, 1, NOW(), 0),
    (50100, '机巢管理', 50000, 2, '/mulan/asset/dock', 'MulanAssetDock', 'mulan/asset/dock/index', NULL, 'home', false, false, false, NULL, 1, 1, 1, NOW(), 0),
    (50101, '机巢查询', 50100, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:dock:list', 1, 1, 1, NOW(), 0),
    (50102, '机巢详情', 50100, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:dock:get', 2, 1, 1, NOW(), 0),
    (50103, '机巢新增', 50100, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:dock:create', 3, 1, 1, NOW(), 0),
    (50104, '机巢修改', 50100, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:dock:update', 4, 1, 1, NOW(), 0),
    (50105, '机巢删除', 50100, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:dock:delete', 5, 1, 1, NOW(), 0),
    (50200, '无人机管理', 50000, 2, '/mulan/asset/drone', 'MulanAssetDrone', 'mulan/asset/drone/index', NULL, 'send', false, false, false, NULL, 2, 1, 1, NOW(), 0),
    (50201, '无人机查询', 50200, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:drone:list', 1, 1, 1, NOW(), 0),
    (50202, '无人机详情', 50200, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:drone:get', 2, 1, 1, NOW(), 0),
    (50203, '无人机新增', 50200, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:drone:create', 3, 1, 1, NOW(), 0),
    (50204, '无人机修改', 50200, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:drone:update', 4, 1, 1, NOW(), 0),
    (50205, '无人机删除', 50200, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:drone:delete', 5, 1, 1, NOW(), 0),
    (50300, '挂载载荷', 50000, 2, '/mulan/asset/payload', 'MulanAssetPayload', 'mulan/asset/payload/index', NULL, 'camera', false, false, false, NULL, 3, 1, 1, NOW(), 0),
    (50301, '载荷查询', 50300, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:payload:list', 1, 1, 1, NOW(), 0),
    (50302, '载荷详情', 50300, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:payload:get', 2, 1, 1, NOW(), 0),
    (50303, '载荷新增', 50300, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:payload:create', 3, 1, 1, NOW(), 0),
    (50304, '载荷修改', 50300, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:payload:update', 4, 1, 1, NOW(), 0),
    (50305, '载荷删除', 50300, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:payload:delete', 5, 1, 1, NOW(), 0),
    (50400, '飞手管理', 50000, 2, '/mulan/asset/pilot', 'MulanAssetPilot', 'mulan/asset/pilot/index', NULL, 'user', false, false, false, NULL, 4, 1, 1, NOW(), 0),
    (50401, '飞手查询', 50400, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:pilot:list', 1, 1, 1, NOW(), 0),
    (50402, '飞手详情', 50400, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:pilot:get', 2, 1, 1, NOW(), 0),
    (50403, '飞手新增', 50400, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:pilot:create', 3, 1, 1, NOW(), 0),
    (50404, '飞手修改', 50400, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:pilot:update', 4, 1, 1, NOW(), 0),
    (50405, '飞手删除', 50400, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:pilot:delete', 5, 1, 1, NOW(), 0),
    (50500, '航线管理', 50000, 2, '/mulan/asset/route', 'MulanAssetRoute', 'mulan/asset/route/index', NULL, 'branch', false, false, false, NULL, 5, 1, 1, NOW(), 0),
    (50501, '航线查询', 50500, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:route:list', 1, 1, 1, NOW(), 0),
    (50502, '航线详情', 50500, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:route:get', 2, 1, 1, NOW(), 0),
    (50503, '航线新增', 50500, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:route:create', 3, 1, 1, NOW(), 0),
    (50504, '航线修改', 50500, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:route:update', 4, 1, 1, NOW(), 0),
    (50505, '航线删除', 50500, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:route:delete', 5, 1, 1, NOW(), 0),
    (50600, '空间要素', 50000, 2, '/mulan/asset/landmark', 'MulanAssetLandmark', 'mulan/asset/landmark/index', NULL, 'location', false, false, false, NULL, 6, 1, 1, NOW(), 0),
    (50601, '要素查询', 50600, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:landmark:list', 1, 1, 1, NOW(), 0),
    (50602, '要素详情', 50600, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:landmark:get', 2, 1, 1, NOW(), 0),
    (50603, '要素新增', 50600, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:landmark:create', 3, 1, 1, NOW(), 0),
    (50604, '要素修改', 50600, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:landmark:update', 4, 1, 1, NOW(), 0),
    (50605, '要素删除', 50600, 3, NULL, NULL, NULL, NULL, NULL, false, false, false, 'mulan:asset:landmark:delete', 5, 1, 1, NOW(), 0)
ON CONFLICT ("id") DO NOTHING;
