package com.example.wallet.mapper;

import com.example.wallet.domain.SysConfigDO;
import org.apache.ibatis.annotations.*;

@Mapper
public interface SysConfigMapper {
    @Select("SELECT id, config_key, config_value, updated_by, updated_at FROM sys_config WHERE config_key = #{configKey}")
    SysConfigDO selectByKey(@Param("configKey") String configKey);

    @Update("UPDATE sys_config SET config_value = #{configValue}, updated_by = #{operatorId}, updated_at = NOW() WHERE config_key = #{configKey}")
    int updateValueByKey(@Param("configKey") String configKey, @Param("configValue") String configValue, @Param("operatorId") Long operatorId);
}
