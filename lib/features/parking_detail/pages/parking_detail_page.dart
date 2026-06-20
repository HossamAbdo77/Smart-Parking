import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../models/location_model.dart';
import '../../../services/app_data_providers.dart';

/// Full-screen parking location detail page.
/// Accepts a [locationId] path parameter.
class ParkingDetailPage extends ConsumerWidget {
  final String locationId;

  const ParkingDetailPage({super.key, required this.locationId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final locationsAsync = ref.watch(locationsProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.darkAccent : AppColors.lightAccent;

    return locationsAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(e.toString())),
      ),
      data: (locations) {
        final location = locations.where((l) => l.id == locationId).firstOrNull;
        if (location == null) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(
              child: Text(
                t(language: lang, ar: 'لم يُعثر على الموقع', en: 'Location not found'),
              ),
            ),
          );
        }

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              // ── Hero App Bar ────────────────────────────────────────────
              SliverAppBar(
                expandedHeight: 240,
                pinned: true,
                flexibleSpace: FlexibleSpaceBar(
                  title: Text(
                    location.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Abstract gradient background instead of a map
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: isDark
                                ? [
                                    AppColors.darkBg2,
                                    AppColors.darkAccent.withValues(alpha: 0.15),
                                    AppColors.darkBg,
                                  ]
                                : [
                                    AppColors.lightBg2,
                                    accentColor.withValues(alpha: 0.1),
                                    AppColors.lightBg,
                                  ],
                          ),
                        ),
                      ),
                      // Animated parking icon
                      Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    accentColor,
                                    isDark ? AppColors.darkAccentD : AppColors.lightAccentD,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: [
                                  BoxShadow(
                                    color: accentColor
                                        .withValues(alpha: 0.3),
                                    blurRadius: 24,
                                    spreadRadius: 4,
                                  ),
                                ],
                              ),
                              child: const Center(
                                child: Text(
                                  '🅿️',
                                  style: TextStyle(fontSize: 40),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: (isDark ? AppColors.darkBg2 : AppColors.lightBg2).withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                location.type.toUpperCase(),
                                style: TextStyle(
                                  color: accentColor,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 10,
                                  letterSpacing: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Bottom gradient overlay
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: Container(
                          height: 80,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                isDark
                                    ? AppColors.darkBg
                                    : AppColors.lightBg,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Content ──────────────────────────────────────────────────
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Stats row
                    Row(
                      children: [
                        Expanded(
                          child: _StatChip(
                            emoji: '👔',
                            label: t(
                              language: lang,
                              ar: 'مواقف الموظفين',
                              en: 'Employee Slots',
                            ),
                            value: '${location.employeeSlots}',
                            color: accentColor,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatChip(
                            emoji: '👤',
                            label: t(
                              language: lang,
                              ar: 'مواقف الزوار',
                              en: 'Visitor Slots',
                            ),
                            value: '${location.visitorSlots}',
                            color: AppColors.green,
                          ),
                        ),
                      ],
                    )
                        .animate()
                        .fadeIn(duration: 400.ms)
                        .slideY(begin: 0.1, duration: 400.ms, curve: Curves.easeOut),

                    const SizedBox(height: 16),

                    // Total slots
                    GlassCard(
                      padding: const EdgeInsets.all(16),
                      borderRadius: BorderRadius.circular(16),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Center(
                              child: Text('🅿️', style: TextStyle(fontSize: 22)),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t(
                                    language: lang,
                                    ar: 'إجمالي المواقف',
                                    en: 'Total Capacity',
                                  ),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: isDark
                                        ? AppColors.darkText2
                                        : AppColors.lightText2,
                                  ),
                                ),
                                Text(
                                  '${location.employeeSlots + location.visitorSlots} ${t(language: lang, ar: 'موقف', en: 'slots')}',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: accentColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Availability indicator
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.green.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: AppColors.green.withValues(alpha: 0.3)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: AppColors.green,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  t(
                                    language: lang,
                                    ar: 'متاح',
                                    en: 'Available',
                                  ),
                                  style: const TextStyle(
                                    color: AppColors.green,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                        .animate(delay: 80.ms)
                        .fadeIn(duration: 400.ms)
                        .slideY(begin: 0.1, duration: 400.ms, curve: Curves.easeOut),

                    const SizedBox(height: 16),

                    // Employee slots grid
                    Text(
                      t(
                        language: lang,
                        ar: '👔 مواقف الموظفين',
                        en: '👔 Employee Slots',
                      ),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    )
                        .animate(delay: 120.ms)
                        .fadeIn(duration: 350.ms),

                    const SizedBox(height: 10),

                    _SlotGrid(
                      location: location,
                      isEmployee: true,
                    )
                        .animate(delay: 160.ms)
                        .fadeIn(duration: 400.ms)
                        .slideY(begin: 0.08, duration: 400.ms, curve: Curves.easeOut),

                    const SizedBox(height: 16),

                    // Visitor slots grid
                    Text(
                      t(
                        language: lang,
                        ar: '👤 مواقف الزوار',
                        en: '👤 Visitor Slots',
                      ),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    )
                        .animate(delay: 200.ms)
                        .fadeIn(duration: 350.ms),

                    const SizedBox(height: 10),

                    _SlotGrid(
                      location: location,
                      isEmployee: false,
                    )
                        .animate(delay: 240.ms)
                        .fadeIn(duration: 400.ms)
                        .slideY(begin: 0.08, duration: 400.ms, curve: Curves.easeOut),

                    const SizedBox(height: 24),

                    // Location info
                    GlassCard(
                      padding: const EdgeInsets.all(16),
                      borderRadius: BorderRadius.circular(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t(
                              language: lang,
                              ar: 'معلومات الموقع',
                              en: 'Location Info',
                            ),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _InfoRow(
                            icon: Icons.location_on_rounded,
                            label: t(language: lang, ar: 'النوع', en: 'Type'),
                            value: location.type,
                          ),
                          _InfoRow(
                            icon: Icons.business_rounded,
                            label: t(language: lang, ar: 'الاسم', en: 'Name'),
                            value: location.name,
                          ),
                          _InfoRow(
                            icon: Icons.grid_on_rounded,
                            label:
                                t(language: lang, ar: 'المعرّف', en: 'Location ID'),
                            value: location.id,
                            isCode: true,
                          ),
                        ],
                      ),
                    )
                        .animate(delay: 280.ms)
                        .fadeIn(duration: 400.ms)
                        .slideY(begin: 0.08, duration: 400.ms, curve: Curves.easeOut),
                  ]),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Slot visual grid ─────────────────────────────────────────────────────────

class _SlotGrid extends StatelessWidget {
  final LocationModel location;
  final bool isEmployee;

  const _SlotGrid({required this.location, required this.isEmployee});

  @override
  Widget build(BuildContext context) {
    final total = isEmployee ? location.employeeSlots : location.visitorSlots;
    final prefix = isEmployee ? 'E' : 'V';
    final color = isEmployee ? AppColors.darkAccent : AppColors.green;

    if (total == 0) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.1)),
        ),
        child: Text(
          'No ${isEmployee ? 'employee' : 'visitor'} slots configured.',
          style: TextStyle(color: color.withValues(alpha: 0.6), fontSize: 12),
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.0,
      ),
      itemCount: min(total, 20), // max 20 displayed
      itemBuilder: (ctx, i) {
        final slotId = '$prefix${i + 1}';
        return Container(
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withValues(alpha: 0.25)),
          ),
          child: Center(
            child: Text(
              slotId,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: 10,
              ),
            ),
          ),
        );
      },
    );
  }
}

// ── Stat chip ────────────────────────────────────────────────────────────────

class _StatChip extends StatelessWidget {
  final String emoji;
  final String label;
  final String value;
  final Color color;

  const _StatChip({
    required this.emoji,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(height: 8),
          Text(
            value,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: isDark ? AppColors.darkText2 : AppColors.lightText2,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Info row ─────────────────────────────────────────────────────────────────

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isCode;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isCode = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: AppColors.darkAccent,
          ),
          const SizedBox(width: 10),
          Text(
            '$label:',
            style: theme.textTheme.bodySmall?.copyWith(
              color: isDark ? AppColors.darkText2 : AppColors.lightText2,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
                fontFamily: isCode ? 'JetBrainsMono' : null,
                color: isDark ? AppColors.darkText : AppColors.lightText,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
