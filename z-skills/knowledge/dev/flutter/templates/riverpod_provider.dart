// Riverpod Provider 模板
import 'package:flutter_riverpod/flutter_riverpod.dart';

// 1. 简单状态 Provider
final counterProvider = StateProvider<int>((ref) => 0);

// 2. 异步数据 Provider
final userProvider = FutureProvider<User>((ref) async {
  final response = await fetchUser();
  return response;
});

// 3. StateNotifier Provider（复杂状态管理）
class TodoList extends StateNotifier<List<Todo>> {
  TodoList() : super([]);

  void addTodo(Todo todo) {
    state = [...state, todo];
  }

  void removeTodo(String id) {
    state = state.where((todo) => todo.id != id).toList();
  }

  void toggleTodo(String id) {
    state = [
      for (final todo in state)
        if (todo.id == id)
          todo.copyWith(completed: !todo.completed)
        else
          todo,
    ];
  }
}

final todoListProvider = StateNotifierProvider<TodoList, List<Todo>>((ref) {
  return TodoList();
});

// 4. 计算 Provider（依赖其他 Provider）
final completedTodosProvider = Provider<List<Todo>>((ref) {
  final todos = ref.watch(todoListProvider);
  return todos.where((todo) => todo.completed).toList();
});

// 5. 使用示例
class TodoListPage extends ConsumerWidget {
  const TodoListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todos = ref.watch(todoListProvider);
    final completedTodos = ref.watch(completedTodosProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Todos (${completedTodos.length}/${todos.length})'),
      ),
      body: ListView.builder(
        itemCount: todos.length,
        itemBuilder: (context, index) {
          final todo = todos[index];
          return CheckboxListTile(
            title: Text(todo.title),
            value: todo.completed,
            onChanged: (_) {
              ref.read(todoListProvider.notifier).toggleTodo(todo.id);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          ref.read(todoListProvider.notifier).addTodo(
                Todo(
                  id: DateTime.now().toString(),
                  title: 'New Todo',
                  completed: false,
                ),
              );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

// 数据模型
class Todo {
  final String id;
  final String title;
  final bool completed;

  Todo({
    required this.id,
    required this.title,
    required this.completed,
  });

  Todo copyWith({
    String? id,
    String? title,
    bool? completed,
  }) {
    return Todo(
      id: id ?? this.id,
      title: title ?? this.title,
      completed: completed ?? this.completed,
    );
  }
}

class User {
  final String id;
  final String name;

  User({required this.id, required this.name});
}

Future<User> fetchUser() async {
  // 模拟 API 调用
  await Future.delayed(const Duration(seconds: 1));
  return User(id: '1', name: 'John Doe');
}
