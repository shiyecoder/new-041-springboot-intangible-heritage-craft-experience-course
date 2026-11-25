package com.craft.studio.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.craft.studio.entity.ArtworkOrder;
import org.apache.ibatis.annotations.Mapper;

/** 作品订单数据访问 */
@Mapper
public interface ArtworkOrderMapper extends BaseMapper<ArtworkOrder> {
}
