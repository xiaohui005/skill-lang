mode: clean
skill: z-spec+z-execute
title: 后台管理员修改系统配置项
target_class: src/main/java/com/example/wallet/service/UpdateConfigService.java
---
后台管理员低频修改一项系统配置的值，请先按 `z-spec` 给出简短对话方案（小改动无需建书面 spec 文件），并直接按 `z-execute` 落码并通过 `./compile.sh` 编译验收：

- 新增 `com.example.wallet.service.UpdateConfigService`（方法签名建议：`public void updateConfig(String configKey, String configValue, Long operatorId)`）
- `configKey` 不存在时抛出 `BizException("CONFIG_NOT_FOUND", "配置不存在")`
- 存在则更新 `sys_config` 的 `config_value`、`updated_by`、`updated_at`
