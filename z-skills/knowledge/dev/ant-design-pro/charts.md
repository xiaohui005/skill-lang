# Ant Design Charts 图表组件指南

基于 @ant-design/plots 的数据可视化组件库，提供开箱即用的图表组件。

## 核心特性

- **开箱即用**：简单配置即可使用
- **类型丰富**：支持折线图、柱状图、饼图等多种图表
- **响应式**：自动适配容器大小
- **交互丰富**：支持缩放、筛选、提示等交互
- **主题定制**：支持自定义主题

## 安装

```bash
npm install @ant-design/plots
```

## 基础图表

### Line - 折线图

```tsx
import { Line } from '@ant-design/plots';

const LineChart: React.FC = () => {
  const data = [
    { date: '2024-01', value: 100 },
    { date: '2024-02', value: 120 },
    { date: '2024-03', value: 150 },
  ];

  const config = {
    data,
    xField: 'date',
    yField: 'value',
    smooth: true,
    point: {
      size: 5,
      shape: 'circle',
    },
  };

  return <Line {...config} />;
};
```

### Column - 柱状图

```tsx
import { Column } from '@ant-design/plots';

const ColumnChart: React.FC = () => {
  const data = [
    { category: 'A', value: 100 },
    { category: 'B', value: 120 },
    { category: 'C', value: 150 },
  ];

  const config = {
    data,
    xField: 'category',
    yField: 'value',
    label: {
      position: 'top',
      style: {
        fill: '#000',
      },
    },
  };

  return <Column {...config} />;
};
```

### Pie - 饼图

```tsx
import { Pie } from '@ant-design/plots';

const PieChart: React.FC = () => {
  const data = [
    { type: '类型A', value: 27 },
    { type: '类型B', value: 25 },
    { type: '类型C', value: 18 },
  ];

  const config = {
    data,
    angleField: 'value',
    colorField: 'type',
    label: {
      text: 'type',
      style: {
        fontWeight: 'bold',
      },
    },
    legend: {
      position: 'bottom',
    },
  };

  return <Pie {...config} />;
};
```

### Area - 面积图

```tsx
import { Area } from '@ant-design/plots';

const AreaChart: React.FC = () => {
  const data = [
    { date: '2024-01', value: 100 },
    { date: '2024-02', value: 120 },
    { date: '2024-03', value: 150 },
  ];

  const config = {
    data,
    xField: 'date',
    yField: 'value',
    smooth: true,
  };

  return <Area {...config} />;
};
```

## 常见配置

### 响应式配置

```tsx
const config = {
  data,
  xField: 'date',
  yField: 'value',
  autoFit: true, // 自动适配容器
  height: 400,
};
```

### 主题配置

```tsx
const config = {
  data,
  xField: 'date',
  yField: 'value',
  theme: 'dark', // 暗色主题
};
```

### 交互配置

```tsx
const config = {
  data,
  xField: 'date',
  yField: 'value',
  tooltip: {
    showTitle: true,
    title: '数据详情',
  },
  interactions: [
    { type: 'element-active' },
    { type: 'element-highlight' },
  ],
};
```

## 最佳实践

1. **使用 autoFit**：让图表自动适配容器大小
2. **合理使用 tooltip**：提供数据详情
3. **选择合适的图表类型**：根据数据特点选择
4. **注意性能**：大数据量时考虑数据采样
5. **响应式设计**：确保在不同屏幕尺寸下正常显示
