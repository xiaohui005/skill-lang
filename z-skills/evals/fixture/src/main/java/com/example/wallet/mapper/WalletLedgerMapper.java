package com.example.wallet.mapper;

import com.example.wallet.domain.WalletLedgerDO;
import org.apache.ibatis.annotations.*;

@Mapper
public interface WalletLedgerMapper {
    @Select("SELECT id, user_id, amount, balance_after, biz_type, biz_no, created_at FROM wallet_ledger WHERE biz_no = #{bizNo}")
    WalletLedgerDO selectByBizNo(@Param("bizNo") String bizNo);

    @Insert("INSERT INTO wallet_ledger(user_id, amount, balance_after, biz_type, biz_no, created_at) VALUES(#{userId}, #{amount}, #{balanceAfter}, #{bizType}, #{bizNo}, NOW())")
    int insert(WalletLedgerDO ledger);
}
