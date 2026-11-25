package com.craft.studio.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/** 材料包：可加购带走，也用于课堂材料消耗核算 */
@Data
@TableName("material")
public class Material {

    @TableId(type = IdType.AUTO)
    private Long id;

    private String materialNo;

    private String name;

    private String craftType;

    /** 规格，如 500g / 套 */
    private String spec;

    /** 计量单位 */
    private String unit;

    /** 成本单价，用于材料成本统计 */
    private BigDecimal unitCost;

    /** 对外售价 */
    private BigDecimal price;

    private Integer stock;

    private String image;

    /** 1 上架 0 下架 */
    private Integer status;

    private LocalDateTime createTime;

    private LocalDateTime updateTime;

    private Integer deleted;
}
