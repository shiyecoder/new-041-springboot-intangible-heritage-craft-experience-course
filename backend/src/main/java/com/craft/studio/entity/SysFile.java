package com.craft.studio.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/** 统一上传记录：业务表只存 URL，便于清理与防盗链 */
@Data
@TableName("sys_file")
public class SysFile {

    @TableId(type = IdType.AUTO)
    private Long id;

    /** 业务类型：course / artwork / material / avatar */
    private String bizType;

    private String originName;

    private String storagePath;

    private Long fileSize;

    private String mimeType;

    private Long uploaderId;

    private LocalDateTime createTime;
}
