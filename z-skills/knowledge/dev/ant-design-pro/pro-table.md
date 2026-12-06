# ProTable 详细用法

## 基础配置

### 最小示例

```tsx
import { ProTable } from '@ant-design/pro-components';

const columns = [
  { title: '名称', dataIndex: 'name' },
  { title: '状态', dataIndex: 'status' },
];

<ProTable
  columns={columns}
  request={async (params) => {
    const data = await fetchList(params);
    return { data: data.list, total: data.total, success: true };
  }}
  rowKey="id"
/>
```

## 列配置详解

### 基础属性

```tsx
const columns: ProColumns<DataType>[] = [
  {
    title: '标题',
    dataIndex: 'name',
    key: 'name',           // 可选，默认等于 dataIndex
    width: 200,            // 列宽
    fixed: 'left',         // 固定列 left/right
    ellipsis: true,        // 超长省略
    copyable: true,        // 显示复制按钮
    tooltip: '提示信息',    // 表头提示
  },
];
```

### 值类型 (valueType)

```tsx
const columns = [
  // 文本（默认）
  { title: '名称', dataIndex: 'name', valueType: 'text' },

  // 金额
  { title: '金额', dataIndex: 'amount', valueType: 'money' },

  // 日期时间
  { title: '创建时间', dataIndex: 'createdAt', valueType: 'dateTime' },
  { title: '日期', dataIndex: 'date', valueType: 'date' },
  { title: '时间', dataIndex: 'time', valueType: 'time' },
  { title: '日期范围', dataIndex: 'dateRange', valueType: 'dateRange' },

  // 数字
  { title: '数量', dataIndex: 'count', valueType: 'digit' },
  { title: '百分比', dataIndex: 'rate', valueType: 'percent' },
  { title: '进度', dataIndex: 'progress', valueType: 'progress' },

  // 特殊
  { title: '头像', dataIndex: 'avatar', valueType: 'avatar' },
  { title: '代码', dataIndex: 'code', valueType: 'code' },
  { title: 'JSON', dataIndex: 'json', valueType: 'jsonCode' },
  { title: '图片', dataIndex: 'image', valueType: 'image' },

  // 操作列
  { title: '操作', valueType: 'option' },
];
```

### 值枚举 (valueEnum)

```tsx
{
  title: '状态',
  dataIndex: 'status',
  valueEnum: {
    draft: { text: '草稿', status: 'Default' },
    pending: { text: '待审核', status: 'Processing' },
    approved: { text: '已通过', status: 'Success' },
    rejected: { text: '已拒绝', status: 'Error' },
    disabled: { text: '已禁用', status: 'Default', disabled: true },
  },
}

// 动态枚举
{
  title: '分类',
  dataIndex: 'categoryId',
  request: async () => {
    const categories = await fetchCategories();
    return categories.map(c => ({ label: c.name, value: c.id }));
  },
}
```

### 搜索配置

```tsx
{
  title: '名称',
  dataIndex: 'name',
  search: true,                    // 显示在搜索表单
  // search: false,                // 不显示搜索
  // search: { transform: (value) => ({ keyword: value }) },  // 转换参数名
}

// 隐藏列但可搜索
{
  title: '关键词',
  key: 'keyword',
  hideInTable: true,
  hideInSearch: false,
}

// 搜索表单布局
<ProTable
  search={{
    labelWidth: 'auto',
    defaultCollapsed: true,   // 默认折叠
    collapseRender: false,    // 隐藏折叠按钮
    span: 6,                  // 每个搜索项占的栅格
  }}
/>
```

### 自定义渲染

```tsx
{
  title: '状态',
  dataIndex: 'status',
  render: (_, record) => (
    <Tag color={record.status === 'active' ? 'green' : 'red'}>
      {record.status === 'active' ? '启用' : '禁用'}
    </Tag>
  ),
}

// 带操作的渲染
{
  title: '操作',
  valueType: 'option',
  render: (_, record, __, action) => [
    <a key="edit" onClick={() => handleEdit(record)}>
      编辑
    </a>,
    <a key="view" onClick={() => handleView(record)}>
      查看
    </a>,
    <Popconfirm
      key="delete"
      title="确定删除？"
      onConfirm={() => handleDelete(record.id)}
    >
      <a style={{ color: 'red' }}>删除</a>
    </Popconfirm>,
  ],
}
```

## 高级功能

### 可编辑表格

```tsx
<ProTable
  editable={{
    type: 'multiple',  // single 或 multiple
    onSave: async (key, row) => {
      await updateItem(key, row);
      message.success('保存成功');
    },
    onDelete: async (key) => {
      await deleteItem(key);
      message.success('删除成功');
    },
  }}
  columns={[
    { title: '名称', dataIndex: 'name', editable: true },
    { title: '状态', dataIndex: 'status', editable: false },
    {
      title: '操作',
      valueType: 'option',
      render: (_, record, __, action) => [
        <a key="edit" onClick={() => action?.startEditable(record.id)}>
          编辑
        </a>,
      ],
    },
  ]}
/>
```

### 拖拽排序

```tsx
import { DndContext } from '@dnd-kit/core';
import { SortableContext, verticalListSortingStrategy } from '@dnd-kit/sortable';

<ProTable
  components={{
    body: {
      row: SortableRow,
    },
  }}
  dragSort={{
    dragSortKey: 'sort',
    onDragSortEnd: (newData) => {
      console.log('新排序', newData);
    },
  }}
/>
```

### 行选择

```tsx
const [selectedRowKeys, setSelectedRowKeys] = useState<React.Key[]>([]);

<ProTable
  rowSelection={{
    selectedRowKeys,
    onChange: setSelectedRowKeys,
    selections: [
      Table.SELECTION_ALL,
      Table.SELECTION_INVERT,
      Table.SELECTION_NONE,
    ],
  }}
  tableAlertRender={({ selectedRowKeys, onCleanSelected }) => (
    <Space>
      <span>已选 {selectedRowKeys.length} 项</span>
      <a onClick={onCleanSelected}>取消选择</a>
    </Space>
  )}
  tableAlertOptionRender={({ selectedRowKeys }) => (
    <Space>
      <Button onClick={() => handleBatchDelete(selectedRowKeys)}>
        批量删除
      </Button>
      <Button onClick={() => handleBatchExport(selectedRowKeys)}>
        批量导出
      </Button>
    </Space>
  )}
/>
```

### 工具栏

```tsx
<ProTable
  headerTitle="用户列表"
  toolBarRender={() => [
    <Button key="create" type="primary" icon={<PlusOutlined />}>
      新建
    </Button>,
    <Button key="export" icon={<ExportOutlined />}>
      导出
    </Button>,
    <Dropdown
      key="more"
      menu={{
        items: [
          { key: 'import', label: '导入' },
          { key: 'template', label: '下载模板' },
        ],
      }}
    >
      <Button>
        更多 <DownOutlined />
      </Button>
    </Dropdown>,
  ]}
  options={{
    density: true,      // 密度切换
    fullScreen: true,   // 全屏
    reload: true,       // 刷新
    setting: true,      // 列设置
    search: true,       // 表格搜索
  }}
/>
```

### 请求与刷新

```tsx
const actionRef = useRef<ActionType>();

<ProTable
  actionRef={actionRef}
  request={async (params, sort, filter) => {
    console.log('参数', params);
    console.log('排序', sort);    // { field: 'ascend' | 'descend' }
    console.log('筛选', filter);  // { status: ['active'] }

    const { data, total } = await fetchList({
      page: params.current,
      pageSize: params.pageSize,
      ...params,
      sortField: Object.keys(sort)[0],
      sortOrder: Object.values(sort)[0],
    });

    return {
      data,
      total,
      success: true,
    };
  }}
  pagination={{
    defaultPageSize: 10,
    showSizeChanger: true,
    showQuickJumper: true,
    showTotal: (total) => `共 ${total} 条`,
  }}
/>

// 手动刷新
actionRef.current?.reload();

// 重置并刷新
actionRef.current?.reloadAndRest();

// 清空选择
actionRef.current?.clearSelected();
```

## 常用场景

### 带 Tab 切换

```tsx
const [activeKey, setActiveKey] = useState('all');

<ProTable
  toolbar={{
    menu: {
      type: 'tab',
      activeKey,
      items: [
        { key: 'all', label: '全部' },
        { key: 'pending', label: '待处理' },
        { key: 'done', label: '已完成' },
      ],
      onChange: (key) => setActiveKey(key as string),
    },
  }}
  params={{ status: activeKey === 'all' ? undefined : activeKey }}
/>
```

### 展开行

```tsx
<ProTable
  expandable={{
    expandedRowRender: (record) => (
      <ProDescriptions column={2}>
        <ProDescriptions.Item label="详情">
          {record.description}
        </ProDescriptions.Item>
      </ProDescriptions>
    ),
    rowExpandable: (record) => record.hasDetails,
  }}
/>
```

### 树形数据

```tsx
<ProTable
  columns={columns}
  request={async () => {
    const data = await fetchTreeData();
    return { data, success: true };
  }}
  pagination={false}
  defaultExpandAllRows
  childrenColumnName="children"
/>
```
