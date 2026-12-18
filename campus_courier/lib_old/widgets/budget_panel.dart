import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../providers/kit_store.dart';
import '../theme/app_theme.dart';

class BudgetPanel extends StatelessWidget {
  const BudgetPanel({super.key, this.onEdit});
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final kit = context.watch<KitStore>();
    final over = kit.remaining < 0;
    final accent = over ? const Color(0xFFFFB8B2) : lemon;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(colors: [ink, Color(0xFF393369)]),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'SEMESTER BUDGET',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                      color: Color(0xFFDBD8F7),
                    ),
                  ),
                ),
                if (onEdit != null)
                  IconButton(
                    tooltip: 'Edit budget',
                    iconSize: 19,
                    color: Colors.white,
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                  ),
              ],
            ),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  usd(kit.total),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 30,
                    letterSpacing: -1,
                  ),
                ),
                Text(
                  'of ${usd(kit.budget)}',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: (kit.total / kit.budget).clamp(0.0, 1.0).toDouble(),
              minHeight: 7,
              color: accent,
              backgroundColor: Colors.white24,
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 10,
              runSpacing: 4,
              children: [
                Text(
                  '${usd(kit.remaining.abs())} ${over ? 'over budget' : 'left'}',
                  style: TextStyle(color: accent, fontWeight: FontWeight.w600),
                ),
                Text(
                  kit.storageError
                      ? 'Storage unavailable'
                      : kit.saving
                      ? 'Saving…'
                      : '${kit.count} ${kit.count == 1 ? 'item' : 'items'} in kit',
                  style: TextStyle(
                    color: kit.storageError
                        ? Colors.orangeAccent
                        : Colors.white,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
