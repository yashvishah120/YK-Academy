// lib/screens/parent/profile_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';

class ParentProfileScreen extends StatefulWidget {
  const ParentProfileScreen({super.key});
  @override State<ParentProfileScreen> createState() => _ParentProfileScreenState();
}

class _ParentProfileScreenState extends State<ParentProfileScreen> {
  final _oldPassCtrl  = TextEditingController();
  final _newPassCtrl  = TextEditingController();
  final _firstCtrl    = TextEditingController();
  final _lastCtrl     = TextEditingController();
  final _phoneCtrl    = TextEditingController();

  bool _changingPass   = false;
  bool _showPassForm   = false;
  bool _editingProfile = false;
  bool _savingProfile  = false;

  @override
  void dispose() {
    _oldPassCtrl.dispose(); _newPassCtrl.dispose();
    _firstCtrl.dispose(); _lastCtrl.dispose(); _phoneCtrl.dispose();
    super.dispose();
  }

  void _startEdit(user) {
    _firstCtrl.text = user.firstname;
    _lastCtrl.text  = user.lastname;
    _phoneCtrl.text = user.phone ?? '';
    setState(() => _editingProfile = true);
  }

  Future<void> _saveProfile(AuthProvider auth) async {
    setState(() => _savingProfile = true);
    try {
      final updated = await ApiService.updateMyProfile({
        'firstname': _firstCtrl.text.trim(),
        'lastname':  _lastCtrl.text.trim(),
        'phone':     _phoneCtrl.text.trim(),
      });
      await auth.updateUser(updated);
      if (!mounted) return;
      setState(() { _savingProfile = false; _editingProfile = false; });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Profile updated'), backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating));
    } catch (e) {
      if (!mounted) return;
      setState(() => _savingProfile = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString()), backgroundColor: const Color(AppColors.error)));
    }
  }

  Future<void> _changePassword() async {
    if (_oldPassCtrl.text.isEmpty || _newPassCtrl.text.isEmpty) return;
    setState(() => _changingPass = true);
    try {
      await ApiService.changePassword(_oldPassCtrl.text, _newPassCtrl.text);
      if (!mounted) return;
      setState(() { _changingPass = false; _showPassForm = false; });
      _oldPassCtrl.clear(); _newPassCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Password updated successfully'), backgroundColor: Colors.green));
    } catch (e) {
      setState(() => _changingPass = false);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: const Color(AppColors.error)));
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
    final user = auth.user;
    if (user == null) return const Scaffold(body: Center(child: Text("User not found")));

    return Scaffold(
      backgroundColor: const Color(AppColors.surface),
      body: CustomScrollView(slivers: [
        SliverAppBar(
          expandedHeight: 200, pinned: true,
          backgroundColor: const Color(AppColors.primary),
          automaticallyImplyLeading: false,
          actions: [
            if (!_editingProfile)
              IconButton(
                icon: const Icon(Icons.edit_outlined, color: Colors.white),
                tooltip: 'Edit Profile',
                onPressed: () => _startEdit(user),
              ),
            IconButton(
              icon: const Icon(Icons.logout, color: Colors.white),
              onPressed: () => _handleLogout(auth),
            ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: const BoxDecoration(gradient: LinearGradient(
                  colors: [Color(AppColors.primary), Color(0xFF1E3A5F)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight)),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const SizedBox(height: 40),
                CircleAvatar(
                  radius: 42,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  child: Text(user.firstname[0].toUpperCase(),
                      style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
                const SizedBox(height: 10),
                Text('${user.firstname} ${user.lastname}',
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                Text(user.email, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(AppColors.gold).withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(AppColors.gold).withValues(alpha: 0.6)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.badge_outlined, size: 14, color: Color(AppColors.gold)),
                    const SizedBox(width: 6),
                    Text('Parent ID: ${user.id}',
                        style: const TextStyle(color: Color(AppColors.gold),
                            fontWeight: FontWeight.w700, fontSize: 13)),
                  ]),
                ),
              ]),
            ),
          ),
        ),

        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

              // ── Edit Mode ───────────────────────────────────────────────────
              if (_editingProfile) ...[
                _card('Edit Profile', [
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
                    const SizedBox(height: 16),
                    Row(children: [
                      Expanded(child: OutlinedButton(
                          onPressed: () => setState(() => _editingProfile = false),
                          child: const Text('Cancel'))),
                      const SizedBox(width: 12),
                      Expanded(child: LoadingButton(
                          label: 'Save', isLoading: _savingProfile,
                          onPressed: () => _saveProfile(auth))),
                    ]),
                  ])),
                ]),
                const SizedBox(height: 16),
              ],

              // ── Account Info ────────────────────────────────────────────────
              _card('Account Info', [
                _row(Icons.person_outline, 'Name', user.name, const Color(AppColors.primary)),
                const Divider(height: 1),
                _row(Icons.email_outlined, 'Email', user.email, const Color(AppColors.primary)),
                if (user.phone != null) ...[
                  const Divider(height: 1),
                  _row(Icons.phone_outlined, 'Phone', user.phone!, const Color(AppColors.primary)),
                ],
                const Divider(height: 1),
                _row(Icons.badge_outlined, 'Your Parent ID', '${user.id}',
                    const Color(AppColors.gold)),
              ]),
              const SizedBox(height: 16),

              // ── Parent ID Info banner ───────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(AppColors.info).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(AppColors.info).withValues(alpha: 0.25)),
                ),
                child: Row(children: [
                  const Icon(Icons.info_outline, color: Color(AppColors.info), size: 20),
                  const SizedBox(width: 12),
                  Expanded(child: Text(
                    'Share your Parent ID (${user.id}) with your child when they register. '
                        'They can enter it in the "Link to Parent" field to connect their account.',
                    style: const TextStyle(fontSize: 12, color: Color(AppColors.textSecondary)),
                  )),
                ]),
              ),
              const SizedBox(height: 16),

              // ── Security ────────────────────────────────────────────────────
              _card('Security', [
                InkWell(
                  onTap: () => setState(() => _showPassForm = !_showPassForm),
                  child: _row(Icons.lock_outline, 'Change Password',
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

              _card('App', [
                _row(Icons.info_outline, 'Version', AppConfig.appVersion, const Color(AppColors.info)),
              ]),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity, height: 52,
                child: OutlinedButton.icon(
                  onPressed: () => _handleLogout(auth),
                  icon: const Icon(Icons.logout, color: Color(AppColors.error)),
                  label: const Text('Sign Out', style: TextStyle(color: Color(AppColors.error))),
                  style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(AppColors.error))),
                ),
              ),
              const SizedBox(height: 32),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _row(IconData icon, String label, String value, Color color) =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontSize: 11, color: Color(AppColors.textMuted))),
            Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500,
                color: Color(AppColors.textPrimary))),
          ])),
        ]),
      );

  Widget _card(String title, List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600,
              color: Color(AppColors.textPrimary)))),
      Container(
        width: double.infinity,
        decoration: BoxDecoration(color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(AppColors.border))),
        child: Column(children: children),
      ),
    ],
  );
}