package com.craft.studio.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/** 课堂材料消耗登记：按课程统计材料成本（需求文档 3.3 材料成本） */
@Data
@TableName("material_use")
public class MaterialUse {

    @TableId(type = IdType.AUTO)
    private Long id;

    private Long courseId;

    private Long slotId;

    private Long materialId;

    private String materialName;

    private Integer qty;

    /** 消耗成本 = qty × material.unit_cost（落库快照） */
    private BigDecimal cost;

    private Long recorderId;

    private String recorderName;

    private String remark;

    private LocalDateTime createTime;

    private Integer deleted;
}
