import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/tunnel_config.dart';

enum ConfigDetailAction { selected, deleted }

class ConfigDetailScreen extends StatelessWidget {
  const ConfigDetailScreen({super.key, required this.config, required this.isSelected});

  final TunnelConfig config;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تفاصيل الإعداد', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.stroke),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: AppColors.accent.withValues(alpha: 0.35)),
                      ),
                      child: Text(
                        config.protocol,
                        style: const TextStyle(fontSize: 11.5, color: AppColors.accent, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const Spacer(),
                    if (isSelected)
                      const Row(
                        children: <Widget>[
                          Icon(Icons.check_circle_rounded, size: 16, color: AppColors.accent),
                          SizedBox(width: 4),
                          Text('مختار', style: TextStyle(fontSize: 11.5, color: AppColors.accent)),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(config.name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(config.fileName, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.stroke),
            ),
            child: Column(
              children: <Widget>[
                _row('السيرفر', config.server, warn: !config.hasServer),
                const Divider(height: 1),
                _row('البورت', config.port == null ? 'غير معروف' : '${config.port}', warn: config.port == null),
                const Divider(height: 1),
                _row('البروتوكول', config.protocol),
                const Divider(height: 1),
                _row('حجم الملف', '${config.sizeBytes} حرف'),
                const Divider(height: 1),
                _row('تاريخ الاستيراد', _date(config.importedAt)),
              ],
            ),
          ),
          if (!config.hasServer) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.amber.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.amber.withValues(alpha: 0.25)),
              ),
              child: const Text(
                'مش لاقي سيرفر واضح في الملف ده. الإعداد اتحفظ زي ما هو، بس ممكن تحتاج ملف تاني أو تعدّل بياناته بعدين.',
                style: TextStyle(fontSize: 12, height: 1.6, color: AppColors.amber),
              ),
            ),
          ],
          const SizedBox(height: 22),
          if (!isSelected)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(ConfigDetailAction.selected),
                icon: const Icon(Icons.check_rounded, size: 18),
                label: const Text('استخدم الإعداد ده'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: const Color(0xFF04231F),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _confirmDelete(context),
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              label: const Text('حذف الإعداد'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: BorderSide(color: AppColors.danger.withValues(alpha: 0.45)),
                padding: const EdgeInsets.symmetric(vertical: 15),
                textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceAlt,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('حذف الإعداد؟', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        content: Text(
          'هيتحذف «${config.name}» من الموبايل ومش هينفع ترجعه.',
          style: const TextStyle(fontSize: 13, height: 1.6),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء', style: TextStyle(color: AppColors.textMuted)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('احذف', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      Navigator.of(context).pop(ConfigDetailAction.deleted);
    }
  }

  static String _date(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${value.year}/${two(value.month)}/${two(value.day)} — ${two(value.hour)}:${two(value.minute)}';
  }

  Widget _row(String label, String value, {bool warn = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: <Widget>[
          Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.left,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: warn ? AppColors.amber : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
