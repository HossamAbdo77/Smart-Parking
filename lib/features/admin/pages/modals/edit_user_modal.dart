import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_language.dart';
import '../../../../core/utils/app_text.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../models/app_user.dart';
import '../../../../services/firebase_providers.dart';
import '../../controllers/admin_controller.dart';
import '../../widgets/admin_common.dart';

Future<void> showEditUserModal(
  BuildContext context,
  WidgetRef ref,
  AppUser user,
  AppLanguage lang,
  AppUser? currentAdmin,
  VoidCallback onSaved,
) async {
  final fnameCtrl = TextEditingController(text: user.fname ?? '');
  final lnameCtrl = TextEditingController(text: user.lname ?? '');
  final phoneCtrl = TextEditingController(text: user.phone ?? '');
  final nidCtrl = TextEditingController(text: user.nid ?? '');
  final emailCtrl = TextEditingController(text: user.email ?? '');
  final passwordCtrl = TextEditingController();
  String status = user.status ?? 'active';
  String category = user.category ?? 'student';
  String? newPhotoURL = user.photoURL;
  bool uploading = false;

  final bool isOwner = currentAdmin?.category == 'owner';
  final bool targetIsAdmin = user.category == 'admin' || user.category == 'owner';
  final bool targetIsOwner = user.category == 'owner';
  final bool canEditCategory = isOwner && !targetIsOwner;
  final bool canChangePassword = !targetIsAdmin || isOwner;

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx2, ss) {
        final theme = Theme.of(ctx2);
        final colorScheme = theme.colorScheme;

        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            t(language: lang, ar: '✏️ تعديل المستخدم', en: '✏️ Edit User'),
            style: theme.textTheme.titleMedium,
          ),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: colorScheme.primary.withValues(alpha: 0.15),
                        backgroundImage: newPhotoURL != null
                            ? NetworkImage(newPhotoURL!)
                            : null,
                        child: newPhotoURL == null
                            ? Text(
                                (user.fname?.isNotEmpty == true
                                        ? user.fname![0] : 'U')
                                    .toUpperCase(),
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                  color: colorScheme.primary,
                                ),
                              )
                            : null,
                      ),
                      if (!uploading)
                        Positioned(
                          bottom: 0, right: 0,
                          child: GestureDetector(
                            onTap: () async {
                              ss(() => uploading = true);
                              try {
                                final picker = ImagePicker();
                                final XFile? picked = await picker.pickImage(
                                  source: ImageSource.gallery,
                                  maxWidth: 512, maxHeight: 512,
                                );
                                if (picked != null) {
                                  final storage = ref.read(storageServiceProvider);
                                  final url = await storage.uploadAvatar(
                                    uid: user.uid, image: picked,
                                  );
                                  if (url != null) newPhotoURL = url;
                                }
                              } catch (_) {}
                              ss(() => uploading = false);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: colorScheme.primary,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.camera_alt,
                                  size: 16, color: Colors.black),
                            ),
                          ),
                        ),
                      if (uploading)
                        const Positioned.fill(
                          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(user.displayName,
                      style: theme.textTheme.titleSmall),
                  Text(user.email ?? '',
                      style: theme.textTheme.bodySmall),
                  const SizedBox(height: 16),
                  CustomTextField(
                      controller: fnameCtrl,
                      label: t(language: lang, ar: 'الاسم الأول', en: 'First Name')),
                  const SizedBox(height: 8),
                  CustomTextField(
                      controller: lnameCtrl,
                      label: t(language: lang, ar: 'الاسم الأخير', en: 'Last Name')),
                  const SizedBox(height: 8),
                  CustomTextField(
                      controller: nidCtrl,
                      label: t(language: lang, ar: 'الرقم القومي', en: 'National ID')),
                  const SizedBox(height: 8),
                  CustomTextField(
                      controller: phoneCtrl,
                      label: t(language: lang, ar: 'الهاتف', en: 'Phone'),
                      keyboardType: TextInputType.phone),
                  if (!targetIsOwner && (targetIsAdmin ? isOwner : false)) ...[
                    const SizedBox(height: 8),
                    CustomTextField(
                        controller: emailCtrl,
                        label: t(language: lang, ar: 'الإيميل', en: 'Email'),
                        keyboardType: TextInputType.emailAddress),
                  ],
                  if (canEditCategory) ...[
                    const SizedBox(height: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          t(language: lang, ar: 'نوع الحساب', en: 'Category'),
                          style: theme.textTheme.labelMedium,
                        ),
                        const SizedBox(height: 8),
                        ...['student', 'faculty', 'admin'].map((c) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: StatusOption(
                            label: c == 'student'
                                ? '🎓 ${t(language: lang, ar: 'طالب', en: 'Student')}'
                                : c == 'faculty'
                                    ? '👨‍🏫 ${t(language: lang, ar: 'دكتور', en: 'Faculty')}'
                                    : '⚙️ ${t(language: lang, ar: 'مشرف', en: 'Admin')}',
                            selected: category == c,
                            onTap: () => ss(() => category = c),
                            color: c == 'student' ? AppColors.green
                                : c == 'faculty' ? AppColors.yellow
                                : AppColors.red,
                          ),
                        )),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        t(language: lang, ar: 'حالة الحساب', en: 'Account Status'),
                        style: theme.textTheme.labelMedium,
                      ),
                      const SizedBox(height: 8),
                      ...['active', 'suspended', 'pending'].map((s) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: StatusOption(
                          label: s == 'active'
                              ? '✅ ${t(language: lang, ar: 'نشط', en: 'Active')}'
                              : s == 'suspended'
                                  ? '🚫 ${t(language: lang, ar: 'موقوف', en: 'Suspended')}'
                                  : '⏳ ${t(language: lang, ar: 'قيد المراجعة', en: 'Pending')}',
                          selected: status == s,
                          onTap: () => ss(() => status = s),
                          color: s == 'active' ? AppColors.green
                              : s == 'suspended' ? AppColors.red
                              : AppColors.yellow,
                        ),
                      )),
                    ],
                  ),
                  if (canChangePassword) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.orange.withValues(alpha: 0.2)),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text(
                          t(language: lang, ar: '🔑 تغيير كلمة المرور', en: '🔑 Change Password'),
                          style: theme.textTheme.titleSmall?.copyWith(color: AppColors.orange),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: passwordCtrl,
                          obscureText: true,
                          decoration: InputDecoration(
                            labelText: t(language: lang,
                                ar: 'كلمة مرور جديدة (اختياري)',
                                en: 'New Password (optional)'),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                          style: const TextStyle(fontSize: 13),
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: () async {
                            try {
                              await ref.read(cloudFunctionsServiceProvider).changeUserEmail(
                                targetUid: user.uid,
                                newEmail: emailCtrl.text.trim(),
                              );
                              if (!ctx2.mounted) return;
                              ScaffoldMessenger.of(ctx2).showSnackBar(
                                SnackBar(content: Text(t(language: lang,
                                    ar: 'تم إرسال رابط إعادة تعيين.', en: 'Reset link sent.'))));
                            } catch (e) {
                              if (!ctx2.mounted) return;
                              ScaffoldMessenger.of(ctx2).showSnackBar(
                                SnackBar(content: Text(e.toString())));
                            }
                          },
                          icon: const Icon(Icons.send, size: 16),
                          label: Text(
                            t(language: lang, ar: 'إرسال رابط إعادة التعيين',
                                en: 'Send Reset Link'),
                            style: const TextStyle(fontSize: 12, color: AppColors.orange),
                          ),
                        ),
                      ]),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx2),
              child: Text(t(language: lang, ar: 'إلغاء', en: 'Cancel')),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.pop(ctx2);
                try {
                  final payload = <String, dynamic>{
                    'fname': fnameCtrl.text.trim(),
                    'lname': lnameCtrl.text.trim(),
                    'phone': phoneCtrl.text.trim(),
                    'nid': nidCtrl.text.trim(),
                    'status': status,
                    if (newPhotoURL != null && newPhotoURL != user.photoURL)
                      'photoURL': newPhotoURL,
                  };
                  if (canEditCategory) payload['category'] = category;
                  if (canEditCategory && !targetIsAdmin && emailCtrl.text.trim() != (user.email ?? '')) {
                    payload['email'] = emailCtrl.text.trim();
                    await ref.read(cloudFunctionsServiceProvider).changeUserEmail(
                      targetUid: user.uid,
                      newEmail: emailCtrl.text.trim(),
                    );
                  }
                  if (passwordCtrl.text.length >= 8) {
                    await ref.read(cloudFunctionsServiceProvider).changeUserPassword(
                      targetUid: user.uid,
                      newPassword: passwordCtrl.text,
                    );
                    payload['forceLogout'] = true;
                    payload['forceLogoutReason'] = t(language: lang,
                        ar: 'تم تغيير كلمة المرور بواسطة الإدارة.',
                        en: 'Password changed by admin.');
                  }
                  if (payload.containsKey('email') ||
                      payload.containsKey('nid') ||
                      payload.containsKey('forceLogout')) {
                    payload['forceLogout'] = true;
                    payload['forceLogoutReason'] ??= t(language: lang,
                        ar: 'تم تعديل بياناتك بواسطة الإدارة.',
                        en: 'Your data was updated by admin.');
                  }
                  await ref.read(adminControllerProvider.notifier)
                      .updateUser(uid: user.uid, payload: payload);
                  onSaved();
                } catch (e) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.toString())));
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.darkAccent,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(t(language: lang, ar: '💾 حفظ', en: '💾 Save'),
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        );
      },
    ),
  );
  fnameCtrl.dispose();
  lnameCtrl.dispose();
  phoneCtrl.dispose();
  nidCtrl.dispose();
  emailCtrl.dispose();
  passwordCtrl.dispose();
}
