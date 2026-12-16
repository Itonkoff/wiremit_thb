import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_typography.dart';

class CardSettings extends StatefulWidget {
  const CardSettings({super.key});

  @override
  State<CardSettings> createState() => _CardSettingsState();
}

class _CardSettingsState extends State<CardSettings> {
  bool _contactless = true;
  bool _online = true;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'CARD',
            style: AppTypography.labelMedium.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          _SettingRow(
            label: 'Status',
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Active',
                style: AppTypography.labelMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.textPrimary,
                ),
              ),
            ),
          ),
          _SettingRow(
            label: 'Contactless payments',
            trailing: CupertinoSwitch(
              value: _contactless,
              activeTrackColor: const Color(0xFF4CB04F),
              onChanged: (value) => setState(() => _contactless = value),
            ),
          ),
          _SettingRow(
            label: 'Online payments',
            trailing: CupertinoSwitch(
              value: _online,
              activeTrackColor: const Color(0xFF4CB04F),
              onChanged: (value) => setState(() => _online = value),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({required this.label, required this.trailing});

  final String label;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48, // keeps all rows evenly spaced
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.labelMedium.copyWith(
                color: context.colors.textPrimary,
              ),
            ),
          ),
          trailing,
        ],
      ),
    );
  }
}
