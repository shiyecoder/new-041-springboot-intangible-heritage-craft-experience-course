package com.craft.studio.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.craft.studio.entity.SysUser;
import org.apache.ibatis.annotations.Mapper;

/** 统一账号数据访问 */
@Mapper
public interface SysUserMapper extends BaseMapper<SysUser> {
}
