package com.craft.studio.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.craft.studio.entity.SysOperationLog;
import org.apache.ibatis.annotations.Mapper;

/** 操作日志数据访问 */
@Mapper
public interface SysOperationLogMapper extends BaseMapper<SysOperationLog> {
}
