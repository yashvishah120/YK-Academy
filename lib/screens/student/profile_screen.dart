// lib/screens/student/profile_screen.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';
import '../../models/models.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _oldPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  bool _changingPass = false;
  bool _showPassForm = false;
  bool _editingProfile = false;

  // Edit controllers
  final _firstCtrl  = TextEditingController();
  final _lastCtrl   = TextEditingController();
  final _phoneCtrl  = TextEditingController();
  final _parentIdCtrl = TextEditingController();
  String _board = 'GSEB';
  int _std = 8;
  bool _savingProfile = false;

  @override
  void dispose() {
    _oldPassCtrl.dispose(); _newPassCtrl.dispose();
    _firstCtrl.dispose(); _lastCtrl.dispose();
    _phoneCtrl.dispose(); _parentIdCtrl.dispose();
    super.dispose();
  }

  void _startEdit(User user) {
    _firstCtrl.text  = user.firstname;
    _lastCtrl.text   = user.lastname;
    _phoneCtrl.text  = user.phone ?? '';
    _parentIdCtrl.text = user.parentId?.toString() ?? '';
    _board = user.board ?? 'GSEB';
    _std   = user.standard ?? 8;
    setState(() => _editingProfile = true);
  }

  Future<void> _saveProfile(AuthProvider auth) async {
    setState(() => _savingProfile = true);
    try {
      final updated = await ApiService.updateMyProfile({
        'firstname': _firstCtrl.text.trim(),
        'lastname':  _lastCtrl.text.trim(),
        'phone':     _phoneCtrl.text.trim(),
        'board':     _board,
        'standard':  _std,
        if (_parentIdCtrl.text.isNotEmpty)
          'parent_id': int.tryParse(_parentIdCtrl.text.trim()),
      });
      await auth.updateUser(updated);
      if (!mounted) return;
      setState(() { _savingProfile = false; _editingProfile = false; });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Profile updated successfully'),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ));
    } catch (e) {
      if (!mounted) return;
      setState(() => _savingProfile = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString()), backgroundColor: const Color(AppColors.error)));
    }
  }

  Future<void> _changePassword() async {
    if (_oldPassCtrl.text.isEmpty || _newPassCtrl.text.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _changingPass = true);
    try {
      await ApiService.changePassword(_oldPassCtrl.text, _newPassCtrl.text);
      if (!mounted) return;
      setState(() { _changingPass = false; _showPassForm = false; });
      _oldPassCtrl.clear(); _newPassCtrl.clear();
      messenger.showSnackBar(SnackBar(
        content: const Text('Password changed successfully'),
        backgroundColor: const Color(AppColors.success),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
    } catch (e) {
      if (!mounted) return;
      setState(() => _changingPass = false);
      messenger.showSnackBar(SnackBar(
          content: Text(e.toString()), backgroundColor: const Color(AppColors.error)));
    }
  }

  Future<void> _handleLogout(AuthProvider auth) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(AppColors.error)),
              child: const Text('Sign Out')),
        ],
      ),
    );
    if (!mounted || confirm != true) return;
    await auth.logout();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user!;
    final sub  = auth.subscription;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          if (!_editingProfile)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit Profile',
              onPressed: () => _startEdit(user),
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(children: [
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(32),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(AppColors.primary), Color(AppColors.primaryLight)],
                begin: Alignment.topLeft, end: Alignment.bottomRight,
              ),
            ),
            child: Column(children: [
              CircleAvatar(
                radius: 44, backgroundColor: const Color(AppColors.accent),
                child: Text(user.name[0].toUpperCase(),
                    style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 14),
              Text(user.name,
                  style: const TextStyle(color: Colors.white, fontSize: 22,
                      fontWeight: FontWeight.w700, fontFamily: 'Poppins')),
              const SizedBox(height: 4),
              Text(user.email, style: const TextStyle(color: Colors.white70, fontSize: 14)),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(user.role.toUpperCase(),
                    style: const TextStyle(color: Colors.white, fontSize: 12,
                        fontWeight: FontWeight.w600, letterSpacing: 1)),
              ),
            ]),
          ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

              // ── Edit Mode ──────────────────────────────────────────────────
              if (_editingProfile) ...[
                _SectionCard(title: 'Edit Profile', children: [
                  Padding(padding: const EdgeInsets.all(16), child: Column(children: [
                    Row(children: [
                      Expanded(child: YKTextField(label: 'First Name', controller: _firstCtrl,
                          prefix: const Icon(Icons.person_outline, size: 18))),
                      const SizedBox(width: 12),
                      Expanded(child: YKTextField(label: 'Last Name', controller: _lastCtrl)),
                    ]),
                    const SizedBox(height: 12),
                    YKTextField(label: 'Phone', controller: _phoneCtrl,
                        prefix: const Icon(Icons.phone_outlined, size: 18),
                        keyboardType: TextInputType.phone),
                    const SizedBox(height: 12),
                    // Board selector
                    Text('Board', style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 8),
                    Row(children: ['GSEB', 'CBSE', 'ICSE'].map((b) {
                      final sel = _board == b;
                      return Expanded(child: GestureDetector(
                        onTap: () => setState(() => _board = b),
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: sel ? const Color(AppColors.primary).withValues(alpha: 0.1) : Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: sel ? const Color(AppColors.primary) : const Color(AppColors.border),
                                width: sel ? 2 : 1),
                          ),
                          child: Center(child: Text(b, style: TextStyle(
                              fontWeight: sel ? FontWeight.w700 : FontWeight.w400,
                              color: sel ? const Color(AppColors.primary) : const Color(AppColors.textMuted)))),
                        ),
                      ));
                    }).toList()),
                    const SizedBox(height: 12),
                    // Class selector
                    Text('Class', style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, runSpacing: 8, children: List.generate(8, (i) {
                      final s = i + 5; final sel = _std == s;
                      return GestureDetector(
                        onTap: () => setState(() => _std = s),
                        child: Container(
                          width: 50, height: 42,
                          decoration: BoxDecoration(
                            color: sel ? const Color(AppColors.accent) : Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: sel ? const Color(AppColors.accent) : const Color(AppColors.border)),
                          ),
                          child: Center(child: Text('$s', style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: sel ? Colors.white : const Color(AppColors.textPrimary)))),
                        ),
                      );
                    })),
                    const SizedBox(height: 12),
                    // Parent ID field
                    YKTextField(
                      label: 'Parent Account ID (optional)',
                      controller: _parentIdCtrl,
                      prefix: const Icon(Icons.family_restroom_outlined, size: 18),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 4),
                    const Text('Link to your parent\'s account by entering their ID',
                        style: TextStyle(fontSize: 11, color: Color(AppColors.textMuted))),
                    const SizedBox(height: 16),
                    Row(children: [
                      Expanded(child: OutlinedButton(
                        onPressed: () => setState(() => _editingProfile = false),
                        child: const Text('Cancel'),
                      )),
                      const SizedBox(width: 12),
                      Expanded(child: LoadingButton(
                        label: 'Save Changes', isLoading: _savingProfile,
                        onPressed: () => _saveProfile(auth),
                      )),
                    ]),
                  ])),
                ]),
                const SizedBox(height: 16),
              ],

              // ── Subscription ──────────────────────────────────────────────
              if (!_editingProfile) ...[
                _SectionCard(title: 'Subscription', children: [
                  if (sub?.isActive == true)
                    _infoRow(Icons.verified, '${sub!.type.toUpperCase()} Plan',
                        '${sub.daysRemaining} days remaining', const Color(AppColors.success))
                  else
                    GestureDetector(
                      onTap: () => context.go('/subscription'),
                      child: _infoRow(Icons.lock_outline, 'No active subscription',
                          'Tap to subscribe', const Color(AppColors.error)),
                    ),
                ]),
                const SizedBox(height: 16),

                // Account Info
                _SectionCard(title: 'Account Info', children: [
                  _infoRow(Icons.person_outline, 'Name', user.name, const Color(AppColors.primary)),
                  const Divider(height: 1),
                  _infoRow(Icons.email_outlined, 'Email', user.email, const Color(AppColors.primary)),
                  if (user.phone != null) ...[
                    const Divider(height: 1),
                    _infoRow(Icons.phone_outlined, 'Phone', user.phone!, const Color(AppColors.primary)),
                  ],
                  if (user.board != null || user.standard != null) ...[
                    const Divider(height: 1),
                    _infoRow(Icons.school_outlined, 'Class', '${user.board ?? ''} · Class ${user.standard ?? ''}',
                        const Color(AppColors.accent)),
                  ],
                  if (user.parentId != null) ...[
                    const Divider(height: 1),
                    _infoRow(Icons.family_restroom, 'Linked Parent ID', '${user.parentId}',
                        const Color(AppColors.warning)),
                  ],
                ]),
                const SizedBox(height: 16),

                // Security
                _SectionCard(title: 'Security', children: [
                  InkWell(
                    onTap: () => setState(() => _showPassForm = !_showPassForm),
                    child: _infoRow(Icons.lock_outline, 'Change Password',
                        _showPassForm ? 'Tap to collapse' : 'Tap to change',
                        const Color(AppColors.warning)),
                  ),
                  if (_showPassForm) ...[
                    const Divider(height: 1),
                    Padding(padding: const EdgeInsets.all(16), child: Column(children: [
                      YKTextField(label: 'Current Password', controller: _oldPassCtrl,
                          obscureText: true, prefix: const Icon(Icons.lock_outline, size: 18)),
                      const SizedBox(height: 12),
                      YKTextField(label: 'New Password', controller: _newPassCtrl,
                          obscureText: true, prefix: const Icon(Icons.lock_reset, size: 18)),
                      const SizedBox(height: 16),
                      LoadingButton(label: 'Update Password', isLoading: _changingPass,
                          onPressed: _changePassword),
                    ])),
                  ],
                ]),
                const SizedBox(height: 16),

                _SectionCard(title: 'App', children: [
                  _infoRow(Icons.info_outline, 'Version', AppConfig.appVersion,
                      const Color(AppColors.info)),
                ]),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity, height: 52,
                  child: OutlinedButton.icon(
                    onPressed: () => _handleLogout(auth),
                    icon: const Icon(Icons.logout, color: Color(AppColors.error)),
                    label: const Text('Sign Out', style: TextStyle(color: Color(AppColors.error))),
                    style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(AppColors.error))),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value, Color color) =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontSize: 11, color: Color(AppColors.textMuted))),
            Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500,
                color: Color(AppColors.textPrimary))),
          ]),
        ]),
      );
}

class _SectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _SectionCard({required this.title, required this.children});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Padding(padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(title, style: Theme.of(context).textTheme.headlineSmall)),
    Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(AppColors.border)),
      ),
      child: Column(children: children),
    ),
  ]);
}