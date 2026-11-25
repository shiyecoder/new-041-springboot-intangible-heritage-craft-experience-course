package com.craft.studio.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.craft.studio.entity.Artwork;
import org.apache.ibatis.annotations.Mapper;

/** 作品数据访问 */
@Mapper
public interface ArtworkMapper extends BaseMapper<Artwork> {
}
