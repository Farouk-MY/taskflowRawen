import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../l10n/app_localizations.dart';
import '../../controllers/sync_controller.dart';
import '../../controllers/project_controller.dart';
import '../../controllers/task_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/theme_controller.dart';
import '../../controllers/language_controller.dart';
import '../../core/database/database_helper.dart';
import '../../core/constants/app_colors.dart';
import '../../views/auth/login_screen.dart';
import '../../models/user_model.dart';
import '../../models/project_model.dart';
import '../../models/task_model.dart';
import '../widgets/user_avatar.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = ref.watch(themeControllerProvider) == ThemeMode.dark;
    final locale = ref.watch(languageControllerProvider);
    final user = ref.watch(authControllerProvider).valueOrNull;
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          if (user != null) {
            await ref
                .read(projectControllerProvider(user.id).notifier)
                .loadProjects();
            await ref.read(assignedTasksProvider(user.id).notifier).load();
          }
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              expandedHeight: 120,
              pinned: true,
              stretch: true,
              flexibleSpace: FlexibleSpaceBar(
                centerTitle: true,
                title: Text(
                  l10n.settings,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                background: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: AppColors.primaryGradient,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Profil utilisateur
                    if (user != null)
                      _buildProfileCard(theme, user),

                    const SizedBox(height: 24),

                    _buildSettingsGroup(
                      l10n.appearance,
                      theme,
                      isDark,
                      [
                        _buildSettingTile(
                          icon: isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                          title: l10n.darkMode,
                          subtitle: isDark ? l10n.enabled : l10n.disabled,
                          trailing: Switch.adaptive(
                            value: isDark,
                            activeTrackColor: AppColors.primary,
                            onChanged: (_) {
                              ref.read(themeControllerProvider.notifier).toggleTheme();
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    _buildSettingsGroup(
                      l10n.language,
                      theme,
                      isDark,
                      [
                        _buildSettingTile(
                          icon: Icons.language_rounded,
                          title: 'Français',
                          trailing: locale.languageCode == 'fr'
                              ? Icon(Icons.check_circle_rounded, color: AppColors.primary)
                              : null,
                          onTap: () => ref.read(languageControllerProvider.notifier).setLocale(const Locale('fr')),
                        ),
                        _buildSettingTile(
                          icon: Icons.language_rounded,
                          title: 'English',
                          trailing: locale.languageCode == 'en'
                              ? Icon(Icons.check_circle_rounded, color: AppColors.primary)
                              : null,
                          onTap: () => ref.read(languageControllerProvider.notifier).setLocale(const Locale('en')),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    _buildSettingsGroup(
                      l10n.data,
                      theme,
                      isDark,
                      [
                        _buildSettingTile(
                          icon: Icons.sync_rounded,
                          title: l10n.syncWithServer,
                          subtitle: l10n.syncSubtitle,
                          onTap: () => _showSyncDialog(context, ref),
                        ),
                        _buildSettingTile(
                          icon: Icons.storage_rounded,
                          title: l10n.localData,
                          subtitle: 'Users, Projects, Tasks',
                          onTap: () => _showDataExplorer(context),
                        ),
                        _buildSettingTile(
                          icon: Icons.delete_outline_rounded,
                          title: l10n.clearLocalData,
                          subtitle: l10n.clearLocalDataSubtitle,
                          titleColor: Colors.red,
                          onTap: () => _showClearDataDialog(context, ref),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    _buildSettingsGroup(
                      l10n.account,
                      theme,
                      isDark,
                      [
                        _buildSettingTile(
                          icon: Icons.logout_rounded,
                          title: l10n.logout,
                          titleColor: Colors.red,
                          onTap: () => _handleLogout(context, ref, l10n),
                        ),
                      ],
                    ),

                    const SizedBox(height: 40),

                    // Version
                    Text(
                      'TaskFlow v1.0.0',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileCard(ThemeData theme, UserModel user) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          UserAvatar(user: user, size: 64),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  user.email,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () {},
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsGroup(String title, ThemeData theme, bool isDark, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 8),
          child: Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Colors.grey,
              letterSpacing: 1.2,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            children: children,
          ),
        ),
      ],
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
    Color? titleColor,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: (titleColor ?? AppColors.primary).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: titleColor ?? AppColors.primary, size: 20),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: titleColor,
        ),
      ),
      subtitle: subtitle != null ? Text(subtitle) : null,
      trailing: trailing ?? const Icon(Icons.chevron_right_rounded, size: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    );
  }

  Future<void> _handleLogout(BuildContext context, WidgetRef ref, dynamic l10n) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(l10n.logout),
        content: Text(l10n.logoutConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(l10n.logout),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(authControllerProvider.notifier).logout();
      if (context.mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
        );
      }
    }
  }

  void _showSyncDialog(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final user = ref.read(authControllerProvider).valueOrNull;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(l10n.syncInProgress),
          ],
        ),
      ),
    );

    try {
      // 1. Synchroniser les données locales vers le serveur
      await ref.read(syncControllerProvider).syncAll();

      // 2. Recharger les données depuis le serveur
      if (user != null) {
        await ref
            .read(projectControllerProvider(user.id).notifier)
            .loadProjects();
      }

      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.syncSuccess),
            backgroundColor: const Color(0xFF10B981),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${l10n.error}: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showClearDataDialog(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;

    final result = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(l10n.clearLocalData),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.clearLocalDataConfirm),
            const SizedBox(height: 16),
            _ClearOption(
              icon: Icons.person_outline,
              label: l10n.users,
              onTap: () => Navigator.pop(context, 'users'),
            ),
            _ClearOption(
              icon: Icons.folder_outlined,
              label: l10n.projects,
              onTap: () => Navigator.pop(context, 'projects'),
            ),
            _ClearOption(
              icon: Icons.task_outlined,
              label: l10n.tasks,
              onTap: () => Navigator.pop(context, 'tasks'),
            ),
            const Divider(),
            _ClearOption(
              icon: Icons.delete_forever,
              label: l10n.clearAll,
              color: Colors.red,
              onTap: () => Navigator.pop(context, 'all'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
        ],
      ),
    );

    if (result == null || !context.mounted) return;

    final db = DatabaseHelper.instance;
    switch (result) {
      case 'users':
        await db.clearAllUsers();
        break;
      case 'projects':
        await db.clearAllProjects();
        break;
      case 'tasks':
        await db.clearAllTasks();
        break;
      case 'all':
        await db.clearAllData();
        break;
    }

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.clearLocalDataSuccess),
          backgroundColor: const Color(0xFF10B981),
        ),
      );
    }
  }

  void _showDataExplorer(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        builder: (_, scrollCtrl) => Container(
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: DefaultTabController(
            length: 3,
            child: Column(
              children: [
                const SizedBox(height: 12),
                Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                        color: theme.dividerColor,
                        borderRadius: BorderRadius.circular(2))),
                TabBar(
                  tabs: [
                    Tab(text: l10n.users),
                    Tab(text: l10n.projects),
                    Tab(text: l10n.tasks),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _DataList<UserModel>(
                        future: DatabaseHelper.instance.getAllUsers(),
                        itemBuilder: (u) => ListTile(
                          title: Text(u.name),
                          subtitle: Text(u.email),
                          leading: UserAvatar(user: u, size: 40),
                        ),
                      ),
                      _DataList<ProjectModel>(
                        future: DatabaseHelper.instance.getAllProjects(),
                        itemBuilder: (p) => ListTile(
                          title: Text(p.name),
                          subtitle: Text(p.id),
                          leading: CircleAvatar(
                              backgroundColor: p.colorValue, radius: 8),
                        ),
                      ),
                      _DataList<TaskModel>(
                        future: DatabaseHelper.instance.getAllTasks(),
                        itemBuilder: (t) => ListTile(
                          title: Text(t.title),
                          subtitle: Text('Project: ${t.projectId}'),
                          trailing: Icon(
                            t.isSynced ? Icons.cloud_done : Icons.cloud_off,
                            color: t.isSynced ? Colors.green : Colors.orange,
                            size: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DataList<T> extends StatelessWidget {
  final Future<List<T>> future;
  final Widget Function(T) itemBuilder;

  const _DataList({required this.future, required this.itemBuilder});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<T>>(
      future: future,
      builder: (context, snap) {
        if (!snap.hasData)
          return const Center(child: CircularProgressIndicator());
        final items = snap.data!;
        if (items.isEmpty) return const Center(child: Text('Empty table'));
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (_, __) => const Divider(),
          itemBuilder: (_, i) => itemBuilder(items[i]),
        );
      },
    );
  }
}

class _ClearOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _ClearOption({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(label, style: TextStyle(color: color)),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
    );
  }
}
