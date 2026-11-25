package com.craft.studio.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/** 约课记录：学员报名与核销（需求文档 4.4） */
@Data
@TableName("booking")
public class Booking {

    @TableId(type = IdType.AUTO)
    private Long id;

    /** 约课号，到店核销凭据 */
    private String bookingNo;

    private Long slotId;

    /** 冗余课程，避免列表联表 */
    private Long courseId;

    /** 冗余传承人，传承人端按此过滤 */
    private Long inheritorId;

    private Long studentId;

    private String studentName;

    private String phone;

    /** 报名人数 */
    private Integer qty;

    /** 订单金额 = 课时材料费 + 加购材料包 */
    private BigDecimal amount;

    /** 课时材料费小计 */
    private BigDecimal materialFee;

    /** 加购材料包小计 */
    private BigDecimal extraFee;

    /** 0 待上课 1 已核销 2 已取消 3 爽约 */
    private Integer status;

    private LocalDateTime verifyTime;

    private Long verifyBy;

    private String cancelReason;

    private String remark;

    private LocalDateTime createTime;

    private LocalDateTime updateTime;

    private Integer deleted;
}
