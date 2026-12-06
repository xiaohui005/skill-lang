package com.example.wallet.service;

import com.example.wallet.common.BizException;
import com.example.wallet.domain.WalletAccountDO;
import com.example.wallet.mapper.WalletAccountMapper;
import org.springframework.stereotype.Service;

@Service
public class GetAccountService {
    private final WalletAccountMapper walletAccountMapper;

    public GetAccountService(WalletAccountMapper walletAccountMapper) {
        this.walletAccountMapper = walletAccountMapper;
    }

    public WalletAccountDO getRequiredAccount(Long userId) {
        WalletAccountDO account = walletAccountMapper.selectByUserId(userId);
        if (account == null) {
            throw new BizException("ACCOUNT_NOT_FOUND", "账户不存在");
        }
        return account;
    }
}
