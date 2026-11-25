package com.craft.studio.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/** 作品：学员课上完成，可展销（需求文档 4.4） */
@Data
@TableName("artwork")
public class Artwork {

    @TableId(type = IdType.AUTO)
    private Long id;

    /** 来源约课，可为空 */
    private Long bookingId;

    private Long authorId;

    /** 冗余作者名，作品墙直接展示 */
    private String authorName;

    private String title;

    /** 作品照片，多张用英文逗号分隔的相对路径 */
    private String images;

    private String craftType;

    /** 用时（分钟），需求文档 3.2 标注工艺与用时 */
    private Integer usedMinutes;

    /** 是否申请寄售 0 否 1 是 */
    private Integer forSale;

    /** 寄售审核 0 未申请 1 待审核 2 已通过 3 已驳回 */
    private Integer consignStatus;

    /** 作者定价 */
    private BigDecimal consignPrice;

    /** 工坊复核后的上架价 */
    private BigDecimal price;

    /** 0 展示 1 在售 2 已售 */
    private Integer status;

    private Integer likes;

    /** 传承人点评星级 1-5 */
    private Integer rating;

    /** 传承人点评正文 */
    private String comment;

    private Long reviewBy;

    private LocalDateTime reviewTime;

    private String remark;

    private LocalDateTime createTime;

    private LocalDateTime updateTime;

    private Integer deleted;
}
