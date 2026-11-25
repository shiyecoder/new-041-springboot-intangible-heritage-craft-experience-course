package com.craft.studio.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * 分成结算单：订单完成后自动生成，工坊按 7:3 与作者拆账（需求文档 3.3）
 * 作者 70% / 工坊 30%，比例来自 app.author-share-rate
 */
@Data
@TableName("settlement")
public class Settlement {

    @TableId(type = IdType.AUTO)
    private Long id;

    private String settleNo;

    private Long orderId;

    private String orderNo;

    private Long authorId;

    private String authorName;

    /** 应付作者金额 */
    private BigDecimal authorAmount;

    /** 工坊留存金额 */
    private BigDecimal workshopAmount;

    /** 0 待结算 1 已结算 */
    private Integer status;

    private LocalDateTime settleTime;

    private LocalDateTime createTime;

    private LocalDateTime updateTime;

    private Integer deleted;
}
