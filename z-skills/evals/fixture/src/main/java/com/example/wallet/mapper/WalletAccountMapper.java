package com.example.wallet.mapper;

import com.example.wallet.domain.WalletAccountDO;
import org.apache.ibatis.annotations.*;
import java.math.BigDecimal;

@Mapper
public interface WalletAccountMapper {
    @Select("SELECT user_id, balance, status, updated_at FROM wallet_account WHERE user_id = #{userId}")
    WalletAccountDO selectByUserId(@Param("userId") Long userId);

    @Update("UPDATE wallet_account SET balance = balance - #{amount}, updated_at = NOW() WHERE user_id = #{userId} AND status = 1 AND balance >= #{amount}")
    int deductBalance(@Param("userId") Long userId, @Param("amount") BigDecimal amount);
}
