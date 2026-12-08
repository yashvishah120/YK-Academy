// lib/screens/subscription/subscription_screen.dart
// Razorpay payment gateway flow — board + standard picker
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../services/api_service.dart';
import '../../config/app_config.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  final List<String> _boards = ['GSEB', 'CBSE', 'ICSE'];

  List<Map<String, dynamic>> _standards = [];

  String? _selectedBoard;
  int?    _selectedStandardId;
  String  _selectedPlan = 'monthly';

  bool    _loadingStandards = false;
  bool    _subscribing = false;
  String? _error;

  late Razorpay _razorpay;

  static const _prices = {'monthly': 299.0, 'yearly': 2499.0};

  Map<String, String> get _authHeaders => {
    'Content-Type': 'application/json',
    if (ApiService.token != null)
      'Authorization': 'Bearer ${ApiService.token}',
  };

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  // ── FETCH STANDARDS ──────────────────────────────────────────────────

  Future<void> _fetchStandards(String board) async {
    setState(() {
      _loadingStandards = true;
      _standards = [];
      _selectedStandardId = null;
    });
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.baseUrl}/courses/browse/standards?board=$board'),
      );
      if (res.statusCode == 200) {
        setState(() {
          _standards = List<Map<String, dynamic>>.from(jsonDecode(res.body));
        });
      }
    } catch (e) {
      setState(() => _error = e.toString());
    }
    setState(() => _loadingStandards = false);
  }

  // ── START PAYMENT ─────────────────────────────────────────────────────

  Future<void> _startPayment() async {
    if (_selectedBoard == null || _selectedStandardId == null) {
      setState(() => _error = 'Select board & class first');
      return;
    }
    setState(() { _subscribing = true; _error = null; });
    try {
      final res = await http.post(
        Uri.parse('${AppConfig.baseUrl}/payment/create-order'),
        headers: _authHeaders,
        body: jsonEncode({'plan': _selectedPlan}),
      );
      final data = jsonDecode(res.body);
      final options = {
        'key': 'rzp_test_xxxxxxxx', // replace with your Razorpay key
        'amount': data['amount'],
        'order_id': data['order_id'],
        'name': 'YK Academy',
        'description': '${_selectedPlan[0].toUpperCase()}${_selectedPlan.substring(1)} Subscription',
        'prefill': {'contact': '', 'email': ''},
      };
      _razorpay.open(options);
    } catch (e) {
      setState(() => _error = e.toString());
    }
    setState(() => _subscribing = false);
  }

  // ── PAYMENT SUCCESS ───────────────────────────────────────────────────

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConfig.baseUrl}/payment/verify'),
        headers: _authHeaders,
        body: jsonEncode({
          'razorpay_payment_id': response.paymentId,
          'razorpay_order_id':   response.orderId,
          'razorpay_signature':  response.signature,
          'board':               _selectedBoard,
          'standard_id':         _selectedStandardId,
          'plan':                _selectedPlan,
        }),
      );
      if (!mounted) return;
      if (res.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payment Successful 🎉'), backgroundColor: Colors.green),
        );
        // FIX: use go_router instead of Navigator.pushNamedAndRemoveUntil
        context.go('/home');
      } else {
        setState(() => _error = 'Verification failed');
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  // ── PAYMENT ERROR ─────────────────────────────────────────────────────

  void _handlePaymentError(PaymentFailureResponse response) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Payment Failed ❌'), backgroundColor: Colors.red),
    );
  }

  // ── UI ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Subscribe')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Plan selector
            Text('Choose Plan', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 12),
            Row(children: [
              _planTile('monthly', 'Monthly', '₹${_prices['monthly']!.toStringAsFixed(0)}/mo'),
              const SizedBox(width: 12),
              _planTile('yearly', 'Yearly', '₹${_prices['yearly']!.toStringAsFixed(0)}/yr  •  Save 30%'),
            ]),
            const SizedBox(height: 24),

            // Board selector
            Text('Select Board', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10, runSpacing: 8,
              children: _boards.map((b) => ChoiceChip(
                label: Text(b),
                selected: _selectedBoard == b,
                onSelected: (_) {
                  setState(() => _selectedBoard = b);
                  _fetchStandards(b);
                },
              )).toList(),
            ),
            const SizedBox(height: 24),

            // Standard selector
            if (_selectedBoard != null) ...[
              Text('Select Class', style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 12),
              if (_loadingStandards)
                const Center(child: CircularProgressIndicator())
              else
                DropdownButtonFormField<int>(
                  hint: const Text('Select Class'),
                  initialValue: _selectedStandardId,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                  items: _standards.map((s) => DropdownMenuItem<int>(
                    value: s['id'] as int,
                    child: Text(s['name'] as String),
                  )).toList(),
                  onChanged: (id) => setState(() => _selectedStandardId = id),
                ),
              const SizedBox(height: 24),
            ],

            // Error
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Text(_error!, style: TextStyle(color: Colors.red.shade700)),
              ),
              const SizedBox(height: 16),
            ],

            // Pay button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: (_subscribing ||
                    _selectedBoard == null ||
                    _selectedStandardId == null)
                    ? null
                    : _startPayment,
                child: _subscribing
                    ? const SizedBox(width: 22, height: 22,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                    : Text(
                        'Pay ₹${_prices[_selectedPlan]!.toStringAsFixed(0)}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _planTile(String plan, String title, String subtitle) {
    final selected = _selectedPlan == plan;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedPlan = plan),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected ? const Color(AppColors.accent).withValues(alpha: 0.08) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? const Color(AppColors.accent) : const Color(AppColors.border),
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(
              fontWeight: FontWeight.w700, fontSize: 15,
              color: selected ? const Color(AppColors.accent) : const Color(AppColors.textPrimary),
            )),
            const SizedBox(height: 4),
            Text(subtitle, style: TextStyle(
              fontSize: 12,
              color: selected ? const Color(AppColors.accent) : const Color(AppColors.textMuted),
            )),
          ]),
        ),
      ),
    );
  }
}
