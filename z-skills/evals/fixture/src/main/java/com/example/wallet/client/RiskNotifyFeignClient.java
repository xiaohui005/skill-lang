package com.example.wallet.client;

import org.springframework.cloud.openfeign.FeignClient;
import java.math.BigDecimal;

@FeignClient(name = "risk-service")
public interface RiskNotifyFeignClient {
    void notifyWithdrawSuccess(Long userId, String bizNo, BigDecimal amount);
}
