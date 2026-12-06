// 路由配置标准模板
// config/routes.ts

export default [
  {
    path: '/login',
    layout: false,
    component: './Login',
  },
  {
    path: '/',
    redirect: '/dashboard',
  },
  {
    path: '/dashboard',
    name: '仪表板',
    icon: 'dashboard',
    component: './Dashboard',
  },
  {
    name: '用户管理',
    path: '/user',
    icon: 'user',
    access: 'canViewUser',
    routes: [
      {
        path: '/user/list',
        name: '用户列表',
        component: './User',
      },
      {
        path: '/user/detail/:id',
        name: '用户详情',
        component: './User/Detail',
        hideInMenu: true,
      },
    ],
  },
];
