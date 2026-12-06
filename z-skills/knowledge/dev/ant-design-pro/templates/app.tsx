// src/app.tsx — 运行时配置模板
import type { RequestConfig, RunTimeLayoutConfig } from '@umijs/max';
import { message } from 'antd';

// 请求配置 — 适配后端 responsex.HttpResponse 格式
export const request: RequestConfig = {
  timeout: 10000,
  responseInterceptors: [
    (response) => {
      const body = response.data as {
        success?: boolean;
        message?: string;
        data?: unknown;
      };
      if (body?.success === false) {
        message.error(body?.message || '请求失败');
        return Promise.reject(body);
      }
      // 解包 responsex.HttpResponse，使 request<T> 直接返回 T
      if (body?.data !== undefined) {
        response.data = body.data;
      }
      return response;
    },
  ],
};

// 布局配置
export const layout: RunTimeLayoutConfig = () => ({
  logo: false,
  menu: { locale: false },
});
