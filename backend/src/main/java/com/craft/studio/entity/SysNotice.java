package com.craft.studio.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/** 站内公告：支持按角色定向推送 */
@Data
@TableName("sys_notice")
public class SysNotice {

    @TableId(type = IdType.AUTO)
    private Long id;

    private String title;

    /** 正文 */
    private String content;

    /** 目标角色，空表示全体 */
    private String targetRole;

    /** 0 草稿 1 已发布 2 已下线 */
    private Integer publishStatus;

    private LocalDateTime publishAt;

    private Long createBy;

    private LocalDateTime createTime;
}
