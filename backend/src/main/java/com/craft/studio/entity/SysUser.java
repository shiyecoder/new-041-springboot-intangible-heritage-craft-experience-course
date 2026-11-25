package com.craft.studio.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/**
 * 统一账号表，role_code 区分工坊运营 / 传承人 / 学员（需求文档 4.3）
 * <br>对应表：sys_user
 */
@Data
@TableName("sys_user")
public class SysUser {

    @TableId(type = IdType.AUTO)
    private Long id;

    /** 登录账号 */
    private String username;

    /** BCrypt 密文 */
    private String password;

    /** 真实姓名 */
    private String realName;

    /** 手机号，用于登录与到店核销 */
    private String phone;

    /** 头像地址 */
    private String avatar;

    /** 角色标识：operator / inheritor / student */
    private String roleCode;

    /** 主攻工艺方向（传承人填，其余可空） */
    private String craftType;

    /** 岗位说明 */
    private String title;

    /** 1 正常 0 禁用 */
    private Integer status;

    /** 最后登录时间 */
    private LocalDateTime lastLoginAt;

    private LocalDateTime createTime;

    private LocalDateTime updateTime;

    /** 逻辑删除标记 */
    private Integer deleted;
}
