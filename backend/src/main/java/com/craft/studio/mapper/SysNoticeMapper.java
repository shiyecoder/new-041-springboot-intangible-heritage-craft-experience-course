package com.craft.studio.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.craft.studio.entity.SysNotice;
import org.apache.ibatis.annotations.Mapper;

/** 公告数据访问 */
@Mapper
public interface SysNoticeMapper extends BaseMapper<SysNotice> {
}
