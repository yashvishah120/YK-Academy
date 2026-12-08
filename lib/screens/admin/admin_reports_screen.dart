// lib/screens/admin/admin_reports_screen.dart
import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  List<Map<String, dynamic>> _teacherReport = [];
  List<Map<String, dynamic>> _studentReport = [];
  Map<String, dynamic>? _salaryReport;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final teacherData = await ApiService.getTeacherReport();
      final studentData = await ApiService.getStudentReport();
      final salaryData  = await ApiService.getSalaryReport();

      if (!mounted) return;

      setState(() {
        _teacherReport = teacherData;
        _studentReport = studentData;
        _salaryReport  = salaryData;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(AppColors.surface),
      appBar: AppBar(
        title: const Text('Reports', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(AppColors.primary),
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Teachers'),
            Tab(text: 'Salary'),
            Tab(text: 'Students'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? ErrorBanner(message: _error!, onRetry: _load)
          : TabBarView(
        controller: _tabs,
        children: [
          _TeacherReportTab(data: _teacherReport, onSalaryUpdate: _load),
          _SalaryReportTab(data: _salaryReport ?? {}),
          _StudentReportTab(data: _studentReport),
        ],
      ),
    );
  }
}

class _TeacherReportTab extends StatelessWidget {
  final List<Map<String, dynamic>> data;
  final VoidCallback onSalaryUpdate;

  const _TeacherReportTab({required this.data, required this.onSalaryUpdate});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const Center(child: Text('No teachers found.'));

    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: data.length,
      itemBuilder: (_, i) {
        final t = data[i];
        final name = t['name'] ?? '';
        final email = t['email'] ?? '';
        final subject = t['subject_specialization'];
        final salary = (t['salary'] ?? 0.0).toDouble();
        final isActive = t['is_active'] == true;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(AppColors.border)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                CircleAvatar(
                  child: Text(name.isNotEmpty ? name[0] : 'T'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name),
                        Text(email),
                        if (subject != null)
                          Text(subject,
                              style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(AppColors.accent))),
                      ]),
                ),
                Text(isActive ? 'Active' : 'Inactive', overflow: TextOverflow.ellipsis),
              ]),

              const SizedBox(height: 10),

              // ✅ UPDATED SALARY UI
              Text(
                '₹${salary.toStringAsFixed(0)}/day',
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(AppColors.gold)),
              ),
              Text(
                'Est. ₹${(salary * 26).toStringAsFixed(0)}/month',
                style: const TextStyle(fontSize: 11),
              ),

              TextButton(
                onPressed: () => _editSalary(context, t['id'], salary),
                child: const Text('Edit Salary'),
              )
            ],
          ),
        );
      },
    );
  }

  void _editSalary(BuildContext context, int id, double currentSalary) {
    final ctrl = TextEditingController(text: currentSalary.toString());

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit Salary'),
        content: TextField(controller: ctrl),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final val = double.tryParse(ctrl.text) ?? 0;
              Navigator.pop(context);
              await ApiService.updateTeacherSalary(id, val);
              onSalaryUpdate();
            },
            child: const Text('Save'),
          )
        ],
      ),
    );
  }
}

class _SalaryReportTab extends StatelessWidget {
  final Map<String, dynamic> data;

  const _SalaryReportTab({required this.data});

  @override
  Widget build(BuildContext context) {
    final total = (data['total_salary'] ?? 0.0).toDouble();

    return Center(
      child: Text(
        'Total Salary: ₹${total.toStringAsFixed(0)}',
        style: const TextStyle(fontSize: 18),
      ),
    );
  }
}

class _StudentReportTab extends StatelessWidget {
  final List<Map<String, dynamic>> data;

  const _StudentReportTab({required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const Center(child: Text('No students'));

    return ListView.builder(
      itemCount: data.length,
      itemBuilder: (_, i) {
        final s = data[i];
        return ListTile(
          title: Text(s['name'] ?? ''),
          subtitle: Text(s['email'] ?? ''),
        );
      },
    );
  }
}