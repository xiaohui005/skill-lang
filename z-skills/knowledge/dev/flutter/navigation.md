# Flutter 路由（go_router 团队约定）

## 关联红线

红线 #2：路由必须 go_router → 禁止手写 `Navigator.push`。

变更**路由命名空间** = Critical（外部 deeplink / push 通知失效）→ 必须上报用户。

## 路由命名规范

| 类型 | 路径格式 | 示例 |
|---|---|---|
| 列表页 | `/{entities}` | `/products`, `/users` |
| 详情页 | `/{entities}/:id` | `/products/:id` |
| 创建页 | `/{entities}/new` | `/products/new` |
| 编辑页 | `/{entities}/:id/edit` | `/products/:id/edit` |
| 嵌套资源 | `/{parent}/:id/{child}` | `/users/:id/orders` |
| Tab 页 | ShellRoute 包裹 | `/home`, `/cart`, `/profile` |

命名路由（name 属性）使用 camelCase：`productDetail`, `userOrders`。

## 路由守卫模式

### 统一认证守卫

```dart
GoRouter(
  redirect: (context, state) {
    final isLoggedIn = ref.read(authProvider).isAuthenticated;
    final isAuthRoute = state.matchedLocation.startsWith('/login');

    if (!isLoggedIn && !isAuthRoute) {
      return '/login?redirect=${Uri.encodeComponent(state.matchedLocation)}';
    }
    if (isLoggedIn && isAuthRoute) {
      return state.uri.queryParameters['redirect'] ?? '/';
    }
    return null;
  },
);
```

### 路由级权限守卫

```dart
GoRoute(
  path: '/admin',
  redirect: (context, state) {
    final role = ref.read(userProvider).valueOrNull?.role;
    return role != 'admin' ? '/forbidden' : null;
  },
  builder: (context, state) => const AdminPage(),
),
```

## 深度链接配置

### Android (`android/app/src/main/AndroidManifest.xml`)

```xml
<intent-filter>
  <action android:name="android.intent.action.VIEW" />
  <category android:name="android.intent.category.DEFAULT" />
  <category android:name="android.intent.category.BROWSABLE" />
  <data android:scheme="myapp" android:host="example.com" />
</intent-filter>
```

### iOS (`ios/Runner/Info.plist`)

```xml
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleURLSchemes</key>
    <array>
      <string>myapp</string>
    </array>
  </dict>
</array>
```

go_router 自动处理深度链接映射：`myapp://example.com/user/123` → `/user/123`。

## 常见错误

### 1. ShellRoute 内页面跳转用 push 而非 go

```dart
// ❌ 错误：go 会替换整个栈，丢失 Shell（底部导航消失）
context.go('/product/123');

// ✅ 正确：push 保留 Shell
context.push('/product/123');
```

### 2. redirect 中无限循环

```dart
// ❌ 错误：redirect 返回的路径又触发 redirect
redirect: (context, state) {
  if (!isLoggedIn) return '/login'; // /login 也触发 redirect → 死循环
}

// ✅ 正确：排除目标路径
redirect: (context, state) {
  if (!isLoggedIn && state.matchedLocation != '/login') return '/login';
  return null;
}
```

### 3. extra 传递对象导致 Web 端丢失

```dart
// ❌ 错误：extra 不会序列化到 URL，刷新页面丢失
context.go('/user/123', extra: userObject);

// ✅ 正确：关键数据用路径/查询参数，页面内重新获取
context.go('/user/123'); // 页面内通过 id 获取 user
```

## 与 Riverpod 集成

```dart
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    refreshListenable: GoRouterRefreshStream(
      ref.watch(authProvider.notifier).stream,
    ),
    redirect: (context, state) {
      final isLoggedIn = ref.read(authProvider).isAuthenticated;
      // ...守卫逻辑
    },
    routes: [...],
  );
});

// 辅助类：将 Stream 转为 ChangeNotifier
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }
  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
```
