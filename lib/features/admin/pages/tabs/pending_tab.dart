import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_language.dart';
import '../../../../core/utils/app_text.dart';
import '../../../../models/app_user.dart';
import '../../../../services/app_data_providers.dart';
import '../../../../services/firebase_providers.dart';
import '../admin_providers.dart';
import '../../widgets/admin_common.dart';

/// Admin tab for approving:
/// 1. Category change requests (users with `requestedCategory` set)
/// 2. Secondary workplace requests (users with `requestedSecondaryWorkplaceId` set)
class PendingTab extends ConsumerStatefulWidget {
  const PendingTab({super.key});

  @override
  ConsumerState<PendingTab> createState() => _PendingTabState();
}

class _PendingTabState extends ConsumerState<PendingTab> {
  // ── Category Approval Helpers ──────────────────────────────────────────

  List<AppUser> _categoryRequests(List<AppUser> users) {
    return users.where((u) => u.requestedCategory != null).toList();
  }

  Future<void> _approveCategory(AppUser user) async {
    final lang = ref.read(languageProvider);
    try {
      await ref.read(adminServiceProvider).updateUser(
        uid: user.uid,
        payload: <String, dynamic>{
          'category': user.requestedCategory,
          'requestedCategory': null,
          'approvedAt': DateTime.now().toIso8601String(),
          'approvedBy': ref.read(firebaseAuthProvider).currentUser?.uid,
          'status': 'active',
        },
      );
      await ref.read(adminServiceProvider).logActivity(
        action: 'approve_category',
        adminUid: ref.read(firebaseAuthProvider).currentUser?.uid ?? '',
        adminName: ref.read(currentUserProfileProvider).valueOrNull?.displayName ?? '',
        targetUid: user.uid,
        targetName: user.displayName,
        details: 'Category approved: ${user.requestedCategory}',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t(language: lang, ar: 'تمت الموافقة على الفئة.', en: 'Category approved.')),
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _rejectCategory(AppUser user) async {
    final lang = ref.read(languageProvider);
    try {
      await ref.read(adminServiceProvider).updateUser(
        uid: user.uid,
        payload: <String, dynamic>{
          'requestedCategory': null,
          'idCardUrl': null,
        },
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t(language: lang, ar: 'تم رفض طلب الفئة.', en: 'Category request rejected.')),
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  // ── Secondary Workplace Approval Helpers ──────────────────────────────

  List<AppUser> _secondaryWorkplaceRequests(List<AppUser> users) {
    return users.where((u) => u.requestedSecondaryWorkplaceId != null).toList();
  }

  Future<void> _approveSecondaryWorkplace(AppUser user) async {
    final lang = ref.read(languageProvider);
    try {
      await ref.read(adminServiceProvider).updateUser(
        uid: user.uid,
        payload: <String, dynamic>{
          'secondaryWorkplaceId': user.requestedSecondaryWorkplaceId,
          'secondaryWorkplaceName': user.requestedSecondaryWorkplaceName,
          'secondaryWorkplaceType': user.requestedSecondaryWorkplaceType,
          'requestedSecondaryWorkplaceId': null,
          'requestedSecondaryWorkplaceName': null,
          'requestedSecondaryWorkplaceType': null,
          'requestedSecondaryWorkplaceIdCardUrl': null,
          'swpApprovedAt': DateTime.now().toIso8601String(),
        },
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t(language: lang, ar: 'تمت الموافقة على مكان العمل الإضافي.', en: 'Secondary workplace approved.')),
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _rejectSecondaryWorkplace(AppUser user) async {
    final lang = ref.read(languageProvider);
    try {
      await ref.read(adminServiceProvider).updateUser(
        uid: user.uid,
        payload: <String, dynamic>{
          'requestedSecondaryWorkplaceId': null,
          'requestedSecondaryWorkplaceName': null,
          'requestedSecondaryWorkplaceType': null,
          'requestedSecondaryWorkplaceIdCardUrl': null,
        },
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t(language: lang, ar: 'تم رفض طلب مكان العمل الإضافي.', en: 'Secondary workplace request rejected.')),
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  // ── Image Preview ─────────────────────────────────────────────────────

  void _showImagePreview(String url) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.contain,
                placeholder: (_, __) => const SizedBox(
                  height: 200,
                  child: Center(child: CircularProgressIndicator()),
                ),
                errorWidget: (_, __, ___) => const Icon(Icons.broken_image, size: 64, color: Colors.white38),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final usersAsync = ref.watch(adminUsersProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return usersAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
      data: (users) {
        final categoryReqs = _categoryRequests(users);
        final secondaryReqs = _secondaryWorkplaceRequests(users);

        if (categoryReqs.isEmpty && secondaryReqs.isEmpty) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              EmptyState(
                emoji: '✅',
                message: t(language: lang, ar: 'لا توجد طلبات معلقة.', en: 'No pending requests.'),
              ),
            ],
          );
        }

        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(adminUsersProvider),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ── Section: Category Approvals ──────────────────────────
              if (categoryReqs.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(children: [
                    Text('👤', style: TextStyle(fontSize: 18, color: colorScheme.primary)),
                    const SizedBox(width: 8),
                    Text(
                      t(language: lang, ar: 'طلبات تغيير الفئة (${categoryReqs.length})', en: 'Category Requests (${categoryReqs.length})'),
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ]),
                ),
                ...categoryReqs.map((user) => _buildCategoryCard(user, lang, theme, colorScheme)),
                const SizedBox(height: 24),
              ],

              // ── Section: Secondary Workplace Approvals ──────────────
              if (secondaryReqs.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(children: [
                    Text('🏢', style: TextStyle(fontSize: 18, color: colorScheme.primary)),
                    const SizedBox(width: 8),
                    Text(
                      t(language: lang, ar: 'طلبات أماكن العمل الإضافية (${secondaryReqs.length})', en: 'Secondary Workplace Requests (${secondaryReqs.length})'),
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ]),
                ),
                ...secondaryReqs.map((user) => _buildSecondaryCard(user, lang, theme, colorScheme)),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildCategoryCard(AppUser user, AppLanguage lang, ThemeData theme, ColorScheme colorScheme) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colorScheme.primary.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.displayName, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Row(children: [
                    AppBadge(label: user.category ?? '-', color: AppColors.darkText2),
                    const SizedBox(width: 6),
                    Icon(Icons.arrow_forward, size: 14, color: colorScheme.primary),
                    const SizedBox(width: 6),
                    AppBadge(label: user.requestedCategory ?? '', color: colorScheme.primary),
                  ]),
                  if (user.nid != null) ...[
                    const SizedBox(height: 4),
                    Text('NID: ${user.nid}', style: theme.textTheme.labelSmall?.copyWith(color: AppColors.darkText3)),
                  ],
                  if (user.email != null) ...[
                    const SizedBox(height: 2),
                    Text(user.email!, style: theme.textTheme.labelSmall?.copyWith(color: AppColors.darkText3)),
                  ],
                ],
              ),
            ),
            if (user.idCardUrl != null)
              GestureDetector(
                onTap: () => _showImagePreview(user.idCardUrl!),
                child: Container(
                  width: 64, height: 64,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colorScheme.primary.withValues(alpha: 0.3)),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: CachedNetworkImage(
                      imageUrl: user.idCardUrl!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => const Center(child: Icon(Icons.image_outlined, color: Colors.white24)),
                      errorWidget: (_, __, ___) => const Center(child: Icon(Icons.broken_image, color: Colors.white24)),
                    ),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.close, size: 16),
                label: Text(t(language: lang, ar: 'رفض', en: 'Reject')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.red,
                  side: BorderSide(color: AppColors.red.withValues(alpha: 0.4)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => _rejectCategory(user),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                icon: const Icon(Icons.check, size: 16),
                label: Text(t(language: lang, ar: 'موافقة', en: 'Approve')),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.green,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => _approveCategory(user),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildSecondaryCard(AppUser user, AppLanguage lang, ThemeData theme, ColorScheme colorScheme) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.yellow.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.displayName, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(
                    '${user.requestedSecondaryWorkplaceName ?? ''} (${user.requestedSecondaryWorkplaceType ?? ''})',
                    style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.primary),
                  ),
                  if (user.workplaceName != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        '${t(language: lang, ar: 'الرئيسي:', en: 'Main:')} ${user.workplaceName}',
                        style: theme.textTheme.labelSmall?.copyWith(color: AppColors.darkText3),
                      ),
                    ),
                ],
              ),
            ),
            if (user.requestedSecondaryWorkplaceIdCardUrl != null)
              GestureDetector(
                onTap: () => _showImagePreview(user.requestedSecondaryWorkplaceIdCardUrl!),
                child: Container(
                  width: 64, height: 64,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.yellow.withValues(alpha: 0.3)),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: CachedNetworkImage(
                      imageUrl: user.requestedSecondaryWorkplaceIdCardUrl!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => const Center(child: Icon(Icons.image_outlined, color: Colors.white24)),
                      errorWidget: (_, __, ___) => const Center(child: Icon(Icons.broken_image, color: Colors.white24)),
                    ),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.close, size: 16),
                label: Text(t(language: lang, ar: 'رفض', en: 'Reject')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.red,
                  side: BorderSide(color: AppColors.red.withValues(alpha: 0.4)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => _rejectSecondaryWorkplace(user),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                icon: const Icon(Icons.check, size: 16),
                label: Text(t(language: lang, ar: 'موافقة', en: 'Approve')),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.green,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => _approveSecondaryWorkplace(user),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}
