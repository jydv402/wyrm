import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wyrm/features/tasks/tasks_state.dart';
import 'package:wyrm/features/tasks/widgets/task_row.dart';
import 'package:wyrm/theme/theme.dart';
import 'package:wyrm/widgets/dusk_glass_button.dart';
import 'package:wyrm/widgets/dusk_glass_panel.dart';

/// Remote "Tasks" tab: compose, complete and delete the desk's task list.
class RemoteTasksView extends ConsumerStatefulWidget {
  /// Creates a [RemoteTasksView].
  const RemoteTasksView({super.key});

  @override
  ConsumerState<RemoteTasksView> createState() => _RemoteTasksViewState();
}

class _RemoteTasksViewState extends ConsumerState<RemoteTasksView> {
  final TextEditingController _title = TextEditingController();
  bool _highPriority = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    ref
        .read(tasksProvider.notifier)
        .addTask(title, priority: _highPriority ? 'high' : 'normal');
    _title.clear();
    setState(() => _highPriority = false);
  }

  @override
  Widget build(BuildContext context) {
    final tasks = ref.watch(tasksProvider);
    final open = tasks.where((task) => !task.isCompleted).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: DuskGlassPanel(
            tone: AppColors.rust,
            borderRadius: 22.0,
            padding: const EdgeInsets.all(14.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10.0,
              children: [
                Text(
                  '$open open of ${tasks.length}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
                Row(
                  spacing: 8.0,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _title,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _submit(),
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: const InputDecoration(
                          isDense: true,
                          hintText: 'New task',
                          hintStyle: TextStyle(color: AppColors.textMuted),
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    DuskGlassButton(
                      onPressed: _submit,
                      isPrimary: true,
                      height: 40.0,
                      label: const Icon(Icons.add_rounded, size: 20),
                    ),
                  ],
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: DuskGlassButton(
                    onPressed: () =>
                        setState(() => _highPriority = !_highPriority),
                    height: 30.0,
                    isActive: _highPriority,
                    label: Text(
                      _highPriority ? 'High priority' : 'Normal priority',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: tasks.isEmpty
              ? const _EmptyHint(
                  icon: Icons.check_box_outlined,
                  message: 'No tasks yet. Add one and it shows up on the desk.',
                )
              : ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: tasks.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) => TaskRow(task: tasks[index]),
                ),
        ),
      ],
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 10.0,
          children: [
            Icon(icon, size: 34, color: AppColors.textMuted),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13.0,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
