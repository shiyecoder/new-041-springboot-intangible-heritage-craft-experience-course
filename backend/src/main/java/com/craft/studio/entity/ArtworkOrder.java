package com.craft.studio.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/** 作品订单：购买与分成（需求文档 4.4） */
@Data
@TableName("artwork_order")
public class ArtworkOrder {

    @TableId(type = IdType.AUTO)
    private Long id;

    /** 订单号，唯一 */
    private String orderNo;

    private Long artworkId;

    /** 冗余作品名与主图，订单列表直接展示 */
    private String artworkTitle;

    private String artworkImage;

    private Long buyerId;

    private String buyerName;

    /** 成交金额 */
    private BigDecimal amount;

    /** 作者分成 = amount × 70% */
    private BigDecimal authorShare;

    /** 工坊分成 = amount × 30% */
    private BigDecimal platformShare;

    /** 0 待付 1 已付 2 已发货 3 已完成 */
    private Integer status;

    private LocalDateTime payTime;

    private LocalDateTime shipTime;

    private String expressNo;

    private LocalDateTime finishTime;

    private LocalDateTime createTime;

    private LocalDateTime updateTime;

    private Integer deleted;
}
