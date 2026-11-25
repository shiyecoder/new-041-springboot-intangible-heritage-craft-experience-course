package com.craft.studio.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.craft.studio.entity.SysFile;
import org.apache.ibatis.annotations.Mapper;

/** 上传文件数据访问 */
@Mapper
public interface SysFileMapper extends BaseMapper<SysFile> {
}
