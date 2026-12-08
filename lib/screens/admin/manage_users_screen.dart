// lib/screens/admin/manage_users_screen.dart
import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../models/models.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';

class ManageUsersScreen extends StatefulWidget {
  const ManageUsersScreen({super.key});
  @override State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  Map<String, List<User>> _usersByRole = {};
  bool _loading = true;
  String? _error;
  final List<String> _roles = ['student', 'teacher', 'parent', 'admin'];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: _roles.length, vsync: this);
    _load();
  }

  @override void dispose() { _tabCtrl.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final allUsers = await ApiService.getAllUsers();
      final byRole = <String, List<User>>{};
      for (final role in _roles) {
        byRole[role] = allUsers.where((u) => u.role == role).toList();
      }
      if (!mounted) return;
      setState(() { _usersByRole = byRole; _loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<void> _toggleUser(User user) async {
    try {
      await ApiService.toggleUserActive(user.id);
      if (!mounted) return;
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString()), backgroundColor: const Color(AppColors.error)));
    }
  }

  Future<void> _deleteUser(User user) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete User'),
        content: Text('Are you sure you want to delete "${user.name}"? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(AppColors.error)),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    try {
      await ApiService.deleteUser(user.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('User deleted'), backgroundColor: Colors.green));
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()),
          backgroundColor: const Color(AppColors.error)));
    }
  }

  void _showAddUserDialog() => _showUserDialog(null, _roles[_tabCtrl.index]);
  void _showEditUserDialog(User user) => _showUserDialog(user, user.role);

  void _showUserDialog(User? existing, String defaultRole) {
    final firstCtrl = TextEditingController(text: existing?.firstname ?? '');
    final lastCtrl  = TextEditingController(text: existing?.lastname ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final passCtrl  = TextEditingController();
    final parentIdCtrl = TextEditingController(text: existing?.parentId?.toString() ?? '');
    final salaryCtrl = TextEditingController(text: existing?.salary?.toStringAsFixed(0) ?? '');
    String role = existing?.role ?? defaultRole;
    String board = existing?.board ?? 'GSEB';
    int std = existing?.standard ?? 8;
    bool saving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        return AlertDialog(
          title: Text(existing == null ? 'Add User' : 'Edit User: ${existing.name}'),
          content: SizedBox(
            width: MediaQuery.of(context).size.width * 0.9,
            child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
              // Role selector
              if (existing == null) ...[
                DropdownButtonFormField<String>(
                  value: role,
                  decoration: const InputDecoration(labelText: 'Role', border: OutlineInputBorder()),
                  items: _roles.map((r) => DropdownMenuItem(value: r,
                      child: Text(r[0].toUpperCase() + r.substring(1)))).toList(),
                  onChanged: (v) { if (v != null) setS(() => role = v); },
                ),
                const SizedBox(height: 12),
              ],
              Row(children: [
                Expanded(child: TextField(controller: firstCtrl,
                    decoration: const InputDecoration(labelText: 'First Name', border: OutlineInputBorder()))),
                const SizedBox(width: 10),
                Expanded(child: TextField(controller: lastCtrl,
                    decoration: const InputDecoration(labelText: 'Last Name', border: OutlineInputBorder()))),
              ]),
              const SizedBox(height: 12),
              TextField(controller: emailCtrl,
                  decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextField(controller: phoneCtrl,
                  decoration: const InputDecoration(labelText: 'Phone (optional)', border: OutlineInputBorder())),
              if (existing == null) ...[
                const SizedBox(height: 12),
                TextField(controller: passCtrl, obscureText: true,
                    decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder())),
              ],
              // Student extras
              if (role == 'student') ...[
                const SizedBox(height: 12),
                TextField(controller: parentIdCtrl, keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Parent Account ID (optional)', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: board,
                  decoration: const InputDecoration(labelText: 'Board', border: OutlineInputBorder()),
                  items: ['GSEB','CBSE','ICSE'].map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
                  onChanged: (v) { if (v != null) setS(() => board = v); },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: std,
                  decoration: const InputDecoration(labelText: 'Class / Standard', border: OutlineInputBorder()),
                  items: List.generate(8, (i) => i + 5).map((s) =>
                      DropdownMenuItem(value: s, child: Text('Class $s'))).toList(),
                  onChanged: (v) { if (v != null) setS(() => std = v); },
                ),
              ],
              // Teacher extras
              if (role == 'teacher') ...[
                const SizedBox(height: 12),
                TextField(controller: salaryCtrl, keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Daily Salary (₹)', border: OutlineInputBorder(),
                        helperText: 'Range ₹200–₹500 per day')),
              ],
            ])),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: saving ? null : () async {
                setS(() => saving = true);
                try {
                  final data = {
                    'firstname': firstCtrl.text.trim(), 'lastname': lastCtrl.text.trim(),
                    'email': emailCtrl.text.trim(), 'phone': phoneCtrl.text.trim(),
                    'role': role,
                    if (existing == null && passCtrl.text.isNotEmpty) 'password': passCtrl.text,
                    if (role == 'student') 'board': board,
                    if (role == 'student') 'standard': std,
                    if (role == 'student' && parentIdCtrl.text.isNotEmpty)
                      'parent_id': int.tryParse(parentIdCtrl.text.trim()),
                    if (role == 'teacher' && salaryCtrl.text.isNotEmpty)
                      'salary': double.tryParse(salaryCtrl.text.trim()),
                  };
                  if (existing == null) {
                    await ApiService.createUser(data);
                  } else {
                    await ApiService.updateUser(existing.id, data);
                  }
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  _load();
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(existing == null ? 'User created' : 'User updated'),
                      backgroundColor: Colors.green));
                } catch (e) {
                  setS(() => saving = false);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(e.toString()), backgroundColor: const Color(AppColors.error)));
                }
              },
              child: saving
                  ? const SizedBox(width: 20, height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(existing == null ? 'Add User' : 'Save Changes'),
            ),
          ],
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Users'),
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: const Color(AppColors.accent),
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: _roles.map((role) =>
              Tab(text: '${role[0].toUpperCase()}${role.substring(1)}s')).toList(),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddUserDialog,
        backgroundColor: const Color(AppColors.accent),
        icon: const Icon(Icons.person_add_alt_1, color: Colors.white),
        label: const Text('Add User', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(20),
          child: ShimmerList(count: 5, itemHeight: 80))
          : _error != null
          ? ErrorBanner(message: _error!, onRetry: _load)
          : TabBarView(
        controller: _tabCtrl,
        children: _roles.map((role) {
          final users = _usersByRole[role] ?? [];
          if (users.isEmpty) return EmptyState(
            icon: Icons.people_outline,
            title: 'No ${role}s found',
            subtitle: 'Tap + to add a $role',
          );
          return RefreshIndicator(
            onRefresh: _load,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
              itemCount: users.length,
              itemBuilder: (context, index) => _UserCard(
                user: users[index],
                onToggle: () => _toggleUser(users[index]),
                onEdit: () => _showEditUserDialog(users[index]),
                onDelete: () => _deleteUser(users[index]),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  final User user;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _UserCard({
    required this.user, required this.onToggle,
    required this.onEdit, required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(AppColors.border)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: user.isActive
                ? const Color(AppColors.primary)
                : const Color(AppColors.textMuted),
            child: Text(user.name[0].toUpperCase(), overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(user.name, style: Theme.of(context).textTheme.headlineSmall, overflow: TextOverflow.ellipsis),
            Text(user.email, style: Theme.of(context).textTheme.bodySmall, overflow: TextOverflow.ellipsis),
            if (user.phone != null)
              Text(user.phone!, style: Theme.of(context).textTheme.bodySmall),
            if (user.role == 'student' && (user.board != null || user.standard != null))
              Text('${user.board ?? ''} · Class ${user.standard ?? ''}',
                  style: const TextStyle(fontSize: 11, color: Color(AppColors.accent))),
            if (user.role == 'teacher' && user.salary != null)
              Text('₹${user.salary!.toInt()}/day${user.subjectSpecialization != null ? ' · ${user.subjectSpecialization}' : ''}',
                  style: const TextStyle(fontSize: 11, color: Color(AppColors.success))),
            if (user.role == 'student' && user.parentId != null)
              Text('Parent ID: ${user.parentId}',
                  style: const TextStyle(fontSize: 11, color: Color(AppColors.textMuted))),
          ])),
          // Status badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: user.isActive
                  ? const Color(AppColors.success).withValues(alpha: 0.1)
                  : const Color(AppColors.error).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(user.isActive ? 'Active' : 'Inactive',
                style: TextStyle(
                    color: user.isActive ? const Color(AppColors.success) : const Color(AppColors.error),
                    fontSize: 10, fontWeight: FontWeight.w600)),
          ),
        ]),
        const SizedBox(height: 10),
        const Divider(height: 1),
        const SizedBox(height: 8),
        // Action row
        Row(children: [
          _actionBtn(Icons.edit_outlined, 'Edit', const Color(AppColors.primary), onEdit),
          const SizedBox(width: 8),
          _actionBtn(
            user.isActive ? Icons.block : Icons.check_circle_outline,
            user.isActive ? 'Deactivate' : 'Activate',
            user.isActive ? const Color(AppColors.warning) : const Color(AppColors.success),
            onToggle,
          ),
          const SizedBox(width: 8),
          _actionBtn(Icons.delete_outline, 'Delete', const Color(AppColors.error), onDelete),
        ]),
      ]),
    );
  }

  Widget _actionBtn(IconData icon, String label, Color color, VoidCallback onTap) =>
      Expanded(child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withValues(alpha: 0.25)),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
          ]),
        ),
      ));
}