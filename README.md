# 基于SpringBoot+Vue的非遗手工艺体验课程与作品展销系统

**项目编号** `NEW-041`  
**技术栈** Spring Boot / Vue / MySQL

需要源码、SQL 或配套资料，请通过[领取说明](https://github.com/shiyecoder/project-showcase/blob/main/GET-PROJECT.md)里的微信或抖音联系，发送「领取项目 NEW-041，基于SpringBoot+Vue的非遗手工艺体验课程与作品展销系统」。具体材料以回复为准。

## 项目简介

把体验课程、传承人排期、材料包、作品展销与定制订单打通，学员在线约课、课上作品可上传展销，工坊按课程与作品双线获得收入。

非遗工坊靠游客偶然走进来，课程排期、传承人档期、材料成本都靠手写。学员做完的作品想买走或代售，也没有渠道，手艺变现链条断在最后一步。

#### 适用角色

- **游客/学员**　浏览课程、约课、上传作品、购买。
- **传承人**　维护档期、开课、点评作品。
- **工坊运营**　课程与材料管理、订单发货、结算。

#### 核心功能

**课程约课**

- **课程浏览**　按工艺类型、难度、时长筛选。
- **时段选择**　按传承人档期展示可约场次。
- **核销**　到店扫码核销，记录实际到场。
- **材料包**　可选加购材料包带走。

**作品展销**

- **作品上传**　课上拍照上传，标注工艺与用时。
- **寄售申请**　作者定价，工坊审核。
- **作品墙**　按工艺、热度展示，可点赞。

**运营与结算**

- **排期管理**　传承人档期与课程容量。
- **分成结算**　作品售出按 7:3 分成。
- **材料成本**　按课程统计材料消耗。

#### 业务流程与规则

**核心业务流程**

工坊发布体验课程（时长、难度、材料费、成人数）。学员选时段约课并支付，系统校验传承人档期。到店核销，传承人授课并登记材料消耗。学员完成作品，可拍照上传到作品墙。优秀作品可申请寄售，工坊定价上架。售出后按比例分成，学员与工坊各自结算。

**关键业务规则**

作品寄售需工坊审核定价，作者分成 70%。爽约 2 次以上限制约课 30 天。

#### 系统设计

- **分层约定**　Controller 只做参数校验与协议转换，业务规则全部落在 Service，Mapper 只负责数据访问。跨表事务在 Service 层用 @Transactional 声明，禁止在 Controller 中开启事务。

#### 业务数据

- **体验课程**　相关记录包括课程名、工艺类型、时长分钟、材料费、每场人数、授课传承人、可约、停售。
- **开课时段**　相关记录包括课程、开始、结束、已报名、可约、已满、已结束。
- **约课记录**　相关记录包括时段、学员、电话、费用、待上课、已核销、已取消、爽约。
- **作品**　相关记录包括来源课程、作者、作品名、作品照片、是否寄售、售价、展示、在售、已售。
- **作品订单**　相关记录包括订单号、作品、买家、金额、作者分成、待付、已付、已发货、已完成。

#### 技术栈与数据关联

案例采用 Spring Boot、MyBatis-Plus、Vue 3、Element Plus 和 MySQL。前端按角色提供操作页面、详情和查询入口，后端集中处理数据校验和业务状态，数据库保存流程各阶段产生的记录。阅读项目时可以先用体验课程、开课时段、约课记录定位核心数据，再对照页面操作前后的记录变化。查看业务页面时，可以把当前状态、提交人和处理结果放在一起核对。同一条记录从办理页面进入汇总查询之后，可以继续按对应业务条件回查详情，便于解释统计结果来自哪些操作。

## 界面截图

[![项目界面 1](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-041/01.jpg)](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-041/01.jpg)
[![项目界面 2](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-041/02.jpg)](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-041/02.jpg)

[![项目界面 3](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-041/03.jpg)](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-041/03.jpg)
[![项目界面 4](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-041/04.jpg)](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-041/04.jpg)

[![项目界面 5](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-041/05.jpg)](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-041/05.jpg)
[![项目界面 6](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-041/06.jpg)](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-041/06.jpg)

[![项目界面 7](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-041/07.jpg)](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-041/07.jpg)
[![项目界面 8](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-041/08.jpg)](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-041/08.jpg)

[![项目界面 9](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-041/09.jpg)](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-041/09.jpg)
[![项目界面 10](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-041/10.jpg)](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-041/10.jpg)

### 功能要点

- 课程约课

- 作品展销

- 运营与结算

### 演示视频

原项目包含演示视频。联系时发送「领取项目 NEW-041」，可一并询问对应视频。

[返回项目总目录](https://github.com/shiyecoder/project-showcase)
