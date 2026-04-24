import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../l10n/app_localizations.dart';
import '../../controllers/task_controller.dart';
import '../../core/database/database_helper.dart';
import '../../controllers/project_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../models/project_model.dart';
import '../../models/task_model.dart';
import '../../models/user_model.dart';
import '../tasks/task_form_screen.dart';
import '../tasks/task_detail_screen.dart';
import '../widgets/task_card.dart';
import '../widgets/user_avatar.dart';
import 'project_form_screen.dart';

class ProjectDetailScreen extends ConsumerStatefulWidget {
  final ProjectModel project;
  final String userId;

  const ProjectDetailScreen({
    super.key,
    required this.project,
    required this.userId,
  });

  @override
  ConsumerState<ProjectDetailScreen> createState() =>
      _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends ConsumerState<ProjectDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  TaskStatus? _filterStatus;
  final Map<String, UserModel?> _userCache = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<UserModel?> _getUser(String? id) async {
    if (id == null) return null;
    if (_userCache.containsKey(id)) return _userCache[id];
    final user = await DatabaseHelper.instance.getUserById(id);
    _userCache[id] = user;
    return user;
  }

  void _openTaskForm({TaskModel? task}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TaskFormScreen(
        projectId: widget.project.id,
        creatorId: widget.userId,
        task: task,
      ),
    );
  }

  void _deleteTask(String id) async {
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
          .read(taskControllerProvider(widget.project.id).notifier)
          .deleteTask(id);
    }
  }

  List<TaskModel> _filtered(List<TaskModel> tasks, TaskStatus? status) {
    if (status == null) return tasks;
    return tasks.where((t) => t.status == status).toList();
  }

  void _openProjectForm() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ProjectFormScreen(
        userId: widget.userId,
        project: widget.project,
      ),
    );
  }

  void _deleteProject(String id) async {
    final l10n = AppLocalizations.of(context)!;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(l10n.deleteProject),
        content: Text(l10n.deleteProjectConfirm),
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
          .read(projectControllerProvider(widget.userId).notifier)
          .deleteProject(id);
      if (mounted) Navigator.pop(context);
    }
  }

  void _showAddMemberDialog(ProjectModel project) async {
    final allUsers = await DatabaseHelper.instance.getAllUsers();
    final potentialMembers =
        allUsers.where((u) => !project.memberIds.contains(u.id)).toList();

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Ajouter un membre"),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: potentialMembers.length,
            itemBuilder: (ctx, i) {
              final user = potentialMembers[i];
              return ListTile(
                leading: UserAvatar(user: user, size: 32),
                title: Text(user.name),
                onTap: () async {
                  await ref
                      .read(projectControllerProvider(widget.userId).notifier)
                      .addMember(project.id, user.id);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final projectsState = ref.watch(projectControllerProvider(widget.userId));

    final currentProject = projectsState.when(
      data: (projects) => projects.firstWhere(
        (p) => p.id == widget.project.id,
        orElse: () => widget.project,
      ),
      loading: () => widget.project,
      error: (_, __) => widget.project,
    );

    final tasksState = ref.watch(taskControllerProvider(currentProject.id));
    final isOwner = currentProject.ownerId == widget.userId;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 220,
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
                        currentProject.name,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        currentProject.description,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 16),
                      tasksState.when(
                        data: (tasks) {
                          final done = tasks.where((t) => t.status == TaskStatus.done).length;
                          final total = tasks.length;
                          final progress = total > 0 ? done / total : 0.0;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    "${(progress * 100).toInt()}% ${l10n.status_done}",
                                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    "$done/$total",
                                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                                  minHeight: 4,
                                ),
                              ),
                            ],
                          );
                        },
                        loading: () => const SizedBox.shrink(),
                        error: (_, __) => const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              if (isOwner) ...[
                IconButton(
                  icon: const Icon(Icons.person_add_rounded, color: Colors.white),
                  onPressed: () => _showAddMemberDialog(currentProject),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_rounded, color: Colors.white),
                  onPressed: _openProjectForm,
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                  onPressed: () => _deleteProject(currentProject.id),
                ),
              ],
            ],
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _SliverTabDelegate(
              TabBar(
                controller: _tabController,
                isScrollable: true,
                labelColor: AppColors.primary,
                unselectedLabelColor: Colors.grey,
                indicatorColor: AppColors.primary,
                indicatorWeight: 3,
                tabAlignment: TabAlignment.start,
                onTap: (i) {
                  setState(() {
                    _filterStatus = switch (i) {
                      1 => TaskStatus.todo,
                      2 => TaskStatus.inProgress,
                      3 => TaskStatus.done,
                      _ => null,
                    };
                  });
                },
                tabs: [
                  Tab(text: l10n.all),
                  Tab(text: l10n.status_todo),
                  Tab(text: l10n.status_inProgress),
                  Tab(text: l10n.status_done),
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
              final filtered = _filtered(tasks, _filterStatus);

              if (filtered.isEmpty) {
                return SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle_outline_rounded,
                            size: 64, color: theme.colorScheme.onSurface.withValues(alpha: 0.1)),
                        const SizedBox(height: 16),
                        Text(
                          l10n.noTasks,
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
                      return FutureBuilder<UserModel?>(
                        future: _getUser(task.assigneeId),
                        builder: (_, snap) => TaskCard(
                          task: task,
                          assignee: snap.data,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => TaskDetailScreen(
                                task: task,
                                userId: widget.userId,
                              ),
                            ),
                          ).then((_) {
                            ref
                                .read(taskControllerProvider(currentProject.id).notifier)
                                .loadTasks();
                          }),
                          onDelete: (isOwner || task.creatorId == widget.userId)
                              ? () => _deleteTask(task.id)
                              : null,
                          onStatusChange: (status) {
                            ref
                                .read(taskControllerProvider(currentProject.id).notifier)
                                .updateStatus(task.id, status);
                          },
                        ),
                      );
                    },
                    childCount: filtered.length,
                  ),
                ),
              );
            },
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openTaskForm,
        label: Text(l10n.addTask),
        icon: const Icon(Icons.add_rounded),
        backgroundColor: AppColors.primary,
      ),
    );
  }
}

class _SliverTabDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  _SliverTabDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;
  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverTabDelegate oldDelegate) => false;
}
