package com.craft.studio.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/** 约课加购材料包明细（需求文档 3.1 材料包） */
@Data
@TableName("booking_material")
public class BookingMaterial {

    @TableId(type = IdType.AUTO)
    private Long id;

    private Long bookingId;

    private Long materialId;

    /** 冗余名称，删材料包后历史订单仍可读 */
    private String materialName;

    private Integer qty;

    private BigDecimal amount;

    private LocalDateTime createTime;
}
