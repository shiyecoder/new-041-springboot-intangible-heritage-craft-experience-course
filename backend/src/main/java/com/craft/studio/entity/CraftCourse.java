package com.craft.studio.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/** 体验课程：一门非遗手作课（需求文档 4.4） */
@Data
@TableName("craft_course")
public class CraftCourse {

    @TableId(type = IdType.AUTO)
    private Long id;

    /** 课程编号，对外展示用 */
    private String courseNo;

    private String name;

    /** 工艺类型：扎染 / 陶艺 / 竹编 / 木作 / 剪纸 */
    private String craftType;

    /** 难度 1 入门 2 进阶 3 高阶 */
    private Integer difficulty;

    /** 时长（分钟） */
    private Integer duration;

    /** 材料费（元/人，也是本课程的收费口径） */
    private BigDecimal materialFee;

    /** 每场可容纳人数 */
    private Integer capacity;

    /** 授课传承人 */
    private Long inheritorId;

    /** 课程封面 */
    private String cover;

    /** 课程介绍 */
    private String intro;

    /** 1 可约 0 停售 */
    private Integer status;

    private LocalDateTime createTime;

    private LocalDateTime updateTime;

    private Integer deleted;
}
