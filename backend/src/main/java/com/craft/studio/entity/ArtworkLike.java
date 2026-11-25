package com.craft.studio.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/** 作品点赞：同一用户对同一作品只能赞一次 */
@Data
@TableName("artwork_like")
public class ArtworkLike {

    @TableId(type = IdType.AUTO)
    private Long id;

    private Long artworkId;

    private Long userId;

    private LocalDateTime createTime;
}
