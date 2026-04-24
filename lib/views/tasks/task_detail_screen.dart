import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/task_controller.dart';
import '../../core/database/database_helper.dart';
import '../../core/utils/date_utils.dart' as du;
import '../../core/constants/app_colors.dart';
import '../../models/task_model.dart';
import '../../models/user_model.dart';
import '../../models/project_model.dart';
import '../widgets/status_badge.dart';
import '../widgets/user_avatar.dart';
import 'task_form_screen.dart';

class TaskDetailScreen extends ConsumerStatefulWidget {
  final TaskModel task;
  final String userId;

  const TaskDetailScreen({
    super.key,
    required this.task,
    required this.userId,
  });

  @override
  ConsumerState<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends ConsumerState<TaskDetailScreen> {
  late TaskModel _task;
  UserModel? _assignee;
  UserModel? _creator;
  ProjectModel? _project;

  @override
  void initState() {
    super.initState();
    _task = widget.task;
    _loadData();
  }

  Future<void> _loadData() async {
    final db = DatabaseHelper.instance;
    final assignee = _task.assigneeId != null
        ? await db.getUserById(_task.assigneeId!)
        : null;
    final creator = await db.getUserById(_task.creatorId);
    final project = await db.getProjectById(_task.projectId);
    if (mounted) {
      setState(() {
        _assignee = assignee;
        _creator = creator;
        _project = project;
      });
    }
  }

  void _editTask() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TaskFormScreen(
        projectId: _task.projectId,
        creatorId: widget.userId,
        task: _task,
      ),
    ).then((_) async {
      final updated = await DatabaseHelper.instance.getTaskById(_task.id);
      if (updated != null && mounted) {
        setState(() => _task = updated);
        _loadData();
      }
    });
  }

  Future<void> _deleteTask() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Supprimer la tâche'),
        content: const Text('Êtes-vous sûr de vouloir supprimer cette tâche ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ref
          .read(taskControllerProvider(_task.projectId).notifier)
          .deleteTask(_task.id);
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _changeStatus(TaskStatus status) async {
    await ref
        .read(taskControllerProvider(_task.projectId).notifier)
        .updateStatus(_task.id, status);
    final updated = await DatabaseHelper.instance.getTaskById(_task.id);
    if (updated != null && mounted) setState(() => _task = updated);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final isOwner = _project?.ownerId == widget.userId;
    final isCreator = _task.creatorId == widget.userId;
    final canManage = isOwner || isCreator;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 180,
            pinned: true,
            stretch: true,
            backgroundColor: AppColors.primary,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primary, AppColors.secondary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 80, 24, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        _task.title,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          StatusBadge(status: _task.status),
                          const SizedBox(width: 8),
                          PriorityBadge(priority: _task.priority),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              if (canManage) ...[
                IconButton(
                  icon: const Icon(Icons.edit_rounded, color: Colors.white),
                  onPressed: _editTask,
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: Colors.white),
                  onPressed: _deleteTask,
                ),
              ],
            ],
          ),
          SliverPadding(
            padding: const EdgeInsets.all(24),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (_task.description.isNotEmpty) ...[
                  _buildSectionTitle('Description', theme),
                  const SizedBox(height: 12),
                  Text(
                    _task.description,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: isDark ? Colors.white70 : Colors.black87,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
                _buildSectionTitle('Détails', theme),
                const SizedBox(height: 16),
                _buildDetailTile(
                  Icons.calendar_today_rounded,
                  'Date limite',
                  _task.dueDate != null
                      ? du.DateUtils.formatDueDate(_task.dueDate!)
                      : 'Aucune',
                  theme,
                  isWarning: _task.isOverdue,
                ),
                _buildDetailTile(
                  Icons.folder_outlined,
                  'Projet',
                  _project?.name ?? 'Chargement...',
                  theme,
                ),
                _buildDetailTile(
                  Icons.person_outline_rounded,
                  'Assigné à',
                  _assignee?.name ?? 'Non assigné',
                  theme,
                  trailing: _assignee != null ? UserAvatar(user: _assignee, size: 32) : null,
                ),
                _buildDetailTile(
                  Icons.create_outlined,
                  'Créé par',
                  _creator?.name ?? 'Chargement...',
                  theme,
                  trailing: _creator != null ? UserAvatar(user: _creator, size: 32) : null,
                ),
                const SizedBox(height: 32),
                _buildSectionTitle('Modifier le statut', theme),
                const SizedBox(height: 16),
                _buildStatusButtons(theme),
                const SizedBox(height: 100),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, ThemeData theme) {
    return Text(
      title,
      style: theme.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildDetailTile(IconData icon, String label, String value, ThemeData theme,
      {bool isWarning = false, Widget? trailing}) {
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.05),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: (isWarning ? Colors.red : AppColors.primary).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              size: 20,
              color: isWarning ? Colors.red : AppColors.primary,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.grey,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: isWarning ? Colors.red : null,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _buildStatusButtons(ThemeData theme) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: TaskStatus.values.map((status) {
        final isSelected = _task.status == status;
        return InkWell(
          onTap: () => _changeStatus(status),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSelected ? AppColors.primary : Colors.grey.withValues(alpha: 0.3),
              ),
            ),
            child: Text(
              status.name.toUpperCase(),
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.grey,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
