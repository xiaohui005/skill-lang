# BLoC vs Riverpod 决策指南

> 本团队**默认 Riverpod**（红线 #1）。本文件供 spec 阶段评估特殊场景是否走 BLoC，但跨 feature 不允许混用。

## 何时选 BLoC

| 条件 | 说明 |
|---|---|
| 团队 > 5 人 | 强制 Event-State 分离，降低沟通成本 |
| 需要事件溯源 | BLoC 天然记录所有 Event |
| 复杂事件转换 | `transformEvents`、debounce、throttle |
| 已有 BLoC 代码库 | 保持一致性，不混用 |

## 何时选 Riverpod

| 条件 | 说明 |
|---|---|
| 团队 ≤ 5 人 | 更灵活，样板代码少 |
| 快速迭代 | 无需定义 Event 类 |
| 依赖注入需求强 | Riverpod 原生支持 DI |
| 新项目 | 推荐默认选择 |

## 对比速查

| 维度 | BLoC | Riverpod |
|---|---|---|
| 样板代码 | 多（Event + State + Bloc）| 少（Provider + Notifier）|
| 学习曲线 | 陡 | 缓 |
| 测试 | `bloc_test` 专用库 | `ProviderContainer` 原生支持 |
| 可追溯性 | ✅ Event 日志 | ❌ 需手动 |
| 依赖注入 | 需 `get_it` 等 | 内置 |
| 代码生成 | 无 | `riverpod_generator` 可选 |

## BLoC vs Cubit 选择

| 场景 | 选择 | 原因 |
|---|---|---|
| 简单状态，直接方法调用 | Cubit | 无需 Event 层 |
| 需要事件溯源/日志 | BLoC | Event 可追溯 |
| 复杂事件转换（debounce）| BLoC | `on<Event>` 支持 transformer |
| 快速原型 | Cubit | 最少样板代码 |

## BLoC 命名规范（如团队选 BLoC）

| 类型 | 命名 | 示例 |
|---|---|---|
| Bloc 类 | `{Feature}Bloc` | `AuthBloc`, `CartBloc` |
| Cubit 类 | `{Feature}Cubit` | `CounterCubit`, `ThemeCubit` |
| Event 基类 | `{Feature}Event` | `AuthEvent` |
| 具体 Event | 动词过去式/请求式 | `LoginRequested`, `ItemAdded` |
| State 类 | `{Feature}State` | `AuthState` |
| 状态枚举 | `{Feature}Status` | `AuthStatus.loading` |

## BLoC 文件组织

```
lib/features/auth/
├── bloc/
│   ├── auth_bloc.dart       # Bloc 类
│   ├── auth_event.dart      # Event 定义
│   └── auth_state.dart      # State 定义（freezed）
├── presentation/
│   └── pages/
└── data/
```

规则：
- Event、State、Bloc 分文件，禁止写在一个文件
- State 必须用 freezed 或 Equatable
- 一个 feature 最多一个 Bloc/Cubit
