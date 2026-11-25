
-- ============================================================
-- 非遗手工艺体验课程与作品展销系统（NEW-041）数据库脚本
-- MySQL 8.0 / InnoDB / utf8mb4
-- 说明：主键统一 bigint 自增，业务编号另设 xxx_no，不对外暴露自增 id；
--       金额 decimal(10,2)，数量 int，比例 decimal(5,2)，状态 tinyint；
--       业务表统一 create_time / update_time / deleted（逻辑删除）；
--       时间用 CURDATE() 相对表达，任何日期导入都能看到「过去/今天/未来」三种状态。
-- ============================================================

DROP DATABASE IF EXISTS `new_041`;
CREATE DATABASE `new_041` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE `new_041`;
SET NAMES utf8mb4;


-- 1. 统一账号表（role_code 区分角色）
CREATE TABLE `sys_user` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `username` varchar(50) NOT NULL COMMENT '登录账号',
  `password` varchar(100) NOT NULL COMMENT 'BCrypt 密文',
  `real_name` varchar(50) DEFAULT NULL COMMENT '真实姓名',
  `phone` varchar(20) DEFAULT NULL COMMENT '手机号',
  `avatar` varchar(255) DEFAULT NULL COMMENT '头像地址',
  `role_code` varchar(30) NOT NULL COMMENT '角色：operator/inheritor/student',
  `craft_type` varchar(50) DEFAULT NULL COMMENT '主攻工艺方向（传承人填）',
  `title` varchar(30) DEFAULT NULL COMMENT '岗位',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT '1 正常 0 禁用',
  `last_login_at` datetime DEFAULT NULL COMMENT '最后登录时间',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` tinyint NOT NULL DEFAULT '0' COMMENT '逻辑删除标记',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_username` (`username`),
  UNIQUE KEY `uk_user_phone` (`phone`),
  KEY `idx_user_role` (`role_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='统一账号表';

-- 2. 角色表
CREATE TABLE `sys_role` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `code` varchar(30) NOT NULL COMMENT '角色编码',
  `name` varchar(50) NOT NULL COMMENT '角色名称',
  `permissions` text COMMENT '权限点 JSON 数组',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_role_code` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='角色表';

-- 3. 菜单表（visible=0 的菜单不出现在侧边栏）
CREATE TABLE `sys_menu` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `parent_id` bigint NOT NULL DEFAULT '0' COMMENT '上级菜单，0 为根',
  `name` varchar(50) NOT NULL COMMENT '菜单名称',
  `path` varchar(120) DEFAULT NULL COMMENT '前端路由路径',
  `icon` varchar(50) DEFAULT NULL COMMENT '图标标识',
  `sort` int NOT NULL DEFAULT '99' COMMENT '排序',
  `visible` tinyint NOT NULL DEFAULT '1' COMMENT '1 显示 0 隐藏',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_menu_parent` (`parent_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='菜单表';

-- 4. 角色菜单关联
CREATE TABLE `sys_role_menu` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `role_id` bigint NOT NULL COMMENT '角色',
  `menu_id` bigint NOT NULL COMMENT '菜单',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_role_menu` (`role_id`,`menu_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='角色菜单关联';

-- 5. 上传文件记录
CREATE TABLE `sys_file` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `biz_type` varchar(30) NOT NULL COMMENT '业务类型',
  `origin_name` varchar(255) NOT NULL COMMENT '原始文件名',
  `storage_path` varchar(500) NOT NULL COMMENT '存储路径',
  `file_size` bigint NOT NULL COMMENT '字节数',
  `mime_type` varchar(100) DEFAULT NULL COMMENT 'MIME 类型',
  `uploader_id` bigint DEFAULT NULL COMMENT '上传人',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '上传时间',
  PRIMARY KEY (`id`),
  KEY `idx_file_biz` (`biz_type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='上传文件表';

-- 6. 公告表
CREATE TABLE `sys_notice` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `title` varchar(200) NOT NULL COMMENT '标题',
  `content` text NOT NULL COMMENT '正文',
  `target_role` varchar(30) DEFAULT NULL COMMENT '目标角色，空表示全体',
  `publish_status` tinyint NOT NULL DEFAULT '0' COMMENT '0 草稿 1 已发布 2 已下线',
  `publish_at` datetime DEFAULT NULL COMMENT '发布时间',
  `create_by` bigint DEFAULT NULL COMMENT '创建人',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_notice_status` (`publish_status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='公告表';

-- 7. 操作日志表
CREATE TABLE `sys_operation_log` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `operator_id` bigint DEFAULT NULL COMMENT '操作人',
  `operator_name` varchar(50) DEFAULT NULL COMMENT '操作人姓名（冗余）',
  `module` varchar(50) NOT NULL COMMENT '模块名',
  `action` varchar(100) NOT NULL COMMENT '操作描述',
  `request_uri` varchar(255) NOT NULL COMMENT '请求地址',
  `request_method` varchar(10) NOT NULL COMMENT '请求方法',
  `params` text COMMENT '入参快照（已截断）',
  `ip` varchar(64) DEFAULT NULL COMMENT '客户端 IP',
  `cost_ms` int DEFAULT NULL COMMENT '耗时毫秒',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '发生时间',
  PRIMARY KEY (`id`),
  KEY `idx_log_module` (`module`),
  KEY `idx_log_time` (`create_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='操作日志表';

-- 8. 体验课程
CREATE TABLE `craft_course` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `course_no` varchar(32) NOT NULL COMMENT '课程编号',
  `name` varchar(100) NOT NULL COMMENT '课程名',
  `craft_type` varchar(50) NOT NULL COMMENT '工艺类型：扎染/陶艺/竹编/木作/剪纸',
  `difficulty` tinyint NOT NULL DEFAULT '1' COMMENT '难度 1 入门 2 进阶 3 高阶',
  `duration` int NOT NULL COMMENT '时长分钟',
  `material_fee` decimal(10,2) NOT NULL COMMENT '材料费（元/人，本课程收费口径）',
  `capacity` int NOT NULL COMMENT '每场人数',
  `inheritor_id` bigint NOT NULL COMMENT '授课传承人',
  `cover` varchar(255) DEFAULT NULL COMMENT '课程封面',
  `intro` text COMMENT '课程介绍',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT '1 可约 0 停售',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` tinyint NOT NULL DEFAULT '0' COMMENT '逻辑删除标记',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_course_no` (`course_no`),
  KEY `idx_course_craft` (`craft_type`),
  KEY `idx_course_inheritor` (`inheritor_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='体验课程';

-- 9. 开课时段
CREATE TABLE `course_slot` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `course_id` bigint NOT NULL COMMENT '课程',
  `start_time` datetime NOT NULL COMMENT '开始时间',
  `end_time` datetime NOT NULL COMMENT '结束时间',
  `booked` int NOT NULL DEFAULT '0' COMMENT '已报名人数',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '0 可约 1 已满 2 已结束',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` tinyint NOT NULL DEFAULT '0' COMMENT '逻辑删除标记',
  PRIMARY KEY (`id`),
  KEY `idx_slot_course` (`course_id`),
  KEY `idx_slot_start` (`start_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='开课时段';

-- 10. 约课记录
CREATE TABLE `booking` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `booking_no` varchar(32) NOT NULL COMMENT '约课号',
  `slot_id` bigint NOT NULL COMMENT '时段',
  `course_id` bigint NOT NULL COMMENT '课程（冗余）',
  `inheritor_id` bigint DEFAULT NULL COMMENT '传承人（冗余，传承人端按此过滤）',
  `student_id` bigint DEFAULT NULL COMMENT '学员账号',
  `student_name` varchar(32) NOT NULL COMMENT '学员姓名',
  `phone` varchar(20) NOT NULL COMMENT '电话',
  `qty` int NOT NULL DEFAULT '1' COMMENT '报名人数',
  `amount` decimal(10,2) NOT NULL COMMENT '总额',
  `material_fee` decimal(10,2) NOT NULL DEFAULT '0.00' COMMENT '课时材料费小计',
  `extra_fee` decimal(10,2) NOT NULL DEFAULT '0.00' COMMENT '加购材料包小计',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '0 待上课 1 已核销 2 已取消 3 爽约',
  `verify_time` datetime DEFAULT NULL COMMENT '核销时间',
  `verify_by` bigint DEFAULT NULL COMMENT '核销人',
  `cancel_reason` varchar(255) DEFAULT NULL COMMENT '取消原因',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` tinyint NOT NULL DEFAULT '0' COMMENT '逻辑删除标记',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_booking_no` (`booking_no`),
  KEY `idx_booking_slot` (`slot_id`),
  KEY `idx_booking_student` (`student_id`),
  KEY `idx_booking_phone` (`phone`),
  KEY `idx_booking_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='约课记录';

-- 11. 材料包
CREATE TABLE `material` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `material_no` varchar(32) NOT NULL COMMENT '材料包编号',
  `name` varchar(100) NOT NULL COMMENT '名称',
  `craft_type` varchar(50) NOT NULL COMMENT '所属工艺',
  `spec` varchar(60) DEFAULT NULL COMMENT '规格',
  `unit` varchar(20) DEFAULT NULL COMMENT '单位',
  `unit_cost` decimal(10,2) NOT NULL COMMENT '成本单价',
  `price` decimal(10,2) NOT NULL COMMENT '对外售价',
  `stock` int NOT NULL DEFAULT '0' COMMENT '库存',
  `image` varchar(255) DEFAULT NULL COMMENT '图片',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT '1 上架 0 下架',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` tinyint NOT NULL DEFAULT '0' COMMENT '逻辑删除标记',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_material_no` (`material_no`),
  KEY `idx_material_craft` (`craft_type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='材料包';

-- 12. 约课加购材料包
CREATE TABLE `booking_material` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `booking_id` bigint NOT NULL COMMENT '约课记录',
  `material_id` bigint NOT NULL COMMENT '材料包',
  `material_name` varchar(100) NOT NULL COMMENT '名称（冗余）',
  `qty` int NOT NULL DEFAULT '1' COMMENT '数量',
  `amount` decimal(10,2) NOT NULL COMMENT '小计',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_bm_booking` (`booking_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='约课加购材料包';

-- 13. 课堂材料消耗
CREATE TABLE `material_use` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `course_id` bigint NOT NULL COMMENT '课程',
  `slot_id` bigint DEFAULT NULL COMMENT '场次',
  `material_id` bigint NOT NULL COMMENT '材料包',
  `material_name` varchar(100) NOT NULL COMMENT '名称（冗余）',
  `qty` int NOT NULL COMMENT '消耗数量',
  `cost` decimal(10,2) NOT NULL COMMENT '消耗成本快照',
  `recorder_id` bigint DEFAULT NULL COMMENT '登记人',
  `recorder_name` varchar(50) DEFAULT NULL COMMENT '登记人姓名',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '登记时间',
  `deleted` tinyint NOT NULL DEFAULT '0' COMMENT '逻辑删除标记',
  PRIMARY KEY (`id`),
  KEY `idx_use_course` (`course_id`),
  KEY `idx_use_time` (`create_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='课堂材料消耗';

-- 14. 作品
CREATE TABLE `artwork` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `booking_id` bigint DEFAULT NULL COMMENT '来源约课',
  `author_id` bigint NOT NULL COMMENT '作者',
  `author_name` varchar(50) DEFAULT NULL COMMENT '作者姓名（冗余）',
  `title` varchar(100) NOT NULL COMMENT '作品名',
  `images` text NOT NULL COMMENT '作品照片，多张逗号分隔',
  `craft_type` varchar(50) NOT NULL COMMENT '工艺类型',
  `used_minutes` int DEFAULT NULL COMMENT '用时分钟',
  `for_sale` tinyint NOT NULL DEFAULT '0' COMMENT '是否寄售 0 否 1 是',
  `consign_status` tinyint NOT NULL DEFAULT '0' COMMENT '0 未申请 1 待审核 2 已通过 3 已驳回',
  `consign_price` decimal(10,2) DEFAULT NULL COMMENT '作者定价',
  `price` decimal(10,2) DEFAULT NULL COMMENT '工坊上架价',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '0 展示 1 在售 2 已售',
  `likes` int NOT NULL DEFAULT '0' COMMENT '点赞数',
  `rating` tinyint DEFAULT NULL COMMENT '传承人评分 1-5',
  `comment` varchar(500) DEFAULT NULL COMMENT '传承人点评',
  `review_by` bigint DEFAULT NULL COMMENT '点评人',
  `review_time` datetime DEFAULT NULL COMMENT '点评时间',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` tinyint NOT NULL DEFAULT '0' COMMENT '逻辑删除标记',
  PRIMARY KEY (`id`),
  KEY `idx_art_author` (`author_id`),
  KEY `idx_art_craft` (`craft_type`),
  KEY `idx_art_consign` (`consign_status`),
  KEY `idx_art_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='作品';

-- 15. 作品点赞
CREATE TABLE `artwork_like` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `artwork_id` bigint NOT NULL COMMENT '作品',
  `user_id` bigint NOT NULL COMMENT '用户',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '点赞时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_art_like` (`artwork_id`,`user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='作品点赞';

-- 16. 作品订单
CREATE TABLE `artwork_order` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `order_no` varchar(32) NOT NULL COMMENT '订单号',
  `artwork_id` bigint NOT NULL COMMENT '作品',
  `artwork_title` varchar(100) DEFAULT NULL COMMENT '作品名（冗余）',
  `artwork_image` varchar(255) DEFAULT NULL COMMENT '作品主图（冗余）',
  `buyer_id` bigint NOT NULL COMMENT '买家',
  `buyer_name` varchar(50) DEFAULT NULL COMMENT '买家姓名（冗余）',
  `amount` decimal(10,2) NOT NULL COMMENT '成交金额',
  `author_share` decimal(10,2) NOT NULL COMMENT '作者分成 70%',
  `platform_share` decimal(10,2) NOT NULL COMMENT '工坊分成 30%',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '0 待付 1 已付 2 已发货 3 已完成',
  `pay_time` datetime DEFAULT NULL COMMENT '付款时间',
  `ship_time` datetime DEFAULT NULL COMMENT '发货时间',
  `express_no` varchar(60) DEFAULT NULL COMMENT '快递单号',
  `finish_time` datetime DEFAULT NULL COMMENT '完成时间',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` tinyint NOT NULL DEFAULT '0' COMMENT '逻辑删除标记',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_order_no` (`order_no`),
  KEY `idx_order_art` (`artwork_id`),
  KEY `idx_order_buyer` (`buyer_id`),
  KEY `idx_order_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='作品订单';

-- 17. 分成结算单
CREATE TABLE `settlement` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `settle_no` varchar(32) NOT NULL COMMENT '结算单号',
  `order_id` bigint NOT NULL COMMENT '订单',
  `order_no` varchar(32) NOT NULL COMMENT '订单号（冗余）',
  `author_id` bigint DEFAULT NULL COMMENT '作者',
  `author_name` varchar(50) DEFAULT NULL COMMENT '作者姓名',
  `author_amount` decimal(10,2) NOT NULL COMMENT '应付作者',
  `workshop_amount` decimal(10,2) NOT NULL COMMENT '工坊留存',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '0 待结算 1 已结算',
  `settle_time` datetime DEFAULT NULL COMMENT '结算时间',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` tinyint NOT NULL DEFAULT '0' COMMENT '逻辑删除标记',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_settle_no` (`settle_no`),
  KEY `idx_settle_order` (`order_id`),
  KEY `idx_settle_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='分成结算单';

-- ---------------- 角色 ----------------
INSERT INTO `sys_role` (`id`,`code`,`name`,`permissions`,`remark`,`create_time`) VALUES
(1,'operator','工坊运营','["dashboard:view","course:manage","slot:manage","booking:view","booking:verify","material:manage","material:use","artwork:review","order:ship","settle:manage","notice:manage","user:manage","role:manage","menu:manage","log:view"]','课程排期、材料成本、作品审核、订单发货与分成结算的运营主体','2026-04-12 09:00:00'),
(2,'inheritor','传承人','["slot:own","lesson:verify","material:use","artwork:comment","profile:edit"]','维护自己的档期、授课核销、登记材料消耗、点评学员作品','2026-04-12 09:10:00'),
(3,'student','学员','["course:browse","booking:create","artwork:upload","artwork:consign","artwork:buy","profile:edit"]','浏览课程、约课、上传作品、申请寄售、购买作品','2026-04-12 09:20:00');

-- ---------------- 菜单（/menus 自身 visible=0，只给运营，不出现在侧边栏） ----------------
INSERT INTO `sys_menu` (`id`,`parent_id`,`name`,`path`,`icon`,`sort`,`visible`,`create_time`) VALUES
(1,0,'运营看板','/dashboard','dashboard',10,1,'2026-04-12 09:30:00'),
(10,0,'课程运营',NULL,'course',20,1,'2026-04-12 09:30:00'),
(11,10,'课程管理','/courses','course',21,1,'2026-04-12 09:30:00'),
(12,10,'排期管理','/slots','calendar',22,1,'2026-04-12 09:30:00'),
(13,10,'约课记录','/bookings','check',23,1,'2026-04-12 09:30:00'),
(14,10,'材料包','/materials','box',24,1,'2026-04-12 09:30:00'),
(15,10,'材料消耗','/material-use','scissors',25,1,'2026-04-12 09:30:00'),
(20,0,'作品运营',NULL,'artwork',30,1,'2026-04-12 09:30:00'),
(21,20,'作品审核','/artworks','artwork',31,1,'2026-04-12 09:30:00'),
(22,20,'作品订单','/orders','order',32,1,'2026-04-12 09:30:00'),
(23,20,'分成结算','/settlements','wallet',33,1,'2026-04-12 09:30:00'),
(30,0,'我的教学',NULL,'calendar',40,1,'2026-04-12 09:30:00'),
(31,30,'我的档期','/my-slots','calendar',41,1,'2026-04-12 09:30:00'),
(32,30,'授课核销','/lessons','check',42,1,'2026-04-12 09:30:00'),
(33,30,'材料登记','/material-record','scissors',43,1,'2026-04-12 09:30:00'),
(34,30,'作品点评','/reviews','star',44,1,'2026-04-12 09:30:00'),
(40,0,'系统管理',NULL,'shield',50,1,'2026-04-12 09:30:00'),
(41,40,'公告管理','/notices','bell',51,1,'2026-04-12 09:30:00'),
(42,40,'账号管理','/users','user',52,1,'2026-04-12 09:30:00'),
(43,40,'角色管理','/roles','shield',53,1,'2026-04-12 09:30:00'),
(44,40,'菜单管理','/menus','menu',54,0,'2026-04-12 09:30:00'),
(45,40,'操作日志','/logs','log',55,1,'2026-04-12 09:30:00'),
(50,0,'个人中心','/profile','user',90,1,'2026-04-12 09:30:00');

-- 角色分配菜单：运营全量、传承人只给自己的教学四页、学员走门户不需要侧边栏
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES
(1,1,1),
(2,1,10),
(3,1,11),
(4,1,12),
(5,1,13),
(6,1,14),
(7,1,15),
(8,1,20),
(9,1,21),
(10,1,22),
(11,1,23),
(12,1,40),
(13,1,41),
(14,1,42),
(15,1,43),
(16,1,44),
(17,1,45),
(18,1,50),
(19,2,30),
(20,2,31),
(21,2,32),
(22,2,33),
(23,2,34),
(24,2,50);

-- ---------------- 账号（admin/admin123，其余 123456） ----------------
INSERT INTO `sys_user` (`id`,`username`,`password`,`real_name`,`phone`,`avatar`,`role_code`,`craft_type`,`title`,`status`,`last_login_at`,`create_time`,`update_time`,`deleted`) VALUES
(1,'admin','$2b$10$e4g1iA.YieOU3/T9vzGV1eGGmUMh44cMFiDqYp3sbGeGzARbqidFa','周砚','13800000001','/uploads/seed/avatar/01.jpg','operator',NULL,'工坊运营',1,DATE_SUB(NOW(), INTERVAL 2 HOUR),DATE_SUB(NOW(), INTERVAL 210 DAY),DATE_SUB(NOW(), INTERVAL 210 DAY),0),
(2,'inherit01','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','蓝姨','13800000010','/uploads/seed/avatar/01.jpg','inheritor','扎染','省级非遗扎染技艺代表性传承人',1,DATE_SUB(NOW(), INTERVAL 3 HOUR),DATE_SUB(NOW(), INTERVAL 200 DAY),DATE_SUB(NOW(), INTERVAL 200 DAY),0),
(3,'inherit02','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','老窑','13800000011','/uploads/seed/avatar/02.jpg','inheritor','陶艺','陶艺工坊主理人，从艺 26 年',1,DATE_SUB(NOW(), INTERVAL 4 HOUR),DATE_SUB(NOW(), INTERVAL 194 DAY),DATE_SUB(NOW(), INTERVAL 194 DAY),0),
(4,'inherit03','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','竹生','13800000012','/uploads/seed/avatar/03.jpg','inheritor','竹编','竹编技艺传承人，专攻细丝编',1,DATE_SUB(NOW(), INTERVAL 5 HOUR),DATE_SUB(NOW(), INTERVAL 188 DAY),DATE_SUB(NOW(), INTERVAL 188 DAY),0),
(5,'inherit04','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','木匠何','13800000013','/uploads/seed/avatar/04.jpg','inheritor','木作','木作手艺人，擅长小器作',1,DATE_SUB(NOW(), INTERVAL 6 HOUR),DATE_SUB(NOW(), INTERVAL 182 DAY),DATE_SUB(NOW(), INTERVAL 182 DAY),0),
(6,'inherit05','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','苏禾','13800000014','/uploads/seed/avatar/05.jpg','inheritor','剪纸','剪纸非遗讲师，六折团花见长',1,DATE_SUB(NOW(), INTERVAL 7 HOUR),DATE_SUB(NOW(), INTERVAL 176 DAY),DATE_SUB(NOW(), INTERVAL 176 DAY),0),
(7,'inherit06','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','阿染','13800000015','/uploads/seed/avatar/06.jpg','inheritor','扎染','青年染匠，植物染方向',1,DATE_SUB(NOW(), INTERVAL 8 HOUR),DATE_SUB(NOW(), INTERVAL 170 DAY),DATE_SUB(NOW(), INTERVAL 170 DAY),0),
(8,'student01','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','林晚','13801130001','/uploads/seed/avatar/03.jpg','student',NULL,'学员',1,DATE_SUB(NOW(), INTERVAL 5 HOUR),DATE_SUB(NOW(), INTERVAL 150 DAY),DATE_SUB(NOW(), INTERVAL 150 DAY),0),
(9,'student02','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','周野','13801130002','/uploads/seed/avatar/04.jpg','student',NULL,'学员',1,DATE_SUB(NOW(), INTERVAL 7 HOUR),DATE_SUB(NOW(), INTERVAL 145 DAY),DATE_SUB(NOW(), INTERVAL 145 DAY),0),
(10,'student03','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','陈默','13801130003','/uploads/seed/avatar/05.jpg','student',NULL,'学员',1,DATE_SUB(NOW(), INTERVAL 9 HOUR),DATE_SUB(NOW(), INTERVAL 140 DAY),DATE_SUB(NOW(), INTERVAL 140 DAY),0),
(11,'student04','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','苏晓','13801130004','/uploads/seed/avatar/06.jpg','student',NULL,'学员',1,DATE_SUB(NOW(), INTERVAL 11 HOUR),DATE_SUB(NOW(), INTERVAL 135 DAY),DATE_SUB(NOW(), INTERVAL 135 DAY),0),
(12,'student05','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','何以','13801130005','/uploads/seed/avatar/01.jpg','student',NULL,'学员',1,DATE_SUB(NOW(), INTERVAL 13 HOUR),DATE_SUB(NOW(), INTERVAL 130 DAY),DATE_SUB(NOW(), INTERVAL 130 DAY),0),
(13,'student06','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','沈青','13801130006','/uploads/seed/avatar/02.jpg','student',NULL,'学员',1,DATE_SUB(NOW(), INTERVAL 15 HOUR),DATE_SUB(NOW(), INTERVAL 125 DAY),DATE_SUB(NOW(), INTERVAL 125 DAY),0),
(14,'student07','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','顾南','13801130007','/uploads/seed/avatar/03.jpg','student',NULL,'学员',1,DATE_SUB(NOW(), INTERVAL 17 HOUR),DATE_SUB(NOW(), INTERVAL 120 DAY),DATE_SUB(NOW(), INTERVAL 120 DAY),0),
(15,'student08','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','许知','13801130008','/uploads/seed/avatar/04.jpg','student',NULL,'学员',1,DATE_SUB(NOW(), INTERVAL 19 HOUR),DATE_SUB(NOW(), INTERVAL 115 DAY),DATE_SUB(NOW(), INTERVAL 115 DAY),0);

-- ---------------- 体验课程（13 门，覆盖五种工艺） ----------------
INSERT INTO `craft_course` (`id`,`course_no`,`name`,`craft_type`,`difficulty`,`duration`,`material_fee`,`capacity`,`inheritor_id`,`cover`,`intro`,`status`,`create_time`,`update_time`,`deleted`) VALUES
(1,'CRS-20260510-01','草木染方巾 · 入门','扎染',1,120,168.00,8,2,'/uploads/seed/course/01.jpg','从扎结到浸染全程动手：认三种蓝草、扎四种基本花型，出缸后自己拆线晾晒，方巾当场带走。',1,DATE_SUB(NOW(), INTERVAL 190 DAY),DATE_SUB(NOW(), INTERVAL 185 DAY),0),
(2,'CRS-20260611-02','蓝印花长巾 · 高阶','扎染',3,240,428.00,4,2,'/uploads/seed/course/02.jpg','用刻版刮浆的蓝印花工艺做一条长巾，涉及防染浆配比、反复浸染与氧化，适合有过扎染基础的学员。',1,DATE_SUB(NOW(), INTERVAL 179 DAY),DATE_SUB(NOW(), INTERVAL 174 DAY),0),
(3,'CRS-20260712-03','植物染抱枕 · 进阶','扎染',2,180,268.00,6,7,'/uploads/seed/course/03.jpg','洋葱皮、苏木、栀子三种植物染材配色，做一只 45×45 的抱枕套，附赠染色配方卡。',1,DATE_SUB(NOW(), INTERVAL 168 DAY),DATE_SUB(NOW(), INTERVAL 163 DAY),0),
(4,'CRS-20260813-04','手捏陶杯 · 入门','陶艺',1,150,228.00,6,3,'/uploads/seed/course/05.jpg','不用拉坯机，靠手捏与泥条盘筑做一只日用陶杯，修坯后由工坊统一素烧上釉。',1,DATE_SUB(NOW(), INTERVAL 157 DAY),DATE_SUB(NOW(), INTERVAL 152 DAY),0),
(5,'CRS-20260914-05','拉坯入门 · 双人','陶艺',1,180,358.00,4,3,'/uploads/seed/course/04.jpg','两人一机，从定中心、开孔到拉高，各做两只杯子，取最好的一只烧成。',1,DATE_SUB(NOW(), INTERVAL 146 DAY),DATE_SUB(NOW(), INTERVAL 141 DAY),0),
(6,'CRS-20261015-06','釉下彩小碟 · 进阶','陶艺',2,200,288.00,6,3,'/uploads/seed/course/05.jpg','在素坯上用釉下彩料画纹样，掌握浓淡与罩透明釉的关系，烧成后可日常使用。',1,DATE_SUB(NOW(), INTERVAL 135 DAY),DATE_SUB(NOW(), INTERVAL 130 DAY),0),
(7,'CRS-20260516-07','竹编茶席 · 进阶','竹编',2,180,298.00,5,4,'/uploads/seed/course/06.jpg','劈竹、去青、分丝，用平纹与斜纹交替编一块 30×20 的茶席，收边用藏头法。',1,DATE_SUB(NOW(), INTERVAL 124 DAY),DATE_SUB(NOW(), INTERVAL 119 DAY),0),
(8,'CRS-20260617-08','六角编果篮 · 入门','竹编',1,150,198.00,8,4,'/uploads/seed/course/06.jpg','六角眼起底，编一只可装水果的小篮，是最容易上手也最容易出效果的竹编入门课。',1,DATE_SUB(NOW(), INTERVAL 113 DAY),DATE_SUB(NOW(), INTERVAL 108 DAY),0),
(9,'CRS-20260718-09','竹丝灯罩 · 高阶','竹编',3,210,368.00,4,4,'/uploads/seed/course/06.jpg','把竹丝编到 1 毫米以内，做成可套在灯座上的半球罩，考验分丝与张力控制。',1,DATE_SUB(NOW(), INTERVAL 102 DAY),DATE_SUB(NOW(), INTERVAL 97 DAY),0),
(10,'CRS-20260819-10','木刻小盘 · 进阶','木作',2,200,328.00,4,5,'/uploads/seed/course/07.jpg','选一块榉木，画稿、打坯、修光、上油，做一只 18 厘米的果盘，全程手工刀具。',1,DATE_SUB(NOW(), INTERVAL 91 DAY),DATE_SUB(NOW(), INTERVAL 86 DAY),0),
(11,'CRS-20260920-11','木勺打磨 · 入门','木作',1,120,158.00,8,5,'/uploads/seed/course/07.jpg','从半成品勺坯开始，学用圆刀与砂纸，四十分钟出形、四十分钟打磨上油。',1,DATE_SUB(NOW(), INTERVAL 80 DAY),DATE_SUB(NOW(), INTERVAL 75 DAY),0),
(12,'CRS-20261021-12','剪纸灯罩 · 入门','剪纸',1,90,128.00,10,6,'/uploads/seed/course/08.jpg','六折团花的基本折法，剪出连续纹样后裱在灯罩骨架上，点亮后有窗花影子。',1,DATE_SUB(NOW(), INTERVAL 69 DAY),DATE_SUB(NOW(), INTERVAL 64 DAY),0),
(13,'CRS-20260522-13','六折团花 · 入门','剪纸',1,90,98.00,12,6,'/uploads/seed/course/08.jpg','一张红纸剪出对称团花，重点在折的准与剪的断，适合带小朋友一起做。',1,DATE_SUB(NOW(), INTERVAL 58 DAY),DATE_SUB(NOW(), INTERVAL 53 DAY),0);

-- ---------------- 开课时段（过去 49 天到未来 18 天，含已结束/可约/已满三种） ----------------
INSERT INTO `course_slot` (`id`,`course_id`,`start_time`,`end_time`,`booked`,`status`,`remark`,`create_time`,`update_time`,`deleted`) VALUES
(1,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 720 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 69 DAY),DATE_SUB(NOW(), INTERVAL 69 DAY),0),
(2,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 960 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 55 DAY),DATE_SUB(NOW(), INTERVAL 55 DAY),0),
(3,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 720 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 48 DAY),DATE_SUB(NOW(), INTERVAL 48 DAY),0),
(4,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 960 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 41 DAY),DATE_SUB(NOW(), INTERVAL 41 DAY),0),
(5,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 720 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(6,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 960 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 20 DAY),DATE_SUB(NOW(), INTERVAL 20 DAY),0),
(7,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 720 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(8,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 960 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 22 DAY),DATE_SUB(NOW(), INTERVAL 22 DAY),0),
(9,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 720 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 24 DAY),DATE_SUB(NOW(), INTERVAL 24 DAY),0),
(10,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 960 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 27 DAY),DATE_SUB(NOW(), INTERVAL 27 DAY),0),
(11,2,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 840 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 69 DAY),DATE_SUB(NOW(), INTERVAL 69 DAY),0),
(12,2,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 1080 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 55 DAY),DATE_SUB(NOW(), INTERVAL 55 DAY),0),
(13,2,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 840 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 34 DAY),DATE_SUB(NOW(), INTERVAL 34 DAY),0),
(14,2,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 1080 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(15,2,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 840 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 20 DAY),DATE_SUB(NOW(), INTERVAL 20 DAY),0),
(16,2,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 1080 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(17,2,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 840 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 22 DAY),DATE_SUB(NOW(), INTERVAL 22 DAY),0),
(18,2,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 1080 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 24 DAY),DATE_SUB(NOW(), INTERVAL 24 DAY),0),
(19,2,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 840 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 27 DAY),DATE_SUB(NOW(), INTERVAL 27 DAY),0),
(20,2,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 18 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 18 DAY), INTERVAL 1080 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 38 DAY),DATE_SUB(NOW(), INTERVAL 38 DAY),0),
(21,3,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 780 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 69 DAY),DATE_SUB(NOW(), INTERVAL 69 DAY),0),
(22,3,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 1020 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 62 DAY),DATE_SUB(NOW(), INTERVAL 62 DAY),0),
(23,3,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 780 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 55 DAY),DATE_SUB(NOW(), INTERVAL 55 DAY),0),
(24,3,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 1020 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 23 DAY),DATE_SUB(NOW(), INTERVAL 23 DAY),0),
(25,3,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 780 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(26,3,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 1020 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 20 DAY),DATE_SUB(NOW(), INTERVAL 20 DAY),0),
(27,3,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 780 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(28,3,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 1020 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 22 DAY),DATE_SUB(NOW(), INTERVAL 22 DAY),0),
(29,3,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 780 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 24 DAY),DATE_SUB(NOW(), INTERVAL 24 DAY),0),
(30,3,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 1020 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 27 DAY),DATE_SUB(NOW(), INTERVAL 27 DAY),0),
(31,4,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 750 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 41 DAY),DATE_SUB(NOW(), INTERVAL 41 DAY),0),
(32,4,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 990 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 34 DAY),DATE_SUB(NOW(), INTERVAL 34 DAY),0),
(33,4,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 750 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 28 DAY),DATE_SUB(NOW(), INTERVAL 28 DAY),0),
(34,4,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 990 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(35,4,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 750 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 20 DAY),DATE_SUB(NOW(), INTERVAL 20 DAY),0),
(36,4,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 990 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(37,4,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 750 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 22 DAY),DATE_SUB(NOW(), INTERVAL 22 DAY),0),
(38,4,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 990 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 24 DAY),DATE_SUB(NOW(), INTERVAL 24 DAY),0),
(39,4,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 750 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 27 DAY),DATE_SUB(NOW(), INTERVAL 27 DAY),0),
(40,4,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 13 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 13 DAY), INTERVAL 990 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 33 DAY),DATE_SUB(NOW(), INTERVAL 33 DAY),0),
(41,5,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 780 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 69 DAY),DATE_SUB(NOW(), INTERVAL 69 DAY),0),
(42,5,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 1020 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 28 DAY),DATE_SUB(NOW(), INTERVAL 28 DAY),0),
(43,5,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 780 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 23 DAY),DATE_SUB(NOW(), INTERVAL 23 DAY),0),
(44,5,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 1020 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(45,5,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 780 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 20 DAY),DATE_SUB(NOW(), INTERVAL 20 DAY),0),
(46,5,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 1020 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(47,5,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 780 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 22 DAY),DATE_SUB(NOW(), INTERVAL 22 DAY),0),
(48,5,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 1020 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 24 DAY),DATE_SUB(NOW(), INTERVAL 24 DAY),0),
(49,5,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 780 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 27 DAY),DATE_SUB(NOW(), INTERVAL 27 DAY),0),
(50,5,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 18 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 18 DAY), INTERVAL 1020 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 38 DAY),DATE_SUB(NOW(), INTERVAL 38 DAY),0),
(51,6,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 800 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 62 DAY),DATE_SUB(NOW(), INTERVAL 62 DAY),0),
(52,6,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 1040 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 34 DAY),DATE_SUB(NOW(), INTERVAL 34 DAY),0),
(53,6,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 800 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 28 DAY),DATE_SUB(NOW(), INTERVAL 28 DAY),0),
(54,6,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 1040 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 23 DAY),DATE_SUB(NOW(), INTERVAL 23 DAY),0),
(55,6,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 800 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(56,6,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 1040 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 20 DAY),DATE_SUB(NOW(), INTERVAL 20 DAY),0),
(57,6,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 800 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(58,6,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 1040 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 22 DAY),DATE_SUB(NOW(), INTERVAL 22 DAY),0),
(59,6,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 800 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 24 DAY),DATE_SUB(NOW(), INTERVAL 24 DAY),0),
(60,6,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 1040 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 27 DAY),DATE_SUB(NOW(), INTERVAL 27 DAY),0),
(61,7,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 780 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 55 DAY),DATE_SUB(NOW(), INTERVAL 55 DAY),0),
(62,7,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 1020 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 41 DAY),DATE_SUB(NOW(), INTERVAL 41 DAY),0),
(63,7,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 780 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 23 DAY),DATE_SUB(NOW(), INTERVAL 23 DAY),0),
(64,7,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 1020 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(65,7,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 780 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 20 DAY),DATE_SUB(NOW(), INTERVAL 20 DAY),0),
(66,7,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 1020 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(67,7,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 780 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 22 DAY),DATE_SUB(NOW(), INTERVAL 22 DAY),0),
(68,7,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 1020 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 24 DAY),DATE_SUB(NOW(), INTERVAL 24 DAY),0),
(69,7,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 780 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 27 DAY),DATE_SUB(NOW(), INTERVAL 27 DAY),0),
(70,7,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 13 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 13 DAY), INTERVAL 1020 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 33 DAY),DATE_SUB(NOW(), INTERVAL 33 DAY),0),
(71,8,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 750 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 62 DAY),DATE_SUB(NOW(), INTERVAL 62 DAY),0),
(72,8,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 990 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 48 DAY),DATE_SUB(NOW(), INTERVAL 48 DAY),0),
(73,8,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 750 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 34 DAY),DATE_SUB(NOW(), INTERVAL 34 DAY),0),
(74,8,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 990 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(75,8,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 750 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 20 DAY),DATE_SUB(NOW(), INTERVAL 20 DAY),0),
(76,8,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 990 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(77,8,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 750 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 22 DAY),DATE_SUB(NOW(), INTERVAL 22 DAY),0),
(78,8,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 990 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 24 DAY),DATE_SUB(NOW(), INTERVAL 24 DAY),0),
(79,8,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 750 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 27 DAY),DATE_SUB(NOW(), INTERVAL 27 DAY),0),
(80,8,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 13 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 13 DAY), INTERVAL 990 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 33 DAY),DATE_SUB(NOW(), INTERVAL 33 DAY),0),
(81,9,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 810 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 62 DAY),DATE_SUB(NOW(), INTERVAL 62 DAY),0),
(82,9,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 1050 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 55 DAY),DATE_SUB(NOW(), INTERVAL 55 DAY),0),
(83,9,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 810 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 34 DAY),DATE_SUB(NOW(), INTERVAL 34 DAY),0),
(84,9,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 1050 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 28 DAY),DATE_SUB(NOW(), INTERVAL 28 DAY),0),
(85,9,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 810 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(86,9,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 1050 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 20 DAY),DATE_SUB(NOW(), INTERVAL 20 DAY),0),
(87,9,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 810 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(88,9,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 1050 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 22 DAY),DATE_SUB(NOW(), INTERVAL 22 DAY),0),
(89,9,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 810 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 24 DAY),DATE_SUB(NOW(), INTERVAL 24 DAY),0),
(90,9,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 1050 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 27 DAY),DATE_SUB(NOW(), INTERVAL 27 DAY),0),
(91,10,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 800 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 69 DAY),DATE_SUB(NOW(), INTERVAL 69 DAY),0),
(92,10,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 1040 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 41 DAY),DATE_SUB(NOW(), INTERVAL 41 DAY),0),
(93,10,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 800 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 28 DAY),DATE_SUB(NOW(), INTERVAL 28 DAY),0),
(94,10,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 1040 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(95,10,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 800 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 20 DAY),DATE_SUB(NOW(), INTERVAL 20 DAY),0),
(96,10,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 1040 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(97,10,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 800 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 22 DAY),DATE_SUB(NOW(), INTERVAL 22 DAY),0),
(98,10,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 1040 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 24 DAY),DATE_SUB(NOW(), INTERVAL 24 DAY),0),
(99,10,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 800 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 27 DAY),DATE_SUB(NOW(), INTERVAL 27 DAY),0),
(100,10,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 18 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 18 DAY), INTERVAL 1040 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 38 DAY),DATE_SUB(NOW(), INTERVAL 38 DAY),0),
(101,11,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 720 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 48 DAY),DATE_SUB(NOW(), INTERVAL 48 DAY),0),
(102,11,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 960 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 41 DAY),DATE_SUB(NOW(), INTERVAL 41 DAY),0),
(103,11,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 720 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(104,11,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 960 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 20 DAY),DATE_SUB(NOW(), INTERVAL 20 DAY),0),
(105,11,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 720 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(106,11,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 960 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 22 DAY),DATE_SUB(NOW(), INTERVAL 22 DAY),0),
(107,11,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 720 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 24 DAY),DATE_SUB(NOW(), INTERVAL 24 DAY),0),
(108,11,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 960 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 27 DAY),DATE_SUB(NOW(), INTERVAL 27 DAY),0),
(109,11,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 13 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 13 DAY), INTERVAL 720 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 33 DAY),DATE_SUB(NOW(), INTERVAL 33 DAY),0),
(110,11,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 18 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 18 DAY), INTERVAL 960 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 38 DAY),DATE_SUB(NOW(), INTERVAL 38 DAY),0),
(111,12,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 690 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 69 DAY),DATE_SUB(NOW(), INTERVAL 69 DAY),0),
(112,12,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 930 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 62 DAY),DATE_SUB(NOW(), INTERVAL 62 DAY),0),
(113,12,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 690 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 55 DAY),DATE_SUB(NOW(), INTERVAL 55 DAY),0),
(114,12,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 930 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 28 DAY),DATE_SUB(NOW(), INTERVAL 28 DAY),0),
(115,12,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 690 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(116,12,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 930 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 20 DAY),DATE_SUB(NOW(), INTERVAL 20 DAY),0),
(117,12,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 690 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(118,12,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 930 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 22 DAY),DATE_SUB(NOW(), INTERVAL 22 DAY),0),
(119,12,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 690 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 24 DAY),DATE_SUB(NOW(), INTERVAL 24 DAY),0),
(120,12,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 930 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 27 DAY),DATE_SUB(NOW(), INTERVAL 27 DAY),0),
(121,13,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 690 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 62 DAY),DATE_SUB(NOW(), INTERVAL 62 DAY),0),
(122,13,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 930 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 55 DAY),DATE_SUB(NOW(), INTERVAL 55 DAY),0),
(123,13,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 690 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 34 DAY),DATE_SUB(NOW(), INTERVAL 34 DAY),0),
(124,13,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 930 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 28 DAY),DATE_SUB(NOW(), INTERVAL 28 DAY),0),
(125,13,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 690 MINUTE),0,2,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(126,13,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 0 DAY), INTERVAL 930 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 20 DAY),DATE_SUB(NOW(), INTERVAL 20 DAY),0),
(127,13,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 1 DAY), INTERVAL 690 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 21 DAY),0),
(128,13,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 2 DAY), INTERVAL 930 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 22 DAY),DATE_SUB(NOW(), INTERVAL 22 DAY),0),
(129,13,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 10 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 4 DAY), INTERVAL 690 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 24 DAY),DATE_SUB(NOW(), INTERVAL 24 DAY),0),
(130,13,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 14 HOUR),DATE_ADD(DATE_ADD(CURDATE(), INTERVAL 7 DAY), INTERVAL 930 MINUTE),0,0,NULL,DATE_SUB(NOW(), INTERVAL 27 DAY),DATE_SUB(NOW(), INTERVAL 27 DAY),0);

-- ---------------- 约课记录（过去已核销 / 爽约，未来待上课，含满员场次） ----------------
INSERT INTO `booking` (`id`,`booking_no`,`slot_id`,`course_id`,`inheritor_id`,`student_id`,`student_name`,`phone`,`qty`,`amount`,`material_fee`,`extra_fee`,`status`,`verify_time`,`verify_by`,`cancel_reason`,`remark`,`create_time`,`update_time`,`deleted`) VALUES
(1,'BK202600001',85,9,4,10,'苏晓','13801130004',1,368.00,368.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 606 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 3 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 3 DAY),0),
(2,'BK202600002',85,9,4,9,'陈默','13801130003',1,368.00,368.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 606 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 4 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 4 DAY),0),
(3,'BK202600003',85,9,4,13,'顾南','13801130007',2,736.00,736.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 606 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 5 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 5 DAY),0),
(4,'BK202600004',85,9,4,11,'何以','13801130005',1,368.00,368.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 606 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 6 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 6 DAY),0),
(5,'BK202600005',52,6,3,7,'林晚','13801130001',1,288.00,288.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 846 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 7 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 7 DAY),0),
(6,'BK202600006',52,6,3,8,'周野','13801130002',2,576.00,576.00,0.00,3,NULL,NULL,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 8 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 8 DAY),0),
(7,'BK202600007',52,6,3,11,'何以','13801130005',1,288.00,288.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 846 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 9 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 9 DAY),0),
(8,'BK202600008',101,11,5,8,'周野','13801130002',1,158.00,158.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 606 MINUTE),5,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 2 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 2 DAY),0),
(9,'BK202600009',101,11,5,11,'何以','13801130005',1,158.00,158.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 606 MINUTE),5,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 3 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 3 DAY),0),
(10,'BK202600010',101,11,5,14,'许知','13801130008',1,158.00,158.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 606 MINUTE),5,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 4 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 4 DAY),0),
(11,'BK202600011',102,11,5,10,'苏晓','13801130004',1,158.00,158.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 846 MINUTE),5,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 5 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 5 DAY),0),
(12,'BK202600012',102,11,5,7,'林晚','13801130001',1,158.00,158.00,0.00,3,NULL,NULL,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 6 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 6 DAY),0),
(13,'BK202600013',102,11,5,13,'顾南','13801130007',1,158.00,158.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 846 MINUTE),5,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 7 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 7 DAY),0),
(14,'BK202600014',61,7,4,9,'陈默','13801130003',1,298.00,298.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 606 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 8 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 8 DAY),0),
(15,'BK202600015',61,7,4,7,'林晚','13801130001',2,596.00,596.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 606 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 9 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 9 DAY),0),
(16,'BK202600016',74,8,4,13,'顾南','13801130007',1,198.00,198.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 846 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 2 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 2 DAY),0),
(17,'BK202600017',74,8,4,8,'周野','13801130002',1,198.00,198.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 846 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 3 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 3 DAY),0),
(18,'BK202600018',74,8,4,14,'许知','13801130008',1,198.00,198.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 846 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 4 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 4 DAY),0),
(19,'BK202600019',3,1,2,14,'许知','13801130008',1,168.00,168.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 606 MINUTE),2,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 5 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 5 DAY),0),
(20,'BK202600020',3,1,2,11,'何以','13801130005',1,168.00,168.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 606 MINUTE),2,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 6 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 6 DAY),0),
(21,'BK202600021',3,1,2,8,'周野','13801130002',1,168.00,168.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 606 MINUTE),2,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 7 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 7 DAY),0),
(22,'BK202600022',111,12,6,13,'顾南','13801130007',1,128.00,128.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 606 MINUTE),6,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 8 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 8 DAY),0),
(23,'BK202600023',111,12,6,8,'周野','13801130002',1,128.00,128.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 606 MINUTE),6,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 9 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 9 DAY),0),
(24,'BK202600024',111,12,6,14,'许知','13801130008',1,128.00,128.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 606 MINUTE),6,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 2 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 2 DAY),0),
(25,'BK202600025',111,12,6,12,'沈青','13801130006',2,256.00,256.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 606 MINUTE),6,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 3 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 3 DAY),0),
(26,'BK202600026',122,13,6,8,'周野','13801130002',2,196.00,196.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 846 MINUTE),6,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 4 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 4 DAY),0),
(27,'BK202600027',122,13,6,9,'陈默','13801130003',1,98.00,98.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 846 MINUTE),6,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 5 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 5 DAY),0),
(28,'BK202600028',122,13,6,7,'林晚','13801130001',1,98.00,98.00,0.00,2,NULL,NULL,'行程有变',NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 6 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 6 DAY),0),
(29,'BK202600029',123,13,6,13,'顾南','13801130007',1,98.00,98.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 606 MINUTE),6,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 7 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 7 DAY),0),
(30,'BK202600030',123,13,6,9,'陈默','13801130003',2,196.00,196.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 606 MINUTE),6,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 8 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 8 DAY),0),
(31,'BK202600031',123,13,6,10,'苏晓','13801130004',1,98.00,98.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 606 MINUTE),6,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 9 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 9 DAY),0),
(32,'BK202600032',123,13,6,11,'何以','13801130005',1,98.00,98.00,0.00,2,NULL,NULL,'行程有变',NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 2 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 2 DAY),0),
(33,'BK202600033',71,8,4,11,'何以','13801130005',2,396.00,396.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 606 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 3 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 3 DAY),0),
(34,'BK202600034',71,8,4,14,'许知','13801130008',1,198.00,198.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 606 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 4 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 4 DAY),0),
(35,'BK202600035',71,8,4,10,'苏晓','13801130004',1,198.00,198.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 606 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 5 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 5 DAY),0),
(36,'BK202600036',71,8,4,8,'周野','13801130002',2,396.00,396.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 606 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 6 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 6 DAY),0),
(37,'BK202600037',115,12,6,9,'陈默','13801130003',1,128.00,128.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 606 MINUTE),6,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 7 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 7 DAY),0),
(38,'BK202600038',115,12,6,14,'许知','13801130008',1,128.00,128.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 606 MINUTE),6,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 8 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 8 DAY),0),
(39,'BK202600039',114,12,6,13,'顾南','13801130007',1,128.00,128.00,0.00,3,NULL,NULL,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 9 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 9 DAY),0),
(40,'BK202600040',114,12,6,11,'何以','13801130005',1,128.00,128.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 846 MINUTE),6,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 2 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 2 DAY),0),
(41,'BK202600041',114,12,6,7,'林晚','13801130001',1,128.00,128.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 846 MINUTE),6,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 3 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 3 DAY),0),
(42,'BK202600042',114,12,6,12,'沈青','13801130006',1,128.00,128.00,0.00,2,NULL,NULL,'行程有变',NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 4 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 4 DAY),0),
(43,'BK202600043',34,4,3,9,'陈默','13801130003',1,228.00,228.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 846 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 5 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 5 DAY),0),
(44,'BK202600044',34,4,3,13,'顾南','13801130007',1,228.00,228.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 846 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 6 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 6 DAY),0),
(45,'BK202600045',34,4,3,12,'沈青','13801130006',1,228.00,228.00,0.00,2,NULL,NULL,'行程有变',NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 7 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 7 DAY),0),
(46,'BK202600046',34,4,3,11,'何以','13801130005',2,456.00,456.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 846 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 8 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 8 DAY),0),
(47,'BK202600047',84,9,4,11,'何以','13801130005',1,368.00,368.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 846 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 9 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 9 DAY),0),
(48,'BK202600048',84,9,4,7,'林晚','13801130001',1,368.00,368.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 846 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 2 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 2 DAY),0),
(49,'BK202600049',84,9,4,12,'沈青','13801130006',1,368.00,368.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 846 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 3 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 3 DAY),0),
(50,'BK202600050',41,5,3,14,'许知','13801130008',1,358.00,358.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 606 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 4 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 4 DAY),0),
(51,'BK202600051',41,5,3,13,'顾南','13801130007',1,358.00,358.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 606 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 5 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 5 DAY),0),
(52,'BK202600052',41,5,3,11,'何以','13801130005',1,358.00,358.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 606 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 6 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 6 DAY),0),
(53,'BK202600053',41,5,3,12,'沈青','13801130006',1,358.00,358.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 606 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 7 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 7 DAY),0),
(54,'BK202600054',54,6,3,13,'顾南','13801130007',1,288.00,288.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 846 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 8 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 8 DAY),0),
(55,'BK202600055',54,6,3,11,'何以','13801130005',1,288.00,288.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 846 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 9 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 9 DAY),0),
(56,'BK202600056',54,6,3,14,'许知','13801130008',1,288.00,288.00,0.00,3,NULL,NULL,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 2 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 2 DAY),0),
(57,'BK202600057',21,3,7,11,'何以','13801130005',1,268.00,268.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 606 MINUTE),7,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 3 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 3 DAY),0),
(58,'BK202600058',21,3,7,9,'陈默','13801130003',1,268.00,268.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 606 MINUTE),7,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 4 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 4 DAY),0),
(59,'BK202600059',21,3,7,8,'周野','13801130002',1,268.00,268.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 606 MINUTE),7,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 5 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 5 DAY),0),
(60,'BK202600060',63,7,4,14,'许知','13801130008',1,298.00,298.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 606 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 6 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 6 DAY),0),
(61,'BK202600061',63,7,4,12,'沈青','13801130006',1,298.00,298.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 606 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 7 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 7 DAY),0),
(62,'BK202600062',63,7,4,13,'顾南','13801130007',1,298.00,298.00,0.00,2,NULL,NULL,'行程有变',NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 8 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 8 DAY),0),
(63,'BK202600063',63,7,4,7,'林晚','13801130001',1,298.00,298.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 606 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 9 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 9 DAY),0),
(64,'BK202600064',25,3,7,13,'顾南','13801130007',1,268.00,268.00,0.00,3,NULL,NULL,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 2 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 2 DAY),0),
(65,'BK202600065',25,3,7,9,'陈默','13801130003',2,536.00,536.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 606 MINUTE),7,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 3 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 3 DAY),0),
(66,'BK202600066',25,3,7,7,'林晚','13801130001',1,268.00,268.00,0.00,2,NULL,NULL,'行程有变',NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 4 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 4 DAY),0),
(67,'BK202600067',25,3,7,10,'苏晓','13801130004',1,268.00,268.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 606 MINUTE),7,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 5 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 5 DAY),0),
(68,'BK202600068',4,1,2,8,'周野','13801130002',1,168.00,168.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 846 MINUTE),2,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 6 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 6 DAY),0),
(69,'BK202600069',4,1,2,7,'林晚','13801130001',1,168.00,168.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 846 MINUTE),2,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 7 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 7 DAY),0),
(70,'BK202600070',4,1,2,9,'陈默','13801130003',2,336.00,336.00,0.00,2,NULL,NULL,'行程有变',NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 8 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 8 DAY),0),
(71,'BK202600071',4,1,2,10,'苏晓','13801130004',1,168.00,168.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 846 MINUTE),2,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 9 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 9 DAY),0),
(72,'BK202600072',32,4,3,14,'许知','13801130008',1,228.00,228.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 846 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 2 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 2 DAY),0),
(73,'BK202600073',32,4,3,8,'周野','13801130002',1,228.00,228.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 846 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 3 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 3 DAY),0),
(74,'BK202600074',32,4,3,11,'何以','13801130005',1,228.00,228.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 846 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 4 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 4 DAY),0),
(75,'BK202600075',22,3,7,7,'林晚','13801130001',1,268.00,268.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 846 MINUTE),7,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 5 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 5 DAY),0),
(76,'BK202600076',22,3,7,8,'周野','13801130002',1,268.00,268.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 846 MINUTE),7,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 6 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 6 DAY),0),
(77,'BK202600077',22,3,7,13,'顾南','13801130007',1,268.00,268.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 846 MINUTE),7,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 7 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 7 DAY),0),
(78,'BK202600078',22,3,7,11,'何以','13801130005',2,536.00,536.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 846 MINUTE),7,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 8 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 8 DAY),0),
(79,'BK202600079',73,8,4,11,'何以','13801130005',1,198.00,198.00,0.00,2,NULL,NULL,'行程有变',NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 9 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 9 DAY),0),
(80,'BK202600080',73,8,4,12,'沈青','13801130006',1,198.00,198.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 606 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 2 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 2 DAY),0),
(81,'BK202600081',72,8,4,11,'何以','13801130005',1,198.00,198.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 846 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 3 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 3 DAY),0),
(82,'BK202600082',72,8,4,7,'林晚','13801130001',1,198.00,198.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 846 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 4 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 4 DAY),0),
(83,'BK202600083',72,8,4,14,'许知','13801130008',1,198.00,198.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 846 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 5 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 5 DAY),0),
(84,'BK202600084',72,8,4,12,'沈青','13801130006',1,198.00,198.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 846 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 6 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 6 DAY),0),
(85,'BK202600085',12,2,2,11,'何以','13801130005',1,428.00,428.00,0.00,2,NULL,NULL,'行程有变',NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 7 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 7 DAY),0),
(86,'BK202600086',12,2,2,7,'林晚','13801130001',1,428.00,428.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 846 MINUTE),2,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 8 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 8 DAY),0),
(87,'BK202600087',12,2,2,9,'陈默','13801130003',2,856.00,856.00,0.00,2,NULL,NULL,'行程有变',NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 9 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 9 DAY),0),
(88,'BK202600088',33,4,3,11,'何以','13801130005',1,228.00,228.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 606 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 2 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 2 DAY),0),
(89,'BK202600089',33,4,3,10,'苏晓','13801130004',1,228.00,228.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 606 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 3 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 3 DAY),0),
(90,'BK202600090',112,12,6,11,'何以','13801130005',1,128.00,128.00,0.00,2,NULL,NULL,'行程有变',NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 4 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 4 DAY),0),
(91,'BK202600091',112,12,6,10,'苏晓','13801130004',1,128.00,128.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 846 MINUTE),6,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 5 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 5 DAY),0),
(92,'BK202600092',112,12,6,7,'林晚','13801130001',1,128.00,128.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 846 MINUTE),6,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 6 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 6 DAY),0),
(93,'BK202600093',14,2,2,8,'周野','13801130002',1,428.00,428.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 846 MINUTE),2,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 7 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 7 DAY),0),
(94,'BK202600094',14,2,2,11,'何以','13801130005',1,428.00,428.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 846 MINUTE),2,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 8 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 8 DAY),0),
(95,'BK202600095',14,2,2,14,'许知','13801130008',1,428.00,428.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 846 MINUTE),2,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 9 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 9 DAY),0),
(96,'BK202600096',55,6,3,9,'陈默','13801130003',1,288.00,288.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 606 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 2 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 2 DAY),0),
(97,'BK202600097',55,6,3,13,'顾南','13801130007',2,576.00,576.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 606 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 3 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 3 DAY),0),
(98,'BK202600098',55,6,3,10,'苏晓','13801130004',1,288.00,288.00,0.00,3,NULL,NULL,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 4 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 4 DAY),0),
(99,'BK202600099',55,6,3,12,'沈青','13801130006',1,288.00,288.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 606 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 5 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 5 DAY),0),
(100,'BK202600100',81,9,4,9,'陈默','13801130003',1,368.00,368.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 606 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 6 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 6 DAY),0),
(101,'BK202600101',81,9,4,14,'许知','13801130008',1,368.00,368.00,0.00,2,NULL,NULL,'行程有变',NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 7 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 7 DAY),0),
(102,'BK202600102',81,9,4,12,'沈青','13801130006',1,368.00,368.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 606 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 8 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 8 DAY),0),
(103,'BK202600103',62,7,4,12,'沈青','13801130006',1,298.00,298.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 846 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 9 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 9 DAY),0),
(104,'BK202600104',62,7,4,9,'陈默','13801130003',1,298.00,298.00,0.00,3,NULL,NULL,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 2 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 2 DAY),0),
(105,'BK202600105',62,7,4,10,'苏晓','13801130004',1,298.00,298.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 846 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 3 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 3 DAY),0),
(106,'BK202600106',51,6,3,14,'许知','13801130008',1,288.00,288.00,0.00,3,NULL,NULL,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 4 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 4 DAY),0),
(107,'BK202600107',51,6,3,12,'沈青','13801130006',1,288.00,288.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 606 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 5 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 5 DAY),0),
(108,'BK202600108',51,6,3,8,'周野','13801130002',1,288.00,288.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 606 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 6 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 6 DAY),0),
(109,'BK202600109',51,6,3,10,'苏晓','13801130004',1,288.00,288.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 606 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 7 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 7 DAY),0),
(110,'BK202600110',43,5,3,13,'顾南','13801130007',2,716.00,716.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 606 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 8 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 8 DAY),0),
(111,'BK202600111',43,5,3,7,'林晚','13801130001',1,358.00,358.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 606 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 9 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 9 DAY),0),
(112,'BK202600112',1,1,2,12,'沈青','13801130006',1,168.00,168.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 606 MINUTE),2,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 2 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 2 DAY),0),
(113,'BK202600113',1,1,2,13,'顾南','13801130007',1,168.00,168.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 606 MINUTE),2,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 3 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 3 DAY),0),
(114,'BK202600114',1,1,2,7,'林晚','13801130001',2,336.00,336.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 606 MINUTE),2,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 4 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 4 DAY),0),
(115,'BK202600115',23,3,7,9,'陈默','13801130003',2,536.00,536.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 606 MINUTE),7,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 5 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 5 DAY),0),
(116,'BK202600116',23,3,7,13,'顾南','13801130007',1,268.00,268.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 606 MINUTE),7,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 6 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 6 DAY),0),
(117,'BK202600117',11,2,2,13,'顾南','13801130007',1,428.00,428.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 606 MINUTE),2,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 7 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 7 DAY),0),
(118,'BK202600118',11,2,2,12,'沈青','13801130006',2,856.00,856.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 606 MINUTE),2,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 8 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 8 DAY),0),
(119,'BK202600119',11,2,2,11,'何以','13801130005',1,428.00,428.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 606 MINUTE),2,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 9 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 9 DAY),0),
(120,'BK202600120',11,2,2,9,'陈默','13801130003',1,428.00,428.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 606 MINUTE),2,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 2 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 2 DAY),0),
(121,'BK202600121',121,13,6,13,'顾南','13801130007',1,98.00,98.00,0.00,3,NULL,NULL,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 3 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 3 DAY),0),
(122,'BK202600122',121,13,6,8,'周野','13801130002',1,98.00,98.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 606 MINUTE),6,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 4 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 4 DAY),0),
(123,'BK202600123',121,13,6,10,'苏晓','13801130004',2,196.00,196.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 606 MINUTE),6,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 5 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 5 DAY),0),
(124,'BK202600124',31,4,3,8,'周野','13801130002',1,228.00,228.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 606 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 6 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 6 DAY),0),
(125,'BK202600125',31,4,3,11,'何以','13801130005',2,456.00,456.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 606 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 7 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 7 DAY),0),
(126,'BK202600126',31,4,3,12,'沈青','13801130006',1,228.00,228.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 606 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 8 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 8 DAY),0),
(127,'BK202600127',92,10,5,13,'顾南','13801130007',1,328.00,328.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 846 MINUTE),5,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 9 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 9 DAY),0),
(128,'BK202600128',92,10,5,8,'周野','13801130002',1,328.00,328.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 846 MINUTE),5,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 2 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 2 DAY),0),
(129,'BK202600129',92,10,5,9,'陈默','13801130003',1,328.00,328.00,0.00,3,NULL,NULL,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 3 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 3 DAY),0),
(130,'BK202600130',92,10,5,7,'林晚','13801130001',1,328.00,328.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 846 MINUTE),5,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 4 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 4 DAY),0),
(131,'BK202600131',91,10,5,13,'顾南','13801130007',1,328.00,328.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 606 MINUTE),5,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 5 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 5 DAY),0),
(132,'BK202600132',91,10,5,14,'许知','13801130008',1,328.00,328.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 606 MINUTE),5,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 6 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 6 DAY),0),
(133,'BK202600133',91,10,5,7,'林晚','13801130001',2,656.00,656.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 606 MINUTE),5,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 7 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 7 DAY),0),
(134,'BK202600134',94,10,5,9,'陈默','13801130003',1,328.00,328.00,0.00,3,NULL,NULL,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 8 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 8 DAY),0),
(135,'BK202600135',94,10,5,12,'沈青','13801130006',1,328.00,328.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 846 MINUTE),5,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 9 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 9 DAY),0),
(136,'BK202600136',94,10,5,14,'许知','13801130008',1,328.00,328.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 846 MINUTE),5,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 2 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 2 DAY),0),
(137,'BK202600137',94,10,5,7,'林晚','13801130001',1,328.00,328.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 846 MINUTE),5,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 3 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 3 DAY),0),
(138,'BK202600138',13,2,2,8,'周野','13801130002',1,428.00,428.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 606 MINUTE),2,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 4 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 4 DAY),0),
(139,'BK202600139',13,2,2,7,'林晚','13801130001',1,428.00,428.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 606 MINUTE),2,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 5 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 5 DAY),0),
(140,'BK202600140',13,2,2,11,'何以','13801130005',1,428.00,428.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 606 MINUTE),2,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 6 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 6 DAY),0),
(141,'BK202600141',53,6,3,12,'沈青','13801130006',1,288.00,288.00,0.00,2,NULL,NULL,'行程有变',NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 7 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 7 DAY),0),
(142,'BK202600142',53,6,3,9,'陈默','13801130003',1,288.00,288.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 606 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 8 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 8 DAY),0),
(143,'BK202600143',53,6,3,7,'林晚','13801130001',1,288.00,288.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 606 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 9 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 9 DAY),0),
(144,'BK202600144',93,10,5,12,'沈青','13801130006',1,328.00,328.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 606 MINUTE),5,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 2 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 2 DAY),0),
(145,'BK202600145',93,10,5,9,'陈默','13801130003',1,328.00,328.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 606 MINUTE),5,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 3 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 3 DAY),0),
(146,'BK202600146',93,10,5,11,'何以','13801130005',1,328.00,328.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 606 MINUTE),5,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 4 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 4 DAY),0),
(147,'BK202600147',83,9,4,10,'苏晓','13801130004',2,736.00,736.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 606 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 5 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 5 DAY),0),
(148,'BK202600148',83,9,4,14,'许知','13801130008',2,736.00,736.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 606 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 6 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 6 DAY),0),
(149,'BK202600149',83,9,4,13,'顾南','13801130007',2,736.00,736.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 606 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 7 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 7 DAY),0),
(150,'BK202600150',44,5,3,13,'顾南','13801130007',1,358.00,358.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 846 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 8 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 8 DAY),0),
(151,'BK202600151',44,5,3,7,'林晚','13801130001',1,358.00,358.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 846 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 9 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 9 DAY),0),
(152,'BK202600152',44,5,3,12,'沈青','13801130006',1,358.00,358.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 846 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 2 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 2 DAY),0),
(153,'BK202600153',42,5,3,8,'周野','13801130002',1,358.00,358.00,0.00,2,NULL,NULL,'行程有变',NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 3 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 3 DAY),0),
(154,'BK202600154',42,5,3,12,'沈青','13801130006',2,716.00,716.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 846 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 4 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 4 DAY),0),
(155,'BK202600155',42,5,3,13,'顾南','13801130007',2,716.00,716.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 846 MINUTE),3,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 5 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 5 DAY),0),
(156,'BK202600156',24,3,7,10,'苏晓','13801130004',2,536.00,536.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 846 MINUTE),7,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 6 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 6 DAY),0),
(157,'BK202600157',24,3,7,14,'许知','13801130008',1,268.00,268.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 846 MINUTE),7,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 7 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 7 DAY),0),
(158,'BK202600158',24,3,7,13,'顾南','13801130007',1,268.00,268.00,0.00,3,NULL,NULL,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 8 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 8 DAY),0),
(159,'BK202600159',103,11,5,10,'苏晓','13801130004',1,158.00,158.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 606 MINUTE),5,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 9 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 9 DAY),0),
(160,'BK202600160',103,11,5,12,'沈青','13801130006',1,158.00,158.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 606 MINUTE),5,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 2 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 2 DAY),0),
(161,'BK202600161',103,11,5,11,'何以','13801130005',1,158.00,158.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 606 MINUTE),5,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 3 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 3 DAY),0),
(162,'BK202600162',64,7,4,8,'周野','13801130002',1,298.00,298.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 846 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 4 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 4 DAY),0),
(163,'BK202600163',64,7,4,12,'沈青','13801130006',1,298.00,298.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 846 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 5 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 5 DAY),0),
(164,'BK202600164',113,12,6,7,'林晚','13801130001',2,256.00,256.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 606 MINUTE),6,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 6 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 6 DAY),0),
(165,'BK202600165',113,12,6,9,'陈默','13801130003',1,128.00,128.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 606 MINUTE),6,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 7 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 7 DAY),0),
(166,'BK202600166',2,1,2,8,'周野','13801130002',1,168.00,168.00,0.00,2,NULL,NULL,'行程有变',NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 8 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 8 DAY),0),
(167,'BK202600167',2,1,2,14,'许知','13801130008',1,168.00,168.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 846 MINUTE),2,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 9 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 9 DAY),0),
(168,'BK202600168',2,1,2,12,'沈青','13801130006',1,168.00,168.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 846 MINUTE),2,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 2 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 2 DAY),0),
(169,'BK202600169',82,9,4,11,'何以','13801130005',1,368.00,368.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 846 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 3 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 3 DAY),0),
(170,'BK202600170',82,9,4,8,'周野','13801130002',1,368.00,368.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 846 MINUTE),4,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 4 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 4 DAY),0),
(171,'BK202600171',124,13,6,9,'陈默','13801130003',1,98.00,98.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 846 MINUTE),6,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 5 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 5 DAY),0),
(172,'BK202600172',124,13,6,8,'周野','13801130002',2,196.00,196.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 846 MINUTE),6,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 6 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 6 DAY),0),
(173,'BK202600173',124,13,6,10,'苏晓','13801130004',1,98.00,98.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 846 MINUTE),6,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 7 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 7 DAY),0),
(174,'BK202600174',5,1,2,10,'苏晓','13801130004',1,168.00,168.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 606 MINUTE),2,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 8 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 8 DAY),0),
(175,'BK202600175',5,1,2,12,'沈青','13801130006',1,168.00,168.00,0.00,3,NULL,NULL,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 9 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 9 DAY),0),
(176,'BK202600176',5,1,2,7,'林晚','13801130001',1,168.00,168.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 606 MINUTE),2,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 2 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 2 DAY),0),
(177,'BK202600177',125,13,6,8,'周野','13801130002',2,196.00,196.00,0.00,3,NULL,NULL,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 3 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 3 DAY),0),
(178,'BK202600178',125,13,6,9,'陈默','13801130003',1,98.00,98.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 606 MINUTE),6,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 4 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 4 DAY),0),
(179,'BK202600179',125,13,6,14,'许知','13801130008',1,98.00,98.00,0.00,1,DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 606 MINUTE),6,NULL,NULL,DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 5 DAY),DATE_SUB(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 5 DAY),0),
(180,'BK202600180',120,12,6,7,'林晚','13801130001',10,1280.00,1280.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 120 HOUR),DATE_SUB(NOW(), INTERVAL 120 HOUR),0),
(181,'BK202600181',7,1,2,12,'沈青','13801130006',1,168.00,168.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 145 HOUR),DATE_SUB(NOW(), INTERVAL 145 HOUR),0),
(182,'BK202600182',35,4,3,12,'沈青','13801130006',1,228.00,228.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 2 HOUR),DATE_SUB(NOW(), INTERVAL 2 HOUR),0),
(183,'BK202600183',96,10,5,11,'何以','13801130005',1,328.00,328.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 27 HOUR),DATE_SUB(NOW(), INTERVAL 27 HOUR),0),
(184,'BK202600184',26,3,7,7,'林晚','13801130001',1,268.00,268.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 52 HOUR),DATE_SUB(NOW(), INTERVAL 52 HOUR),0),
(185,'BK202600185',18,2,2,11,'何以','13801130005',1,428.00,428.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 77 HOUR),DATE_SUB(NOW(), INTERVAL 77 HOUR),0),
(186,'BK202600186',18,2,2,10,'苏晓','13801130004',1,428.00,428.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 102 HOUR),DATE_SUB(NOW(), INTERVAL 102 HOUR),0),
(187,'BK202600187',86,9,4,11,'何以','13801130005',1,368.00,368.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 127 HOUR),DATE_SUB(NOW(), INTERVAL 127 HOUR),0),
(188,'BK202600188',128,13,6,14,'许知','13801130008',1,98.00,98.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 152 HOUR),DATE_SUB(NOW(), INTERVAL 152 HOUR),0),
(189,'BK202600189',30,3,7,9,'陈默','13801130003',1,268.00,268.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 0 HOUR),DATE_SUB(NOW(), INTERVAL 0 HOUR),0),
(190,'BK202600190',15,2,2,8,'周野','13801130002',4,1712.00,1712.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 25 HOUR),DATE_SUB(NOW(), INTERVAL 25 HOUR),0),
(191,'BK202600191',77,8,4,9,'陈默','13801130003',1,198.00,198.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 50 HOUR),DATE_SUB(NOW(), INTERVAL 50 HOUR),0),
(192,'BK202600192',38,4,3,12,'沈青','13801130006',1,228.00,228.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 75 HOUR),DATE_SUB(NOW(), INTERVAL 75 HOUR),0),
(193,'BK202600193',95,10,5,7,'林晚','13801130001',1,328.00,328.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 100 HOUR),DATE_SUB(NOW(), INTERVAL 100 HOUR),0),
(194,'BK202600194',29,3,7,9,'陈默','13801130003',1,268.00,268.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 125 HOUR),DATE_SUB(NOW(), INTERVAL 125 HOUR),0),
(195,'BK202600195',29,3,7,7,'林晚','13801130001',1,268.00,268.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 150 HOUR),DATE_SUB(NOW(), INTERVAL 150 HOUR),0),
(196,'BK202600196',79,8,4,7,'林晚','13801130001',1,198.00,198.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 7 HOUR),DATE_SUB(NOW(), INTERVAL 7 HOUR),0),
(197,'BK202600197',79,8,4,8,'周野','13801130002',1,198.00,198.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 32 HOUR),DATE_SUB(NOW(), INTERVAL 32 HOUR),0),
(198,'BK202600198',68,7,4,14,'许知','13801130008',1,298.00,298.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 48 HOUR),DATE_SUB(NOW(), INTERVAL 48 HOUR),0),
(199,'BK202600199',68,7,4,10,'苏晓','13801130004',1,298.00,298.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 73 HOUR),DATE_SUB(NOW(), INTERVAL 73 HOUR),0),
(200,'BK202600200',47,5,3,9,'陈默','13801130003',1,358.00,358.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 98 HOUR),DATE_SUB(NOW(), INTERVAL 98 HOUR),0),
(201,'BK202600201',36,4,3,13,'顾南','13801130007',1,228.00,228.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 123 HOUR),DATE_SUB(NOW(), INTERVAL 123 HOUR),0),
(202,'BK202600202',58,6,3,9,'陈默','13801130003',6,1728.00,1728.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 148 HOUR),DATE_SUB(NOW(), INTERVAL 148 HOUR),0),
(203,'BK202600203',117,12,6,12,'沈青','13801130006',1,128.00,128.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 5 HOUR),DATE_SUB(NOW(), INTERVAL 5 HOUR),0),
(204,'BK202600204',117,12,6,10,'苏晓','13801130004',1,128.00,128.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 30 HOUR),DATE_SUB(NOW(), INTERVAL 30 HOUR),0),
(205,'BK202600205',119,12,6,13,'顾南','13801130007',1,128.00,128.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 55 HOUR),DATE_SUB(NOW(), INTERVAL 55 HOUR),0),
(206,'BK202600206',97,10,5,13,'顾南','13801130007',1,328.00,328.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 80 HOUR),DATE_SUB(NOW(), INTERVAL 80 HOUR),0),
(207,'BK202600207',90,9,4,13,'顾南','13801130007',1,368.00,368.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 96 HOUR),DATE_SUB(NOW(), INTERVAL 96 HOUR),0),
(208,'BK202600208',98,10,5,14,'许知','13801130008',1,328.00,328.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 121 HOUR),DATE_SUB(NOW(), INTERVAL 121 HOUR),0),
(209,'BK202600209',98,10,5,10,'苏晓','13801130004',1,328.00,328.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 146 HOUR),DATE_SUB(NOW(), INTERVAL 146 HOUR),0),
(210,'BK202600210',9,1,2,10,'苏晓','13801130004',1,168.00,168.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 3 HOUR),DATE_SUB(NOW(), INTERVAL 3 HOUR),0),
(211,'BK202600211',49,5,3,11,'何以','13801130005',1,358.00,358.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 28 HOUR),DATE_SUB(NOW(), INTERVAL 28 HOUR),0),
(212,'BK202600212',65,7,4,8,'周野','13801130002',1,298.00,298.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 53 HOUR),DATE_SUB(NOW(), INTERVAL 53 HOUR),0),
(213,'BK202600213',110,11,5,10,'苏晓','13801130004',8,1264.00,1264.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 78 HOUR),DATE_SUB(NOW(), INTERVAL 78 HOUR),0),
(214,'BK202600214',109,11,5,13,'顾南','13801130007',1,158.00,158.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 103 HOUR),DATE_SUB(NOW(), INTERVAL 103 HOUR),0),
(215,'BK202600215',69,7,4,8,'周野','13801130002',1,298.00,298.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 128 HOUR),DATE_SUB(NOW(), INTERVAL 128 HOUR),0),
(216,'BK202600216',76,8,4,10,'苏晓','13801130004',1,198.00,198.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 144 HOUR),DATE_SUB(NOW(), INTERVAL 144 HOUR),0),
(217,'BK202600217',108,11,5,12,'沈青','13801130006',1,158.00,158.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 1 HOUR),DATE_SUB(NOW(), INTERVAL 1 HOUR),0),
(218,'BK202600218',108,11,5,11,'何以','13801130005',1,158.00,158.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 26 HOUR),DATE_SUB(NOW(), INTERVAL 26 HOUR),0),
(219,'BK202600219',129,13,6,11,'何以','13801130005',1,98.00,98.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 51 HOUR),DATE_SUB(NOW(), INTERVAL 51 HOUR),0),
(220,'BK202600220',28,3,7,9,'陈默','13801130003',1,268.00,268.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 76 HOUR),DATE_SUB(NOW(), INTERVAL 76 HOUR),0),
(221,'BK202600221',78,8,4,14,'许知','13801130008',1,198.00,198.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 101 HOUR),DATE_SUB(NOW(), INTERVAL 101 HOUR),0),
(222,'BK202600222',78,8,4,11,'何以','13801130005',1,198.00,198.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 126 HOUR),DATE_SUB(NOW(), INTERVAL 126 HOUR),0),
(223,'BK202600223',127,13,6,10,'苏晓','13801130004',1,98.00,98.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 151 HOUR),DATE_SUB(NOW(), INTERVAL 151 HOUR),0),
(224,'BK202600224',89,9,4,11,'何以','13801130005',4,1472.00,1472.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 8 HOUR),DATE_SUB(NOW(), INTERVAL 8 HOUR),0),
(225,'BK202600225',45,5,3,7,'林晚','13801130001',1,358.00,358.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 24 HOUR),DATE_SUB(NOW(), INTERVAL 24 HOUR),0),
(226,'BK202600226',45,5,3,14,'许知','13801130008',1,358.00,358.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 49 HOUR),DATE_SUB(NOW(), INTERVAL 49 HOUR),0),
(227,'BK202600227',105,11,5,13,'顾南','13801130007',1,158.00,158.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 74 HOUR),DATE_SUB(NOW(), INTERVAL 74 HOUR),0),
(228,'BK202600228',105,11,5,12,'沈青','13801130006',1,158.00,158.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 99 HOUR),DATE_SUB(NOW(), INTERVAL 99 HOUR),0),
(229,'BK202600229',56,6,3,11,'何以','13801130005',1,288.00,288.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 124 HOUR),DATE_SUB(NOW(), INTERVAL 124 HOUR),0),
(230,'BK202600230',56,6,3,12,'沈青','13801130006',1,288.00,288.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 149 HOUR),DATE_SUB(NOW(), INTERVAL 149 HOUR),0),
(231,'BK202600231',126,13,6,11,'何以','13801130005',1,98.00,98.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 6 HOUR),DATE_SUB(NOW(), INTERVAL 6 HOUR),0),
(232,'BK202600232',100,10,5,9,'陈默','13801130003',1,328.00,328.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 31 HOUR),DATE_SUB(NOW(), INTERVAL 31 HOUR),0),
(233,'BK202600233',100,10,5,12,'沈青','13801130006',1,328.00,328.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 56 HOUR),DATE_SUB(NOW(), INTERVAL 56 HOUR),0),
(234,'BK202600234',75,8,4,8,'周野','13801130002',1,198.00,198.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 72 HOUR),DATE_SUB(NOW(), INTERVAL 72 HOUR),0),
(235,'BK202600235',66,7,4,14,'许知','13801130008',1,298.00,298.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 97 HOUR),DATE_SUB(NOW(), INTERVAL 97 HOUR),0),
(236,'BK202600236',19,2,2,8,'周野','13801130002',1,428.00,428.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 122 HOUR),DATE_SUB(NOW(), INTERVAL 122 HOUR),0),
(237,'BK202600237',88,9,4,12,'沈青','13801130006',4,1472.00,1472.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 147 HOUR),DATE_SUB(NOW(), INTERVAL 147 HOUR),0),
(238,'BK202600238',60,6,3,13,'顾南','13801130007',1,288.00,288.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 4 HOUR),DATE_SUB(NOW(), INTERVAL 4 HOUR),0),
(239,'BK202600239',20,2,2,9,'陈默','13801130003',1,428.00,428.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 29 HOUR),DATE_SUB(NOW(), INTERVAL 29 HOUR),0),
(240,'BK202600240',37,4,3,9,'陈默','13801130003',1,228.00,228.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 54 HOUR),DATE_SUB(NOW(), INTERVAL 54 HOUR),0),
(241,'BK202600241',37,4,3,7,'林晚','13801130001',1,228.00,228.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 79 HOUR),DATE_SUB(NOW(), INTERVAL 79 HOUR),0),
(242,'BK202600242',67,7,4,13,'顾南','13801130007',1,298.00,298.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 104 HOUR),DATE_SUB(NOW(), INTERVAL 104 HOUR),0),
(243,'BK202600243',6,1,2,9,'陈默','13801130003',1,168.00,168.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 120 HOUR),DATE_SUB(NOW(), INTERVAL 120 HOUR),0),
(244,'BK202600244',10,1,2,10,'苏晓','13801130004',1,168.00,168.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 145 HOUR),DATE_SUB(NOW(), INTERVAL 145 HOUR),0),
(245,'BK202600245',10,1,2,9,'陈默','13801130003',1,168.00,168.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 2 HOUR),DATE_SUB(NOW(), INTERVAL 2 HOUR),0),
(246,'BK202600246',8,1,2,10,'苏晓','13801130004',1,168.00,168.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 27 HOUR),DATE_SUB(NOW(), INTERVAL 27 HOUR),0),
(247,'BK202600247',8,1,2,11,'何以','13801130005',1,168.00,168.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 52 HOUR),DATE_SUB(NOW(), INTERVAL 52 HOUR),0),
(248,'BK202600248',50,5,3,10,'苏晓','13801130004',1,358.00,358.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 77 HOUR),DATE_SUB(NOW(), INTERVAL 77 HOUR),0),
(249,'BK202600249',59,6,3,13,'顾南','13801130007',6,1728.00,1728.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 102 HOUR),DATE_SUB(NOW(), INTERVAL 102 HOUR),0),
(250,'BK202600250',39,4,3,8,'周野','13801130002',1,228.00,228.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 127 HOUR),DATE_SUB(NOW(), INTERVAL 127 HOUR),0),
(251,'BK202600251',70,7,4,7,'林晚','13801130001',1,298.00,298.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 152 HOUR),DATE_SUB(NOW(), INTERVAL 152 HOUR),0),
(252,'BK202600252',118,12,6,7,'林晚','13801130001',1,128.00,128.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 0 HOUR),DATE_SUB(NOW(), INTERVAL 0 HOUR),0),
(253,'BK202600253',118,12,6,13,'顾南','13801130007',1,128.00,128.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 25 HOUR),DATE_SUB(NOW(), INTERVAL 25 HOUR),0),
(254,'BK202600254',116,12,6,11,'何以','13801130005',1,128.00,128.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 50 HOUR),DATE_SUB(NOW(), INTERVAL 50 HOUR),0),
(255,'BK202600255',99,10,5,7,'林晚','13801130001',1,328.00,328.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 75 HOUR),DATE_SUB(NOW(), INTERVAL 75 HOUR),0),
(256,'BK202600256',106,11,5,14,'许知','13801130008',1,158.00,158.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 100 HOUR),DATE_SUB(NOW(), INTERVAL 100 HOUR),0),
(257,'BK202600257',106,11,5,9,'陈默','13801130003',1,158.00,158.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 125 HOUR),DATE_SUB(NOW(), INTERVAL 125 HOUR),0),
(258,'BK202600258',40,4,3,14,'许知','13801130008',1,228.00,228.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 150 HOUR),DATE_SUB(NOW(), INTERVAL 150 HOUR),0),
(259,'BK202600259',130,13,6,9,'陈默','13801130003',1,98.00,98.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 7 HOUR),DATE_SUB(NOW(), INTERVAL 7 HOUR),0),
(260,'BK202600260',87,9,4,14,'许知','13801130008',4,1472.00,1472.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 32 HOUR),DATE_SUB(NOW(), INTERVAL 32 HOUR),0),
(261,'BK202600261',16,2,2,7,'林晚','13801130001',1,428.00,428.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 48 HOUR),DATE_SUB(NOW(), INTERVAL 48 HOUR),0),
(262,'BK202600262',80,8,4,7,'林晚','13801130001',1,198.00,198.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 73 HOUR),DATE_SUB(NOW(), INTERVAL 73 HOUR),0),
(263,'BK202600263',80,8,4,11,'何以','13801130005',1,198.00,198.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 98 HOUR),DATE_SUB(NOW(), INTERVAL 98 HOUR),0),
(264,'BK202600264',104,11,5,8,'周野','13801130002',1,158.00,158.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 123 HOUR),DATE_SUB(NOW(), INTERVAL 123 HOUR),0),
(265,'BK202600265',17,2,2,8,'周野','13801130002',1,428.00,428.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 148 HOUR),DATE_SUB(NOW(), INTERVAL 148 HOUR),0),
(266,'BK202600266',46,5,3,13,'顾南','13801130007',1,358.00,358.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 5 HOUR),DATE_SUB(NOW(), INTERVAL 5 HOUR),0),
(267,'BK202600267',46,5,3,12,'沈青','13801130006',1,358.00,358.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 30 HOUR),DATE_SUB(NOW(), INTERVAL 30 HOUR),0),
(268,'BK202600268',107,11,5,12,'沈青','13801130006',1,158.00,158.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 55 HOUR),DATE_SUB(NOW(), INTERVAL 55 HOUR),0),
(269,'BK202600269',107,11,5,8,'周野','13801130002',1,158.00,158.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 80 HOUR),DATE_SUB(NOW(), INTERVAL 80 HOUR),0),
(270,'BK202600270',27,3,7,14,'许知','13801130008',1,268.00,268.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 96 HOUR),DATE_SUB(NOW(), INTERVAL 96 HOUR),0),
(271,'BK202600271',27,3,7,7,'林晚','13801130001',1,268.00,268.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 121 HOUR),DATE_SUB(NOW(), INTERVAL 121 HOUR),0),
(272,'BK202600272',48,5,3,8,'周野','13801130002',1,358.00,358.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 146 HOUR),DATE_SUB(NOW(), INTERVAL 146 HOUR),0),
(273,'BK202600273',48,5,3,7,'林晚','13801130001',1,358.00,358.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 3 HOUR),DATE_SUB(NOW(), INTERVAL 3 HOUR),0),
(274,'BK202600274',57,6,3,7,'林晚','13801130001',6,1728.00,1728.00,0.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 28 HOUR),DATE_SUB(NOW(), INTERVAL 28 HOUR),0);

-- 按报名情况回填时段已报名数与状态（满员置 1，已结束置 2）
UPDATE `course_slot` SET `booked`=4, `status`=2 WHERE `id`=1;
UPDATE `course_slot` SET `booked`=2, `status`=2 WHERE `id`=2;
UPDATE `course_slot` SET `booked`=3, `status`=2 WHERE `id`=3;
UPDATE `course_slot` SET `booked`=3, `status`=2 WHERE `id`=4;
UPDATE `course_slot` SET `booked`=2, `status`=2 WHERE `id`=5;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=6;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=7;
UPDATE `course_slot` SET `booked`=2, `status`=0 WHERE `id`=8;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=9;
UPDATE `course_slot` SET `booked`=2, `status`=0 WHERE `id`=10;
UPDATE `course_slot` SET `booked`=5, `status`=2 WHERE `id`=11;
UPDATE `course_slot` SET `booked`=1, `status`=2 WHERE `id`=12;
UPDATE `course_slot` SET `booked`=3, `status`=2 WHERE `id`=13;
UPDATE `course_slot` SET `booked`=3, `status`=2 WHERE `id`=14;
UPDATE `course_slot` SET `booked`=4, `status`=1 WHERE `id`=15;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=16;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=17;
UPDATE `course_slot` SET `booked`=2, `status`=0 WHERE `id`=18;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=19;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=20;
UPDATE `course_slot` SET `booked`=3, `status`=2 WHERE `id`=21;
UPDATE `course_slot` SET `booked`=5, `status`=2 WHERE `id`=22;
UPDATE `course_slot` SET `booked`=3, `status`=2 WHERE `id`=23;
UPDATE `course_slot` SET `booked`=3, `status`=2 WHERE `id`=24;
UPDATE `course_slot` SET `booked`=3, `status`=2 WHERE `id`=25;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=26;
UPDATE `course_slot` SET `booked`=2, `status`=0 WHERE `id`=27;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=28;
UPDATE `course_slot` SET `booked`=2, `status`=0 WHERE `id`=29;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=30;
UPDATE `course_slot` SET `booked`=4, `status`=2 WHERE `id`=31;
UPDATE `course_slot` SET `booked`=3, `status`=2 WHERE `id`=32;
UPDATE `course_slot` SET `booked`=2, `status`=2 WHERE `id`=33;
UPDATE `course_slot` SET `booked`=4, `status`=2 WHERE `id`=34;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=35;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=36;
UPDATE `course_slot` SET `booked`=2, `status`=0 WHERE `id`=37;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=38;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=39;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=40;
UPDATE `course_slot` SET `booked`=4, `status`=2 WHERE `id`=41;
UPDATE `course_slot` SET `booked`=4, `status`=2 WHERE `id`=42;
UPDATE `course_slot` SET `booked`=3, `status`=2 WHERE `id`=43;
UPDATE `course_slot` SET `booked`=3, `status`=2 WHERE `id`=44;
UPDATE `course_slot` SET `booked`=2, `status`=0 WHERE `id`=45;
UPDATE `course_slot` SET `booked`=2, `status`=0 WHERE `id`=46;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=47;
UPDATE `course_slot` SET `booked`=2, `status`=0 WHERE `id`=48;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=49;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=50;
UPDATE `course_slot` SET `booked`=3, `status`=2 WHERE `id`=51;
UPDATE `course_slot` SET `booked`=2, `status`=2 WHERE `id`=52;
UPDATE `course_slot` SET `booked`=2, `status`=2 WHERE `id`=53;
UPDATE `course_slot` SET `booked`=2, `status`=2 WHERE `id`=54;
UPDATE `course_slot` SET `booked`=4, `status`=2 WHERE `id`=55;
UPDATE `course_slot` SET `booked`=2, `status`=0 WHERE `id`=56;
UPDATE `course_slot` SET `booked`=6, `status`=1 WHERE `id`=57;
UPDATE `course_slot` SET `booked`=6, `status`=1 WHERE `id`=58;
UPDATE `course_slot` SET `booked`=6, `status`=1 WHERE `id`=59;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=60;
UPDATE `course_slot` SET `booked`=3, `status`=2 WHERE `id`=61;
UPDATE `course_slot` SET `booked`=2, `status`=2 WHERE `id`=62;
UPDATE `course_slot` SET `booked`=3, `status`=2 WHERE `id`=63;
UPDATE `course_slot` SET `booked`=2, `status`=2 WHERE `id`=64;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=65;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=66;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=67;
UPDATE `course_slot` SET `booked`=2, `status`=0 WHERE `id`=68;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=69;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=70;
UPDATE `course_slot` SET `booked`=6, `status`=2 WHERE `id`=71;
UPDATE `course_slot` SET `booked`=4, `status`=2 WHERE `id`=72;
UPDATE `course_slot` SET `booked`=1, `status`=2 WHERE `id`=73;
UPDATE `course_slot` SET `booked`=3, `status`=2 WHERE `id`=74;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=75;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=76;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=77;
UPDATE `course_slot` SET `booked`=2, `status`=0 WHERE `id`=78;
UPDATE `course_slot` SET `booked`=2, `status`=0 WHERE `id`=79;
UPDATE `course_slot` SET `booked`=2, `status`=0 WHERE `id`=80;
UPDATE `course_slot` SET `booked`=2, `status`=2 WHERE `id`=81;
UPDATE `course_slot` SET `booked`=2, `status`=2 WHERE `id`=82;
UPDATE `course_slot` SET `booked`=6, `status`=2 WHERE `id`=83;
UPDATE `course_slot` SET `booked`=3, `status`=2 WHERE `id`=84;
UPDATE `course_slot` SET `booked`=5, `status`=2 WHERE `id`=85;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=86;
UPDATE `course_slot` SET `booked`=4, `status`=1 WHERE `id`=87;
UPDATE `course_slot` SET `booked`=4, `status`=1 WHERE `id`=88;
UPDATE `course_slot` SET `booked`=4, `status`=1 WHERE `id`=89;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=90;
UPDATE `course_slot` SET `booked`=4, `status`=2 WHERE `id`=91;
UPDATE `course_slot` SET `booked`=3, `status`=2 WHERE `id`=92;
UPDATE `course_slot` SET `booked`=3, `status`=2 WHERE `id`=93;
UPDATE `course_slot` SET `booked`=3, `status`=2 WHERE `id`=94;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=95;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=96;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=97;
UPDATE `course_slot` SET `booked`=2, `status`=0 WHERE `id`=98;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=99;
UPDATE `course_slot` SET `booked`=2, `status`=0 WHERE `id`=100;
UPDATE `course_slot` SET `booked`=3, `status`=2 WHERE `id`=101;
UPDATE `course_slot` SET `booked`=2, `status`=2 WHERE `id`=102;
UPDATE `course_slot` SET `booked`=3, `status`=2 WHERE `id`=103;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=104;
UPDATE `course_slot` SET `booked`=2, `status`=0 WHERE `id`=105;
UPDATE `course_slot` SET `booked`=2, `status`=0 WHERE `id`=106;
UPDATE `course_slot` SET `booked`=2, `status`=0 WHERE `id`=107;
UPDATE `course_slot` SET `booked`=2, `status`=0 WHERE `id`=108;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=109;
UPDATE `course_slot` SET `booked`=8, `status`=1 WHERE `id`=110;
UPDATE `course_slot` SET `booked`=5, `status`=2 WHERE `id`=111;
UPDATE `course_slot` SET `booked`=2, `status`=2 WHERE `id`=112;
UPDATE `course_slot` SET `booked`=3, `status`=2 WHERE `id`=113;
UPDATE `course_slot` SET `booked`=2, `status`=2 WHERE `id`=114;
UPDATE `course_slot` SET `booked`=2, `status`=2 WHERE `id`=115;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=116;
UPDATE `course_slot` SET `booked`=2, `status`=0 WHERE `id`=117;
UPDATE `course_slot` SET `booked`=2, `status`=0 WHERE `id`=118;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=119;
UPDATE `course_slot` SET `booked`=10, `status`=1 WHERE `id`=120;
UPDATE `course_slot` SET `booked`=3, `status`=2 WHERE `id`=121;
UPDATE `course_slot` SET `booked`=3, `status`=2 WHERE `id`=122;
UPDATE `course_slot` SET `booked`=4, `status`=2 WHERE `id`=123;
UPDATE `course_slot` SET `booked`=4, `status`=2 WHERE `id`=124;
UPDATE `course_slot` SET `booked`=2, `status`=2 WHERE `id`=125;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=126;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=127;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=128;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=129;
UPDATE `course_slot` SET `booked`=1, `status`=0 WHERE `id`=130;

-- ---------------- 材料包（10 种，可加购带走，也是材料成本核算基准） ----------------
INSERT INTO `material` (`id`,`material_no`,`name`,`craft_type`,`spec`,`unit`,`unit_cost`,`price`,`stock`,`image`,`status`,`create_time`,`update_time`,`deleted`) VALUES
(1,'MT-202604-001','蓝草染全套材料包','扎染','含蓝靛膏 200g','套',42.00,68.00,36,'/uploads/seed/material/01.jpg',1,DATE_SUB(NOW(), INTERVAL 160 DAY),DATE_SUB(NOW(), INTERVAL 160 DAY),0),
(2,'MT-202605-002','扎结绳与夹板','扎染','棉绳 20m + 木夹 6 只','套',8.00,12.00,80,'/uploads/seed/material/02.jpg',1,DATE_SUB(NOW(), INTERVAL 151 DAY),DATE_SUB(NOW(), INTERVAL 151 DAY),0),
(3,'MT-202606-003','素坯陶杯','陶艺','高白泥素坯 1 只','只',18.00,32.00,24,'/uploads/seed/material/03.jpg',1,DATE_SUB(NOW(), INTERVAL 142 DAY),DATE_SUB(NOW(), INTERVAL 142 DAY),0),
(4,'MT-202607-004','釉下彩 6 色','陶艺','10ml×6','盒',36.00,58.00,18,'/uploads/seed/material/04.jpg',1,DATE_SUB(NOW(), INTERVAL 133 DAY),DATE_SUB(NOW(), INTERVAL 133 DAY),0),
(5,'MT-202608-005','竹丝一束','竹编','1mm 竹丝 100 根','束',22.00,38.00,40,'/uploads/seed/material/05.jpg',1,DATE_SUB(NOW(), INTERVAL 124 DAY),DATE_SUB(NOW(), INTERVAL 124 DAY),0),
(6,'MT-202609-006','竹片与藏头针','竹编','楠竹片 30 根','套',14.00,24.00,52,'/uploads/seed/material/06.jpg',1,DATE_SUB(NOW(), INTERVAL 115 DAY),DATE_SUB(NOW(), INTERVAL 115 DAY),0),
(7,'MT-202610-007','榉木盘坯','木作','18cm 圆坯','块',26.00,46.00,20,'/uploads/seed/material/01.jpg',1,DATE_SUB(NOW(), INTERVAL 106 DAY),DATE_SUB(NOW(), INTERVAL 106 DAY),0),
(8,'MT-202611-008','木蜡油 100ml','木作','食品级','瓶',19.00,32.00,30,'/uploads/seed/material/02.jpg',1,DATE_SUB(NOW(), INTERVAL 97 DAY),DATE_SUB(NOW(), INTERVAL 97 DAY),0),
(9,'MT-202612-009','红纸与剪纸刀','剪纸','宣纸 20 张 + 刻刀','套',9.00,16.00,66,'/uploads/seed/material/03.jpg',1,DATE_SUB(NOW(), INTERVAL 88 DAY),DATE_SUB(NOW(), INTERVAL 88 DAY),0),
(10,'MT-202613-010','团花图样册','剪纸','12 种折法图解','本',12.00,22.00,44,'/uploads/seed/material/04.jpg',1,DATE_SUB(NOW(), INTERVAL 79 DAY),DATE_SUB(NOW(), INTERVAL 79 DAY),0);

-- ---------------- 加购材料包明细（部分约课加购，用于演示金额拆分） ----------------
INSERT INTO `booking_material` (`id`,`booking_id`,`material_id`,`material_name`,`qty`,`amount`,`create_time`) VALUES
(1,1,5,'竹丝一束',1,38.00,DATE_SUB(NOW(), INTERVAL 25 DAY)),
(2,2,6,'竹片与藏头针',1,24.00,DATE_SUB(NOW(), INTERVAL 39 DAY)),
(3,3,6,'竹片与藏头针',1,24.00,DATE_SUB(NOW(), INTERVAL 26 DAY)),
(4,4,5,'竹丝一束',2,76.00,DATE_SUB(NOW(), INTERVAL 2 DAY)),
(5,15,6,'竹片与藏头针',1,24.00,DATE_SUB(NOW(), INTERVAL 20 DAY)),
(6,18,6,'竹片与藏头针',1,24.00,DATE_SUB(NOW(), INTERVAL 30 DAY)),
(7,20,1,'蓝草染全套材料包',1,68.00,DATE_SUB(NOW(), INTERVAL 5 DAY)),
(8,26,10,'团花图样册',1,22.00,DATE_SUB(NOW(), INTERVAL 2 DAY)),
(9,35,6,'竹片与藏头针',1,24.00,DATE_SUB(NOW(), INTERVAL 8 DAY)),
(10,38,10,'团花图样册',1,22.00,DATE_SUB(NOW(), INTERVAL 11 DAY)),
(11,39,10,'团花图样册',2,44.00,DATE_SUB(NOW(), INTERVAL 21 DAY)),
(12,41,10,'团花图样册',1,22.00,DATE_SUB(NOW(), INTERVAL 14 DAY)),
(13,43,3,'素坯陶杯',1,32.00,DATE_SUB(NOW(), INTERVAL 18 DAY)),
(14,44,4,'釉下彩 6 色',1,58.00,DATE_SUB(NOW(), INTERVAL 14 DAY)),
(15,47,6,'竹片与藏头针',1,24.00,DATE_SUB(NOW(), INTERVAL 20 DAY)),
(16,50,4,'釉下彩 6 色',1,58.00,DATE_SUB(NOW(), INTERVAL 10 DAY)),
(17,52,3,'素坯陶杯',1,32.00,DATE_SUB(NOW(), INTERVAL 9 DAY)),
(18,59,1,'蓝草染全套材料包',1,68.00,DATE_SUB(NOW(), INTERVAL 30 DAY)),
(19,64,1,'蓝草染全套材料包',1,68.00,DATE_SUB(NOW(), INTERVAL 21 DAY)),
(20,65,2,'扎结绳与夹板',1,12.00,DATE_SUB(NOW(), INTERVAL 16 DAY)),
(21,68,2,'扎结绳与夹板',1,12.00,DATE_SUB(NOW(), INTERVAL 28 DAY)),
(22,71,1,'蓝草染全套材料包',1,68.00,DATE_SUB(NOW(), INTERVAL 1 DAY)),
(23,72,4,'釉下彩 6 色',1,58.00,DATE_SUB(NOW(), INTERVAL 25 DAY)),
(24,73,3,'素坯陶杯',1,32.00,DATE_SUB(NOW(), INTERVAL 25 DAY)),
(25,77,1,'蓝草染全套材料包',1,68.00,DATE_SUB(NOW(), INTERVAL 10 DAY)),
(26,80,5,'竹丝一束',1,38.00,DATE_SUB(NOW(), INTERVAL 36 DAY)),
(27,81,6,'竹片与藏头针',1,24.00,DATE_SUB(NOW(), INTERVAL 1 DAY)),
(28,83,6,'竹片与藏头针',1,24.00,DATE_SUB(NOW(), INTERVAL 11 DAY)),
(29,89,3,'素坯陶杯',1,32.00,DATE_SUB(NOW(), INTERVAL 2 DAY)),
(30,91,9,'红纸与剪纸刀',1,16.00,DATE_SUB(NOW(), INTERVAL 12 DAY)),
(31,94,2,'扎结绳与夹板',1,12.00,DATE_SUB(NOW(), INTERVAL 16 DAY)),
(32,96,3,'素坯陶杯',1,32.00,DATE_SUB(NOW(), INTERVAL 24 DAY)),
(33,97,4,'釉下彩 6 色',1,58.00,DATE_SUB(NOW(), INTERVAL 3 DAY)),
(34,100,6,'竹片与藏头针',2,48.00,DATE_SUB(NOW(), INTERVAL 2 DAY)),
(35,103,6,'竹片与藏头针',1,24.00,DATE_SUB(NOW(), INTERVAL 6 DAY)),
(36,105,5,'竹丝一束',1,38.00,DATE_SUB(NOW(), INTERVAL 24 DAY)),
(37,109,4,'釉下彩 6 色',1,58.00,DATE_SUB(NOW(), INTERVAL 15 DAY)),
(38,110,3,'素坯陶杯',1,32.00,DATE_SUB(NOW(), INTERVAL 10 DAY)),
(39,112,2,'扎结绳与夹板',2,24.00,DATE_SUB(NOW(), INTERVAL 25 DAY)),
(40,115,2,'扎结绳与夹板',1,12.00,DATE_SUB(NOW(), INTERVAL 21 DAY)),
(41,119,2,'扎结绳与夹板',1,12.00,DATE_SUB(NOW(), INTERVAL 8 DAY)),
(42,120,2,'扎结绳与夹板',1,12.00,DATE_SUB(NOW(), INTERVAL 39 DAY)),
(43,122,9,'红纸与剪纸刀',1,16.00,DATE_SUB(NOW(), INTERVAL 10 DAY)),
(44,123,10,'团花图样册',1,22.00,DATE_SUB(NOW(), INTERVAL 1 DAY)),
(45,124,4,'釉下彩 6 色',1,58.00,DATE_SUB(NOW(), INTERVAL 29 DAY)),
(46,125,4,'釉下彩 6 色',1,58.00,DATE_SUB(NOW(), INTERVAL 40 DAY)),
(47,126,3,'素坯陶杯',2,64.00,DATE_SUB(NOW(), INTERVAL 40 DAY)),
(48,130,8,'木蜡油 100ml',2,64.00,DATE_SUB(NOW(), INTERVAL 19 DAY)),
(49,131,7,'榉木盘坯',1,46.00,DATE_SUB(NOW(), INTERVAL 32 DAY)),
(50,132,7,'榉木盘坯',1,46.00,DATE_SUB(NOW(), INTERVAL 3 DAY)),
(51,136,7,'榉木盘坯',1,46.00,DATE_SUB(NOW(), INTERVAL 1 DAY)),
(52,137,7,'榉木盘坯',1,46.00,DATE_SUB(NOW(), INTERVAL 20 DAY)),
(53,144,7,'榉木盘坯',1,46.00,DATE_SUB(NOW(), INTERVAL 22 DAY)),
(54,147,6,'竹片与藏头针',1,24.00,DATE_SUB(NOW(), INTERVAL 18 DAY)),
(55,150,3,'素坯陶杯',1,32.00,DATE_SUB(NOW(), INTERVAL 15 DAY)),
(56,151,4,'釉下彩 6 色',2,116.00,DATE_SUB(NOW(), INTERVAL 25 DAY)),
(57,152,4,'釉下彩 6 色',1,58.00,DATE_SUB(NOW(), INTERVAL 20 DAY)),
(58,156,2,'扎结绳与夹板',1,12.00,DATE_SUB(NOW(), INTERVAL 29 DAY)),
(59,159,8,'木蜡油 100ml',1,32.00,DATE_SUB(NOW(), INTERVAL 32 DAY)),
(60,160,7,'榉木盘坯',2,92.00,DATE_SUB(NOW(), INTERVAL 9 DAY)),
(61,167,2,'扎结绳与夹板',1,12.00,DATE_SUB(NOW(), INTERVAL 40 DAY)),
(62,171,9,'红纸与剪纸刀',1,16.00,DATE_SUB(NOW(), INTERVAL 9 DAY)),
(63,172,10,'团花图样册',1,22.00,DATE_SUB(NOW(), INTERVAL 17 DAY)),
(64,173,10,'团花图样册',1,22.00,DATE_SUB(NOW(), INTERVAL 29 DAY)),
(65,175,1,'蓝草染全套材料包',1,68.00,DATE_SUB(NOW(), INTERVAL 11 DAY)),
(66,177,10,'团花图样册',1,22.00,DATE_SUB(NOW(), INTERVAL 40 DAY)),
(67,180,10,'团花图样册',1,22.00,DATE_SUB(NOW(), INTERVAL 24 DAY)),
(68,181,1,'蓝草染全套材料包',1,68.00,DATE_SUB(NOW(), INTERVAL 34 DAY)),
(69,182,3,'素坯陶杯',1,32.00,DATE_SUB(NOW(), INTERVAL 8 DAY)),
(70,183,7,'榉木盘坯',1,46.00,DATE_SUB(NOW(), INTERVAL 28 DAY)),
(71,187,6,'竹片与藏头针',1,24.00,DATE_SUB(NOW(), INTERVAL 30 DAY)),
(72,189,2,'扎结绳与夹板',1,12.00,DATE_SUB(NOW(), INTERVAL 14 DAY)),
(73,190,1,'蓝草染全套材料包',2,136.00,DATE_SUB(NOW(), INTERVAL 13 DAY)),
(74,191,5,'竹丝一束',2,76.00,DATE_SUB(NOW(), INTERVAL 1 DAY)),
(75,192,4,'釉下彩 6 色',1,58.00,DATE_SUB(NOW(), INTERVAL 9 DAY)),
(76,193,8,'木蜡油 100ml',1,32.00,DATE_SUB(NOW(), INTERVAL 37 DAY)),
(77,196,6,'竹片与藏头针',1,24.00,DATE_SUB(NOW(), INTERVAL 1 DAY)),
(78,197,6,'竹片与藏头针',1,24.00,DATE_SUB(NOW(), INTERVAL 22 DAY)),
(79,200,4,'釉下彩 6 色',1,58.00,DATE_SUB(NOW(), INTERVAL 36 DAY)),
(80,204,10,'团花图样册',1,22.00,DATE_SUB(NOW(), INTERVAL 17 DAY)),
(81,212,5,'竹丝一束',1,38.00,DATE_SUB(NOW(), INTERVAL 39 DAY)),
(82,213,7,'榉木盘坯',1,46.00,DATE_SUB(NOW(), INTERVAL 1 DAY)),
(83,215,5,'竹丝一束',1,38.00,DATE_SUB(NOW(), INTERVAL 9 DAY)),
(84,216,5,'竹丝一束',1,38.00,DATE_SUB(NOW(), INTERVAL 30 DAY)),
(85,217,7,'榉木盘坯',1,46.00,DATE_SUB(NOW(), INTERVAL 32 DAY)),
(86,220,1,'蓝草染全套材料包',2,136.00,DATE_SUB(NOW(), INTERVAL 8 DAY)),
(87,221,6,'竹片与藏头针',1,24.00,DATE_SUB(NOW(), INTERVAL 7 DAY)),
(88,223,10,'团花图样册',1,22.00,DATE_SUB(NOW(), INTERVAL 20 DAY)),
(89,225,4,'釉下彩 6 色',1,58.00,DATE_SUB(NOW(), INTERVAL 33 DAY)),
(90,226,4,'釉下彩 6 色',1,58.00,DATE_SUB(NOW(), INTERVAL 21 DAY)),
(91,229,4,'釉下彩 6 色',1,58.00,DATE_SUB(NOW(), INTERVAL 33 DAY)),
(92,230,3,'素坯陶杯',1,32.00,DATE_SUB(NOW(), INTERVAL 4 DAY)),
(93,231,9,'红纸与剪纸刀',1,16.00,DATE_SUB(NOW(), INTERVAL 19 DAY)),
(94,232,8,'木蜡油 100ml',1,32.00,DATE_SUB(NOW(), INTERVAL 9 DAY)),
(95,233,7,'榉木盘坯',1,46.00,DATE_SUB(NOW(), INTERVAL 22 DAY)),
(96,234,6,'竹片与藏头针',1,24.00,DATE_SUB(NOW(), INTERVAL 25 DAY)),
(97,237,6,'竹片与藏头针',1,24.00,DATE_SUB(NOW(), INTERVAL 17 DAY)),
(98,239,1,'蓝草染全套材料包',1,68.00,DATE_SUB(NOW(), INTERVAL 18 DAY)),
(99,241,4,'釉下彩 6 色',1,58.00,DATE_SUB(NOW(), INTERVAL 36 DAY)),
(100,242,5,'竹丝一束',1,38.00,DATE_SUB(NOW(), INTERVAL 35 DAY)),
(101,243,1,'蓝草染全套材料包',2,136.00,DATE_SUB(NOW(), INTERVAL 10 DAY)),
(102,247,1,'蓝草染全套材料包',1,68.00,DATE_SUB(NOW(), INTERVAL 16 DAY)),
(103,248,4,'釉下彩 6 色',2,116.00,DATE_SUB(NOW(), INTERVAL 9 DAY)),
(104,249,4,'釉下彩 6 色',1,58.00,DATE_SUB(NOW(), INTERVAL 33 DAY)),
(105,251,5,'竹丝一束',1,38.00,DATE_SUB(NOW(), INTERVAL 6 DAY)),
(106,255,8,'木蜡油 100ml',1,32.00,DATE_SUB(NOW(), INTERVAL 1 DAY)),
(107,256,8,'木蜡油 100ml',2,64.00,DATE_SUB(NOW(), INTERVAL 16 DAY)),
(108,258,3,'素坯陶杯',1,32.00,DATE_SUB(NOW(), INTERVAL 4 DAY)),
(109,259,9,'红纸与剪纸刀',2,32.00,DATE_SUB(NOW(), INTERVAL 11 DAY)),
(110,260,6,'竹片与藏头针',1,24.00,DATE_SUB(NOW(), INTERVAL 35 DAY)),
(111,264,7,'榉木盘坯',1,46.00,DATE_SUB(NOW(), INTERVAL 15 DAY)),
(112,266,3,'素坯陶杯',2,64.00,DATE_SUB(NOW(), INTERVAL 5 DAY)),
(113,267,3,'素坯陶杯',1,32.00,DATE_SUB(NOW(), INTERVAL 24 DAY)),
(114,270,2,'扎结绳与夹板',2,24.00,DATE_SUB(NOW(), INTERVAL 17 DAY)),
(115,271,1,'蓝草染全套材料包',1,68.00,DATE_SUB(NOW(), INTERVAL 29 DAY)),
(116,273,3,'素坯陶杯',1,32.00,DATE_SUB(NOW(), INTERVAL 22 DAY)),
(117,274,3,'素坯陶杯',1,32.00,DATE_SUB(NOW(), INTERVAL 23 DAY));

-- 加购金额回填到约课总额，保证 amount = material_fee + extra_fee
UPDATE `booking` SET `extra_fee`=38.00, `amount`=406.00 WHERE `id`=1;
UPDATE `booking` SET `extra_fee`=24.00, `amount`=392.00 WHERE `id`=2;
UPDATE `booking` SET `extra_fee`=24.00, `amount`=760.00 WHERE `id`=3;
UPDATE `booking` SET `extra_fee`=76.00, `amount`=444.00 WHERE `id`=4;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=288.00 WHERE `id`=5;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=576.00 WHERE `id`=6;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=288.00 WHERE `id`=7;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=158.00 WHERE `id`=8;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=158.00 WHERE `id`=9;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=158.00 WHERE `id`=10;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=158.00 WHERE `id`=11;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=158.00 WHERE `id`=12;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=158.00 WHERE `id`=13;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=298.00 WHERE `id`=14;
UPDATE `booking` SET `extra_fee`=24.00, `amount`=620.00 WHERE `id`=15;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=198.00 WHERE `id`=16;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=198.00 WHERE `id`=17;
UPDATE `booking` SET `extra_fee`=24.00, `amount`=222.00 WHERE `id`=18;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=168.00 WHERE `id`=19;
UPDATE `booking` SET `extra_fee`=68.00, `amount`=236.00 WHERE `id`=20;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=168.00 WHERE `id`=21;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=128.00 WHERE `id`=22;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=128.00 WHERE `id`=23;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=128.00 WHERE `id`=24;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=256.00 WHERE `id`=25;
UPDATE `booking` SET `extra_fee`=22.00, `amount`=218.00 WHERE `id`=26;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=98.00 WHERE `id`=27;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=98.00 WHERE `id`=28;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=98.00 WHERE `id`=29;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=196.00 WHERE `id`=30;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=98.00 WHERE `id`=31;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=98.00 WHERE `id`=32;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=396.00 WHERE `id`=33;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=198.00 WHERE `id`=34;
UPDATE `booking` SET `extra_fee`=24.00, `amount`=222.00 WHERE `id`=35;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=396.00 WHERE `id`=36;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=128.00 WHERE `id`=37;
UPDATE `booking` SET `extra_fee`=22.00, `amount`=150.00 WHERE `id`=38;
UPDATE `booking` SET `extra_fee`=44.00, `amount`=172.00 WHERE `id`=39;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=128.00 WHERE `id`=40;
UPDATE `booking` SET `extra_fee`=22.00, `amount`=150.00 WHERE `id`=41;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=128.00 WHERE `id`=42;
UPDATE `booking` SET `extra_fee`=32.00, `amount`=260.00 WHERE `id`=43;
UPDATE `booking` SET `extra_fee`=58.00, `amount`=286.00 WHERE `id`=44;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=228.00 WHERE `id`=45;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=456.00 WHERE `id`=46;
UPDATE `booking` SET `extra_fee`=24.00, `amount`=392.00 WHERE `id`=47;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=368.00 WHERE `id`=48;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=368.00 WHERE `id`=49;
UPDATE `booking` SET `extra_fee`=58.00, `amount`=416.00 WHERE `id`=50;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=358.00 WHERE `id`=51;
UPDATE `booking` SET `extra_fee`=32.00, `amount`=390.00 WHERE `id`=52;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=358.00 WHERE `id`=53;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=288.00 WHERE `id`=54;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=288.00 WHERE `id`=55;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=288.00 WHERE `id`=56;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=268.00 WHERE `id`=57;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=268.00 WHERE `id`=58;
UPDATE `booking` SET `extra_fee`=68.00, `amount`=336.00 WHERE `id`=59;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=298.00 WHERE `id`=60;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=298.00 WHERE `id`=61;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=298.00 WHERE `id`=62;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=298.00 WHERE `id`=63;
UPDATE `booking` SET `extra_fee`=68.00, `amount`=336.00 WHERE `id`=64;
UPDATE `booking` SET `extra_fee`=12.00, `amount`=548.00 WHERE `id`=65;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=268.00 WHERE `id`=66;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=268.00 WHERE `id`=67;
UPDATE `booking` SET `extra_fee`=12.00, `amount`=180.00 WHERE `id`=68;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=168.00 WHERE `id`=69;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=336.00 WHERE `id`=70;
UPDATE `booking` SET `extra_fee`=68.00, `amount`=236.00 WHERE `id`=71;
UPDATE `booking` SET `extra_fee`=58.00, `amount`=286.00 WHERE `id`=72;
UPDATE `booking` SET `extra_fee`=32.00, `amount`=260.00 WHERE `id`=73;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=228.00 WHERE `id`=74;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=268.00 WHERE `id`=75;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=268.00 WHERE `id`=76;
UPDATE `booking` SET `extra_fee`=68.00, `amount`=336.00 WHERE `id`=77;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=536.00 WHERE `id`=78;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=198.00 WHERE `id`=79;
UPDATE `booking` SET `extra_fee`=38.00, `amount`=236.00 WHERE `id`=80;
UPDATE `booking` SET `extra_fee`=24.00, `amount`=222.00 WHERE `id`=81;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=198.00 WHERE `id`=82;
UPDATE `booking` SET `extra_fee`=24.00, `amount`=222.00 WHERE `id`=83;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=198.00 WHERE `id`=84;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=428.00 WHERE `id`=85;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=428.00 WHERE `id`=86;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=856.00 WHERE `id`=87;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=228.00 WHERE `id`=88;
UPDATE `booking` SET `extra_fee`=32.00, `amount`=260.00 WHERE `id`=89;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=128.00 WHERE `id`=90;
UPDATE `booking` SET `extra_fee`=16.00, `amount`=144.00 WHERE `id`=91;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=128.00 WHERE `id`=92;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=428.00 WHERE `id`=93;
UPDATE `booking` SET `extra_fee`=12.00, `amount`=440.00 WHERE `id`=94;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=428.00 WHERE `id`=95;
UPDATE `booking` SET `extra_fee`=32.00, `amount`=320.00 WHERE `id`=96;
UPDATE `booking` SET `extra_fee`=58.00, `amount`=634.00 WHERE `id`=97;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=288.00 WHERE `id`=98;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=288.00 WHERE `id`=99;
UPDATE `booking` SET `extra_fee`=48.00, `amount`=416.00 WHERE `id`=100;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=368.00 WHERE `id`=101;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=368.00 WHERE `id`=102;
UPDATE `booking` SET `extra_fee`=24.00, `amount`=322.00 WHERE `id`=103;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=298.00 WHERE `id`=104;
UPDATE `booking` SET `extra_fee`=38.00, `amount`=336.00 WHERE `id`=105;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=288.00 WHERE `id`=106;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=288.00 WHERE `id`=107;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=288.00 WHERE `id`=108;
UPDATE `booking` SET `extra_fee`=58.00, `amount`=346.00 WHERE `id`=109;
UPDATE `booking` SET `extra_fee`=32.00, `amount`=748.00 WHERE `id`=110;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=358.00 WHERE `id`=111;
UPDATE `booking` SET `extra_fee`=24.00, `amount`=192.00 WHERE `id`=112;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=168.00 WHERE `id`=113;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=336.00 WHERE `id`=114;
UPDATE `booking` SET `extra_fee`=12.00, `amount`=548.00 WHERE `id`=115;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=268.00 WHERE `id`=116;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=428.00 WHERE `id`=117;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=856.00 WHERE `id`=118;
UPDATE `booking` SET `extra_fee`=12.00, `amount`=440.00 WHERE `id`=119;
UPDATE `booking` SET `extra_fee`=12.00, `amount`=440.00 WHERE `id`=120;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=98.00 WHERE `id`=121;
UPDATE `booking` SET `extra_fee`=16.00, `amount`=114.00 WHERE `id`=122;
UPDATE `booking` SET `extra_fee`=22.00, `amount`=218.00 WHERE `id`=123;
UPDATE `booking` SET `extra_fee`=58.00, `amount`=286.00 WHERE `id`=124;
UPDATE `booking` SET `extra_fee`=58.00, `amount`=514.00 WHERE `id`=125;
UPDATE `booking` SET `extra_fee`=64.00, `amount`=292.00 WHERE `id`=126;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=328.00 WHERE `id`=127;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=328.00 WHERE `id`=128;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=328.00 WHERE `id`=129;
UPDATE `booking` SET `extra_fee`=64.00, `amount`=392.00 WHERE `id`=130;
UPDATE `booking` SET `extra_fee`=46.00, `amount`=374.00 WHERE `id`=131;
UPDATE `booking` SET `extra_fee`=46.00, `amount`=374.00 WHERE `id`=132;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=656.00 WHERE `id`=133;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=328.00 WHERE `id`=134;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=328.00 WHERE `id`=135;
UPDATE `booking` SET `extra_fee`=46.00, `amount`=374.00 WHERE `id`=136;
UPDATE `booking` SET `extra_fee`=46.00, `amount`=374.00 WHERE `id`=137;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=428.00 WHERE `id`=138;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=428.00 WHERE `id`=139;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=428.00 WHERE `id`=140;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=288.00 WHERE `id`=141;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=288.00 WHERE `id`=142;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=288.00 WHERE `id`=143;
UPDATE `booking` SET `extra_fee`=46.00, `amount`=374.00 WHERE `id`=144;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=328.00 WHERE `id`=145;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=328.00 WHERE `id`=146;
UPDATE `booking` SET `extra_fee`=24.00, `amount`=760.00 WHERE `id`=147;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=736.00 WHERE `id`=148;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=736.00 WHERE `id`=149;
UPDATE `booking` SET `extra_fee`=32.00, `amount`=390.00 WHERE `id`=150;
UPDATE `booking` SET `extra_fee`=116.00, `amount`=474.00 WHERE `id`=151;
UPDATE `booking` SET `extra_fee`=58.00, `amount`=416.00 WHERE `id`=152;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=358.00 WHERE `id`=153;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=716.00 WHERE `id`=154;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=716.00 WHERE `id`=155;
UPDATE `booking` SET `extra_fee`=12.00, `amount`=548.00 WHERE `id`=156;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=268.00 WHERE `id`=157;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=268.00 WHERE `id`=158;
UPDATE `booking` SET `extra_fee`=32.00, `amount`=190.00 WHERE `id`=159;
UPDATE `booking` SET `extra_fee`=92.00, `amount`=250.00 WHERE `id`=160;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=158.00 WHERE `id`=161;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=298.00 WHERE `id`=162;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=298.00 WHERE `id`=163;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=256.00 WHERE `id`=164;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=128.00 WHERE `id`=165;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=168.00 WHERE `id`=166;
UPDATE `booking` SET `extra_fee`=12.00, `amount`=180.00 WHERE `id`=167;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=168.00 WHERE `id`=168;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=368.00 WHERE `id`=169;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=368.00 WHERE `id`=170;
UPDATE `booking` SET `extra_fee`=16.00, `amount`=114.00 WHERE `id`=171;
UPDATE `booking` SET `extra_fee`=22.00, `amount`=218.00 WHERE `id`=172;
UPDATE `booking` SET `extra_fee`=22.00, `amount`=120.00 WHERE `id`=173;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=168.00 WHERE `id`=174;
UPDATE `booking` SET `extra_fee`=68.00, `amount`=236.00 WHERE `id`=175;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=168.00 WHERE `id`=176;
UPDATE `booking` SET `extra_fee`=22.00, `amount`=218.00 WHERE `id`=177;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=98.00 WHERE `id`=178;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=98.00 WHERE `id`=179;
UPDATE `booking` SET `extra_fee`=22.00, `amount`=1302.00 WHERE `id`=180;
UPDATE `booking` SET `extra_fee`=68.00, `amount`=236.00 WHERE `id`=181;
UPDATE `booking` SET `extra_fee`=32.00, `amount`=260.00 WHERE `id`=182;
UPDATE `booking` SET `extra_fee`=46.00, `amount`=374.00 WHERE `id`=183;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=268.00 WHERE `id`=184;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=428.00 WHERE `id`=185;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=428.00 WHERE `id`=186;
UPDATE `booking` SET `extra_fee`=24.00, `amount`=392.00 WHERE `id`=187;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=98.00 WHERE `id`=188;
UPDATE `booking` SET `extra_fee`=12.00, `amount`=280.00 WHERE `id`=189;
UPDATE `booking` SET `extra_fee`=136.00, `amount`=1848.00 WHERE `id`=190;
UPDATE `booking` SET `extra_fee`=76.00, `amount`=274.00 WHERE `id`=191;
UPDATE `booking` SET `extra_fee`=58.00, `amount`=286.00 WHERE `id`=192;
UPDATE `booking` SET `extra_fee`=32.00, `amount`=360.00 WHERE `id`=193;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=268.00 WHERE `id`=194;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=268.00 WHERE `id`=195;
UPDATE `booking` SET `extra_fee`=24.00, `amount`=222.00 WHERE `id`=196;
UPDATE `booking` SET `extra_fee`=24.00, `amount`=222.00 WHERE `id`=197;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=298.00 WHERE `id`=198;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=298.00 WHERE `id`=199;
UPDATE `booking` SET `extra_fee`=58.00, `amount`=416.00 WHERE `id`=200;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=228.00 WHERE `id`=201;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=1728.00 WHERE `id`=202;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=128.00 WHERE `id`=203;
UPDATE `booking` SET `extra_fee`=22.00, `amount`=150.00 WHERE `id`=204;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=128.00 WHERE `id`=205;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=328.00 WHERE `id`=206;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=368.00 WHERE `id`=207;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=328.00 WHERE `id`=208;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=328.00 WHERE `id`=209;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=168.00 WHERE `id`=210;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=358.00 WHERE `id`=211;
UPDATE `booking` SET `extra_fee`=38.00, `amount`=336.00 WHERE `id`=212;
UPDATE `booking` SET `extra_fee`=46.00, `amount`=1310.00 WHERE `id`=213;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=158.00 WHERE `id`=214;
UPDATE `booking` SET `extra_fee`=38.00, `amount`=336.00 WHERE `id`=215;
UPDATE `booking` SET `extra_fee`=38.00, `amount`=236.00 WHERE `id`=216;
UPDATE `booking` SET `extra_fee`=46.00, `amount`=204.00 WHERE `id`=217;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=158.00 WHERE `id`=218;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=98.00 WHERE `id`=219;
UPDATE `booking` SET `extra_fee`=136.00, `amount`=404.00 WHERE `id`=220;
UPDATE `booking` SET `extra_fee`=24.00, `amount`=222.00 WHERE `id`=221;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=198.00 WHERE `id`=222;
UPDATE `booking` SET `extra_fee`=22.00, `amount`=120.00 WHERE `id`=223;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=1472.00 WHERE `id`=224;
UPDATE `booking` SET `extra_fee`=58.00, `amount`=416.00 WHERE `id`=225;
UPDATE `booking` SET `extra_fee`=58.00, `amount`=416.00 WHERE `id`=226;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=158.00 WHERE `id`=227;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=158.00 WHERE `id`=228;
UPDATE `booking` SET `extra_fee`=58.00, `amount`=346.00 WHERE `id`=229;
UPDATE `booking` SET `extra_fee`=32.00, `amount`=320.00 WHERE `id`=230;
UPDATE `booking` SET `extra_fee`=16.00, `amount`=114.00 WHERE `id`=231;
UPDATE `booking` SET `extra_fee`=32.00, `amount`=360.00 WHERE `id`=232;
UPDATE `booking` SET `extra_fee`=46.00, `amount`=374.00 WHERE `id`=233;
UPDATE `booking` SET `extra_fee`=24.00, `amount`=222.00 WHERE `id`=234;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=298.00 WHERE `id`=235;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=428.00 WHERE `id`=236;
UPDATE `booking` SET `extra_fee`=24.00, `amount`=1496.00 WHERE `id`=237;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=288.00 WHERE `id`=238;
UPDATE `booking` SET `extra_fee`=68.00, `amount`=496.00 WHERE `id`=239;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=228.00 WHERE `id`=240;
UPDATE `booking` SET `extra_fee`=58.00, `amount`=286.00 WHERE `id`=241;
UPDATE `booking` SET `extra_fee`=38.00, `amount`=336.00 WHERE `id`=242;
UPDATE `booking` SET `extra_fee`=136.00, `amount`=304.00 WHERE `id`=243;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=168.00 WHERE `id`=244;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=168.00 WHERE `id`=245;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=168.00 WHERE `id`=246;
UPDATE `booking` SET `extra_fee`=68.00, `amount`=236.00 WHERE `id`=247;
UPDATE `booking` SET `extra_fee`=116.00, `amount`=474.00 WHERE `id`=248;
UPDATE `booking` SET `extra_fee`=58.00, `amount`=1786.00 WHERE `id`=249;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=228.00 WHERE `id`=250;
UPDATE `booking` SET `extra_fee`=38.00, `amount`=336.00 WHERE `id`=251;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=128.00 WHERE `id`=252;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=128.00 WHERE `id`=253;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=128.00 WHERE `id`=254;
UPDATE `booking` SET `extra_fee`=32.00, `amount`=360.00 WHERE `id`=255;
UPDATE `booking` SET `extra_fee`=64.00, `amount`=222.00 WHERE `id`=256;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=158.00 WHERE `id`=257;
UPDATE `booking` SET `extra_fee`=32.00, `amount`=260.00 WHERE `id`=258;
UPDATE `booking` SET `extra_fee`=32.00, `amount`=130.00 WHERE `id`=259;
UPDATE `booking` SET `extra_fee`=24.00, `amount`=1496.00 WHERE `id`=260;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=428.00 WHERE `id`=261;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=198.00 WHERE `id`=262;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=198.00 WHERE `id`=263;
UPDATE `booking` SET `extra_fee`=46.00, `amount`=204.00 WHERE `id`=264;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=428.00 WHERE `id`=265;
UPDATE `booking` SET `extra_fee`=64.00, `amount`=422.00 WHERE `id`=266;
UPDATE `booking` SET `extra_fee`=32.00, `amount`=390.00 WHERE `id`=267;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=158.00 WHERE `id`=268;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=158.00 WHERE `id`=269;
UPDATE `booking` SET `extra_fee`=24.00, `amount`=292.00 WHERE `id`=270;
UPDATE `booking` SET `extra_fee`=68.00, `amount`=336.00 WHERE `id`=271;
UPDATE `booking` SET `extra_fee`=0.00, `amount`=358.00 WHERE `id`=272;
UPDATE `booking` SET `extra_fee`=32.00, `amount`=390.00 WHERE `id`=273;
UPDATE `booking` SET `extra_fee`=32.00, `amount`=1760.00 WHERE `id`=274;

-- ---------------- 课堂材料消耗（过去场次，每场 1-2 条，用于材料成本统计） ----------------
INSERT INTO `material_use` (`id`,`course_id`,`slot_id`,`material_id`,`material_name`,`qty`,`cost`,`recorder_id`,`recorder_name`,`remark`,`create_time`,`deleted`) VALUES
(1,1,1,2,'扎结绳与夹板',6,48.00,2,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 720 MINUTE),0),
(2,1,1,1,'蓝草染全套材料包',2,84.00,2,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 720 MINUTE),0),
(3,1,2,1,'蓝草染全套材料包',4,168.00,2,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 960 MINUTE),0),
(4,1,2,2,'扎结绳与夹板',2,16.00,2,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 960 MINUTE),0),
(5,1,3,1,'蓝草染全套材料包',5,210.00,2,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 720 MINUTE),0),
(6,1,3,2,'扎结绳与夹板',3,24.00,2,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 720 MINUTE),0),
(7,1,4,1,'蓝草染全套材料包',6,252.00,2,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 960 MINUTE),0),
(8,1,4,2,'扎结绳与夹板',2,16.00,2,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 960 MINUTE),0),
(9,1,5,1,'蓝草染全套材料包',5,210.00,2,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 720 MINUTE),0),
(10,1,5,2,'扎结绳与夹板',5,40.00,2,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 720 MINUTE),0),
(11,2,11,1,'蓝草染全套材料包',5,210.00,2,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 840 MINUTE),0),
(12,2,11,2,'扎结绳与夹板',2,16.00,2,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 840 MINUTE),0),
(13,2,12,1,'蓝草染全套材料包',6,252.00,2,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 1080 MINUTE),0),
(14,2,12,2,'扎结绳与夹板',4,32.00,2,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 1080 MINUTE),0),
(15,2,13,2,'扎结绳与夹板',6,48.00,2,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 840 MINUTE),0),
(16,2,13,1,'蓝草染全套材料包',6,252.00,2,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 840 MINUTE),0),
(17,2,14,1,'蓝草染全套材料包',3,126.00,2,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 1080 MINUTE),0),
(18,2,14,2,'扎结绳与夹板',5,40.00,2,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 1080 MINUTE),0),
(19,3,21,1,'蓝草染全套材料包',2,84.00,7,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 780 MINUTE),0),
(20,3,21,2,'扎结绳与夹板',5,40.00,7,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 780 MINUTE),0),
(21,3,22,2,'扎结绳与夹板',3,24.00,7,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 1020 MINUTE),0),
(22,3,22,1,'蓝草染全套材料包',5,210.00,7,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 1020 MINUTE),0),
(23,3,23,2,'扎结绳与夹板',3,24.00,7,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 780 MINUTE),0),
(24,3,23,1,'蓝草染全套材料包',3,126.00,7,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 780 MINUTE),0),
(25,3,24,1,'蓝草染全套材料包',2,84.00,7,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 1020 MINUTE),0),
(26,3,24,2,'扎结绳与夹板',4,32.00,7,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 1020 MINUTE),0),
(27,3,25,1,'蓝草染全套材料包',2,84.00,7,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 780 MINUTE),0),
(28,3,25,2,'扎结绳与夹板',5,40.00,7,'蓝姨','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 780 MINUTE),0),
(29,4,31,4,'釉下彩 6 色',4,144.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 750 MINUTE),0),
(30,4,31,3,'素坯陶杯',5,90.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 750 MINUTE),0),
(31,4,32,3,'素坯陶杯',6,108.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 990 MINUTE),0),
(32,4,32,4,'釉下彩 6 色',2,72.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 990 MINUTE),0),
(33,4,33,3,'素坯陶杯',5,90.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 750 MINUTE),0),
(34,4,33,4,'釉下彩 6 色',4,144.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 750 MINUTE),0),
(35,4,34,4,'釉下彩 6 色',4,144.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 990 MINUTE),0),
(36,4,34,3,'素坯陶杯',3,54.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 990 MINUTE),0),
(37,5,41,4,'釉下彩 6 色',2,72.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 780 MINUTE),0),
(38,5,41,3,'素坯陶杯',3,54.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 780 MINUTE),0),
(39,5,42,4,'釉下彩 6 色',2,72.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 1020 MINUTE),0),
(40,5,42,3,'素坯陶杯',3,54.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 1020 MINUTE),0),
(41,5,43,3,'素坯陶杯',5,90.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 780 MINUTE),0),
(42,5,43,4,'釉下彩 6 色',3,108.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 780 MINUTE),0),
(43,5,44,4,'釉下彩 6 色',3,108.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 1020 MINUTE),0),
(44,5,44,3,'素坯陶杯',5,90.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 1020 MINUTE),0),
(45,6,51,3,'素坯陶杯',5,90.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 800 MINUTE),0),
(46,6,51,4,'釉下彩 6 色',4,144.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 800 MINUTE),0),
(47,6,52,4,'釉下彩 6 色',6,216.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 1040 MINUTE),0),
(48,6,52,3,'素坯陶杯',6,108.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 1040 MINUTE),0),
(49,6,53,3,'素坯陶杯',6,108.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 800 MINUTE),0),
(50,6,53,4,'釉下彩 6 色',3,108.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 800 MINUTE),0),
(51,6,54,3,'素坯陶杯',6,108.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 1040 MINUTE),0),
(52,6,54,4,'釉下彩 6 色',4,144.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 1040 MINUTE),0),
(53,6,55,4,'釉下彩 6 色',6,216.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 800 MINUTE),0),
(54,6,55,3,'素坯陶杯',5,90.00,3,'老窑','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 800 MINUTE),0),
(55,7,61,5,'竹丝一束',3,66.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 780 MINUTE),0),
(56,7,61,6,'竹片与藏头针',3,42.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 780 MINUTE),0),
(57,7,62,5,'竹丝一束',4,88.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 1020 MINUTE),0),
(58,7,62,6,'竹片与藏头针',3,42.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 1020 MINUTE),0),
(59,7,63,5,'竹丝一束',4,88.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 780 MINUTE),0),
(60,7,63,6,'竹片与藏头针',6,84.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -3 DAY), INTERVAL 780 MINUTE),0),
(61,7,64,5,'竹丝一束',5,110.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 1020 MINUTE),0),
(62,7,64,6,'竹片与藏头针',3,42.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 1020 MINUTE),0),
(63,8,71,5,'竹丝一束',2,44.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 750 MINUTE),0),
(64,8,71,6,'竹片与藏头针',2,28.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 750 MINUTE),0),
(65,8,72,6,'竹片与藏头针',4,56.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 990 MINUTE),0),
(66,8,72,5,'竹丝一束',5,110.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 990 MINUTE),0),
(67,8,73,6,'竹片与藏头针',3,42.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 750 MINUTE),0),
(68,8,73,5,'竹丝一束',6,132.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 750 MINUTE),0),
(69,8,74,6,'竹片与藏头针',4,56.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 990 MINUTE),0),
(70,8,74,5,'竹丝一束',6,132.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 990 MINUTE),0),
(71,9,81,6,'竹片与藏头针',5,70.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 810 MINUTE),0),
(72,9,81,5,'竹丝一束',4,88.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 810 MINUTE),0),
(73,9,82,6,'竹片与藏头针',5,70.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 1050 MINUTE),0),
(74,9,82,5,'竹丝一束',2,44.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 1050 MINUTE),0),
(75,9,83,6,'竹片与藏头针',5,70.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 810 MINUTE),0),
(76,9,83,5,'竹丝一束',2,44.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 810 MINUTE),0),
(77,9,84,6,'竹片与藏头针',3,42.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 1050 MINUTE),0),
(78,9,84,5,'竹丝一束',5,110.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 1050 MINUTE),0),
(79,9,85,6,'竹片与藏头针',2,28.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 810 MINUTE),0),
(80,9,85,5,'竹丝一束',5,110.00,4,'竹生','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 810 MINUTE),0),
(81,10,91,8,'木蜡油 100ml',5,95.00,5,'木匠何','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 800 MINUTE),0),
(82,10,91,7,'榉木盘坯',4,104.00,5,'木匠何','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 800 MINUTE),0),
(83,10,92,8,'木蜡油 100ml',6,114.00,5,'木匠何','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 1040 MINUTE),0),
(84,10,92,7,'榉木盘坯',2,52.00,5,'木匠何','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 1040 MINUTE),0),
(85,10,93,7,'榉木盘坯',4,104.00,5,'木匠何','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 800 MINUTE),0),
(86,10,93,8,'木蜡油 100ml',2,38.00,5,'木匠何','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 800 MINUTE),0),
(87,10,94,7,'榉木盘坯',3,78.00,5,'木匠何','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 1040 MINUTE),0),
(88,10,94,8,'木蜡油 100ml',6,114.00,5,'木匠何','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 1040 MINUTE),0),
(89,11,101,8,'木蜡油 100ml',3,57.00,5,'木匠何','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 720 MINUTE),0),
(90,11,101,7,'榉木盘坯',2,52.00,5,'木匠何','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -28 DAY), INTERVAL 720 MINUTE),0),
(91,11,102,8,'木蜡油 100ml',2,38.00,5,'木匠何','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 960 MINUTE),0),
(92,11,102,7,'榉木盘坯',6,156.00,5,'木匠何','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -21 DAY), INTERVAL 960 MINUTE),0),
(93,11,103,7,'榉木盘坯',2,52.00,5,'木匠何','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 720 MINUTE),0),
(94,11,103,8,'木蜡油 100ml',3,57.00,5,'木匠何','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 720 MINUTE),0),
(95,12,111,9,'红纸与剪纸刀',3,27.00,6,'苏禾','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 690 MINUTE),0),
(96,12,111,10,'团花图样册',3,36.00,6,'苏禾','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -49 DAY), INTERVAL 690 MINUTE),0),
(97,12,112,10,'团花图样册',6,72.00,6,'苏禾','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 930 MINUTE),0),
(98,12,112,9,'红纸与剪纸刀',4,36.00,6,'苏禾','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 930 MINUTE),0),
(99,12,113,10,'团花图样册',2,24.00,6,'苏禾','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 690 MINUTE),0),
(100,12,113,9,'红纸与剪纸刀',5,45.00,6,'苏禾','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 690 MINUTE),0),
(101,12,114,9,'红纸与剪纸刀',6,54.00,6,'苏禾','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 930 MINUTE),0),
(102,12,114,10,'团花图样册',2,24.00,6,'苏禾','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 930 MINUTE),0),
(103,12,115,9,'红纸与剪纸刀',4,36.00,6,'苏禾','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 690 MINUTE),0),
(104,12,115,10,'团花图样册',6,72.00,6,'苏禾','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 690 MINUTE),0),
(105,13,121,10,'团花图样册',6,72.00,6,'苏禾','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 690 MINUTE),0),
(106,13,121,9,'红纸与剪纸刀',6,54.00,6,'苏禾','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -42 DAY), INTERVAL 690 MINUTE),0),
(107,13,122,9,'红纸与剪纸刀',6,54.00,6,'苏禾','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 930 MINUTE),0),
(108,13,122,10,'团花图样册',3,36.00,6,'苏禾','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -35 DAY), INTERVAL 930 MINUTE),0),
(109,13,123,9,'红纸与剪纸刀',3,27.00,6,'苏禾','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 690 MINUTE),0),
(110,13,123,10,'团花图样册',5,60.00,6,'苏禾','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -14 DAY), INTERVAL 690 MINUTE),0),
(111,13,124,10,'团花图样册',6,72.00,6,'苏禾','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 930 MINUTE),0),
(112,13,124,9,'红纸与剪纸刀',6,54.00,6,'苏禾','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -8 DAY), INTERVAL 930 MINUTE),0),
(113,13,125,9,'红纸与剪纸刀',5,45.00,6,'苏禾','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 690 MINUTE),0),
(114,13,125,10,'团花图样册',6,72.00,6,'苏禾','按场次实际领用登记',DATE_ADD(DATE_ADD(CURDATE(), INTERVAL -1 DAY), INTERVAL 690 MINUTE),0);

-- ---------------- 作品（60 件，含展示中 / 待审核 / 在售 / 已售四种状态） ----------------
INSERT INTO `artwork` (`id`,`title`,`craft_type`,`used_minutes`,`for_sale`,`consign_status`,`consign_price`,`price`,`status`,`likes`,`rating`,`comment`,`review_by`,`review_time`,`booking_id`,`author_id`,`author_name`,`images`,`remark`,`create_time`,`update_time`,`deleted`) VALUES
(17,'窗花灯罩','剪纸',120,1,2,360.00,380.00,1,103,4,'成型稳定，细节还可以再收一收。',6,DATE_SUB(NOW(), INTERVAL 3 DAY),176,7,'林晚','/uploads/seed/artwork/09.jpg',NULL,DATE_SUB(NOW(), INTERVAL 120 DAY),DATE_SUB(NOW(), INTERVAL 119 DAY),0),
(27,'釉下彩小碟 · 2','陶艺',120,1,2,320.00,320.00,1,79,5,'成型稳定，细节还可以再收一收。',3,DATE_SUB(NOW(), INTERVAL 3 DAY),71,10,'苏晓','/uploads/seed/artwork/11.jpg,/uploads/seed/artwork/02.jpg',NULL,DATE_SUB(NOW(), INTERVAL 59 DAY),DATE_SUB(NOW(), INTERVAL 58 DAY),0),
(37,'窗花灯罩 · 2','剪纸',150,1,2,160.00,160.00,1,78,5,'成型稳定，细节还可以再收一收。',6,DATE_SUB(NOW(), INTERVAL 3 DAY),124,8,'周野','/uploads/seed/artwork/09.jpg',NULL,DATE_SUB(NOW(), INTERVAL 117 DAY),DATE_SUB(NOW(), INTERVAL 116 DAY),0),
(4,'栀子黄围巾','扎染',180,1,2,320.00,320.00,1,37,5,'染色匀，收边干净，下次可以试试更大的花纹。',2,DATE_SUB(NOW(), INTERVAL 3 DAY),77,13,'顾南','/uploads/seed/artwork/01.jpg,/uploads/seed/artwork/10.jpg',NULL,DATE_SUB(NOW(), INTERVAL 51 DAY),DATE_SUB(NOW(), INTERVAL 50 DAY),0),
(43,'苏木染手帕 · 3','扎染',150,1,2,320.00,340.00,1,22,5,'染色匀，收边干净，下次可以试试更大的花纹。',2,DATE_SUB(NOW(), INTERVAL 3 DAY),46,11,'何以','/uploads/seed/artwork/01.jpg,/uploads/seed/artwork/10.jpg',NULL,DATE_SUB(NOW(), INTERVAL 111 DAY),DATE_SUB(NOW(), INTERVAL 110 DAY),0),
(50,'六角眼果盘 · 3','竹编',150,1,2,280.00,280.00,1,74,5,'成型稳定，细节还可以再收一收。',4,DATE_SUB(NOW(), INTERVAL 3 DAY),73,8,'周野','/uploads/seed/artwork/06.jpg,/uploads/seed/artwork/07.jpg',NULL,DATE_SUB(NOW(), INTERVAL 80 DAY),DATE_SUB(NOW(), INTERVAL 79 DAY),0),
(13,'木刻小盘','木作',90,1,2,180.00,180.00,1,102,4,'成型稳定，细节还可以再收一收。',5,DATE_SUB(NOW(), INTERVAL 3 DAY),123,10,'苏晓','/uploads/seed/artwork/04.jpg,/uploads/seed/artwork/08.jpg',NULL,DATE_SUB(NOW(), INTERVAL 96 DAY),DATE_SUB(NOW(), INTERVAL 95 DAY),0),
(56,'木刻花器 · 3','木作',90,1,2,220.00,220.00,1,68,4,'成型稳定，细节还可以再收一收。',5,DATE_SUB(NOW(), INTERVAL 3 DAY),30,9,'陈默','/uploads/seed/artwork/08.jpg,/uploads/seed/artwork/04.jpg',NULL,DATE_SUB(NOW(), INTERVAL 90 DAY),DATE_SUB(NOW(), INTERVAL 89 DAY),0),
(40,'剪影小品 · 2','剪纸',120,1,2,320.00,320.00,1,72,3,'成型稳定，细节还可以再收一收。',6,DATE_SUB(NOW(), INTERVAL 3 DAY),19,14,'许知','/uploads/seed/artwork/09.jpg',NULL,DATE_SUB(NOW(), INTERVAL 80 DAY),DATE_SUB(NOW(), INTERVAL 79 DAY),0),
(29,'竹丝小篮 · 2','竹编',200,1,2,120.00,120.00,1,89,5,'成型稳定，细节还可以再收一收。',4,DATE_SUB(NOW(), INTERVAL 3 DAY),109,10,'苏晓','/uploads/seed/artwork/06.jpg,/uploads/seed/artwork/07.jpg',NULL,DATE_SUB(NOW(), INTERVAL 45 DAY),DATE_SUB(NOW(), INTERVAL 44 DAY),0),
(23,'苏木染手帕 · 2','扎染',180,1,2,320.00,320.00,1,114,5,'染色匀，收边干净，下次可以试试更大的花纹。',2,DATE_SUB(NOW(), INTERVAL 3 DAY),150,13,'顾南','/uploads/seed/artwork/10.jpg,/uploads/seed/artwork/12.jpg',NULL,DATE_SUB(NOW(), INTERVAL 95 DAY),DATE_SUB(NOW(), INTERVAL 94 DAY),0),
(9,'竹丝小篮','竹编',120,1,2,260.00,260.00,1,10,4,'成型稳定，细节还可以再收一收。',4,DATE_SUB(NOW(), INTERVAL 3 DAY),159,10,'苏晓','/uploads/seed/artwork/07.jpg,/uploads/seed/artwork/03.jpg',NULL,DATE_SUB(NOW(), INTERVAL 49 DAY),DATE_SUB(NOW(), INTERVAL 48 DAY),0),
(48,'拉坯第一只杯 · 3','陶艺',150,1,1,260.00,NULL,0,91,NULL,NULL,NULL,NULL,34,14,'许知','/uploads/seed/artwork/11.jpg,/uploads/seed/artwork/02.jpg',NULL,DATE_SUB(NOW(), INTERVAL 29 DAY),DATE_SUB(NOW(), INTERVAL 28 DAY),0),
(38,'六折团花 · 2','剪纸',120,1,1,260.00,NULL,0,78,NULL,NULL,NULL,NULL,20,11,'何以','/uploads/seed/artwork/09.jpg',NULL,DATE_SUB(NOW(), INTERVAL 20 DAY),DATE_SUB(NOW(), INTERVAL 19 DAY),0),
(26,'手捏花器 · 2','陶艺',200,1,1,220.00,NULL,0,96,NULL,NULL,NULL,NULL,96,9,'陈默','/uploads/seed/artwork/05.jpg,/uploads/seed/artwork/11.jpg',NULL,DATE_SUB(NOW(), INTERVAL 24 DAY),DATE_SUB(NOW(), INTERVAL 23 DAY),0),
(7,'釉下彩小碟','陶艺',210,1,1,220.00,NULL,0,21,NULL,NULL,NULL,NULL,2,9,'陈默','/uploads/seed/artwork/02.jpg,/uploads/seed/artwork/05.jpg',NULL,DATE_SUB(NOW(), INTERVAL 50 DAY),DATE_SUB(NOW(), INTERVAL 49 DAY),0),
(2,'云纹方巾','扎染',210,1,3,200.00,NULL,0,64,4,'染色匀，收边干净，下次可以试试更大的花纹。',2,DATE_SUB(NOW(), INTERVAL 3 DAY),47,11,'何以','/uploads/seed/artwork/10.jpg,/uploads/seed/artwork/12.jpg',NULL,DATE_SUB(NOW(), INTERVAL 33 DAY),DATE_SUB(NOW(), INTERVAL 32 DAY),0),
(31,'竹编茶垫 · 2','竹编',210,1,3,150.00,NULL,0,84,5,'成型稳定，细节还可以再收一收。',4,DATE_SUB(NOW(), INTERVAL 3 DAY),49,12,'沈青','/uploads/seed/artwork/03.jpg,/uploads/seed/artwork/06.jpg',NULL,DATE_SUB(NOW(), INTERVAL 77 DAY),DATE_SUB(NOW(), INTERVAL 76 DAY),0),
(18,'六折团花','剪纸',210,1,3,150.00,NULL,0,101,4,'成型稳定，细节还可以再收一收。',6,DATE_SUB(NOW(), INTERVAL 3 DAY),100,9,'陈默','/uploads/seed/artwork/09.jpg',NULL,DATE_SUB(NOW(), INTERVAL 35 DAY),DATE_SUB(NOW(), INTERVAL 34 DAY),0),
(36,'木刻花器 · 2','木作',120,0,0,NULL,NULL,0,107,NULL,NULL,NULL,NULL,10,14,'许知','/uploads/seed/artwork/08.jpg,/uploads/seed/artwork/04.jpg',NULL,DATE_SUB(NOW(), INTERVAL 35 DAY),DATE_SUB(NOW(), INTERVAL 34 DAY),0),
(47,'釉下彩小碟 · 3','陶艺',150,0,0,NULL,NULL,0,29,NULL,NULL,NULL,NULL,125,11,'何以','/uploads/seed/artwork/05.jpg,/uploads/seed/artwork/11.jpg',NULL,DATE_SUB(NOW(), INTERVAL 88 DAY),DATE_SUB(NOW(), INTERVAL 87 DAY),0),
(19,'双喜窗花','剪纸',240,0,0,NULL,NULL,0,27,NULL,NULL,NULL,NULL,93,8,'周野','/uploads/seed/artwork/09.jpg',NULL,DATE_SUB(NOW(), INTERVAL 103 DAY),DATE_SUB(NOW(), INTERVAL 102 DAY),0),
(39,'双喜窗花 · 2','剪纸',180,0,0,NULL,NULL,0,49,NULL,NULL,NULL,NULL,65,9,'陈默','/uploads/seed/artwork/09.jpg',NULL,DATE_SUB(NOW(), INTERVAL 34 DAY),DATE_SUB(NOW(), INTERVAL 33 DAY),0),
(3,'苏木染手帕','扎染',200,0,0,NULL,NULL,0,77,NULL,NULL,NULL,NULL,133,7,'林晚','/uploads/seed/artwork/12.jpg,/uploads/seed/artwork/01.jpg',NULL,DATE_SUB(NOW(), INTERVAL 99 DAY),DATE_SUB(NOW(), INTERVAL 98 DAY),0),
(25,'歪歪扭扭的茶碗 · 2','陶艺',120,0,0,NULL,NULL,0,76,NULL,NULL,NULL,NULL,114,7,'林晚','/uploads/seed/artwork/02.jpg,/uploads/seed/artwork/05.jpg',NULL,DATE_SUB(NOW(), INTERVAL 112 DAY),DATE_SUB(NOW(), INTERVAL 111 DAY),0),
(10,'六角眼果盘','竹编',240,0,0,NULL,NULL,0,77,NULL,NULL,NULL,NULL,118,12,'沈青','/uploads/seed/artwork/03.jpg,/uploads/seed/artwork/06.jpg',NULL,DATE_SUB(NOW(), INTERVAL 59 DAY),DATE_SUB(NOW(), INTERVAL 58 DAY),0),
(60,'剪影小品 · 3','剪纸',240,0,0,NULL,NULL,0,95,NULL,NULL,NULL,NULL,94,11,'何以','/uploads/seed/artwork/09.jpg',NULL,DATE_SUB(NOW(), INTERVAL 35 DAY),DATE_SUB(NOW(), INTERVAL 34 DAY),0),
(30,'六角眼果盘 · 2','竹编',180,0,0,NULL,NULL,0,47,NULL,NULL,NULL,NULL,156,10,'苏晓','/uploads/seed/artwork/07.jpg,/uploads/seed/artwork/03.jpg',NULL,DATE_SUB(NOW(), INTERVAL 3 DAY),DATE_SUB(NOW(), INTERVAL 2 DAY),0),
(32,'细丝灯罩 · 2','竹编',180,0,0,NULL,NULL,0,40,NULL,NULL,NULL,NULL,163,12,'沈青','/uploads/seed/artwork/06.jpg,/uploads/seed/artwork/07.jpg',NULL,DATE_SUB(NOW(), INTERVAL 85 DAY),DATE_SUB(NOW(), INTERVAL 84 DAY),0),
(21,'第一块蓝染 · 2','扎染',150,0,0,NULL,NULL,0,75,NULL,NULL,NULL,NULL,18,14,'许知','/uploads/seed/artwork/12.jpg,/uploads/seed/artwork/01.jpg',NULL,DATE_SUB(NOW(), INTERVAL 93 DAY),DATE_SUB(NOW(), INTERVAL 92 DAY),0),
(55,'榉木茶托 · 3','木作',150,0,0,NULL,NULL,0,51,NULL,NULL,NULL,NULL,84,12,'沈青','/uploads/seed/artwork/04.jpg,/uploads/seed/artwork/08.jpg',NULL,DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 20 DAY),0),
(44,'栀子黄围巾 · 3','扎染',150,0,0,NULL,NULL,0,96,NULL,NULL,NULL,NULL,83,14,'许知','/uploads/seed/artwork/10.jpg,/uploads/seed/artwork/12.jpg',NULL,DATE_SUB(NOW(), INTERVAL 34 DAY),DATE_SUB(NOW(), INTERVAL 33 DAY),0),
(33,'木刻小盘 · 2','木作',90,0,0,NULL,NULL,0,20,NULL,NULL,NULL,NULL,24,14,'许知','/uploads/seed/artwork/04.jpg,/uploads/seed/artwork/08.jpg',NULL,DATE_SUB(NOW(), INTERVAL 73 DAY),DATE_SUB(NOW(), INTERVAL 72 DAY),0),
(22,'云纹方巾 · 2','扎染',200,0,0,NULL,NULL,0,20,NULL,NULL,NULL,NULL,7,11,'何以','/uploads/seed/artwork/01.jpg,/uploads/seed/artwork/10.jpg',NULL,DATE_SUB(NOW(), INTERVAL 90 DAY),DATE_SUB(NOW(), INTERVAL 89 DAY),0),
(35,'榉木茶托 · 2','木作',200,0,0,NULL,NULL,0,100,NULL,NULL,NULL,NULL,143,7,'林晚','/uploads/seed/artwork/04.jpg,/uploads/seed/artwork/08.jpg',NULL,DATE_SUB(NOW(), INTERVAL 69 DAY),DATE_SUB(NOW(), INTERVAL 68 DAY),0),
(24,'栀子黄围巾 · 2','扎染',90,0,0,NULL,NULL,0,49,NULL,NULL,NULL,NULL,26,8,'周野','/uploads/seed/artwork/12.jpg,/uploads/seed/artwork/01.jpg',NULL,DATE_SUB(NOW(), INTERVAL 110 DAY),DATE_SUB(NOW(), INTERVAL 109 DAY),0),
(57,'窗花灯罩 · 3','剪纸',150,0,0,NULL,NULL,0,4,NULL,NULL,NULL,NULL,88,11,'何以','/uploads/seed/artwork/09.jpg',NULL,DATE_SUB(NOW(), INTERVAL 65 DAY),DATE_SUB(NOW(), INTERVAL 64 DAY),0),
(59,'双喜窗花 · 3','剪纸',120,0,0,NULL,NULL,0,38,NULL,NULL,NULL,NULL,68,8,'周野','/uploads/seed/artwork/09.jpg',NULL,DATE_SUB(NOW(), INTERVAL 39 DAY),DATE_SUB(NOW(), INTERVAL 38 DAY),0),
(11,'竹编茶垫','竹编',90,0,0,NULL,NULL,0,52,NULL,NULL,NULL,NULL,31,10,'苏晓','/uploads/seed/artwork/06.jpg,/uploads/seed/artwork/07.jpg',NULL,DATE_SUB(NOW(), INTERVAL 23 DAY),DATE_SUB(NOW(), INTERVAL 22 DAY),0),
(41,'第一块蓝染 · 3','扎染',120,0,0,NULL,NULL,0,112,NULL,NULL,NULL,NULL,21,8,'周野','/uploads/seed/artwork/10.jpg,/uploads/seed/artwork/12.jpg',NULL,DATE_SUB(NOW(), INTERVAL 102 DAY),DATE_SUB(NOW(), INTERVAL 101 DAY),0),
(14,'手磨木勺','木作',90,0,0,NULL,NULL,0,80,NULL,NULL,NULL,NULL,164,7,'林晚','/uploads/seed/artwork/08.jpg,/uploads/seed/artwork/04.jpg',NULL,DATE_SUB(NOW(), INTERVAL 76 DAY),DATE_SUB(NOW(), INTERVAL 75 DAY),0),
(20,'剪影小品','剪纸',180,0,0,NULL,NULL,0,50,NULL,NULL,NULL,NULL,157,14,'许知','/uploads/seed/artwork/09.jpg',NULL,DATE_SUB(NOW(), INTERVAL 15 DAY),DATE_SUB(NOW(), INTERVAL 14 DAY),0),
(28,'拉坯第一只杯 · 2','陶艺',150,0,0,NULL,NULL,0,60,NULL,NULL,NULL,NULL,126,12,'沈青','/uploads/seed/artwork/02.jpg,/uploads/seed/artwork/05.jpg',NULL,DATE_SUB(NOW(), INTERVAL 87 DAY),DATE_SUB(NOW(), INTERVAL 86 DAY),0),
(42,'云纹方巾 · 3','扎染',240,0,0,NULL,NULL,0,27,NULL,NULL,NULL,NULL,120,9,'陈默','/uploads/seed/artwork/12.jpg,/uploads/seed/artwork/01.jpg',NULL,DATE_SUB(NOW(), INTERVAL 73 DAY),DATE_SUB(NOW(), INTERVAL 72 DAY),0),
(46,'手捏花器 · 3','陶艺',180,0,0,NULL,NULL,0,72,NULL,NULL,NULL,NULL,59,8,'周野','/uploads/seed/artwork/02.jpg,/uploads/seed/artwork/05.jpg',NULL,DATE_SUB(NOW(), INTERVAL 57 DAY),DATE_SUB(NOW(), INTERVAL 56 DAY),0),
(16,'木刻花器','木作',90,0,0,NULL,NULL,0,91,NULL,NULL,NULL,NULL,171,9,'陈默','/uploads/seed/artwork/08.jpg,/uploads/seed/artwork/04.jpg',NULL,DATE_SUB(NOW(), INTERVAL 90 DAY),DATE_SUB(NOW(), INTERVAL 89 DAY),0),
(52,'细丝灯罩 · 3','竹编',200,0,0,NULL,NULL,0,81,NULL,NULL,NULL,NULL,131,13,'顾南','/uploads/seed/artwork/03.jpg,/uploads/seed/artwork/06.jpg',NULL,DATE_SUB(NOW(), INTERVAL 96 DAY),DATE_SUB(NOW(), INTERVAL 95 DAY),0),
(12,'细丝灯罩','竹编',180,0,0,NULL,NULL,0,88,NULL,NULL,NULL,NULL,67,10,'苏晓','/uploads/seed/artwork/07.jpg,/uploads/seed/artwork/03.jpg',NULL,DATE_SUB(NOW(), INTERVAL 23 DAY),DATE_SUB(NOW(), INTERVAL 22 DAY),0),
(34,'手磨木勺 · 2','木作',200,0,0,NULL,NULL,0,98,NULL,NULL,NULL,NULL,135,12,'沈青','/uploads/seed/artwork/08.jpg,/uploads/seed/artwork/04.jpg',NULL,DATE_SUB(NOW(), INTERVAL 43 DAY),DATE_SUB(NOW(), INTERVAL 42 DAY),0),
(5,'歪歪扭扭的茶碗','陶艺',210,0,0,NULL,NULL,0,90,NULL,NULL,NULL,NULL,170,8,'周野','/uploads/seed/artwork/05.jpg,/uploads/seed/artwork/11.jpg',NULL,DATE_SUB(NOW(), INTERVAL 101 DAY),DATE_SUB(NOW(), INTERVAL 100 DAY),0),
(1,'第一块蓝染','扎染',150,0,0,NULL,NULL,0,36,NULL,NULL,NULL,NULL,80,12,'沈青','/uploads/seed/artwork/01.jpg,/uploads/seed/artwork/10.jpg',NULL,DATE_SUB(NOW(), INTERVAL 12 DAY),DATE_SUB(NOW(), INTERVAL 11 DAY),0),
(8,'拉坯第一只杯','陶艺',180,0,0,NULL,NULL,0,117,NULL,NULL,NULL,NULL,103,12,'沈青','/uploads/seed/artwork/05.jpg,/uploads/seed/artwork/11.jpg',NULL,DATE_SUB(NOW(), INTERVAL 107 DAY),DATE_SUB(NOW(), INTERVAL 106 DAY),0),
(49,'竹丝小篮 · 3','竹编',180,0,0,NULL,NULL,0,89,NULL,NULL,NULL,NULL,105,10,'苏晓','/uploads/seed/artwork/03.jpg,/uploads/seed/artwork/06.jpg',NULL,DATE_SUB(NOW(), INTERVAL 70 DAY),DATE_SUB(NOW(), INTERVAL 69 DAY),0),
(15,'榉木茶托','木作',90,0,0,NULL,NULL,0,73,NULL,NULL,NULL,NULL,29,13,'顾南','/uploads/seed/artwork/04.jpg,/uploads/seed/artwork/08.jpg',NULL,DATE_SUB(NOW(), INTERVAL 94 DAY),DATE_SUB(NOW(), INTERVAL 93 DAY),0),
(54,'手磨木勺 · 3','木作',120,0,0,NULL,NULL,0,17,NULL,NULL,NULL,NULL,167,14,'许知','/uploads/seed/artwork/08.jpg,/uploads/seed/artwork/04.jpg',NULL,DATE_SUB(NOW(), INTERVAL 72 DAY),DATE_SUB(NOW(), INTERVAL 71 DAY),0),
(53,'木刻小盘 · 3','木作',180,0,0,NULL,NULL,0,67,NULL,NULL,NULL,NULL,63,7,'林晚','/uploads/seed/artwork/04.jpg,/uploads/seed/artwork/08.jpg',NULL,DATE_SUB(NOW(), INTERVAL 17 DAY),DATE_SUB(NOW(), INTERVAL 16 DAY),0),
(58,'六折团花 · 3','剪纸',120,0,0,NULL,NULL,0,25,NULL,NULL,NULL,NULL,160,12,'沈青','/uploads/seed/artwork/09.jpg',NULL,DATE_SUB(NOW(), INTERVAL 31 DAY),DATE_SUB(NOW(), INTERVAL 30 DAY),0),
(45,'歪歪扭扭的茶碗 · 3','陶艺',120,0,0,NULL,NULL,0,44,NULL,NULL,NULL,NULL,11,10,'苏晓','/uploads/seed/artwork/11.jpg,/uploads/seed/artwork/02.jpg',NULL,DATE_SUB(NOW(), INTERVAL 69 DAY),DATE_SUB(NOW(), INTERVAL 68 DAY),0),
(51,'竹编茶垫 · 3','竹编',180,0,0,NULL,NULL,0,53,NULL,NULL,NULL,NULL,76,8,'周野','/uploads/seed/artwork/07.jpg,/uploads/seed/artwork/03.jpg',NULL,DATE_SUB(NOW(), INTERVAL 54 DAY),DATE_SUB(NOW(), INTERVAL 53 DAY),0),
(6,'手捏花器','陶艺',200,0,0,NULL,NULL,0,89,NULL,NULL,NULL,NULL,130,7,'林晚','/uploads/seed/artwork/11.jpg,/uploads/seed/artwork/02.jpg',NULL,DATE_SUB(NOW(), INTERVAL 79 DAY),DATE_SUB(NOW(), INTERVAL 78 DAY),0);

-- ---------------- 作品点赞（同一用户同一作品只有一条） ----------------
INSERT INTO `artwork_like` (`id`,`artwork_id`,`user_id`,`create_time`) VALUES
(1,17,13,DATE_SUB(NOW(), INTERVAL 15 DAY)),
(2,17,11,DATE_SUB(NOW(), INTERVAL 30 DAY)),
(3,17,14,DATE_SUB(NOW(), INTERVAL 5 DAY)),
(4,17,9,DATE_SUB(NOW(), INTERVAL 13 DAY)),
(5,17,8,DATE_SUB(NOW(), INTERVAL 22 DAY)),
(6,17,10,DATE_SUB(NOW(), INTERVAL 5 DAY)),
(7,27,8,DATE_SUB(NOW(), INTERVAL 6 DAY)),
(8,27,14,DATE_SUB(NOW(), INTERVAL 11 DAY)),
(9,27,13,DATE_SUB(NOW(), INTERVAL 20 DAY)),
(10,37,13,DATE_SUB(NOW(), INTERVAL 4 DAY)),
(11,37,11,DATE_SUB(NOW(), INTERVAL 19 DAY)),
(12,37,12,DATE_SUB(NOW(), INTERVAL 6 DAY)),
(13,37,9,DATE_SUB(NOW(), INTERVAL 27 DAY)),
(14,4,7,DATE_SUB(NOW(), INTERVAL 10 DAY)),
(15,4,8,DATE_SUB(NOW(), INTERVAL 27 DAY)),
(16,43,10,DATE_SUB(NOW(), INTERVAL 20 DAY)),
(17,43,11,DATE_SUB(NOW(), INTERVAL 1 DAY)),
(18,43,14,DATE_SUB(NOW(), INTERVAL 27 DAY)),
(19,43,7,DATE_SUB(NOW(), INTERVAL 6 DAY)),
(20,43,13,DATE_SUB(NOW(), INTERVAL 17 DAY)),
(21,50,14,DATE_SUB(NOW(), INTERVAL 11 DAY)),
(22,50,7,DATE_SUB(NOW(), INTERVAL 20 DAY)),
(23,50,11,DATE_SUB(NOW(), INTERVAL 29 DAY)),
(24,50,10,DATE_SUB(NOW(), INTERVAL 7 DAY)),
(25,50,9,DATE_SUB(NOW(), INTERVAL 1 DAY)),
(26,13,11,DATE_SUB(NOW(), INTERVAL 19 DAY)),
(27,13,9,DATE_SUB(NOW(), INTERVAL 23 DAY)),
(28,13,12,DATE_SUB(NOW(), INTERVAL 8 DAY)),
(29,56,10,DATE_SUB(NOW(), INTERVAL 26 DAY)),
(30,56,14,DATE_SUB(NOW(), INTERVAL 17 DAY)),
(31,56,7,DATE_SUB(NOW(), INTERVAL 9 DAY)),
(32,56,12,DATE_SUB(NOW(), INTERVAL 24 DAY)),
(33,56,8,DATE_SUB(NOW(), INTERVAL 21 DAY)),
(34,56,11,DATE_SUB(NOW(), INTERVAL 30 DAY)),
(35,40,13,DATE_SUB(NOW(), INTERVAL 13 DAY)),
(36,40,14,DATE_SUB(NOW(), INTERVAL 29 DAY)),
(37,40,12,DATE_SUB(NOW(), INTERVAL 13 DAY)),
(38,40,11,DATE_SUB(NOW(), INTERVAL 9 DAY)),
(39,29,8,DATE_SUB(NOW(), INTERVAL 12 DAY)),
(40,29,7,DATE_SUB(NOW(), INTERVAL 12 DAY)),
(41,29,14,DATE_SUB(NOW(), INTERVAL 26 DAY)),
(42,23,11,DATE_SUB(NOW(), INTERVAL 2 DAY)),
(43,23,14,DATE_SUB(NOW(), INTERVAL 18 DAY)),
(44,9,7,DATE_SUB(NOW(), INTERVAL 9 DAY)),
(45,9,12,DATE_SUB(NOW(), INTERVAL 16 DAY)),
(46,9,13,DATE_SUB(NOW(), INTERVAL 11 DAY)),
(47,9,14,DATE_SUB(NOW(), INTERVAL 1 DAY)),
(48,48,11,DATE_SUB(NOW(), INTERVAL 21 DAY)),
(49,48,10,DATE_SUB(NOW(), INTERVAL 7 DAY)),
(50,48,7,DATE_SUB(NOW(), INTERVAL 24 DAY)),
(51,48,13,DATE_SUB(NOW(), INTERVAL 30 DAY)),
(52,48,8,DATE_SUB(NOW(), INTERVAL 19 DAY)),
(53,48,14,DATE_SUB(NOW(), INTERVAL 3 DAY)),
(54,38,7,DATE_SUB(NOW(), INTERVAL 29 DAY)),
(55,38,14,DATE_SUB(NOW(), INTERVAL 22 DAY)),
(56,38,10,DATE_SUB(NOW(), INTERVAL 25 DAY)),
(57,38,11,DATE_SUB(NOW(), INTERVAL 17 DAY)),
(58,38,9,DATE_SUB(NOW(), INTERVAL 24 DAY)),
(59,26,7,DATE_SUB(NOW(), INTERVAL 27 DAY)),
(60,26,14,DATE_SUB(NOW(), INTERVAL 14 DAY)),
(61,26,9,DATE_SUB(NOW(), INTERVAL 20 DAY)),
(62,7,9,DATE_SUB(NOW(), INTERVAL 16 DAY)),
(63,7,14,DATE_SUB(NOW(), INTERVAL 1 DAY)),
(64,7,11,DATE_SUB(NOW(), INTERVAL 6 DAY)),
(65,7,8,DATE_SUB(NOW(), INTERVAL 12 DAY)),
(66,7,10,DATE_SUB(NOW(), INTERVAL 12 DAY)),
(67,7,7,DATE_SUB(NOW(), INTERVAL 26 DAY)),
(68,2,13,DATE_SUB(NOW(), INTERVAL 13 DAY)),
(69,2,11,DATE_SUB(NOW(), INTERVAL 6 DAY)),
(70,2,7,DATE_SUB(NOW(), INTERVAL 22 DAY)),
(71,31,12,DATE_SUB(NOW(), INTERVAL 19 DAY)),
(72,31,7,DATE_SUB(NOW(), INTERVAL 1 DAY)),
(73,31,8,DATE_SUB(NOW(), INTERVAL 12 DAY)),
(74,31,10,DATE_SUB(NOW(), INTERVAL 18 DAY)),
(75,18,8,DATE_SUB(NOW(), INTERVAL 6 DAY)),
(76,18,14,DATE_SUB(NOW(), INTERVAL 30 DAY)),
(77,18,7,DATE_SUB(NOW(), INTERVAL 27 DAY)),
(78,18,13,DATE_SUB(NOW(), INTERVAL 10 DAY)),
(79,18,11,DATE_SUB(NOW(), INTERVAL 24 DAY)),
(80,18,12,DATE_SUB(NOW(), INTERVAL 1 DAY)),
(81,36,11,DATE_SUB(NOW(), INTERVAL 15 DAY)),
(82,36,8,DATE_SUB(NOW(), INTERVAL 11 DAY)),
(83,36,10,DATE_SUB(NOW(), INTERVAL 30 DAY)),
(84,36,13,DATE_SUB(NOW(), INTERVAL 12 DAY)),
(85,36,12,DATE_SUB(NOW(), INTERVAL 21 DAY)),
(86,36,7,DATE_SUB(NOW(), INTERVAL 18 DAY)),
(87,47,13,DATE_SUB(NOW(), INTERVAL 7 DAY)),
(88,47,8,DATE_SUB(NOW(), INTERVAL 17 DAY)),
(89,19,13,DATE_SUB(NOW(), INTERVAL 19 DAY)),
(90,19,9,DATE_SUB(NOW(), INTERVAL 28 DAY)),
(91,19,14,DATE_SUB(NOW(), INTERVAL 11 DAY)),
(92,19,12,DATE_SUB(NOW(), INTERVAL 11 DAY)),
(93,19,10,DATE_SUB(NOW(), INTERVAL 11 DAY)),
(94,39,14,DATE_SUB(NOW(), INTERVAL 4 DAY)),
(95,39,9,DATE_SUB(NOW(), INTERVAL 4 DAY)),
(96,39,12,DATE_SUB(NOW(), INTERVAL 19 DAY)),
(97,39,8,DATE_SUB(NOW(), INTERVAL 25 DAY)),
(98,3,11,DATE_SUB(NOW(), INTERVAL 28 DAY)),
(99,3,13,DATE_SUB(NOW(), INTERVAL 13 DAY)),
(100,3,9,DATE_SUB(NOW(), INTERVAL 6 DAY)),
(101,25,10,DATE_SUB(NOW(), INTERVAL 5 DAY)),
(102,25,12,DATE_SUB(NOW(), INTERVAL 10 DAY)),
(103,25,7,DATE_SUB(NOW(), INTERVAL 4 DAY)),
(104,25,13,DATE_SUB(NOW(), INTERVAL 9 DAY)),
(105,10,12,DATE_SUB(NOW(), INTERVAL 3 DAY)),
(106,10,7,DATE_SUB(NOW(), INTERVAL 24 DAY)),
(107,10,14,DATE_SUB(NOW(), INTERVAL 18 DAY)),
(108,10,8,DATE_SUB(NOW(), INTERVAL 6 DAY)),
(109,60,12,DATE_SUB(NOW(), INTERVAL 28 DAY)),
(110,60,7,DATE_SUB(NOW(), INTERVAL 14 DAY)),
(111,60,9,DATE_SUB(NOW(), INTERVAL 26 DAY)),
(112,60,8,DATE_SUB(NOW(), INTERVAL 16 DAY)),
(113,60,10,DATE_SUB(NOW(), INTERVAL 1 DAY)),
(114,30,10,DATE_SUB(NOW(), INTERVAL 21 DAY)),
(115,30,14,DATE_SUB(NOW(), INTERVAL 30 DAY)),
(116,30,9,DATE_SUB(NOW(), INTERVAL 14 DAY)),
(117,30,8,DATE_SUB(NOW(), INTERVAL 4 DAY)),
(118,30,12,DATE_SUB(NOW(), INTERVAL 20 DAY)),
(119,32,10,DATE_SUB(NOW(), INTERVAL 28 DAY)),
(120,32,13,DATE_SUB(NOW(), INTERVAL 3 DAY)),
(121,32,12,DATE_SUB(NOW(), INTERVAL 5 DAY)),
(122,32,14,DATE_SUB(NOW(), INTERVAL 18 DAY)),
(123,32,9,DATE_SUB(NOW(), INTERVAL 4 DAY)),
(124,32,11,DATE_SUB(NOW(), INTERVAL 25 DAY)),
(125,21,12,DATE_SUB(NOW(), INTERVAL 15 DAY)),
(126,21,7,DATE_SUB(NOW(), INTERVAL 13 DAY)),
(127,55,14,DATE_SUB(NOW(), INTERVAL 6 DAY)),
(128,55,10,DATE_SUB(NOW(), INTERVAL 15 DAY)),
(129,55,11,DATE_SUB(NOW(), INTERVAL 25 DAY)),
(130,55,8,DATE_SUB(NOW(), INTERVAL 5 DAY)),
(131,44,8,DATE_SUB(NOW(), INTERVAL 23 DAY)),
(132,44,7,DATE_SUB(NOW(), INTERVAL 26 DAY)),
(133,44,11,DATE_SUB(NOW(), INTERVAL 26 DAY)),
(134,44,14,DATE_SUB(NOW(), INTERVAL 11 DAY)),
(135,33,8,DATE_SUB(NOW(), INTERVAL 7 DAY)),
(136,33,10,DATE_SUB(NOW(), INTERVAL 18 DAY)),
(137,33,7,DATE_SUB(NOW(), INTERVAL 29 DAY)),
(138,33,13,DATE_SUB(NOW(), INTERVAL 7 DAY)),
(139,33,9,DATE_SUB(NOW(), INTERVAL 4 DAY)),
(140,22,13,DATE_SUB(NOW(), INTERVAL 29 DAY)),
(141,22,7,DATE_SUB(NOW(), INTERVAL 4 DAY)),
(142,35,10,DATE_SUB(NOW(), INTERVAL 16 DAY)),
(143,35,7,DATE_SUB(NOW(), INTERVAL 25 DAY)),
(144,24,7,DATE_SUB(NOW(), INTERVAL 11 DAY)),
(145,24,14,DATE_SUB(NOW(), INTERVAL 28 DAY)),
(146,24,11,DATE_SUB(NOW(), INTERVAL 7 DAY)),
(147,24,10,DATE_SUB(NOW(), INTERVAL 8 DAY)),
(148,24,9,DATE_SUB(NOW(), INTERVAL 30 DAY)),
(149,24,12,DATE_SUB(NOW(), INTERVAL 14 DAY));

-- ---------------- 作品订单（待付款 / 已付款 / 已发货 / 已完成，作者 7 : 工坊 3） ----------------
INSERT INTO `artwork_order` (`id`,`order_no`,`artwork_id`,`artwork_title`,`artwork_image`,`buyer_id`,`buyer_name`,`amount`,`author_share`,`platform_share`,`status`,`pay_time`,`ship_time`,`express_no`,`finish_time`,`create_time`,`update_time`,`deleted`) VALUES
(1,'AO20260001',17,'窗花灯罩','/uploads/seed/artwork/09.jpg',8,'周野',380.00,266.00,114.00,0,NULL,NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 8 HOUR),DATE_SUB(NOW(), INTERVAL 7 HOUR),0),
(2,'AO20260002',27,'釉下彩小碟 · 2','/uploads/seed/artwork/11.jpg',8,'周野',320.00,224.00,96.00,1,DATE_SUB(NOW(), INTERVAL 25 HOUR),NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 26 HOUR),DATE_SUB(NOW(), INTERVAL 25 HOUR),0),
(3,'AO20260003',37,'窗花灯罩 · 2','/uploads/seed/artwork/09.jpg',9,'陈默',160.00,112.00,48.00,2,DATE_SUB(NOW(), INTERVAL 51 HOUR),DATE_SUB(NOW(), INTERVAL 50 HOUR),'SF505168050868',NULL,DATE_SUB(NOW(), INTERVAL 52 HOUR),DATE_SUB(NOW(), INTERVAL 51 HOUR),0),
(4,'AO20260004',4,'栀子黄围巾','/uploads/seed/artwork/01.jpg',10,'苏晓',320.00,224.00,96.00,3,DATE_SUB(NOW(), INTERVAL 95 HOUR),DATE_SUB(NOW(), INTERVAL 94 HOUR),'SF460655844147',DATE_SUB(NOW(), INTERVAL 92 HOUR),DATE_SUB(NOW(), INTERVAL 96 HOUR),DATE_SUB(NOW(), INTERVAL 95 HOUR),0),
(5,'AO20260005',43,'苏木染手帕 · 3','/uploads/seed/artwork/01.jpg',12,'沈青',340.00,238.00,102.00,3,DATE_SUB(NOW(), INTERVAL 9 DAY),DATE_SUB(NOW(), INTERVAL 8 DAY),'SF291707356534',DATE_SUB(NOW(), INTERVAL 6 DAY),DATE_SUB(NOW(), INTERVAL 10 DAY),DATE_SUB(NOW(), INTERVAL 9 DAY),0),
(6,'AO20260006',50,'六角眼果盘 · 3','/uploads/seed/artwork/06.jpg',12,'沈青',280.00,196.00,84.00,3,DATE_SUB(NOW(), INTERVAL 33 DAY),DATE_SUB(NOW(), INTERVAL 32 DAY),'SF154672735132',DATE_SUB(NOW(), INTERVAL 30 DAY),DATE_SUB(NOW(), INTERVAL 34 DAY),DATE_SUB(NOW(), INTERVAL 33 DAY),0),
(7,'AO20260007',13,'木刻小盘','/uploads/seed/artwork/04.jpg',13,'顾南',180.00,126.00,54.00,3,DATE_SUB(NOW(), INTERVAL 26 DAY),DATE_SUB(NOW(), INTERVAL 25 DAY),'SF339194195701',DATE_SUB(NOW(), INTERVAL 23 DAY),DATE_SUB(NOW(), INTERVAL 27 DAY),DATE_SUB(NOW(), INTERVAL 26 DAY),0),
(8,'AO20260008',56,'木刻花器 · 3','/uploads/seed/artwork/08.jpg',14,'许知',220.00,154.00,66.00,1,DATE_SUB(NOW(), INTERVAL 29 DAY),NULL,NULL,NULL,DATE_SUB(NOW(), INTERVAL 30 DAY),DATE_SUB(NOW(), INTERVAL 29 DAY),0),
(9,'AO20260009',40,'剪影小品 · 2','/uploads/seed/artwork/09.jpg',7,'林晚',320.00,224.00,96.00,3,DATE_SUB(NOW(), INTERVAL 9 DAY),DATE_SUB(NOW(), INTERVAL 8 DAY),'SF531250282553',DATE_SUB(NOW(), INTERVAL 6 DAY),DATE_SUB(NOW(), INTERVAL 10 DAY),DATE_SUB(NOW(), INTERVAL 9 DAY),0),
(10,'AO20260010',29,'竹丝小篮 · 2','/uploads/seed/artwork/06.jpg',8,'周野',120.00,84.00,36.00,3,DATE_SUB(NOW(), INTERVAL 24 DAY),DATE_SUB(NOW(), INTERVAL 23 DAY),'SF219009710974',DATE_SUB(NOW(), INTERVAL 21 DAY),DATE_SUB(NOW(), INTERVAL 25 DAY),DATE_SUB(NOW(), INTERVAL 24 DAY),0),
(11,'AO20260011',23,'苏木染手帕 · 2','/uploads/seed/artwork/10.jpg',9,'陈默',320.00,224.00,96.00,2,DATE_SUB(NOW(), INTERVAL 43 DAY),DATE_SUB(NOW(), INTERVAL 42 DAY),'SF762999024504',NULL,DATE_SUB(NOW(), INTERVAL 44 DAY),DATE_SUB(NOW(), INTERVAL 43 DAY),0),
(12,'AO20260012',9,'竹丝小篮','/uploads/seed/artwork/07.jpg',11,'何以',260.00,182.00,78.00,3,DATE_SUB(NOW(), INTERVAL 35 DAY),DATE_SUB(NOW(), INTERVAL 34 DAY),'SF553241086213',DATE_SUB(NOW(), INTERVAL 32 DAY),DATE_SUB(NOW(), INTERVAL 36 DAY),DATE_SUB(NOW(), INTERVAL 35 DAY),0);

-- 已完成订单生成结算单（部分已结算）
INSERT INTO `settlement` (`id`,`settle_no`,`order_id`,`order_no`,`author_id`,`author_name`,`author_amount`,`workshop_amount`,`status`,`settle_time`,`create_time`,`update_time`,`deleted`) VALUES
(1,'ST20260001',4,'AO20260004',13,'顾南',224.00,96.00,0,NULL,DATE_SUB(NOW(), INTERVAL 91 HOUR),DATE_SUB(NOW(), INTERVAL 91 HOUR),0),
(2,'ST20260002',5,'AO20260005',11,'何以',238.00,102.00,0,NULL,DATE_SUB(NOW(), INTERVAL 5 DAY),DATE_SUB(NOW(), INTERVAL 5 DAY),0),
(3,'ST20260003',6,'AO20260006',8,'周野',196.00,84.00,1,DATE_SUB(NOW(), INTERVAL 28 DAY),DATE_SUB(NOW(), INTERVAL 29 DAY),DATE_SUB(NOW(), INTERVAL 29 DAY),0),
(4,'ST20260004',7,'AO20260007',10,'苏晓',126.00,54.00,0,NULL,DATE_SUB(NOW(), INTERVAL 22 DAY),DATE_SUB(NOW(), INTERVAL 22 DAY),0),
(5,'ST20260005',9,'AO20260009',14,'许知',224.00,96.00,0,NULL,DATE_SUB(NOW(), INTERVAL 5 DAY),DATE_SUB(NOW(), INTERVAL 5 DAY),0),
(6,'ST20260006',10,'AO20260010',10,'苏晓',84.00,36.00,1,DATE_SUB(NOW(), INTERVAL 19 DAY),DATE_SUB(NOW(), INTERVAL 20 DAY),DATE_SUB(NOW(), INTERVAL 20 DAY),0),
(7,'ST20260007',12,'AO20260012',10,'苏晓',182.00,78.00,0,NULL,DATE_SUB(NOW(), INTERVAL 31 DAY),DATE_SUB(NOW(), INTERVAL 31 DAY),0);

-- 已完成订单的作品置为已售
UPDATE `artwork` SET `status`=2 WHERE `id` IN (4,43,50,13,40,29,9);

-- ---------------- 公告 ----------------
INSERT INTO `sys_notice` (`id`,`title`,`content`,`target_role`,`publish_status`,`publish_at`,`create_by`,`create_time`) VALUES
(1,'11 月周末场次已开放预约','扎染与陶艺各加开 4 场，材料包可加购带走。周末场次集中在周六 10:00 与 14:00，建议提前三天预约。',NULL,1,DATE_SUB(NOW(), INTERVAL 2 DAY),1,DATE_SUB(NOW(), INTERVAL 2 DAY)),
(2,'寄售审核规则调整','作者提交定价后由工坊复核，通过后 3 个工作日内上架；驳回会说明原因，可改价重新提交。',NULL,1,DATE_SUB(NOW(), INTERVAL 6 DAY),1,DATE_SUB(NOW(), INTERVAL 6 DAY)),
(3,'爽约规则提醒','30 天内爽约 2 次将限制约课 30 天。确实来不了请提前 24 小时取消，可全额退款。','student',1,DATE_SUB(NOW(), INTERVAL 12 DAY),1,DATE_SUB(NOW(), INTERVAL 12 DAY)),
(4,'传承人档期维护说明','各位传承人请在每月 25 日前把下月档期排入系统，未排期的课程学员看不到可约时段。','inheritor',1,DATE_SUB(NOW(), INTERVAL 20 DAY),1,DATE_SUB(NOW(), INTERVAL 20 DAY)),
(5,'材料成本月度核算口径','材料成本按场次实际领用登记，月底由运营按课程汇总，与材料包出入库对账。','operator',1,DATE_SUB(NOW(), INTERVAL 28 DAY),1,DATE_SUB(NOW(), INTERVAL 28 DAY)),
(6,'国庆手作周回顾','七天共开课 24 场，学员 168 人次，作品墙新增 96 件作品。',NULL,1,DATE_SUB(NOW(), INTERVAL 40 DAY),1,DATE_SUB(NOW(), INTERVAL 40 DAY)),
(7,'冬季课程调整（草稿）','12 月起陶艺课程烧制周期延长至 10 天，需在课程详情页注明。',NULL,0,NULL,1,DATE_SUB(NOW(), INTERVAL 1 DAY));

-- ---------------- 操作日志（近 30 天，覆盖主要模块） ----------------
INSERT INTO `sys_operation_log` (`id`,`operator_id`,`operator_name`,`module`,`action`,`request_uri`,`request_method`,`params`,`ip`,`cost_ms`,`create_time`) VALUES
(1,1,'周砚','课程管理','新增课程','/api/course','POST','[{}]','127.0.0.1',132,DATE_SUB(NOW(), INTERVAL 30 DAY)),
(2,1,'周砚','课程管理','修改课程','/api/course/3','PUT','[{}]','127.0.0.1',165,DATE_SUB(NOW(), INTERVAL 30 DAY)),
(3,1,'周砚','排期管理','新增场次','/api/slot','POST','[{}]','127.0.0.1',16,DATE_SUB(NOW(), INTERVAL 29 DAY)),
(4,1,'周砚','授课核销','到店核销','/api/booking/BK20261101002/verify','POST','[{}]','127.0.0.1',87,DATE_SUB(NOW(), INTERVAL 28 DAY)),
(5,1,'周砚','作品审核','寄售审核','/api/artwork/12/review','PUT','[{}]','127.0.0.1',113,DATE_SUB(NOW(), INTERVAL 27 DAY)),
(6,1,'周砚','作品订单','订单发货','/api/artwork/order/7/ship','POST','[{}]','127.0.0.1',161,DATE_SUB(NOW(), INTERVAL 26 DAY)),
(7,1,'周砚','分成结算','结算打款','/api/settlement/3/settle','PUT','[{}]','127.0.0.1',142,DATE_SUB(NOW(), INTERVAL 25 DAY)),
(8,1,'周砚','材料包','材料入库','/api/material/2/stock','PUT','[{}]','127.0.0.1',73,DATE_SUB(NOW(), INTERVAL 25 DAY)),
(9,1,'周砚','材料消耗','登记材料消耗','/api/material-use','POST','[{}]','127.0.0.1',25,DATE_SUB(NOW(), INTERVAL 24 DAY)),
(10,1,'周砚','账号管理','重置密码','/api/user/9/reset-password','PUT','[{}]','127.0.0.1',166,DATE_SUB(NOW(), INTERVAL 23 DAY)),
(11,1,'周砚','公告管理','新增公告','/api/notice','POST','[{}]','127.0.0.1',68,DATE_SUB(NOW(), INTERVAL 22 DAY)),
(12,1,'周砚','角色管理','分配菜单','/api/role/2/menus','PUT','[{}]','127.0.0.1',75,DATE_SUB(NOW(), INTERVAL 21 DAY)),
(13,1,'周砚','课程管理','新增课程','/api/course','POST','[{}]','127.0.0.1',15,DATE_SUB(NOW(), INTERVAL 20 DAY)),
(14,1,'周砚','课程管理','修改课程','/api/course/3','PUT','[{}]','127.0.0.1',24,DATE_SUB(NOW(), INTERVAL 20 DAY)),
(15,1,'周砚','排期管理','新增场次','/api/slot','POST','[{}]','127.0.0.1',153,DATE_SUB(NOW(), INTERVAL 19 DAY)),
(16,1,'周砚','授课核销','到店核销','/api/booking/BK20261101002/verify','POST','[{}]','127.0.0.1',32,DATE_SUB(NOW(), INTERVAL 18 DAY)),
(17,1,'周砚','作品审核','寄售审核','/api/artwork/12/review','PUT','[{}]','127.0.0.1',129,DATE_SUB(NOW(), INTERVAL 17 DAY)),
(18,1,'周砚','作品订单','订单发货','/api/artwork/order/7/ship','POST','[{}]','127.0.0.1',115,DATE_SUB(NOW(), INTERVAL 16 DAY)),
(19,1,'周砚','分成结算','结算打款','/api/settlement/3/settle','PUT','[{}]','127.0.0.1',44,DATE_SUB(NOW(), INTERVAL 15 DAY)),
(20,1,'周砚','材料包','材料入库','/api/material/2/stock','PUT','[{}]','127.0.0.1',46,DATE_SUB(NOW(), INTERVAL 15 DAY)),
(21,1,'周砚','材料消耗','登记材料消耗','/api/material-use','POST','[{}]','127.0.0.1',117,DATE_SUB(NOW(), INTERVAL 14 DAY)),
(22,1,'周砚','账号管理','重置密码','/api/user/9/reset-password','PUT','[{}]','127.0.0.1',54,DATE_SUB(NOW(), INTERVAL 13 DAY)),
(23,1,'周砚','公告管理','新增公告','/api/notice','POST','[{}]','127.0.0.1',146,DATE_SUB(NOW(), INTERVAL 12 DAY)),
(24,1,'周砚','角色管理','分配菜单','/api/role/2/menus','PUT','[{}]','127.0.0.1',173,DATE_SUB(NOW(), INTERVAL 11 DAY)),
(25,1,'周砚','课程管理','新增课程','/api/course','POST','[{}]','127.0.0.1',124,DATE_SUB(NOW(), INTERVAL 10 DAY)),
(26,1,'周砚','课程管理','修改课程','/api/course/3','PUT','[{}]','127.0.0.1',19,DATE_SUB(NOW(), INTERVAL 10 DAY)),
(27,1,'周砚','排期管理','新增场次','/api/slot','POST','[{}]','127.0.0.1',168,DATE_SUB(NOW(), INTERVAL 9 DAY)),
(28,1,'周砚','授课核销','到店核销','/api/booking/BK20261101002/verify','POST','[{}]','127.0.0.1',61,DATE_SUB(NOW(), INTERVAL 8 DAY)),
(29,1,'周砚','作品审核','寄售审核','/api/artwork/12/review','PUT','[{}]','127.0.0.1',143,DATE_SUB(NOW(), INTERVAL 7 DAY)),
(30,1,'周砚','作品订单','订单发货','/api/artwork/order/7/ship','POST','[{}]','127.0.0.1',22,DATE_SUB(NOW(), INTERVAL 6 DAY)),
(31,1,'周砚','分成结算','结算打款','/api/settlement/3/settle','PUT','[{}]','127.0.0.1',61,DATE_SUB(NOW(), INTERVAL 5 DAY)),
(32,1,'周砚','材料包','材料入库','/api/material/2/stock','PUT','[{}]','127.0.0.1',73,DATE_SUB(NOW(), INTERVAL 5 DAY)),
(33,1,'周砚','材料消耗','登记材料消耗','/api/material-use','POST','[{}]','127.0.0.1',19,DATE_SUB(NOW(), INTERVAL 4 DAY)),
(34,1,'周砚','账号管理','重置密码','/api/user/9/reset-password','PUT','[{}]','127.0.0.1',35,DATE_SUB(NOW(), INTERVAL 3 DAY)),
(35,1,'周砚','公告管理','新增公告','/api/notice','POST','[{}]','127.0.0.1',110,DATE_SUB(NOW(), INTERVAL 2 DAY)),
(36,1,'周砚','角色管理','分配菜单','/api/role/2/menus','PUT','[{}]','127.0.0.1',71,DATE_SUB(NOW(), INTERVAL 1 DAY));

-- ---------------- 上传记录（种子图登记，便于统一清理） ----------------
INSERT INTO `sys_file` (`id`,`biz_type`,`origin_name`,`storage_path`,`file_size`,`mime_type`,`uploader_id`,`create_time`) VALUES
(1,'course','course-01.jpg','/uploads/seed/course/01.jpg',277504,'image/jpeg',1,DATE_SUB(NOW(), INTERVAL 172 DAY)),
(2,'course','course-02.jpg','/uploads/seed/course/02.jpg',329728,'image/jpeg',1,DATE_SUB(NOW(), INTERVAL 164 DAY)),
(3,'course','course-03.jpg','/uploads/seed/course/03.jpg',303104,'image/jpeg',1,DATE_SUB(NOW(), INTERVAL 156 DAY)),
(4,'course','course-04.jpg','/uploads/seed/course/04.jpg',350208,'image/jpeg',1,DATE_SUB(NOW(), INTERVAL 148 DAY)),
(5,'course','course-05.jpg','/uploads/seed/course/05.jpg',141312,'image/jpeg',1,DATE_SUB(NOW(), INTERVAL 140 DAY)),
(6,'course','course-06.jpg','/uploads/seed/course/06.jpg',266240,'image/jpeg',1,DATE_SUB(NOW(), INTERVAL 132 DAY)),
(7,'course','course-07.jpg','/uploads/seed/course/07.jpg',347136,'image/jpeg',1,DATE_SUB(NOW(), INTERVAL 124 DAY)),
(8,'course','course-08.jpg','/uploads/seed/course/08.jpg',259072,'image/jpeg',1,DATE_SUB(NOW(), INTERVAL 116 DAY)),
(9,'artwork','artwork-01.jpg','/uploads/seed/artwork/01.jpg',240640,'image/jpeg',7,DATE_SUB(NOW(), INTERVAL 115 DAY)),
(10,'artwork','artwork-02.jpg','/uploads/seed/artwork/02.jpg',349184,'image/jpeg',7,DATE_SUB(NOW(), INTERVAL 110 DAY)),
(11,'artwork','artwork-03.jpg','/uploads/seed/artwork/03.jpg',202752,'image/jpeg',7,DATE_SUB(NOW(), INTERVAL 105 DAY)),
(12,'artwork','artwork-04.jpg','/uploads/seed/artwork/04.jpg',239616,'image/jpeg',7,DATE_SUB(NOW(), INTERVAL 100 DAY)),
(13,'artwork','artwork-05.jpg','/uploads/seed/artwork/05.jpg',124928,'image/jpeg',7,DATE_SUB(NOW(), INTERVAL 95 DAY)),
(14,'artwork','artwork-06.jpg','/uploads/seed/artwork/06.jpg',185344,'image/jpeg',7,DATE_SUB(NOW(), INTERVAL 90 DAY)),
(15,'artwork','artwork-07.jpg','/uploads/seed/artwork/07.jpg',200704,'image/jpeg',7,DATE_SUB(NOW(), INTERVAL 85 DAY)),
(16,'artwork','artwork-08.jpg','/uploads/seed/artwork/08.jpg',276480,'image/jpeg',7,DATE_SUB(NOW(), INTERVAL 80 DAY)),
(17,'artwork','artwork-09.jpg','/uploads/seed/artwork/09.jpg',328704,'image/jpeg',7,DATE_SUB(NOW(), INTERVAL 75 DAY)),
(18,'artwork','artwork-10.jpg','/uploads/seed/artwork/10.jpg',356352,'image/jpeg',7,DATE_SUB(NOW(), INTERVAL 70 DAY)),
(19,'artwork','artwork-11.jpg','/uploads/seed/artwork/11.jpg',366592,'image/jpeg',7,DATE_SUB(NOW(), INTERVAL 65 DAY)),
(20,'artwork','artwork-12.jpg','/uploads/seed/artwork/12.jpg',337920,'image/jpeg',7,DATE_SUB(NOW(), INTERVAL 60 DAY));
