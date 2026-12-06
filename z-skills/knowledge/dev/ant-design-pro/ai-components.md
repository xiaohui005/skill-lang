# Ant Design X AI 组件指南

基于 @ant-design/x 的 AI 对话场景组件库，专为 AI 交互界面设计。

## 核心特性

- **AI 对话场景**：专为 AI 聊天界面设计
- **开箱即用**：简单配置即可使用
- **高度可定制**：支持自定义样式和行为
- **流式响应**：支持 AI 流式输出
- **模型集成**：支持 OpenAI、Qwen 等模型

## 安装

```bash
npm install @ant-design/x
```

## 核心组件

### Bubble - 对话气泡

```tsx
import { Bubble } from '@ant-design/x';

const ChatBubble: React.FC = () => {
  return (
    <Bubble
      content="这是一条消息"
      placement="start" // 'start' | 'end'
    />
  );
};
```

### Bubble.List - 对话列表

```tsx
import { Bubble } from '@ant-design/x';

const ChatList: React.FC = () => {
  const messages = [
    {
      key: '1',
      content: '你好',
      placement: 'end',
    },
    {
      key: '2',
      content: '你好，有什么可以帮助你的？',
      placement: 'start',
    },
  ];

  return <Bubble.List items={messages} />;
};
```

### Sender - 输入框

```tsx
import { Sender } from '@ant-design/x';
import { useState } from 'react';

const ChatSender: React.FC = () => {
  const [value, setValue] = useState('');

  return (
    <Sender
      value={value}
      onChange={setValue}
      onSubmit={(val) => {
        console.log('发送消息:', val);
        setValue('');
      }}
      placeholder="请输入消息"
    />
  );
};
```

### Conversations - 对话列表

```tsx
import { Conversations } from '@ant-design/x';

const ConversationList: React.FC = () => {
  const items = [
    {
      key: '1',
      label: '对话 1',
      icon: <MessageOutlined />,
    },
    {
      key: '2',
      label: '对话 2',
      icon: <MessageOutlined />,
    },
  ];

  return (
    <Conversations
      items={items}
      defaultActiveKey="1"
      onActiveChange={(key) => console.log('切换对话:', key)}
    />
  );
};
```

## 完整示例

### 基础聊天界面

```tsx
import { Bubble, Sender } from '@ant-design/x';
import { useState } from 'react';
import { Flex } from 'antd';

const ChatPanel: React.FC = () => {
  const [messages, setMessages] = useState([
    { key: '1', content: '你好', placement: 'end' as const },
    { key: '2', content: '你好，有什么可以帮助你的？', placement: 'start' as const },
  ]);
  const [input, setInput] = useState('');

  const handleSubmit = (value: string) => {
    const newMessage = {
      key: Date.now().toString(),
      content: value,
      placement: 'end' as const,
    };
    setMessages([...messages, newMessage]);
    setInput('');
  };

  return (
    <Flex vertical style={{ height: '600px' }}>
      <Bubble.List style={{ flex: 1 }} items={messages} />
      <Sender value={input} onChange={setInput} onSubmit={handleSubmit} />
    </Flex>
  );
};
```

## 最佳实践

1. **使用 Flex 布局**：确保聊天界面正确布局
2. **处理滚动**：消息列表应该可滚动
3. **流式响应**：支持 AI 流式输出
4. **错误处理**：处理网络错误和超时
5. **用户体验**：添加加载状态和错误提示
