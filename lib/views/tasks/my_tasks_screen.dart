import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/task_controller.dart';
import '../../models/task_model.dart';
import '../../l10n/app_localizations.dart';
import '../../core/constants/app_colors.dart';
import '../widgets/task_card.dart';
import 'task_detail_screen.dart';

class MyTasksScreen extends ConsumerStatefulWidget {
  final String userId;
  const MyTasksScreen({super.key, required this.userId});

  @override
  ConsumerState<MyTasksScreen> createState() => _MyTasksScreenState();
}

class _MyTasksScreenState extends ConsumerState<MyTasksScreen> {
  TaskStatus? _filter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(assignedTasksProvider(widget.userId).notifier).load();
    });
  }

  void _deleteTask(TaskModel task) async {
    final l10n = AppLocalizations.of(context)!;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(l10n.deleteTask),
        content: Text(l10n.deleteTaskConfirm),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ref
          .read(taskControllerProvider(task.projectId).notifier)
          .deleteTask(task.id);
      ref.read(assignedTasksProvider(widget.userId).notifier).load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final tasksState = ref.watch(assignedTasksProvider(widget.userId));

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 60, 24, 30),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.secondary, AppColors.primary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(40),
                bottomRight: Radius.circular(40),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      l10n.myTasks,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    _buildFilterButton(l10n),
                  ],
                ),
                const SizedBox(height: 20),
                tasksState.when(
                  data: (tasks) => Row(
                    children: [
                      _buildHeaderStat(l10n.total, tasks.length.toString()),
                      const SizedBox(width: 12),
                      _buildHeaderStat(
                        l10n.status_done,
                        tasks.where((t) => t.status == TaskStatus.done).length.toString(),
                      ),
                      const SizedBox(width: 12),
                      _buildHeaderStat(
                        l10n.overdue,
                        tasks.where((t) => t.isOverdue).length.toString(),
                        isWarning: true,
                      ),
                    ],
                  ),
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
        tasksState.when(
          loading: () => const SliverFillRemaining(
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => SliverFillRemaining(
            child: Center(child: Text('${l10n.error}: $e')),
          ),
          data: (tasks) {
            final filtered = _filter == null
                ? tasks
                : tasks.where((t) => t.status == _filter).toList();

            if (filtered.isEmpty) {
              return SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.assignment_outlined,
                          size: 64, color: theme.colorScheme.onSurface.withValues(alpha: 0.1)),
                      const SizedBox(height: 16),
                      Text(
                        tasks.isEmpty ? l10n.noTasks : l10n.filter,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) {
                    final task = filtered[i];
                    final isCreator = task.creatorId == widget.userId;

                    return TaskCard(
                      task: task,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TaskDetailScreen(
                            task: task,
                            userId: widget.userId,
                          ),
                        ),
                      ).then((_) {
                        ref.read(assignedTasksProvider(widget.userId).notifier).load();
                      }),
                      onDelete: isCreator ? () => _deleteTask(task) : null,
                      onStatusChange: (status) async {
                        await ref
                            .read(taskControllerProvider(task.projectId).notifier)
                            .updateStatus(task.id, status);
                        ref.read(assignedTasksProvider(widget.userId).notifier).load();
                      },
                    );
                  },
                  childCount: filtered.length,
                ),
              ),
            );
          },
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 120)),
      ],
    );
  }

  Widget _buildFilterButton(dynamic l10n) {
    return PopupMenuButton<TaskStatus?>(
      icon: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.filter_list_rounded, color: Colors.white),
      ),
      initialValue: _filter,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      itemBuilder: (_) => [
        PopupMenuItem(value: null, child: Text(l10n.all)),
        PopupMenuItem(value: TaskStatus.todo, child: Text(l10n.status_todo)),
        PopupMenuItem(value: TaskStatus.inProgress, child: Text(l10n.status_inProgress)),
        PopupMenuItem(value: TaskStatus.done, child: Text(l10n.status_done)),
      ],
      onSelected: (v) => setState(() => _filter = v),
    );
  }

  Widget _buildHeaderStat(String label, String value, {bool isWarning = false}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
          border: isWarning ? Border.all(color: Colors.white.withValues(alpha: 0.3)) : null,
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
