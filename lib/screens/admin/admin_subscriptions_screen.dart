// lib/screens/admin/admin_subscriptions_screen.dart
import 'package:flutter/material.dart';
import '../../config/app_config.dart';
import '../../services/api_service.dart';
import '../../models/models.dart';
import '../../widgets/common_widgets.dart';

class AdminSubscriptionsScreen extends StatefulWidget {
  const AdminSubscriptionsScreen({super.key});

  @override
  State<AdminSubscriptionsScreen> createState() => _AdminSubscriptionsScreenState();
}

class _AdminSubscriptionsScreenState extends State<AdminSubscriptionsScreen> {
  List<Subscription> _subs = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await ApiService.getAllSubscriptions();
      setState(() { _subs = data; _loading = false; });
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = _subs.where((s) => s.isActive).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Subscriptions')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: Column(
          children: [
            // Summary cards
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(child: _summaryCard('Monthly', '₹${AppConfig.monthlyPrice}/mo',
                      const Color(AppColors.primary), Icons.calendar_today)),
                  const SizedBox(width: 12),
                  Expanded(child: _summaryCard('Yearly', '₹${AppConfig.yearlyPrice}/yr',
                      const Color(AppColors.accent), Icons.star)),
                  const SizedBox(width: 12),
                  Expanded(child: _summaryCard('Active', '$active',
                      const Color(AppColors.success), Icons.verified)),
                ],
              ),
            ),

            if (_loading)
              const Expanded(child: Padding(padding: EdgeInsets.all(20), child: ShimmerList()))
            else if (_error != null)
              Expanded(child: ErrorBanner(message: _error!, onRetry: _load))
            else if (_subs.isEmpty)
              const Expanded(child: EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No subscriptions yet',
                subtitle: 'Users will appear here after subscribing',
              ))
            else
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _subs.length,
                  itemBuilder: (ctx, i) {
                    final s = _subs[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(AppColors.border)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42, height: 42,
                            decoration: BoxDecoration(
                              color: s.isActive
                                  ? const Color(AppColors.success).withValues(alpha: 0.1)
                                  : const Color(AppColors.border),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              s.type == 'yearly' ? Icons.star : Icons.calendar_today,
                              color: s.isActive
                                  ? const Color(AppColors.success)
                                  : const Color(AppColors.textMuted),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${s.type.toUpperCase()} · ₹${s.price.toStringAsFixed(0)}',
                                  style: Theme.of(context).textTheme.headlineSmall,
                                ),
                                Text(
                                  'Expires: ${s.endDate}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: s.isActive
                                  ? const Color(AppColors.success).withValues(alpha: 0.1)
                                  : const Color(AppColors.error).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              s.status,
                              style: TextStyle(
                                color: s.isActive
                                    ? const Color(AppColors.success)
                                    : const Color(AppColors.error),
                                fontSize: 11, fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard(String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w700, fontFamily: 'Poppins')),
          Text(label, style: TextStyle(color: color.withValues(alpha: 0.7), fontSize: 11)),
        ],
      ),
    );
  }
}
