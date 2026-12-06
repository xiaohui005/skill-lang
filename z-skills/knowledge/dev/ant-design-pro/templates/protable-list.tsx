// ProTable 标准列表页模板
// 使用前：替换所有 Xxx/xxx 为实际模块名
import { ProTable, ActionType, ProColumns } from '@ant-design/pro-components';
import { Button, message, Popconfirm } from 'antd';
import { PlusOutlined } from '@ant-design/icons';
import { useRef, useState } from 'react';
import { useAccess } from '@umijs/max';
// ⬇️ 从 OpenAPI 生成的 services 导入（替换为实际 Controller 名）
import { listXxx, deleteXxx } from '@/services/api/XxxController';
import type { API } from '@/services/api/typings';
import EditModal from './components/EditModal';

const XxxList: React.FC = () => {
  const actionRef = useRef<ActionType>();
  const access = useAccess();
  const [modalOpen, setModalOpen] = useState(false);
  const [editingRecord, setEditingRecord] = useState<API.XxxItem>();

  const columns: ProColumns<API.XxxItem>[] = [
    {
      title: 'ID',
      dataIndex: 'id',
      width: 80,
      search: false,
      fixed: 'left',
    },
    {
      title: '名称',
      dataIndex: 'name',
      ellipsis: true,
      copyable: true,
    },
    {
      title: '状态',
      dataIndex: 'status',
      valueEnum: {
        active: { text: '启用', status: 'Success' },
        inactive: { text: '禁用', status: 'Error' },
      },
    },
    {
      title: '创建时间',
      dataIndex: 'createdAt',
      valueType: 'dateTime',
      search: false,
      sorter: true,
      width: 180,
    },
    {
      title: '操作',
      valueType: 'option',
      width: 150,
      fixed: 'right',
      render: (_: unknown, record: API.XxxItem) => [
        access.canEditXxx && (
          <a
            key="edit"
            onClick={() => {
              setEditingRecord(record);
              setModalOpen(true);
            }}
          >
            编辑
          </a>
        ),
        access.canDeleteXxx && (
          <Popconfirm
            key="delete"
            title="确定删除？"
            description="删除后无法恢复"
            onConfirm={() => handleDelete(record.id)}
          >
            <a style={{ color: 'red' }}>删除</a>
          </Popconfirm>
        ),
      ].filter(Boolean),
    },
  ];

  const handleDelete = async (id: number) => {
    try {
      await deleteXxx({ id });
      message.success('删除成功');
      actionRef.current?.reload();
    } catch {
      message.error('删除失败');
    }
  };

  return (
    <>
      <ProTable<API.XxxItem>
        headerTitle="数据列表"
        actionRef={actionRef}
        rowKey="id"
        columns={columns}
        request={async (params: Record<string, unknown> & { current?: number; pageSize?: number }, sort: Record<string, 'ascend' | 'descend' | null>) => {
          const res = await listXxx({
            ...params,
            sortField: Object.keys(sort)[0],
            sortOrder: Object.values(sort)[0],
          });
          // ⚠️ 注意：app.tsx 拦截器已解包 HttpResponse，res 直接是 { list, total }
          // 如果项目没有拦截器，改为 res.data.list 和 res.data.total
          return {
            data: res.list,
            total: res.total,
            success: true,
          };
        }}
        toolBarRender={() => [
          access.canCreateXxx && (
            <Button
              key="create"
              type="primary"
              icon={<PlusOutlined />}
              onClick={() => {
                setEditingRecord(undefined);
                setModalOpen(true);
              }}
            >
              新建
            </Button>
          ),
        ].filter(Boolean)}
        pagination={{
          defaultPageSize: 20,
          showSizeChanger: true,
          showQuickJumper: true,
        }}
        search={{ labelWidth: 'auto' }}
      />
      <EditModal
        open={modalOpen}
        editingRecord={editingRecord}
        onCancel={() => {
          setModalOpen(false);
          setEditingRecord(undefined);
        }}
        onSuccess={() => {
          setModalOpen(false);
          setEditingRecord(undefined);
          actionRef.current?.reload();
        }}
      />
    </>
  );
};

export default XxxList;
