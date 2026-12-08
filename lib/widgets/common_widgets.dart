// lib/widgets/common_widgets.dart
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../config/app_config.dart';

// ── YK Brand Logo (no Image.asset - uses Icon fallback) ──────────
class YKLogo extends StatelessWidget {
  final double size;
  final bool showText;
  const YKLogo({super.key, this.size = 40, this.showText = true});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size, height: size,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(size * 0.22),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 8, offset: const Offset(0, 2))],
          ),
          child: Center(
            child: Text('YK', style: TextStyle(
              color: const Color(AppColors.primary),
              fontWeight: FontWeight.w900,
              fontSize: size * 0.38,
            )),
          ),
        ),
        if (showText) ...[
          const SizedBox(width: 10),
          Text('YK Academy', style: TextStyle(
            color: Colors.white, fontWeight: FontWeight.w700,
            fontSize: size * 0.45,
          )),
        ],
      ],
    );
  }
}

// ── Loading Button ─────────────────────────────────────────────────
class LoadingButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final VoidCallback? onPressed;
  final Color? backgroundColor;
  final double? width;
  final IconData? icon;

  const LoadingButton({
    super.key, required this.label, required this.isLoading,
    this.onPressed, this.backgroundColor, this.width, this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width ?? double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor ?? const Color(AppColors.accent),
        ),
        child: isLoading
            ? const SizedBox(width: 22, height: 22,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
            : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
                Text(label),
              ]),
      ),
    );
  }
}

// ── Section Header ─────────────────────────────────────────────────
class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionHeader({super.key, required this.title, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(title, style: Theme.of(context).textTheme.headlineSmall),
      if (actionLabel != null)
        TextButton(onPressed: onAction, child: Text(actionLabel!,
          style: const TextStyle(color: Color(AppColors.accent), fontWeight: FontWeight.w600))),
    ]);
  }
}

// ── Stat Card ──────────────────────────────────────────────────────
class StatCard extends StatelessWidget {
  final String title, value;
  final IconData icon;
  final Color color;

  const StatCard({super.key, required this.title, required this.value,
    required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(AppColors.border)),
        boxShadow: [BoxShadow(color: color.withOpacity(0.08), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(height: 12),
        Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700,
            color: const Color(AppColors.textPrimary))),
        const SizedBox(height: 2),
        Text(title, style: Theme.of(context).textTheme.bodySmall),
      ]),
    );
  }
}

// ── Course Card ────────────────────────────────────────────────────
class CourseCard extends StatelessWidget {
  final String title, subject, standard;
  final String? teacherName, thumbnailUrl;
  final int totalVideos;
  final VoidCallback onTap;
  final double? progress;

  const CourseCard({
    super.key, required this.title, required this.subject,
    required this.standard, this.teacherName, this.thumbnailUrl,
    required this.totalVideos, required this.onTap, this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(AppColors.border)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: Container(
              height: 140, width: double.infinity,
              color: const Color(AppColors.primaryLight),
              child: thumbnailUrl != null
                  ? Image.network(thumbnailUrl!, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _defaultThumbnail())
                  : _defaultThumbnail(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                _chip(standard, const Color(AppColors.primary)),
                const SizedBox(width: 6),
                _chip(subject, const Color(AppColors.accent)),
              ]),
              const SizedBox(height: 8),
              Text(title, style: Theme.of(context).textTheme.headlineSmall,
                  maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 6),
              Row(children: [
                const Icon(Icons.play_circle_outline, size: 14, color: Color(AppColors.textMuted)),
                const SizedBox(width: 4),
                Text('$totalVideos videos', style: Theme.of(context).textTheme.bodySmall),
                if (teacherName != null) ...[
                  const Text(' · ', style: TextStyle(color: Color(AppColors.textMuted))),
                  Text(teacherName!, style: Theme.of(context).textTheme.bodySmall),
                ],
              ]),
              if (progress != null) ...[
                const SizedBox(height: 10),
                ClipRRect(borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: const Color(AppColors.border),
                    valueColor: const AlwaysStoppedAnimation<Color>(Color(AppColors.accent)),
                    minHeight: 6,
                  )),
                const SizedBox(height: 4),
                Text('${(progress! * 100).toInt()}% complete',
                  style: const TextStyle(fontSize: 11, color: Color(AppColors.accent), fontWeight: FontWeight.w500)),
              ],
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _defaultThumbnail() => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
    const Icon(Icons.school, color: Colors.white54, size: 40),
    const SizedBox(height: 6),
    Text(subject, style: const TextStyle(color: Colors.white70, fontSize: 12)),
  ]));

  Widget _chip(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(6)),
    child: Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600)),
  );
}

// ── Empty State ────────────────────────────────────────────────────
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({
    super.key, required this.icon, required this.title,
    required this.subtitle, this.actionLabel, this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(color: Color(AppColors.border), shape: BoxShape.circle),
          child: Icon(icon, size: 48, color: const Color(AppColors.textMuted)),
        ),
        const SizedBox(height: 20),
        Text(title, style: Theme.of(context).textTheme.headlineMedium, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(subtitle, style: Theme.of(context).textTheme.bodyMedium, textAlign: TextAlign.center),
        if (actionLabel != null) ...[
          const SizedBox(height: 24),
          ElevatedButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ]),
    ));
  }
}

// ── Shimmer Loading ────────────────────────────────────────────────
class ShimmerCard extends StatelessWidget {
  final double height;
  const ShimmerCard({super.key, this.height = 200});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFE2E8F0),
      highlightColor: const Color(0xFFF8FAFC),
      child: Container(
        height: height,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}

class ShimmerList extends StatelessWidget {
  final int count;
  final double itemHeight;
  const ShimmerList({super.key, this.count = 3, this.itemHeight = 200});

  @override
  Widget build(BuildContext context) => Column(
    children: List.generate(count, (_) => ShimmerCard(height: itemHeight)),
  );
}

// ── Error Banner ───────────────────────────────────────────────────
class ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const ErrorBanner({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(AppColors.error).withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(AppColors.error).withOpacity(0.3)),
      ),
      child: Row(children: [
        const Icon(Icons.error_outline, color: Color(AppColors.error), size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(message, style: const TextStyle(color: Color(AppColors.error), fontSize: 13))),
        if (onRetry != null)
          TextButton(onPressed: onRetry,
            child: const Text('Retry', style: TextStyle(color: Color(AppColors.error)))),
      ]),
    );
  }
}

// ── Custom Text Field ──────────────────────────────────────────────
class YKTextField extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController? controller;
  final bool obscureText;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final Widget? suffix, prefix;
  final int maxLines;
  final void Function(String)? onChanged;

  const YKTextField({
    super.key, required this.label, this.hint, this.controller,
    this.obscureText = false, this.keyboardType = TextInputType.text,
    this.validator, this.suffix, this.prefix, this.maxLines = 1, this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      validator: validator,
      maxLines: maxLines,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixIcon: suffix,
        prefixIcon: prefix,
      ),
    );
  }
}
