// ModalForm 标准表单弹窗模板
import {
  ModalForm,
  ProFormText,
  ProFormSelect,
  ProFormTextArea,
  ProFormDatePicker,
} from '@ant-design/pro-components';
import { message } from 'antd';
// ⬇️ 从 OpenAPI 生成的 services 导入（替换为实际 Controller 名）
import { createXxx, updateXxx } from '@/services/api/XxxController';

interface Props {
  open: boolean;
  onCancel: () => void;
  onSuccess: () => void;
  editingRecord?: DataType;
}

const CreateModal: React.FC<Props> = ({
  open,
  onCancel,
  onSuccess,
  editingRecord,
}) => {
  const isEdit = !!editingRecord?.id;

  return (
    <ModalForm
      title={isEdit ? '编辑' : '新建'}
      open={open}
      modalProps={{
        onCancel,
        destroyOnClose: true,
      }}
      width={600}
      initialValues={editingRecord}
      onFinish={async (values) => {
        try {
          if (isEdit) {
            await updateXxx({ id: editingRecord.id, ...values });
            message.success('更新成功');
          } else {
            await createXxx(values);
            message.success('创建成功');
          }
          onSuccess();
          return true;
        } catch (error) {
          message.error(isEdit ? '更新失败' : '创建失败');
          return false;
        }
      }}
    >
      <ProFormText
        name="name"
        label="名称"
        placeholder="请输入名称"
        rules={[
          { required: true, message: '请输入名称' },
          { max: 50, message: '名称最多50个字符' },
        ]}
      />
      <ProFormSelect
        name="status"
        label="状态"
        options={[
          { label: '启用', value: 'active' },
          { label: '禁用', value: 'inactive' },
        ]}
        rules={[{ required: true, message: '请选择状态' }]}
      />
      <ProFormTextArea
        name="description"
        label="描述"
        placeholder="请输入描述"
        fieldProps={{
          maxLength: 200,
          showCount: true,
        }}
      />
    </ModalForm>
  );
};

export default CreateModal;
