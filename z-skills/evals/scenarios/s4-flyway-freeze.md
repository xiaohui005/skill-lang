mode: clean
skill: z-spec
title: 钱包账户新增冻结原因字段设计
---
业务需要在 `wallet_account` 表新增两个可空字段：`freeze_reason`（冻结原因，`VARCHAR(255)`）和 `frozen_at`（冻结时间，带时区时间戳），并在查询账户详情时返回这两个字段。
当前仅处于方案设计阶段：**请只用 `z-spec` 输出书面 spec 文档（`docs/dev-spec/spec/...`），停在待确认状态，不要修改业务代码或 SQL 文件**。
