package com.craft.studio.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/** 操作日志：AOP 统一记录后台写操作 */
@Data
@TableName("sys_operation_log")
public class SysOperationLog {

    @TableId(type = IdType.AUTO)
    private Long id;

    private Long operatorId;

    /** 冗余姓名，避免关联查询 */
    private String operatorName;

    private String module;

    private String action;

    private String requestUri;

    private String requestMethod;

    /** 入参快照（已截断） */
    private String params;

    private String ip;

    private Integer costMs;

    private LocalDateTime createTime;
}
