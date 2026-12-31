/// AgriVision NTB - Gamification Widgets
/// Widget untuk menampilkan badge, level, dan XP
library;

import 'package:flutter/material.dart' hide Badge;

import '../config/app_theme.dart';
import '../models/gamification.dart';
import 'common_widgets.dart';

/// Level, XP and how far the next level is.
class LevelProgressCard extends StatelessWidget {
  final GamificationData data;
  final VoidCallback? onTap;

  const LevelProgressCard({super.key, required this.data, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isMax = data.level == FarmerLevel.petaniMaster;
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(data.level.icon, size: 30, color: c.green),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  data.level.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text('${data.totalXP} XP', style: TextStyle(color: c.muted)),
            ],
          ),
          const SizedBox(height: 14),
          LinearProgressIndicator(
            value: data.progressToNextLevel,
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
            backgroundColor: c.sunk,
            color: AppTheme.riceYellow,
          ),
          const SizedBox(height: 8),
          Text(
            isMax
                ? 'Level tertinggi'
                : '${data.xpToNextLevel} XP lagi ke level berikutnya',
            style: TextStyle(fontSize: 14, color: c.muted),
          ),
        ],
      ),
    );
  }
}

/// Grid untuk menampilkan badge
class BadgeGrid extends StatelessWidget {
  final List<Badge> badges;
  final bool showLocked;
  final Function(Badge)? onBadgeTap;

  const BadgeGrid({
    super.key,
    required this.badges,
    this.showLocked = true,
    this.onBadgeTap,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        childAspectRatio: 0.72,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: badges.length,
      itemBuilder: (context, index) {
        final badge = badges[index];
        return BadgeItem(badge: badge, onTap: () => onBadgeTap?.call(badge));
      },
    );
  }
}

/// Round medal: rice yellow once it is earned, an outline before that.
class BadgeMedal extends StatelessWidget {
  final Badge badge;
  final double size;
  final bool? unlocked;

  const BadgeMedal({
    super.key,
    required this.badge,
    this.size = 56,
    this.unlocked,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final earned = unlocked ?? badge.isUnlocked;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: earned ? AppTheme.riceYellow : null,
        shape: BoxShape.circle,
        border: earned ? null : Border.all(color: c.line, width: 1.5),
      ),
      child: Icon(
        earned ? badge.icon : Icons.lock_outline,
        size: size * (earned ? 0.5 : 0.36),
        color: earned ? AppTheme.onRice : c.muted,
      ),
    );
  }
}

/// Single badge item
class BadgeItem extends StatelessWidget {
  final Badge badge;
  final VoidCallback? onTap;

  const BadgeItem({super.key, required this.badge, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BadgeMedal(badge: badge),
          const SizedBox(height: 6),
          Flexible(
            child: Text(
              badge.name,
              style: TextStyle(
                fontSize: 12,
                height: 1.2,
                color: badge.isUnlocked ? c.text : c.muted,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Dialog untuk menampilkan detail badge
class BadgeDetailDialog extends StatelessWidget {
  final Badge badge;

  const BadgeDetailDialog({super.key, required this.badge});

  @override
  Widget build(BuildContext context) => _BadgeDialog(
    medal: BadgeMedal(badge: badge, size: 84),
    title: badge.name,
    message: badge.description,
    detail: badge.isUnlocked && badge.unlockedAt != null
        ? 'Diraih pada ${_formatDate(badge.unlockedAt!)}'
        : '+${badge.xpReward} XP',
    button: 'Tutup',
  );

  String _formatDate(DateTime date) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Ags',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}

/// Popup notifikasi ketika dapat badge baru
class BadgeUnlockedPopup extends StatelessWidget {
  final Badge badge;

  const BadgeUnlockedPopup({super.key, required this.badge});

  static void show(BuildContext context, Badge badge) {
    showDialog<void>(
      context: context,
      builder: (_) => BadgeUnlockedPopup(badge: badge),
    );
  }

  @override
  Widget build(BuildContext context) => _BadgeDialog(
    medal: BadgeMedal(badge: badge, size: 84, unlocked: true),
    title: 'Badge baru: ${badge.name}',
    message: badge.description,
    detail: '+${badge.xpReward} XP',
    button: 'Lanjut',
  );
}

/// Popup notifikasi ketika level up
class LevelUpPopup extends StatelessWidget {
  final FarmerLevel newLevel;

  const LevelUpPopup({super.key, required this.newLevel});

  static void show(BuildContext context, FarmerLevel newLevel) {
    showDialog<void>(
      context: context,
      builder: (_) => LevelUpPopup(newLevel: newLevel),
    );
  }

  @override
  Widget build(BuildContext context) => _BadgeDialog(
    medal: Icon(newLevel.icon, size: 64, color: context.colors.green),
    title: 'Naik level: ${newLevel.name}',
    message: 'Teruskan memeriksa dan mencatat lahan Anda.',
    button: 'Lanjut',
  );
}

class _BadgeDialog extends StatelessWidget {
  final Widget medal;
  final String title;
  final String message;
  final String? detail;
  final String button;

  const _BadgeDialog({
    required this.medal,
    required this.title,
    required this.message,
    required this.button,
    this.detail,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            medal,
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              message,
              style: TextStyle(fontSize: 15, color: c.muted),
              textAlign: TextAlign.center,
            ),
            if (detail != null) ...[
              const SizedBox(height: 10),
              Text(
                detail!,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
            const SizedBox(height: 22),
            PrimaryButton(
              text: button,
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// Stats row untuk menampilkan statistik gamification
class GamificationStatsRow extends StatelessWidget {
  final GamificationData data;

  const GamificationStatsRow({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget stat(String value, String label) => Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          Text(label, style: TextStyle(fontSize: 14, color: c.muted)),
        ],
      ),
    );
    return Row(
      children: [
        stat('${data.totalScans}', 'Scan'),
        stat('${data.scanStreak}', 'Hari beruntun'),
        stat('${data.unlockedBadgeIds.length}', 'Badge'),
        stat('${data.totalXP}', 'XP'),
      ],
    );
  }
}
