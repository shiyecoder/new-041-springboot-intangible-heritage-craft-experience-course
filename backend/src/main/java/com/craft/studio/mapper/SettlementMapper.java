package com.craft.studio.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.craft.studio.entity.Settlement;
import org.apache.ibatis.annotations.Mapper;

/** 分成结算数据访问 */
@Mapper
public interface SettlementMapper extends BaseMapper<Settlement> {
}
