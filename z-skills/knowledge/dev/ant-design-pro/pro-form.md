# ProForm 详细用法

## 表单类型

### 基础表单

```tsx
import { ProForm, ProFormText, ProFormSelect } from '@ant-design/pro-components';

<ProForm
  onFinish={async (values) => {
    console.log(values);
    await saveData(values);
    message.success('保存成功');
    return true;
  }}
>
  <ProFormText name="name" label="名称" rules={[{ required: true }]} />
  <ProFormSelect name="type" label="类型" options={[...]} />
</ProForm>
```

### 弹窗表单 (ModalForm)

```tsx
<ModalForm
  title="新建用户"
  trigger={<Button type="primary">新建</Button>}
  modalProps={{
    destroyOnClose: true,
    maskClosable: false,
  }}
  onFinish={async (values) => {
    await createUser(values);
    message.success('创建成功');
    return true;  // 返回 true 关闭弹窗
  }}
>
  <ProFormText name="name" label="名称" />
</ModalForm>

// 受控模式
const [open, setOpen] = useState(false);

<ModalForm
  open={open}
  onOpenChange={setOpen}
  onFinish={...}
>
  ...
</ModalForm>
```

### 抽屉表单 (DrawerForm)

```tsx
<DrawerForm
  title="编辑"
  width={600}
  trigger={<Button>编辑</Button>}
  drawerProps={{
    destroyOnClose: true,
  }}
  onFinish={async (values) => {
    await updateData(values);
    return true;
  }}
>
  <ProFormText name="name" label="名称" />
</DrawerForm>
```

### 分步表单 (StepsForm)

```tsx
<StepsForm
  onFinish={async (values) => {
    console.log(values);
    await submit(values);
    return true;
  }}
>
  <StepsForm.StepForm name="base" title="基础信息">
    <ProFormText name="name" label="名称" />
  </StepsForm.StepForm>

  <StepsForm.StepForm name="config" title="配置信息">
    <ProFormSelect name="type" label="类型" options={[...]} />
  </StepsForm.StepForm>

  <StepsForm.StepForm name="confirm" title="确认">
    <ProFormCheckbox name="agree" label="同意条款" />
  </StepsForm.StepForm>
</StepsForm>
```

## 表单项组件

### 文本输入

```tsx
// 普通文本
<ProFormText
  name="name"
  label="名称"
  placeholder="请输入"
  rules={[{ required: true, message: '请输入名称' }]}
  fieldProps={{
    maxLength: 50,
    showCount: true,
  }}
/>

// 密码
<ProFormText.Password name="password" label="密码" />

// 多行文本
<ProFormTextArea
  name="description"
  label="描述"
  fieldProps={{ rows: 4, maxLength: 500, showCount: true }}
/>
```

### 选择器

```tsx
// 下拉选择
<ProFormSelect
  name="status"
  label="状态"
  options={[
    { label: '启用', value: 'active' },
    { label: '禁用', value: 'inactive' },
  ]}
  // 或远程数据
  request={async () => {
    const data = await fetchOptions();
    return data.map(d => ({ label: d.name, value: d.id }));
  }}
/>

// 多选
<ProFormSelect
  name="tags"
  label="标签"
  mode="multiple"
  options={[...]}
/>

// 单选
<ProFormRadio.Group
  name="gender"
  label="性别"
  options={[
    { label: '男', value: 'male' },
    { label: '女', value: 'female' },
  ]}
/>

// 多选框
<ProFormCheckbox.Group
  name="hobbies"
  label="爱好"
  options={['读书', '运动', '音乐']}
/>

// 开关
<ProFormSwitch name="enabled" label="是否启用" />
```

### 日期时间

```tsx
// 日期
<ProFormDatePicker name="date" label="日期" />

// 日期时间
<ProFormDateTimePicker name="datetime" label="日期时间" />

// 日期范围
<ProFormDateRangePicker name="dateRange" label="日期范围" />

// 时间
<ProFormTimePicker name="time" label="时间" />
```

### 数字输入

```tsx
// 数字
<ProFormDigit
  name="count"
  label="数量"
  min={0}
  max={100}
  fieldProps={{ precision: 0 }}
/>

// 金额
<ProFormMoney
  name="price"
  label="价格"
  locale="zh-CN"
  min={0}
/>

// 滑块
<ProFormSlider
  name="rate"
  label="比例"
  min={0}
  max={100}
  marks={{ 0: '0%', 50: '50%', 100: '100%' }}
/>

// 评分
<ProFormRate name="score" label="评分" />
```

### 上传

```tsx
// 上传按钮
<ProFormUploadButton
  name="file"
  label="附件"
  max={1}
  action="/api/upload"
  fieldProps={{
    headers: { Authorization: `Bearer ${token}` },
  }}
/>

// 拖拽上传
<ProFormUploadDragger
  name="files"
  label="文件"
  max={5}
  action="/api/upload"
  description="支持 jpg, png, pdf 格式"
/>
```

### 级联选择

```tsx
<ProFormCascader
  name="region"
  label="地区"
  fieldProps={{
    options: [
      {
        value: 'beijing',
        label: '北京',
        children: [
          { value: 'haidian', label: '海淀区' },
          { value: 'chaoyang', label: '朝阳区' },
        ],
      },
    ],
  }}
/>

// 远程数据
<ProFormTreeSelect
  name="category"
  label="分类"
  request={async () => {
    return await fetchCategoryTree();
  }}
/>
```

## 表单布局

### 栅格布局

```tsx
<ProForm
  layout="horizontal"
  grid={true}
  rowProps={{ gutter: 16 }}
>
  <ProFormText colProps={{ span: 12 }} name="firstName" label="姓" />
  <ProFormText colProps={{ span: 12 }} name="lastName" label="名" />
  <ProFormText colProps={{ span: 24 }} name="email" label="邮箱" />
</ProForm>
```

### 分组

```tsx
<ProForm>
  <ProForm.Group title="基础信息">
    <ProFormText name="name" label="名称" />
    <ProFormText name="code" label="编码" />
  </ProForm.Group>

  <ProForm.Group title="详细信息" collapsible>
    <ProFormTextArea name="description" label="描述" />
  </ProForm.Group>
</ProForm>
```

### 自定义提交按钮

```tsx
<ProForm
  submitter={{
    searchConfig: {
      submitText: '提交',
      resetText: '重置',
    },
    render: (props, doms) => {
      return [
        ...doms,
        <Button key="draft" onClick={() => handleSaveDraft()}>
          保存草稿
        </Button>,
      ];
    },
  }}
>
```

## 表单联动

### 依赖联动

```tsx
<ProFormSelect
  name="province"
  label="省份"
  options={provinces}
/>

<ProFormDependency name={['province']}>
  {({ province }) => {
    return (
      <ProFormSelect
        name="city"
        label="城市"
        options={getCitiesByProvince(province)}
        params={{ province }}
        request={async ({ province }) => {
          if (!province) return [];
          return await fetchCities(province);
        }}
      />
    );
  }}
</ProFormDependency>
```

### 监听变化

```tsx
const formRef = useRef<ProFormInstance>();

<ProForm formRef={formRef}>
  <ProFormSelect
    name="type"
    label="类型"
    fieldProps={{
      onChange: (value) => {
        // 类型变化时清空其他字段
        formRef.current?.setFieldsValue({
          subType: undefined,
          config: undefined,
        });
      },
    }}
  />
</ProForm>
```

### 显示隐藏

```tsx
<ProFormSwitch name="advanced" label="高级模式" />

<ProFormDependency name={['advanced']}>
  {({ advanced }) =>
    advanced ? (
      <>
        <ProFormText name="config1" label="配置1" />
        <ProFormText name="config2" label="配置2" />
      </>
    ) : null
  }
</ProFormDependency>
```

## 表单验证

### 内置规则

```tsx
<ProFormText
  name="email"
  label="邮箱"
  rules={[
    { required: true, message: '请输入邮箱' },
    { type: 'email', message: '邮箱格式不正确' },
  ]}
/>

<ProFormText
  name="url"
  label="网址"
  rules={[
    { type: 'url', message: '请输入有效的网址' },
  ]}
/>

<ProFormText
  name="phone"
  label="手机号"
  rules={[
    { pattern: /^1[3-9]\d{9}$/, message: '请输入有效的手机号' },
  ]}
/>
```

### 自定义验证

```tsx
<ProFormText
  name="code"
  label="编码"
  rules={[
    {
      validator: async (_, value) => {
        if (!value) return;
        const exists = await checkCodeExists(value);
        if (exists) {
          throw new Error('编码已存在');
        }
      },
    },
  ]}
/>
```

### 表单级验证

```tsx
<ProForm
  onFinish={async (values) => {
    // 表单级联合验证
    if (values.endDate <= values.startDate) {
      message.error('结束日期必须大于开始日期');
      return false;
    }
    await submit(values);
    return true;
  }}
>
```

## 常用场景

### 编辑表单

```tsx
interface Props {
  id?: number;
  onSuccess: () => void;
}

const EditForm: React.FC<Props> = ({ id, onSuccess }) => {
  const isEdit = !!id;

  return (
    <ModalForm
      title={isEdit ? '编辑' : '新建'}
      request={async () => {
        if (!isEdit) return {};
        return await getDetail(id);
      }}
      onFinish={async (values) => {
        if (isEdit) {
          await update(id, values);
        } else {
          await create(values);
        }
        onSuccess();
        return true;
      }}
    >
      <ProFormText name="name" label="名称" />
    </ModalForm>
  );
};
```

### 表单回显

```tsx
const formRef = useRef<ProFormInstance>();

useEffect(() => {
  if (data) {
    formRef.current?.setFieldsValue(data);
  }
}, [data]);

<ProForm formRef={formRef}>
  ...
</ProForm>
```

---

## 陷阱：forceRender + initialValues 联用导致编辑取 undefined

**症状**：DrawerForm / ModalForm 编辑时 initialValues 永远是 undefined，点击编辑改变 record 后 Form 不重渲染。

**错误用法**：

```tsx
❌ // 父组件首次渲染时立即 mount Drawer 内容，此时 editRecord 还是 undefined
<DrawerForm
  open={open}
  onOpenChange={setOpen}
  forceRender                  // ← 罪魁祸首
  initialValues={editRecord}   // ← 取首次 mount 时的 undefined 分支
>
  ...
</DrawerForm>
```

**根因**：`forceRender` 让 Drawer 内容在 `open=false` 时也立即 mount。Form 在 mount 那一刻把 `initialValues` 当作固定值锁定，不会监听后续 `editRecord` 的变化。后续点击编辑改变 `editRecord` 不会触发 Form 重渲染。

**正确用法 1**（推荐）：用 `destroyOnClose` 让每次打开都重 mount

```tsx
✅
<DrawerForm
  open={open}
  onOpenChange={setOpen}
  drawerProps={{ destroyOnClose: true }}    // 关闭时销毁，下次打开重新 mount
  initialValues={editRecord}                // 每次 mount 都拿最新值
>
  ...
</DrawerForm>
```

**正确用法 2**（高级场景）：受控 + 手动 `setFieldsValue`

```tsx
✅ // 不预先 mount，但需要在 record 变化时手动同步
const formRef = useRef<ProFormInstance>();

useEffect(() => {
  if (editRecord && open) {
    formRef.current?.setFieldsValue(editRecord);
  }
}, [editRecord, open]);

<DrawerForm formRef={formRef} open={open} onOpenChange={setOpen}>
  ...
</DrawerForm>
```

