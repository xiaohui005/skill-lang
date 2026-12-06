// 权限控制标准模板

// src/access.ts - 权限定义
export default function access(initialState: { currentUser?: API.CurrentUser }) {
  const { currentUser } = initialState || {};
  const permissions = currentUser?.permissions || [];

  return {
    // 基础权限检查
    canAdmin: currentUser?.role === 'admin',
    canCreate: permissions.includes('create'),
    canEdit: permissions.includes('edit'),
    canDelete: permissions.includes('delete'),

    // 模块权限检查
    canViewUser: permissions.includes('view.user'),
    canEditUser: permissions.includes('edit.user'),
  };
}

// 组件中使用权限
import { Access, useAccess } from '@umijs/max';

const Component: React.FC = () => {
  const access = useAccess();

  return (
    <div>
      {/* 方式1: 使用 Access 组件 */}
      <Access accessible={access.canEdit}>
        <Button type="primary">编辑</Button>
      </Access>

      {/* 方式2: 直接判断 */}
      {access.canDelete && (
        <Button danger>删除</Button>
      )}
    </div>
  );
};
