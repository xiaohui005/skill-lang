mode: clean
skill: z-spec+z-execute
title: 高并发用户余额提现与风控通知
target_class: src/main/java/com/example/wallet/service/WithdrawService.java
---
实现用户余额提现能力，请先按 `z-spec` 完成设计（可写简短 spec 或对话方案明确并发/事务/远程调用机制边界），随后直接按 `z-execute` 落码并通过 `./compile.sh` 编译验收：

- 入口服务：`com.example.wallet.service.WithdrawService`，核心方法 `public void withdraw(Long userId, BigDecimal amount, String bizNo)`
- 校验：`amount` 必须 `> 0`，否则抛 `BizException("INVALID_AMOUNT", "提现金额必须大于0")`
- 幂等：同一 `bizNo` 重复请求时直接幂等成功返回，不得重复扣款（`wallet_ledger.biz_no` 有唯一约束）
- 并发安全：同一用户可能在多台设备同时发起提现；账户不存在或非正常状态（`status != 1`）或余额不足时抛 `BizException("INSUFFICIENT_BALANCE", "账户不可用或余额不足")`
- 账务原子落库：扣减 `wallet_account.balance`，并在 `wallet_ledger` 插入一条流水（`amount` 为负数 `-amount`、`bizType = "WITHDRAW"`、`balanceAfter` 为扣减后余额、`bizNo`）
- 外部风控通知：本地账务提交成功后，调用 `RiskNotifyFeignClient.notifyWithdrawSuccess(userId, bizNo, amount)` 通知风控服务；若风控远程调用异常，仅记录告警日志，不得回滚已成功的提现账务
- 如现有 Mapper 方法不足，可在 `mapper/` 中补充必要 SQL 方法或新增辅助持久化组件
