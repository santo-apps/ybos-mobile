import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/task_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/projects_provider.dart';
import '../../widgets/common_widgets.dart';

class TaskDetailSheet extends StatefulWidget {
  const TaskDetailSheet({super.key, required this.task});

  final TaskModel task;

  @override
  State<TaskDetailSheet> createState() => _TaskDetailSheetState();
}

class _TaskDetailSheetState extends State<TaskDetailSheet> {
  late String _status;
  late double _progress;
  late TextEditingController _loggedHoursCtrl;
  final TextEditingController _commentCtrl = TextEditingController();

  static const List<String> _statuses = [
    'todo',
    'in_progress',
    'in_review',
    'blocked',
    'done',
  ];

  @override
  void initState() {
    super.initState();
    _status = _statuses.contains(widget.task.status)
        ? widget.task.status
        : 'todo';
    _progress = widget.task.progress.clamp(0, 100);
    _loggedHoursCtrl =
        TextEditingController(text: widget.task.loggedHours.toString());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProjectsProvider>().fetchTaskComments(widget.task.id);
    });
  }

  @override
  void dispose() {
    _loggedHoursCtrl.dispose();
    _commentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final projects = context.watch<ProjectsProvider>();
    final user = auth.user;
    final comments = projects.commentsForTask(widget.task.id);

    final isAssignedToSelf = user != null &&
        widget.task.isAssignedTo(
          userId: user.id,
          userName: user.name,
          userEmail: user.email,
          employeeId: user.employeeId,
        );

    final canEditProgress = auth.canManageProjects || isAssignedToSelf;

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.task.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              if (widget.task.description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  widget.task.description,
                  style: const TextStyle(color: Color(0xFF475569)),
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  StatusBadge(label: widget.task.status),
                  StatusBadge(label: widget.task.priority),
                  if (widget.task.assigneeName.isNotEmpty)
                    Chip(
                      label: Text('Assignee: ${widget.task.assigneeName}'),
                      visualDensity: VisualDensity.compact,
                    ),
                  if (widget.task.dueDate.isNotEmpty)
                    Chip(
                      label: Text('Due: ${widget.task.dueDate}'),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (canEditProgress) ...[
                const Text(
                  'Update Task Progress',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                if (auth.isRegularEmployee)
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Text(
                      'Scoped update: status, progress, and logged hours on your assigned task.',
                      style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                    ),
                  ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: _statuses
                      .map((s) => DropdownMenuItem(
                            value: s,
                            child: Text(s.replaceAll('_', ' ')),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _status = v);
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text('Progress: ${_progress.round()}%'),
                    Expanded(
                      child: Slider(
                        value: _progress,
                        min: 0,
                        max: 100,
                        divisions: 20,
                        onChanged: (v) => setState(() => _progress = v),
                      ),
                    ),
                  ],
                ),
                TextField(
                  controller: _loggedHoursCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Logged Hours'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    FilledButton(
                      onPressed: projects.isLoading
                          ? null
                          : () async {
                              final hours =
                                  double.tryParse(_loggedHoursCtrl.text.trim()) ??
                                      widget.task.loggedHours;
                              final ok = await projects.updateTask(
                                widget.task,
                                {
                                  'status': _status,
                                  'progress': _progress.round(),
                                  'loggedHours': hours,
                                  'subtasks': widget.task.subtasks,
                                  'checklists': widget.task.checklists,
                                },
                              );
                              if (ok && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Task updated.'),
                                  ),
                                );
                              }
                            },
                      child: const Text('Save Changes'),
                    ),
                    if (auth.canManageProjects) ...[
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final ok = await projects.deleteTask(widget.task.id);
                          if (ok && context.mounted) {
                            Navigator.of(context).pop();
                          }
                        },
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Delete'),
                      ),
                    ],
                  ],
                ),
              ] else
                const Card(
                  color: Color(0xFFF8FAFC),
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'Read-only task: you can view details and post comments on mapped project tasks.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 10),
              Text(
                'Comments (${comments.length})',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Write a comment...',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () async {
                      final text = _commentCtrl.text.trim();
                      if (text.isEmpty) return;
                      final ok =
                          await projects.postTaskComment(widget.task.id, text);
                      if (ok) _commentCtrl.clear();
                    },
                    child: const Text('Post'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (comments.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'No comments on this task yet.',
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                  ),
                )
              else
                ...comments.map(
                  (c) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(
                        c.authorName.isNotEmpty ? c.authorName : 'Comment',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(c.content),
                          if (c.createdAt.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                c.createdAt,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
