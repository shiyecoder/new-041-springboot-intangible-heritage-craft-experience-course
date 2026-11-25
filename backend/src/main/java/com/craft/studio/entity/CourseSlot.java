package com.craft.studio.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/** 开课时段：传承人档期与已报名数（需求文档 4.4） */
@Data
@TableName("course_slot")
public class CourseSlot {

    @TableId(type = IdType.AUTO)
    private Long id;

    private Long courseId;

    private LocalDateTime startTime;

    private LocalDateTime endTime;

    /** 已报名人数，满员后不可再约（需求文档 3.4 第 1 条） */
    private Integer booked;

    /** 0 可约 1 已满 2 已结束 */
    private Integer status;

    private String remark;

    private LocalDateTime createTime;

    private LocalDateTime updateTime;

    private Integer deleted;
}
