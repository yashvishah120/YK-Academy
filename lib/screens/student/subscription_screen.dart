// lib/screens/student/subscription_screen.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../models/models.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});
  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  String _selected = 'yearly';
  bool _loading = false;
  bool _showPayment = false;

  // Board & standard selection (for users without profile board/standard)
  static const _boards = ['GSEB', 'CBSE', 'ICSE'];
  String? _selectedBoard;
  int? _selectedStandardId;
  List<Standard> _standards = [];
  bool _loadingStandards = false;

  static const _monthly = 299.0;
  static const _yearly  = 2499.0;

  double get _price => _selected == 'monthly' ? _monthly : _yearly;

  @override
  void initState() {
    super.initState();
    // Pre-fill board/standard from user profile if available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = context.read<AuthProvider>().user;
      if (user?.board != null) {
        setState(() => _selectedBoard = user!.board);
        _fetchStandards(user!.board!);
      }
      if (user?.standard != null) {
        setState(() => _selectedStandardId = user!.standard);
      }
    });
  }

  Future<void> _fetchStandards(String board) async {
    setState(() { _loadingStandards = true; _standards = []; _selectedStandardId = null; });
    try {
      final stds = await ApiService.getStandardsByBoard(board);
      if (!mounted) return;
      final user = context.read<AuthProvider>().user;
      setState(() {
        _standards = stds;
        _loadingStandards = false;
        // Re-apply profile standard if it matches this board
        if (user?.standard != null &&
            stds.any((s) => s.id == user!.standard)) {
          _selectedStandardId = user!.standard;
        }
      });
    } catch (_) {
      if (mounted) setState(() => _loadingStandards = false);
    }
  }

  void _selectPlan() {
    if (_selectedBoard == null || _selectedStandardId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please select your Board and Class first'),
        backgroundColor: Colors.orange,
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }
    setState(() => _showPayment = true);
  }

  Future<void> _confirmPayment() async {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    setState(() => _loading = true);

    try {
      final auth = context.read<AuthProvider>();
      final user = auth.user;

      if (user == null) throw Exception('User data not found');

      // Use locally selected board/standard (selected on this screen)
      final board = _selectedBoard;
      final standardId = _selectedStandardId;

      if (board == null || standardId == null) {
        throw Exception('Please select your Board and Class above before paying.');
      }

      await ApiService.subscribe(
        _selected,
        board: board,
        standardId: standardId,
      );

      if (!mounted) return;
      await auth.refreshSubscription();
      if (!mounted) return;

      messenger.showSnackBar(const SnackBar(
        content: Text('🎉 Subscribed successfully! Enjoy learning!'),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ));
      router.go('/home');

    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      messenger.showSnackBar(SnackBar(
        content: Text(e.toString()),
        backgroundColor: Colors.red,
      ));
    }
  }
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final sub  = auth.subscription;

    if (_showPayment) {
      return _PaymentScreen(
      plan: _selected, price: _price,
      onConfirm: _confirmPayment,
      onBack: () => setState(() => _showPayment = false),
      loading: _loading,
    );
    }

    return Scaffold(
      backgroundColor: const Color(AppColors.surface),
      appBar: AppBar(title: const Text('Subscription')),
      body: SingleChildScrollView(
        child: Column(children: [
          // Active subscription banner
          if (sub?.isActive == true)
            Container(
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(AppColors.success), Color(0xFF16A34A)]),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(children: [
                const Icon(Icons.verified, color: Colors.white, size: 40),
                const SizedBox(height: 10),
                const Text('Active Subscription',
                    style: TextStyle(color: Colors.white, fontSize: 20,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('${sub!.type.toUpperCase()} Plan · ${sub.daysRemaining} days remaining',
                    style: const TextStyle(color: Colors.white70, fontSize: 14)),
                Text('Expires: ${sub.endDate.split('T').first}',
                    style: const TextStyle(color: Colors.white60, fontSize: 12)),
              ]),
            ),

          // Hero
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(AppColors.primary), Color(0xFF1E3A5F)],
                begin: Alignment.topLeft, end: Alignment.bottomRight,
              ),
            ),
            child: Column(children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.school, color: Colors.white, size: 40),
              ),
              const SizedBox(height: 16),
              const Text('Unlock All Courses',
                  style: TextStyle(color: Colors.white, fontSize: 24,
                      fontWeight: FontWeight.w700, fontFamily: 'Poppins')),
              const SizedBox(height: 8),
              const Text(
                'Get unlimited access to all videos, quizzes\nand study materials',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 20),
              Wrap(spacing: 16, runSpacing: 8, alignment: WrapAlignment.center,
                  children: const [
                _FeatureBadge('Unlimited Videos'),
                _FeatureBadge('All Subjects'),
                _FeatureBadge('Chapter Quizzes'),
                _FeatureBadge('Progress Tracking'),
              ]),
            ]),
          ),

          // Board & Standard selection
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Select Your Board & Class',
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 4),
              const Text('Required to activate your subscription',
                  style: TextStyle(fontSize: 12, color: Color(AppColors.textMuted))),
              const SizedBox(height: 14),

              // Board chips
              Wrap(
                spacing: 10, runSpacing: 8,
                children: _boards.map((b) {
                  final sel = _selectedBoard == b;
                  return ChoiceChip(
                    label: Text(b,
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: sel ? Colors.white : const Color(AppColors.textPrimary))),
                    selected: sel,
                    selectedColor: const Color(AppColors.accent),
                    backgroundColor: Colors.white,
                    side: BorderSide(
                        color: sel ? const Color(AppColors.accent) : const Color(AppColors.border)),
                    onSelected: (_) {
                      setState(() { _selectedBoard = b; _selectedStandardId = null; });
                      _fetchStandards(b);
                    },
                  );
                }).toList(),
              ),

              if (_selectedBoard != null) ...[ 
                const SizedBox(height: 14),
                _loadingStandards
                    ? const Center(child: Padding(
                        padding: EdgeInsets.all(8),
                        child: CircularProgressIndicator(strokeWidth: 2)))
                    : DropdownButtonFormField<int>(
                        hint: const Text('Select Class'),
                        initialValue: _selectedStandardId,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                          prefixIcon: const Icon(Icons.school_outlined),
                        ),
                        items: _standards.map((s) => DropdownMenuItem<int>(
                          value: s.id,
                          child: Text(s.name),
                        )).toList(),
                        onChanged: (id) => setState(() => _selectedStandardId = id),
                      ),
              ],

              if (_selectedBoard == null || _selectedStandardId == null)
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Row(children: [
                    Icon(Icons.info_outline, color: Colors.orange.shade700, size: 18),
                    const SizedBox(width: 10),
                    const Expanded(child: Text(
                      'Select your board and class above to proceed with payment.',
                      style: TextStyle(fontSize: 12, color: Colors.black87),
                    )),
                  ]),
                ),
            ]),
          ),

          // Plans
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Choose Your Plan', style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 16),

              // Monthly
              _PlanCard(
                title: 'Monthly',
                price: '₹$_monthly',
                period: '/month',
                features: const ['Full access for 30 days', 'All courses & quizzes'],
                isSelected: _selected == 'monthly',
                onTap: () => setState(() => _selected = 'monthly'),
              ),
              const SizedBox(height: 12),

              // Yearly
              _PlanCard(
                title: 'Yearly',
                price: '₹$_yearly',
                period: '/year',
                badge: 'BEST VALUE · Save 30%',
                features: const [
                  'Full access for 365 days',
                  'All courses & quizzes',
                  'Priority support',
                ],
                isSelected: _selected == 'yearly',
                onTap: () => setState(() => _selected = 'yearly'),
              ),

              const SizedBox(height: 28),
              LoadingButton(
                label: sub?.isActive == true ? 'Renew Subscription' : 'Proceed to Pay',
                isLoading: _loading,
                onPressed: _selectPlan,
                icon: Icons.lock_open_outlined,
              ),
              const SizedBox(height: 12),
              const Center(child: Text('⚡ Instant activation · Cancel anytime',
                  style: TextStyle(color: Color(AppColors.textMuted), fontSize: 12))),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ── Payment Screen ─────────────────────────────────────────────────────────────
class _PaymentScreen extends StatefulWidget {
  final String plan;
  final double price;
  final VoidCallback onConfirm;
  final VoidCallback onBack;
  final bool loading;
  const _PaymentScreen({required this.plan, required this.price,
    required this.onConfirm, required this.onBack, required this.loading});

  @override
  State<_PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<_PaymentScreen> {
  int _payMethod = 0; // 0=UPI 1=Card 2=Netbanking
  final _upiCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Complete Payment'),
        leading: IconButton(
            icon: const Icon(Icons.arrow_back), onPressed: widget.onBack),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Order Summary
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(AppColors.primary).withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(AppColors.primary).withValues(alpha: 0.2)),
            ),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Order Summary',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(AppColors.success).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text('SECURE', style: TextStyle(
                      color: Color(AppColors.success), fontSize: 11,
                      fontWeight: FontWeight.w700)),
                ),
              ]),
              const Divider(height: 20),
              _summaryRow('Plan', '${widget.plan[0].toUpperCase()}${widget.plan.substring(1)} Subscription'),
              _summaryRow('Duration', widget.plan == 'monthly' ? '30 Days' : '365 Days'),
              _summaryRow('Access', 'All Courses + Quizzes'),
              const Divider(height: 20),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Total Amount',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                Text('₹${widget.price.toStringAsFixed(0)}',
                    style: const TextStyle(fontWeight: FontWeight.w700,
                        fontSize: 22, color: Color(AppColors.primary))),
              ]),
            ]),
          ),

          const SizedBox(height: 24),
          Text('Payment Method', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 14),

          // UPI
          _PayMethod(
            index: 0, selected: _payMethod,
            icon: Icons.account_balance_wallet_outlined,
            title: 'UPI / Google Pay / PhonePe',
            onTap: () => setState(() => _payMethod = 0),
            child: _payMethod == 0 ? Padding(
              padding: const EdgeInsets.only(top: 12),
              child: TextField(
                controller: _upiCtrl,
                decoration: const InputDecoration(
                  labelText: 'Enter UPI ID',
                  hintText: 'yourname@upi',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.alternate_email),
                ),
              ),
            ) : null,
          ),
          const SizedBox(height: 10),

          // Card
          _PayMethod(
            index: 1, selected: _payMethod,
            icon: Icons.credit_card,
            title: 'Credit / Debit Card',
            onTap: () => setState(() => _payMethod = 1),
            child: _payMethod == 1 ? Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(children: [
                const TextField(
                  decoration: InputDecoration(
                    labelText: 'Card Number',
                    hintText: '1234 5678 9012 3456',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.credit_card),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 10),
                Row(children: const [
                  Expanded(child: TextField(
                    decoration: InputDecoration(
                      labelText: 'Expiry MM/YY',
                      border: OutlineInputBorder(),
                    ),
                  )),
                  SizedBox(width: 10),
                  Expanded(child: TextField(
                    decoration: InputDecoration(
                      labelText: 'CVV',
                      border: OutlineInputBorder(),
                    ),
                    obscureText: true,
                    keyboardType: TextInputType.number,
                  )),
                ]),
              ]),
            ) : null,
          ),
          const SizedBox(height: 10),

          // Net Banking
          _PayMethod(
            index: 2, selected: _payMethod,
            icon: Icons.account_balance_outlined,
            title: 'Net Banking',
            onTap: () => setState(() => _payMethod = 2),
          ),

          const SizedBox(height: 28),

          // Security badges
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _badge(Icons.lock_outline, 'Secure SSL'),
            const SizedBox(width: 20),
            _badge(Icons.verified_user_outlined, '100% Safe'),
            const SizedBox(width: 20),
            _badge(Icons.flash_on_outlined, 'Instant'),
          ]),
          const SizedBox(height: 24),

          LoadingButton(
            label: 'Pay ₹${widget.price.toStringAsFixed(0)}',
            isLoading: widget.loading,
            onPressed: widget.onConfirm,
            icon: Icons.lock_outline,
          ),
          const SizedBox(height: 12),
          const Center(child: Text('By paying you agree to our Terms & Conditions',
              style: TextStyle(fontSize: 11, color: Colors.grey))),
        ]),
      ),
    );
  }

  Widget _summaryRow(String label, String val) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
      Text(val, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
    ]),
  );

  Widget _badge(IconData icon, String text) => Column(children: [
    Icon(icon, size: 20, color: const Color(AppColors.success)),
    const SizedBox(height: 4),
    Text(text, style: const TextStyle(fontSize: 10, color: Colors.grey)),
  ]);
}

class _PayMethod extends StatelessWidget {
  final int index, selected;
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Widget? child;
  const _PayMethod({required this.index, required this.selected,
    required this.icon, required this.title, required this.onTap, this.child});

  @override
  Widget build(BuildContext context) {
    final sel = index == selected;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: sel ? const Color(AppColors.accent).withValues(alpha: 0.05) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: sel ? const Color(AppColors.accent) : const Color(AppColors.border),
            width: sel ? 2 : 1,
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: sel ? const Color(AppColors.accent) : Colors.grey, size: 22),
            const SizedBox(width: 12),
            Expanded(child: Text(title,
                style: TextStyle(fontWeight: sel ? FontWeight.w600 : FontWeight.normal))),
            if (sel) const Icon(Icons.radio_button_checked,
                color: Color(AppColors.accent), size: 20)
            else const Icon(Icons.radio_button_off, color: Colors.grey, size: 20),
          ]),
          if (child != null) child!,
        ]),
      ),
    );
  }
}

class _FeatureBadge extends StatelessWidget {
  final String text;
  const _FeatureBadge(this.text);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white30),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.check_circle, color: Colors.greenAccent, size: 14),
      const SizedBox(width: 5),
      Text(text, style: const TextStyle(color: Colors.white, fontSize: 12)),
    ]),
  );
}

class _PlanCard extends StatelessWidget {
  final String title, price, period;
  final String? badge;
  final List<String> features;
  final bool isSelected;
  final VoidCallback onTap;
  const _PlanCard({required this.title, required this.price, required this.period,
    this.badge, required this.features, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(AppColors.accent).withValues(alpha: 0.05) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(AppColors.accent) : const Color(AppColors.border),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (badge != null)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: const Color(AppColors.gold), borderRadius: BorderRadius.circular(6)),
              child: Text(badge!, style: const TextStyle(color: Colors.white,
                  fontSize: 10, fontWeight: FontWeight.w700)),
            ),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Flexible(child: Text(title, style: Theme.of(context).textTheme.headlineMedium,
                overflow: TextOverflow.ellipsis)),
            Row(crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic, children: [
              Text(price, style: const TextStyle(fontSize: 26,
                  fontWeight: FontWeight.w700, fontFamily: 'Poppins')),
              Text(period, style: const TextStyle(color: Color(AppColors.textMuted), fontSize: 13)),
            ]),
          ]),
          const SizedBox(height: 10),
          ...features.map((f) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(children: [
              Icon(Icons.check_circle, size: 15,
                  color: isSelected ? const Color(AppColors.accent) : const Color(AppColors.success)),
              const SizedBox(width: 8),
              Flexible(child: Text(f, style: const TextStyle(fontSize: 13,
                  color: Color(AppColors.textSecondary)),
                  overflow: TextOverflow.ellipsis)),
            ]),
          )),
          if (isSelected) ...[
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: const [
              Icon(Icons.radio_button_checked, color: Color(AppColors.accent), size: 18),
              SizedBox(width: 5),
              Text('Selected', style: TextStyle(color: Color(AppColors.accent),
                  fontWeight: FontWeight.w600, fontSize: 13)),
            ]),
          ],
        ]),
      ),
    );
  }
}
