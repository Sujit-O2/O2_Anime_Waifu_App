import 'package:flutter/material.dart';

class ProductivityHubWidget extends StatefulWidget {
  const ProductivityHubWidget({super.key});

  @override
  State<ProductivityHubWidget> createState() => _ProductivityHubWidgetState();
}

class _ProductivityHubWidgetState extends State<ProductivityHubWidget> {
  final _taskController = TextEditingController();
  final List<String> _tasks = [];

  void _addTask(String task) {
    if (task.isNotEmpty) {
      setState(() {
        _tasks.add(task);
        _taskController.clear();
      });
    }
  }

  void _completeTask(int index) {
    setState(() {
      _tasks.removeAt(index);
    });
  }

  @override
  void dispose() {
    _taskController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [Colors.blue.withAlpha(50), Colors.teal.withAlpha(30)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Quick Hub', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _taskController,
                  decoration: const InputDecoration(hintText: 'Add task...', isDense: true),
                  onSubmitted: _addTask,
                ),
              ),
              IconButton(icon: const Icon(Icons.add), onPressed: () => _addTask(_taskController.text)),
            ],
          ),
          const SizedBox(height: 4),
          Expanded(
            child: _tasks.isEmpty
                ? const Center(child: Text('No tasks', style: TextStyle(color: Colors.grey)))
                : ListView.builder(
                    itemCount: _tasks.length,
                    itemBuilder: (_, i) => Dismissible(
                      key: Key(_tasks[i]),
                      onDismissed: (_) => _completeTask(i),
                      background: Container(color: Colors.red),
                      child: ListTile(title: Text(_tasks[i])),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}