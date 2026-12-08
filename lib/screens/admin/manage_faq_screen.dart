// lib/screens/admin/manage_faq_screen.dart
import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../models/models.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';

class ManageFaqScreen extends StatefulWidget {
  const ManageFaqScreen({super.key});
  @override State<ManageFaqScreen> createState() => _ManageFaqScreenState();
}

class _ManageFaqScreenState extends State<ManageFaqScreen> {
  List<Faq> _faqs = [];
  bool _loading = true;
  String? _error;

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await ApiService.getFaqs();
      if (!mounted) return;
      setState(() { _faqs = data; _loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  void _showDialog([Faq? existing]) {
    final qCtrl = TextEditingController(text: existing?.question ?? '');
    final aCtrl = TextEditingController(text: existing?.answer ?? '');
    bool saving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => AlertDialog(
        title: Text(existing == null ? 'Add FAQ' : 'Edit FAQ'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: qCtrl, maxLines: 2,
              decoration: const InputDecoration(labelText: 'Question', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: aCtrl, maxLines: 4,
              decoration: const InputDecoration(labelText: 'Answer', border: OutlineInputBorder())),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: saving ? null : () async {
              if (qCtrl.text.trim().isEmpty || aCtrl.text.trim().isEmpty) return;
              setS(() => saving = true);
              try {
                final data = {'question': qCtrl.text.trim(), 'answer': aCtrl.text.trim()};
                if (existing == null) {
                  await ApiService.createFaq(data);
                } else {
                  await ApiService.updateFaq(existing.id, data);
                }
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                _load();
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(existing == null ? 'FAQ added' : 'FAQ updated'),
                    backgroundColor: Colors.green));
              } catch (e) {
                setS(() => saving = false);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(e.toString()), backgroundColor: const Color(AppColors.error)));
              }
            },
            child: saving
                ? const SizedBox(width: 18, height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text(existing == null ? 'Add' : 'Save'),
          ),
        ],
      )),
    );
  }

  Future<void> _delete(Faq faq) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete FAQ'),
        content: Text('Delete: "${faq.question}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(AppColors.error)),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ApiService.deleteFaq(faq.id);
      _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('FAQ deleted'), backgroundColor: Colors.green));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: const Color(AppColors.error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage FAQs')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showDialog(),
        backgroundColor: const Color(AppColors.accent),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add FAQ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(20), child: ShimmerList(count: 4, itemHeight: 90))
          : _error != null
          ? ErrorBanner(message: _error!, onRetry: _load)
          : _faqs.isEmpty
          ? const EmptyState(icon: Icons.quiz_outlined, title: 'No FAQs yet',
          subtitle: 'Tap + to add a FAQ')
          : RefreshIndicator(
        onRefresh: _load,
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
          itemCount: _faqs.length,
          itemBuilder: (_, i) {
            final faq = _faqs[i];
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(AppColors.border))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Icon(Icons.help_outline, size: 18, color: Color(AppColors.primary)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(faq.question,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14))),
                    PopupMenuButton<String>(
                      onSelected: (v) {
                        if (v == 'edit') _showDialog(faq);
                        if (v == 'delete') _delete(faq);
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 'edit',
                            child: Row(children: [
                              Icon(Icons.edit_outlined, size: 16), SizedBox(width: 8), Text('Edit')])),
                        const PopupMenuItem(value: 'delete',
                            child: Row(children: [
                              Icon(Icons.delete_outline, size: 16, color: Colors.red),
                              SizedBox(width: 8), Text('Delete', style: TextStyle(color: Colors.red))])),
                      ],
                    ),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(42, 0, 16, 14),
                  child: Text(faq.answer,
                      style: const TextStyle(fontSize: 13, color: Color(AppColors.textSecondary))),
                ),
              ]),
            );
          },
        ),
      ),
    );
  }
}