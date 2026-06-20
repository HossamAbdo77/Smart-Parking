import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_language.dart';
import '../../../../core/utils/app_text.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../models/app_user.dart';
import '../../../../services/firebase_providers.dart';
import 'payment_overlay.dart';

class RechargeModal extends ConsumerStatefulWidget {
  const RechargeModal({super.key, required this.user});

  final AppUser user;

  @override
  ConsumerState<RechargeModal> createState() => _RechargeModalState();
}

class _RechargeModalState extends ConsumerState<RechargeModal> {
  final _amountCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  String _ewType = 'vf_cash';
  bool _loading = false;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _selectEW(String type) {
    setState(() => _ewType = type);
  }

  Future<void> _confirm() async {
    final lang = ref.read(languageProvider);
    final L = lang == AppLanguage.ar;
    final amount = int.tryParse(_amountCtrl.text.trim()) ?? 0;
    final phone = _phoneCtrl.text.trim();

    if (amount < 5 || amount > 10000) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(L ? 'أدخل مبلغاً صحيحاً (5 — 10000 جنيه).' : 'Enter a valid amount (5–10000 EGP).'),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }
    if (phone.length < 11) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(L ? 'أدخل رقم المحفظة كاملاً (11 رقم).' : 'Enter full mobile wallet number (11 digits).'),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }

    setState(() => _loading = true);

    try {
      final sha7nawy = ref.read(sha7nawyServiceProvider);
      final ewResult = await sha7nawy.createPayment(
        amount: amount,
        phone: phone,
        method: _ewType,
        details: 'شحن محفظة Smart Parking',
        client: widget.user.email ?? widget.user.uid,
      );

      if (!ewResult.success) {
        setState(() => _loading = false);
        String msg;
        if (ewResult.isRateLimit) {
          final w = ewResult.waitSecs;
          msg = w != null
              ? (L
                  ? '⏳ انتظر ${w >= 60 ? (w / 60).ceil().toString() + " دقيقة" : "$w ثانية"} أو غيّر رقم المحفظة.'
                  : '⏳ Wait ${w >= 60 ? "${(w / 60).ceil()}min" : "${w}s"} or use another number.')
              : (L
                  ? '⏳ في طلب سابق لسه معلق، انتظر دقيقتين.'
                  : '⏳ Previous request still pending, wait 2 min.');
        } else {
          msg = ewResult.message.isNotEmpty
              ? ewResult.message
              : (L ? 'فشل طلب الدفع.' : 'Payment request failed.');
        }
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(msg),
          backgroundColor: Colors.orange.shade700,
          behavior: SnackBarBehavior.floating,
        ));
        return;
      }

      if (!mounted) return;
      final confirmed = await PaymentOverlay.show(
        context: context,
        method: _ewType,
        onWait: () => sha7nawy.waitForConfirmation(ewResult.refCode!),
      );

      if (!confirmed) {
        setState(() => _loading = false);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(L ? 'انتهت مهلة التأكيد أو رُفض الدفع.' : 'Payment timed out or rejected.'),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ));
        return;
      }

      final userService = ref.read(userServiceProvider);
      final firestore = ref.read(firestoreProvider);
      final oldBal = widget.user.walletBalance ?? 0;
      final newBal = oldBal + amount;
      final suspicious = newBal >= AppConstants.walletLimit;

      await Future.wait([
        userService.updateUser(
          uid: widget.user.uid,
          data: <String, dynamic>{
            'walletBalance': newBal,
            if (suspicious) 'status': 'suspended',
            if (suspicious) 'suspendReason': 'wallet_limit_exceeded',
            if (suspicious) 'suspendedAt': DateTime.now().toIso8601String(),
          },
        ),
        firestore.collection('walletLogs').add(<String, dynamic>{
          'uid': widget.user.uid,
          'amount': amount,
          'type': 'ewallet_recharge',
          'method': _ewType,
          'phone': phone,
          'timestamp': DateTime.now().toIso8601String(),
          'balanceAfter': newBal,
          'suspicious': suspicious,
        }),
      ]);

      if (!mounted) return;
      Navigator.pop(context, amount);
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('$e'),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final L = lang == AppLanguage.ar;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkText3 : AppColors.lightText3,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(children: [
              const Text('📱', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 8),
              Text(
                L ? 'شحن المحفظة' : 'Top Up Wallet',
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
            ]),
            const SizedBox(height: 20),

            // Amount
            _FieldLabel(
              label: L ? 'المبلغ (جنيه)' : 'Amount (EGP)',
              lang: lang,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              decoration: _inputDecoration(
                hint: L ? 'مثلاً: 100' : 'e.g. 100',
                cs: cs,
              ),
            ),
            const SizedBox(height: 16),

            // Phone
            _FieldLabel(
              label: L ? 'رقم المحفظة الإلكترونية' : 'Mobile Wallet Number',
              lang: lang,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              maxLength: 11,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              decoration: _inputDecoration(
                hint: '01012345678',
                cs: cs,
              ),
              onChanged: (v) {
                final digits = v.replaceAll(RegExp(r'\D'), '');
                if (digits != v) {
                  _phoneCtrl.value = TextEditingValue(
                    text: digits,
                    selection: TextSelection.collapsed(offset: digits.length),
                  );
                }
              },
            ),
            const SizedBox(height: 16),

            // Wallet type
            _FieldLabel(
              label: L ? 'نوع المحفظة' : 'Wallet Type',
              lang: lang,
            ),
            const SizedBox(height: 8),
            Row(children: [
              _EWChip(
                label: '📲 Vodafone Cash',
                selected: _ewType == 'vf_cash',
                onTap: () => _selectEW('vf_cash'),
                theme: theme,
              ),
              const SizedBox(width: 6),
              _EWChip(
                label: '🟠 Orange Cash',
                selected: _ewType == 'or_cash',
                onTap: () => _selectEW('or_cash'),
                theme: theme,
              ),
              const SizedBox(width: 6),
              _EWChip(
                label: '🔵 Etisalat Cash',
                selected: _ewType == 'et_cash',
                onTap: () => _selectEW('et_cash'),
                theme: theme,
              ),
            ]),
            const SizedBox(height: 16),

            // Note
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.green.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.green.withValues(alpha: 0.15)),
              ),
              child: Row(children: [
                const Text('⚡', style: TextStyle(fontSize: 16)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    L
                        ? 'سيصلك طلب تأكيد الدفع على هاتفك فور الضغط على شحن الآن'
                        : 'A payment confirmation request will be sent to your phone',
                    style: TextStyle(
                      fontSize: 11,
                      color: cs.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 20),

            // Actions
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    L ? 'إلغاء' : 'Cancel',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: CustomButton(
                  text: _loading
                      ? ''
                      : (L ? 'شحن الآن 💰' : 'Top Up Now 💰'),
                  isLoading: _loading,
                  onPressed: _loading ? null : _confirm,
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

InputDecoration _inputDecoration({required String hint, required ColorScheme cs}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: cs.onSurface.withValues(alpha: 0.3), fontSize: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: cs.outline),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: cs.outline.withValues(alpha: 0.5)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: cs.primary, width: 2),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label, required this.lang});
  final String label;
  final AppLanguage lang;

  @override
  Widget build(BuildContext context) {
    return Text(label,
        style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Theme.of(context)
                .textTheme
                .bodySmall
                ?.color
                ?.withValues(alpha: 0.8)));
  }
}

class _EWChip extends StatelessWidget {
  const _EWChip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.theme,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final color = theme.colorScheme.primary;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? color.withValues(alpha: 0.12)
                : theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? color
                  : theme.colorScheme.onSurface.withValues(alpha: 0.2),
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              color: selected ? color : null,
            ),
          ),
        ),
      ),
    );
  }
}
