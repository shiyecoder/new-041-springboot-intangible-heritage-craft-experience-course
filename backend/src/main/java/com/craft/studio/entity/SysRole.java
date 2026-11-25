package com.craft.studio.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/** 角色：角色与权限点绑定，前端按权限点控制按钮显隐（需求文档 4.3） */
@Data
@TableName("sys_role")
public class SysRole {

    @TableId(type = IdType.AUTO)
    private Long id;

    /** 角色编码：operator / inheritor / student */
    private String code;

    /** 角色名称 */
    private String name;

    /** 权限点 JSON 数组 */
    private String permissions;

    private String remark;

    private LocalDateTime createTime;
}
