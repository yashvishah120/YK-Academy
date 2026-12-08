import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstCtrl   = TextEditingController();
  final _lastCtrl    = TextEditingController();
  final _emailCtrl   = TextEditingController();
  final _passCtrl    = TextEditingController();
  final _phoneCtrl   = TextEditingController();
  final _parentIdCtrl = TextEditingController();

  String _selectedRole = 'student';
  String _selectedBoard = 'GSEB';
  int _selectedStd = 8;
  bool _obscure = true;

  // Teacher salary
  String _selectedSubject = 'Mathematics';
  double _salaryPerDay = 400;

  final _roles = [
    {'value': 'student', 'label': 'Student',  'icon': Icons.school},
    {'value': 'parent',  'label': 'Parent',   'icon': Icons.family_restroom},
    {'value': 'teacher', 'label': 'Teacher',  'icon': Icons.person_outline},
  ];

  @override void dispose() {
    _firstCtrl.dispose(); _lastCtrl.dispose(); _emailCtrl.dispose();
    _passCtrl.dispose(); _phoneCtrl.dispose(); _parentIdCtrl.dispose();
    super.dispose();
  }

  Map<String, double> get _salaryRange {
    final ranges = ApiService.subjectSalaryRanges;
    return ranges[_selectedSubject] ?? {'min': 200, 'max': 500};
  }

  void _onSubjectChanged(String subject) {
    final range = ApiService.subjectSalaryRanges[subject] ?? {'min': 200, 'max': 500};
    setState(() {
      _selectedSubject = subject;
      // clamp salary to new range
      _salaryPerDay = _salaryPerDay.clamp(range['min']!, range['max']!).toDouble();
    });
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.register(
      firstname: _firstCtrl.text.trim(), lastname: _lastCtrl.text.trim(),
      email: _emailCtrl.text.trim(), password: _passCtrl.text,
      role: _selectedRole,
      phone: _phoneCtrl.text.isNotEmpty ? _phoneCtrl.text.trim() : '',
      standard: _selectedRole == 'student' ? _selectedStd : null,
      board: _selectedRole == 'student' ? _selectedBoard : null,
      parentId: _selectedRole == 'student' && _parentIdCtrl.text.isNotEmpty
          ? int.tryParse(_parentIdCtrl.text.trim()) : null,
      salaryPerDay: _selectedRole == 'teacher' ? _salaryPerDay : null,
      subjectSpecialization: _selectedRole == 'teacher' ? _selectedSubject : null,
    );
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(auth.error ?? 'Registration failed'),
        backgroundColor: const Color(AppColors.error),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Registered successfully! Please login.'),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ));
      context.go('/auth/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isLoading = auth.state == AuthState.loading;
    final range = _salaryRange;

    return Scaffold(
      appBar: AppBar(
          leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/auth/login')),
          title: const YKLogo(size: 36)),
      body: SafeArea(child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(key: _formKey, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Create Account', style: Theme.of(context).textTheme.displaySmall),
          const SizedBox(height: 6),
          Text('Start your learning journey', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 24),

          // Role selector
          Text('I am a...', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          Row(children: _roles.map((role) {
            final selected = _selectedRole == role['value'];
            return Expanded(child: GestureDetector(
              onTap: () => setState(() => _selectedRole = role['value'] as String),
              child: AnimatedContainer(duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                    color: selected ? const Color(AppColors.accent).withValues(alpha: 0.1) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: selected ? const Color(AppColors.accent) : const Color(AppColors.border),
                        width: selected ? 2 : 1)),
                child: Column(children: [
                  Icon(role['icon'] as IconData,
                      color: selected ? const Color(AppColors.accent) : const Color(AppColors.textMuted), size: 24),
                  const SizedBox(height: 6),
                  Text(role['label'] as String, style: TextStyle(
                      fontSize: 12, fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: selected ? const Color(AppColors.accent) : const Color(AppColors.textMuted))),
                ]),
              ),
            ));
          }).toList()),
          const SizedBox(height: 20),

          // Name fields
          Row(children: [
            Expanded(child: YKTextField(label: 'First Name', controller: _firstCtrl,
                prefix: const Icon(Icons.person_outline),
                validator: (v) => v == null || v.isEmpty ? 'Required' : null)),
            const SizedBox(width: 12),
            Expanded(child: YKTextField(label: 'Last Name', controller: _lastCtrl,
                validator: (v) => v == null || v.isEmpty ? 'Required' : null)),
          ]),
          const SizedBox(height: 16),
          YKTextField(label: 'Email', controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              prefix: const Icon(Icons.email_outlined),
              validator: (v) { if (v == null || v.isEmpty) return 'Required';
              if (!v.contains('@')) return 'Invalid email'; return null; }),
          const SizedBox(height: 16),
          YKTextField(label: 'Phone (optional)', controller: _phoneCtrl,
              keyboardType: TextInputType.phone, prefix: const Icon(Icons.phone_outlined)),
          const SizedBox(height: 16),

          // ── Student-specific fields ──────────────────────────────────────────
          if (_selectedRole == 'student') ...[
            Text('Board', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Row(children: ['GSEB', 'CBSE', 'ICSE'].map((b) {
              final sel = _selectedBoard == b;
              return Expanded(child: GestureDetector(
                onTap: () => setState(() => _selectedBoard = b),
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                      color: sel ? const Color(AppColors.primary).withValues(alpha: 0.1) : Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: sel ? const Color(AppColors.primary) : const Color(AppColors.border),
                          width: sel ? 2 : 1)),
                  child: Center(child: Text(b, style: TextStyle(
                      fontWeight: sel ? FontWeight.w700 : FontWeight.w400,
                      color: sel ? const Color(AppColors.primary) : const Color(AppColors.textMuted)))),
                ),
              ));
            }).toList()),
            const SizedBox(height: 16),
            Text('Class', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: List.generate(8, (i) {
              final std = i + 5;
              final sel = _selectedStd == std;
              return GestureDetector(
                onTap: () => setState(() => _selectedStd = std),
                child: Container(
                  width: 52, height: 44,
                  decoration: BoxDecoration(
                      color: sel ? const Color(AppColors.accent) : Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: sel ? const Color(AppColors.accent) : const Color(AppColors.border))),
                  child: Center(child: Text('$std',
                      style: TextStyle(fontWeight: FontWeight.w700,
                          color: sel ? Colors.white : const Color(AppColors.textPrimary)))),
                ),
              );
            })),
            const SizedBox(height: 16),
            // Parent ID field
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(AppColors.primary).withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(AppColors.primary).withValues(alpha: 0.2)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.family_restroom, size: 18, color: Color(AppColors.primary)),
                  const SizedBox(width: 8),
                  Text('Link to Parent Account', style: TextStyle(
                      fontWeight: FontWeight.w600, color: const Color(AppColors.primary))),
                ]),
                const SizedBox(height: 4),
                const Text('Ask your parent for their YK Academy ID and enter it below to link your accounts.',
                    style: TextStyle(fontSize: 12, color: Color(AppColors.textSecondary))),
                const SizedBox(height: 12),
                YKTextField(label: 'Parent Account ID (optional)', controller: _parentIdCtrl,
                    keyboardType: TextInputType.number,
                    prefix: const Icon(Icons.badge_outlined, size: 18),
                    validator: (_) => null),
              ]),
            ),
            const SizedBox(height: 16),
          ],

          // ── Teacher-specific fields ─────────────────────────────────────────
          if (_selectedRole == 'teacher') ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(AppColors.accent).withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(AppColors.accent).withValues(alpha: 0.2)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.work_outline, size: 18, color: Color(AppColors.accent)),
                  const SizedBox(width: 8),
                  Text('Teaching Details', style: TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 15,
                      color: const Color(AppColors.accent))),
                ]),
                const SizedBox(height: 16),

                // Subject specialization dropdown
                Text('Subject Specialization', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(AppColors.border)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedSubject,
                      isExpanded: true,
                      items: ApiService.subjectSalaryRanges.keys.map((s) =>
                          DropdownMenuItem(value: s, child: Text(s))).toList(),
                      onChanged: (v) { if (v != null) _onSubjectChanged(v); },
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Salary slider
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('Daily Salary Rate', style: Theme.of(context).textTheme.headlineSmall),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(AppColors.success).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(AppColors.success).withValues(alpha: 0.3)),
                    ),
                    child: Text('₹${_salaryPerDay.toInt()}/day',
                        style: const TextStyle(fontWeight: FontWeight.w700,
                            color: Color(AppColors.success), fontSize: 15)),
                  ),
                ]),
                const SizedBox(height: 4),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('₹${range['min']!.toInt()}', style: const TextStyle(fontSize: 12, color: Color(AppColors.textMuted))),
                  Text('Subject range for $_selectedSubject', style: const TextStyle(fontSize: 11, color: Color(AppColors.textMuted))),
                  Text('₹${range['max']!.toInt()}', style: const TextStyle(fontSize: 12, color: Color(AppColors.textMuted))),
                ]),
                Slider(
                  value: _salaryPerDay,
                  min: range['min']!,
                  max: range['max']!,
                  divisions: ((range['max']! - range['min']!) ~/ 10),
                  activeColor: const Color(AppColors.accent),
                  onChanged: (v) => setState(() => _salaryPerDay = v),
                ),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(AppColors.warning).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(children: [
                    const Icon(Icons.info_outline, size: 14, color: Color(AppColors.warning)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(
                      'Salary is subject-based. Admin can adjust it later. Monthly est: ₹${(_salaryPerDay * 26).toInt()}',
                      style: const TextStyle(fontSize: 11, color: Color(AppColors.textSecondary)),
                    )),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 16),
          ],

          YKTextField(
              label: 'Password', controller: _passCtrl, obscureText: _obscure,
              prefix: const Icon(Icons.lock_outline),
              suffix: IconButton(icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                  onPressed: () => setState(() => _obscure = !_obscure)),
              validator: (v) { if (v == null || v.isEmpty) return 'Required';
              if (v.length < 6) return 'At least 6 characters'; return null; }),
          const SizedBox(height: 28),
          LoadingButton(label: 'Create Account', isLoading: isLoading,
              onPressed: _register, icon: Icons.arrow_forward),
          const SizedBox(height: 20),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('Already have an account? ', style: Theme.of(context).textTheme.bodyMedium),
            GestureDetector(onTap: () => context.go('/auth/login'),
                child: const Text('Sign In', style: TextStyle(
                    color: Color(AppColors.accent), fontWeight: FontWeight.w600))),
          ]),
        ])),
      )),
    );
  }
}