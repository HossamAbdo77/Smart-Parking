import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_language.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/app_parking_slot.dart';
import '../../../core/widgets/app_timer.dart';
import '../../../core/widgets/app_verify_banner.dart';
import '../../../core/widgets/app_settings_tiles.dart';
import '../../../core/widgets/app_user_avatar.dart';
import '../../../core/widgets/custom_text_field.dart'; 
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/floating_tab_bar.dart';
import '../../../core/widgets/glass_card.dart';

import '../../../models/app_user.dart';
import '../../../models/location_model.dart';
import '../../../models/queue_entry.dart';
import '../../../models/reservation.dart';
import '../../../models/subscription_model.dart';
import '../../../models/vehicle_model.dart';
import '../../../services/app_data_providers.dart';
import '../../../services/firebase_providers.dart';
import '../../auth/controllers/auth_controller.dart';
import '../controllers/dashboard_controller.dart';
import '../profile/profile_tab.dart';
import 'widgets/payment_overlay.dart';
import 'widgets/recharge_modal.dart';
import 'widgets/workplace_type_selector.dart';

// ─── Tab enum ─────────────────────────────────────────────────────────────────

enum _DashboardTab {
  overview(Icons.home_outlined, Icons.home, 'Overview', 'نظرة عامة', '🏠'),
  parking(Icons.local_parking_outlined, Icons.local_parking, 'Book', 'احجز', '🅿️'),
  vehicles(Icons.directions_car_outlined, Icons.directions_car, 'Vehicles', 'سياراتي', '🚗'),
  history(Icons.history_outlined, Icons.history, 'History', 'سجل', '📋'),
  subscription(Icons.star_outline, Icons.star, 'Plan', 'باقة', '⭐'),
  profile(Icons.person_outline, Icons.person, 'Profile', 'حسابي', '👤');

  const _DashboardTab(this.icon, this.activeIcon, this.en, this.ar, this.emoji);

  final IconData icon;
  final IconData activeIcon;
  final String en;
  final String ar;
  final String emoji;
}

// ─── Main Page ────────────────────────────────────────────────────────────────

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  final TextEditingController _fnameController = TextEditingController();
  final TextEditingController _lnameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _vehicleController = TextEditingController();
  final TextEditingController _newVehiclePlateController = TextEditingController();
  final TextEditingController _newVehicleModelController = TextEditingController();
  final TextEditingController _newVehicleColorController = TextEditingController();
  final TextEditingController _newVehicleDescController = TextEditingController();

  String? _profileBoundUid;
  bool _handlingForceLogout = false;
  bool _vehicleSaving = false;

  Stream<List<Reservation>>? _activeReservationsStream;
  String? _lastLocationId;

  @override
  void dispose() {
    _fnameController.dispose();
    _lnameController.dispose();
    _phoneController.dispose();
    _vehicleController.dispose();
    _newVehiclePlateController.dispose();
    _newVehicleModelController.dispose();
    _newVehicleColorController.dispose();
    _newVehicleDescController.dispose();
    super.dispose();
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  List<VehicleModel> _readVehicles(AppUser user) {
    final List<VehicleModel> fromList =
        (user.vehicles ?? <Map<String, dynamic>>[])
            .map((Map<String, dynamic> e) => VehicleModel.fromMap(e))
            .where((VehicleModel e) => e.plate.trim().isNotEmpty)
            .toList();
    if (fromList.isNotEmpty) return fromList;
    if ((user.vehicle ?? '').trim().isNotEmpty) {
      return <VehicleModel>[
        VehicleModel(
          id: 'main',
          plate: user.vehicle!.trim(),
          model: user.carModel,
          color: user.carColor,
          desc: 'Primary',
        ),
      ];
    }
    return <VehicleModel>[];
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'active': return 'Active';
      case 'cancelled': return 'Cancelled';
      case 'pending_payment': return 'Pending Payment';
      case 'suspended': return 'Suspended';
      default: return status;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'active': return AppColors.green;
      case 'cancelled': return AppColors.red;
      case 'pending_payment': return AppColors.yellow;
      default: return AppColors.darkText2;
    }
  }

  String _shortSlot(String slotId) => slotId.split('_').last;

  String _formatDate(DateTime value) =>
      DateFormat('yyyy-MM-dd – HH:mm').format(value.toLocal());

  String _daysRemainingText(String endDateIso, AppLanguage lang) {
    final Duration diff = DateTime.parse(endDateIso).difference(DateTime.now());
    if (diff.isNegative) return t(language: lang, ar: 'انتهت', en: 'Expired');
    return '${diff.inDays} ${t(language: lang, ar: 'يوم متبقي', en: 'days left')}';
  }

  String _countdownText(DateTime end) {
    final Duration diff = end.difference(DateTime.now());
    if (diff.isNegative) return 'Expired';
    final int h = diff.inHours;
    final int m = diff.inMinutes.remainder(60);
    if (h > 0) return '${h}h ${m.toString().padLeft(2, '0')}m';
    final int s = diff.inSeconds.remainder(60);
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  List<String> _slotIdsForLocation(LocationModel location, {required String type}) {
    int total;
    String prefix;
    switch (type) {
      case 'employee':
        total = max(0, location.employeeSlots);
        prefix = 'E';
        break;
      case 'student':
        total = max(0, location.studentSlots);
        prefix = 'S';
        break;
      default:
        total = max(0, location.visitorSlots);
        prefix = 'V';
    }
    return List<String>.generate(total, (int i) => '${location.id}_$prefix${i + 1}');
  }

  bool _isUserAffiliated(AppUser user, LocationModel loc) {
    if (user.isAdmin) return true;
    if (user.workplaceId == loc.id) return true;
    if (user.secondaryWorkplaceId == loc.id) return true;
    return false;
  }

  bool _canBookSlot(AppUser user, String slotType, LocationModel loc, {bool isPending = false}) {
    if (user.isAdmin) return true;
    if (isPending) return slotType == 'visitor';

    final bool isAffiliated = _isUserAffiliated(user, loc);
    final bool isStudent = user.category == 'student' || user.workplaceCategory == 'student' || user.secondaryWorkplaceCategory == 'student';
    final bool isUniversity = loc.isUniversity;

    switch (slotType) {
      case 'employee':
        if (isUniversity) return isAffiliated && (user.category != 'student' || user.workplaceCategory == 'employee');
        return isAffiliated;
      case 'student':
        return isAffiliated && (user.category == 'student' || user.workplaceCategory == 'student');
      case 'visitor':
        if (isUniversity) return !isAffiliated || isStudent;
        return !isAffiliated;
      default:
        return false;
    }
  }

  Future<void> _signOut() async {
    await ref.read(authControllerProvider.notifier).signOut();
    if (!mounted) return;
    context.go('/login');
  }

  Future<void> _onRefresh() async {
    ref.invalidate(myReservationsProvider);
    ref.invalidate(currentUserProfileProvider);
    ref.invalidate(locationsProvider);
    ref.invalidate(mySubscriptionProvider);
    ref.invalidate(myQueueProvider);
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }

  Future<void> _saveVehicleList(AppUser user, List<VehicleModel> list) async {
    setState(() => _vehicleSaving = true);
    try {
      await ref.read(userServiceProvider).updateUser(
        uid: user.uid,
        data: <String, dynamic>{
          'vehicles': list.map((VehicleModel e) => e.toMap()).toList(),
          if (list.isNotEmpty) 'vehicle': list.first.plate,
          if (list.isNotEmpty) 'carModel': list.first.model,
          if (list.isNotEmpty) 'carColor': list.first.color,
        },
      );
    } finally {
      if (mounted) setState(() => _vehicleSaving = false);
    }
  }

  Future<void> _addVehicle(AppUser user) async {
    final lang = ref.read(languageProvider);
    final String plate = _newVehiclePlateController.text.trim().toUpperCase();
    final String model = _newVehicleModelController.text.trim();
    final String color = _newVehicleColorController.text.trim();
    final String desc = _newVehicleDescController.text.trim();
    if (plate.isEmpty || model.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t(language: lang, ar: 'أدخل اللوحة والموديل.', en: 'Please enter plate and model.')),
      ));
      return;
    }
    final List<VehicleModel> current = _readVehicles(user);
    if (current.any((VehicleModel v) => v.plate.toUpperCase() == plate)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t(language: lang, ar: 'هذه السيارة موجودة بالفعل.', en: 'This vehicle already exists.')),
      ));
      return;
    }
    final List<VehicleModel> updated = <VehicleModel>[
      ...current,
      VehicleModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        plate: plate,
        model: model,
        color: color.isEmpty ? null : color,
        desc: desc.isEmpty ? null : desc,
      ),
    ];
    await _saveVehicleList(user, updated);
    _newVehiclePlateController.clear();
    _newVehicleModelController.clear();
    _newVehicleColorController.clear();
    _newVehicleDescController.clear();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(t(language: lang, ar: 'تمت إضافة السيارة.', en: 'Vehicle added successfully.')),
    ));
  }

  Future<void> _removeVehicle(AppUser user, VehicleModel vehicle) async {
    final List<VehicleModel> updated =
        _readVehicles(user).where((VehicleModel v) => v.id != vehicle.id).toList();
    await _saveVehicleList(user, updated);
  }

  Future<void> _saveProfile(AppUser user) async {
    final lang = ref.read(languageProvider);
    try {
      await ref.read(dashboardControllerProvider.notifier).saveProfile(
        user: user,
        fname: _fnameController.text.trim(),
        lname: _lnameController.text.trim(),
        phone: _phoneController.text.trim(),
        vehicle: _vehicleController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t(language: lang, ar: 'تم حفظ الملف الشخصي.', en: 'Profile saved successfully.')),
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _showSubscribeDialog(AppUser user) async {
    final lang = ref.read(languageProvider);
    String payment = 'wallet';
    String ewalletMethod = 'vf_cash';
    final TextEditingController ewalletController = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext ctx2, void Function(void Function()) ss) => AlertDialog(
          backgroundColor: Theme.of(ctx2).colorScheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            t(language: lang, ar: 'الاشتراك في Pro', en: 'Subscribe to Pro'),
            style: TextStyle(fontWeight: FontWeight.w900, color: Theme.of(ctx2).colorScheme.onSurface),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                t(language: lang,
                  ar: '150 جنيه / 30 يوم / 30 ساعة مجانية',
                  en: '150 EGP / 30 days / 30 free hours'),
                style: TextStyle(color: Theme.of(ctx2).colorScheme.onSurface.withValues(alpha: 0.7), fontSize: 13),
              ),
              const SizedBox(height: 14),

              // Payment methods: Wallet & E-Wallet only (matching knowyourspot)
              Wrap(spacing: 8, children: <Widget>[
                _PaymentChip(label: t(language: lang, ar: '👜 رصيدي', en: '👜 Wallet'),
                  selected: payment == 'wallet', onTap: () => ss(() { payment = 'wallet'; })),
                _PaymentChip(label: t(language: lang, ar: '📱 محفظة إلكترونية', en: '📱 E-Wallet'),
                  selected: payment == 'ewallet', onTap: () => ss(() { payment = 'ewallet'; })),
              ]),

              // E-Wallet fields
              if (payment == 'ewallet') ...[
                const SizedBox(height: 12),
                TextField(
                  controller: ewalletController,
                  keyboardType: TextInputType.number,
                  maxLength: 11,
                  decoration: InputDecoration(
                    labelText: t(language: lang, ar: '📱 رقم المحفظة', en: '📱 Wallet Number'),
                    hintText: '01012345678',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 8),
                Text(t(language: lang, ar: 'نوع المحفظة', en: 'Wallet Type'),
                  style: Theme.of(ctx2).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 6, children: <Widget>[
                  _PaymentChip(label: '📲 Vodafone Cash', selected: ewalletMethod == 'vf_cash',
                    onTap: () => ss(() => ewalletMethod = 'vf_cash')),
                  _PaymentChip(label: '🟠 Orange Cash', selected: ewalletMethod == 'or_cash',
                    onTap: () => ss(() => ewalletMethod = 'or_cash')),
                  _PaymentChip(label: '🔵 Etisalat Cash', selected: ewalletMethod == 'et_cash',
                    onTap: () => ss(() => ewalletMethod = 'et_cash')),
                ]),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.green.withValues(alpha: 0.15)),
                    color: AppColors.green.withValues(alpha: 0.06),
                  ),
                  child: Text(
                    t(language: lang, ar: '⚡ سيصلك طلب تأكيد الدفع على هاتفك', en: '⚡ Payment confirmation sent to your phone'),
                    style: TextStyle(color: AppColors.green, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],

              // Wallet balance notice
              if (payment == 'wallet') ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.green.withValues(alpha: 0.15)),
                    color: AppColors.green.withValues(alpha: 0.06),
                  ),
                  child: Row(children: <Widget>[
                    const Text('👜', style: TextStyle(fontSize: 14)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        t(language: lang,
                          ar: 'سيُخصم 150 جنيه من رصيد محفظتك. رصيدك الحالي: ${user.walletBalance ?? 0} جنيه',
                          en: '150 EGP will be deducted. Your balance: ${user.walletBalance ?? 0} EGP'),
                        style: TextStyle(color: (user.walletBalance ?? 0) >= 150 ? AppColors.green : AppColors.red, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ]),
                ),
              ],
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(ctx2),
              child: Text(t(language: lang, ar: 'إلغاء', en: 'Cancel')),
            ),
            FilledButton(
              onPressed: () async {
                if (payment == 'ewallet') {
                  final phone = ewalletController.text.trim();
                  if (phone.length < 11) {
                    if (!ctx2.mounted) return;
                    ScaffoldMessenger.of(ctx2).showSnackBar(SnackBar(
                      content: Text(t(language: lang, ar: 'أدخل رقم المحفظة كاملاً (11 رقم).', en: 'Enter full mobile wallet number.')),
                    ));
                    return;
                  }
                  final sha7nawy = ref.read(sha7nawyServiceProvider);
                  final ewResult = await sha7nawy.createPayment(
                    amount: AppConstants.proMonthlyPrice,
                    phone: phone,
                    method: ewalletMethod,
                    details: 'اشتراك باقة برو',
                    client: user.email ?? user.uid,
                  );
                  if (!ewResult.success) {
                    String errMsg;
                    if (ewResult.isRateLimit) {
                      final w = ewResult.waitSecs;
                      errMsg = w != null
                          ? (lang == 'ar'
                              ? '⏳ انتظر ${w >= 60 ? (w / 60).ceil().toString() + " دقيقة" : "$w ثانية"} أو غيّر رقم المحفظة.'
                              : '⏳ Wait ${w >= 60 ? "${(w / 60).ceil()}min" : "${w}s"} or use another number.')
                          : (lang == 'ar'
                              ? '⏳ في طلب سابق لسه معلق، انتظر دقيقتين.'
                              : '⏳ Previous request still pending, wait 2 min.');
                    } else {
                      errMsg = ewResult.message.isNotEmpty
                          ? ewResult.message
                          : (lang == 'ar' ? 'فشل طلب الدفع.' : 'Payment request failed.');
                    }
                    if (!ctx2.mounted) return;
                    ScaffoldMessenger.of(ctx2).showSnackBar(SnackBar(
                      content: Text(errMsg),
                      backgroundColor: Colors.orange.shade700,
                    ));
                    return;
                  }
                  if (!ctx2.mounted) return;
                  final confirmed = await PaymentOverlay.show(
                    context: ctx2,
                    method: ewalletMethod,
                    onWait: () => sha7nawy.waitForConfirmation(ewResult.refCode!),
                  );
                  if (!confirmed) return;
                }
                Navigator.pop(ctx2);
                try {
                  await ref.read(dashboardControllerProvider.notifier).subscribePro(
                    user: user, payment: payment);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(t(language: lang, ar: 'تم تفعيل باقة برو! 🎉', en: 'Pro plan activated! 🎉')),
                  ));
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.yellow,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(t(language: lang, ar: '🔥 فعّل', en: '🔥 Activate'),
                style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _cancelSubscription(AppUser user, SubscriptionModel sub) async {
    final lang = ref.read(languageProvider);
    final endDate = user.planEndDate != null
        ? DateFormat('yyyy-MM-dd').format(user.planEndDate!.toLocal())
        : '—';
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(t(language: lang, ar: 'إلغاء التجديد التلقائي', en: 'Cancel Auto-Renew')),
        content: Text(t(language: lang,
            ar: 'سيتم إلغاء التجديد التلقائي. ستبقى الباقة سارية حتى $endDate.',
            en: 'Auto-renewal will be cancelled. Your plan remains active until $endDate.')),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(t(language: lang, ar: 'لا', en: 'No')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            child: Text(t(language: lang, ar: 'نعم، إلغاء', en: 'Yes, Cancel')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(dashboardControllerProvider.notifier).cancelSubscription(sub.id, user.uid);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t(language: lang,
            ar: 'تم إلغاء التجديد التلقائي — الباقة سارية حتى $endDate',
            en: 'Auto-renew cancelled — plan active until $endDate')),
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  void _openRechargeModal(AppUser user) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => RechargeModal(user: user),
    ).then((amount) {
      if (amount != null && mounted) {
        ref.invalidate(currentUserProfileProvider);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            t(language: ref.read(languageProvider),
              ar: 'تم شحن $amount جنيه 🎉',
              en: 'Top up of $amount EGP successful 🎉'),
          ),
        ));
      }
    });
  }

  Future<void> _openBookingDialog({
    required AppUser user,
    required String slotId,
    required List<VehicleModel> vehicles,
    required SubscriptionModel? activeSubscription,
  }) async {
    final lang = ref.read(languageProvider);
    bool isOpen = false;
    int hours = 2;
    String payment = 'wallet';
    final TextEditingController _ewalletPhoneController = TextEditingController();
    String _ewalletMethod = 'vf_cash';
    VehicleModel? selectedVehicle = vehicles.isNotEmpty ? vehicles.first : null;

    int calculateCost() {
      if (isOpen) return 0;
      final bool hasPro = activeSubscription?.isValid == true && user.plan == 'pro';
      int cost = hours * AppConstants.fixedBookingPerHour;
      if (hasPro) {
        final int used = user.planHoursUsed ?? 0;
        final int free = (30 - used).clamp(0, 30);
        if (free >= hours) return 0;
        if (free > 0) return (hours - free) * AppConstants.fixedBookingPerHour;
      }
      return cost;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext ctx2, void Function(void Function()) ss) {
            final int cost = calculateCost();
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx2).viewInsets.bottom),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // Slot badge + title
                    Row(children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: Theme.of(ctx2).colorScheme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Theme.of(ctx2).colorScheme.primary.withValues(alpha: 0.3)),
                        ),
                        child: Text(_shortSlot(slotId),
                          style: TextStyle(
                            color: Theme.of(ctx2).colorScheme.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          )),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        t(language: lang, ar: 'تأكيد الحجز 🎉', en: 'Confirm Booking 🎉'),
                        style: Theme.of(ctx2).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                      ),
                    ]),
                    const SizedBox(height: 20),

                    // Vehicle picker
                    if (vehicles.isEmpty)
                      _EmptyStateCard(
                        icon: '🚗',
                        message: t(language: lang, ar: 'أضف سيارة أولاً.', en: 'Add a vehicle first.'),
                      )
                    else
                      DropdownButtonFormField<VehicleModel>(
                        value: selectedVehicle,
                        decoration: InputDecoration(
                          labelText: t(language: lang, ar: '🚗 اختار السيارة', en: '🚗 Select Vehicle'),
                        ),
                        items: vehicles.map((VehicleModel v) => DropdownMenuItem<VehicleModel>(
                          value: v,
                          child: Text('${v.plate}${v.model != null ? ' · ${v.model}' : ''}'),
                        )).toList(),
                        onChanged: (VehicleModel? v) => ss(() => selectedVehicle = v),
                      ),

                    const SizedBox(height: 20),

                    // Open / Fixed toggle
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(t(language: lang, ar: 'نوع الحجز', en: 'Booking Type'),
                          style: Theme.of(ctx2).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(children: <Widget>[
                      Expanded(child: _PaymentChip(
                        label: t(language: lang, ar: '⏰ محدد', en: '⏰ Fixed'),
                        selected: !isOpen,
                        onTap: () => ss(() => isOpen = false),
                      )),
                      const SizedBox(width: 8),
                      Expanded(child: _PaymentChip(
                        label: t(language: lang, ar: '🔓 مفتوح', en: '🔓 Open'),
                        selected: isOpen,
                        onTap: () => ss(() => isOpen = true),
                      )),
                    ]),

                    const SizedBox(height: 16),

                    if (!isOpen) ...<Widget>[
                      // Hours slider
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: Theme.of(ctx2).colorScheme.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Theme.of(ctx2).colorScheme.primary.withValues(alpha: 0.3)),
                            ),
                            child: Text('$hours h',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                                color: Theme.of(ctx2).colorScheme.primary,
                              )),
                          ),
                          Text(t(language: lang, ar: 'عدد الساعات', en: 'Number of Hours'),
                            style: Theme.of(ctx2).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
                        ],
                      ),
                      Slider(
                        min: 1, max: 12, value: hours.toDouble(), divisions: 11,
                        label: '$hours h',
                        onChanged: (double v) => ss(() => hours = v.round()),
                      ),
                    ] else
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Icon(Icons.lock_open, color: AppColors.green, size: 22),
                            Text(
                              t(language: lang, ar: 'حتى تلغي أنت الحجز', en: 'Until you cancel it'),
                              style: Theme.of(ctx2).textTheme.bodyMedium?.copyWith(
                                color: AppColors.green,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(height: 12),

                    // Payment chips
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        Text(t(language: lang, ar: 'طريقة الدفع', en: 'Payment Method'),
                          style: Theme.of(ctx2).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(children: <Widget>[
                      Expanded(child: _PaymentChip(
                        label: '👜 ${t(language: lang, ar: 'رصيدي', en: 'Wallet')}',
                        selected: payment == 'wallet',
                        onTap: () => ss(() => payment = 'wallet'),
                      )),
                      const SizedBox(width: 8),
                      Expanded(child: _PaymentChip(
                        label: '📱 ${t(language: lang, ar: 'محفظة إلكترونية', en: 'E-Wallet')}',
                        selected: payment == 'ewallet',
                        onTap: () => ss(() => payment = 'ewallet'),
                      )),
                    ]),

                    // E-Wallet fields
                    if (payment == 'ewallet') ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _ewalletPhoneController,
                        keyboardType: TextInputType.number,
                        maxLength: 11,
                        decoration: InputDecoration(
                          labelText: t(language: lang, ar: '📱 رقم المحفظة', en: '📱 Wallet Number'),
                          hintText: '01012345678',
                          counterText: '',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(t(language: lang, ar: 'نوع المحفظة', en: 'Wallet Type'),
                        style: Theme.of(ctx2).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Wrap(spacing: 6, runSpacing: 6, children: <Widget>[
                        _PaymentChip(
                          label: '📲 Vodafone Cash', selected: _ewalletMethod == 'vf_cash',
                          onTap: () => ss(() => _ewalletMethod = 'vf_cash')),
                        _PaymentChip(
                          label: '🟠 Orange Cash', selected: _ewalletMethod == 'or_cash',
                          onTap: () => ss(() => _ewalletMethod = 'or_cash')),
                        _PaymentChip(
                          label: '🔵 Etisalat Cash', selected: _ewalletMethod == 'et_cash',
                          onTap: () => ss(() => _ewalletMethod = 'et_cash')),
                      ]),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.green.withValues(alpha: 0.15)),
                          color: AppColors.green.withValues(alpha: 0.06),
                        ),
                        child: Text(
                          t(language: lang, ar: '⚡ سيصلك طلب تأكيد الدفع على هاتفك', en: '⚡ Payment confirmation sent to your phone'),
                          style: TextStyle(color: AppColors.green, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],

                    // Wallet balance hint
                    if (payment == 'wallet') ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.green.withValues(alpha: 0.15)),
                          color: AppColors.green.withValues(alpha: 0.06),
                        ),
                        child: Text(
                          '👜 ${lang == AppLanguage.ar ? 'رصيدك: ${user.walletBalance ?? 0} جنيه' : 'Balance: ${user.walletBalance ?? 0} EGP'}',
                          style: TextStyle(color: AppColors.green, fontWeight: FontWeight.w700, fontSize: 12),
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    // Cost summary
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isOpen
                            ? AppColors.green.withValues(alpha: 0.3)
                            : cost == 0
                              ? AppColors.green.withValues(alpha: 0.3)
                              : Theme.of(ctx2).colorScheme.primary.withValues(alpha: 0.3)),
                        color: (isOpen || cost == 0 ? AppColors.green : Theme.of(ctx2).colorScheme.primary)
                          .withValues(alpha: 0.08),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          isOpen
                            ? Row(children: <Widget>[
                                Icon(Icons.lock_open, size: 18, color: AppColors.green),
                                const SizedBox(width: 6),
                                Text(
                                  t(language: lang, ar: 'ادفع عند الإنهاء 🔒', en: 'Pay at completion 🔒'),
                                  style: Theme.of(ctx2).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.green,
                                  ),
                                ),
                              ])
                            : Text(
                                cost == 0
                                  ? t(language: lang, ar: 'مجاني (Pro) 🎉', en: 'Free (Pro) 🎉')
                                  : '$cost EGP',
                                style: Theme.of(ctx2).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  color: cost == 0 ? AppColors.green : Theme.of(ctx2).colorScheme.primary,
                                ),
                              ),
                          isOpen
                            ? const SizedBox.shrink()
                            : Text(
                                t(language: lang, ar: 'التكلفة المتوقعة', en: 'Expected Cost'),
                                style: Theme.of(ctx2).textTheme.bodySmall?.copyWith(
                                  color: Theme.of(ctx2).colorScheme.onSurface.withValues(alpha: 0.5)),
                              ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    Row(children: <Widget>[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx2),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          child: Text(t(language: lang, ar: 'إلغاء', en: 'Cancel')),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          icon: const Icon(Icons.check_circle_outline, size: 18),
                          label: Text(t(language: lang, ar: 'تأكيد 🎉', en: 'Confirm 🎉')),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: () async {
                            if (selectedVehicle == null) {
                              ScaffoldMessenger.of(ctx2).showSnackBar(SnackBar(
                                content: Text(t(language: lang, ar: 'اختر سيارة أولًا.', en: 'Please select a vehicle first.')),
                              ));
                              return;
                            }
                            if (payment == 'ewallet') {
                              final phone = _ewalletPhoneController.text.trim();
                              if (phone.length < 11) {
                                ScaffoldMessenger.of(ctx2).showSnackBar(SnackBar(
                                  content: Text(t(language: lang, ar: 'أدخل رقم المحفظة كاملاً (11 رقم).', en: 'Enter full mobile wallet number (11 digits).')),
                                ));
                                return;
                              }
                              final bookingCost = calculateCost();
                              if (bookingCost > 0) {
                                final sha7nawy = ref.read(sha7nawyServiceProvider);
                                final ewResult = await sha7nawy.createPayment(
                                  amount: bookingCost,
                                  phone: phone,
                                  method: _ewalletMethod,
                                  details: 'حجز مكان $slotId',
                                  client: user.email ?? user.uid,
                                );
                                if (!ewResult.success) {
                                  String errMsg;
                                  if (ewResult.isRateLimit) {
                                    final w = ewResult.waitSecs;
                                    errMsg = w != null
                                        ? (lang == 'ar'
                                            ? '⏳ انتظر ${w >= 60 ? (w / 60).ceil().toString() + " دقيقة" : "$w ثانية"} أو غيّر رقم المحفظة.'
                                            : '⏳ Wait ${w >= 60 ? "${(w / 60).ceil()}min" : "${w}s"} or use another number.')
                                        : (lang == 'ar'
                                            ? '⏳ في طلب سابق لسه معلق، انتظر دقيقتين.'
                                            : '⏳ Previous request still pending, wait 2 min.');
                                  } else {
                                    errMsg = ewResult.message.isNotEmpty
                                        ? ewResult.message
                                        : (lang == 'ar' ? 'فشل طلب الدفع.' : 'Payment request failed.');
                                  }
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(ctx2).showSnackBar(SnackBar(
                                    content: Text(errMsg),
                                    backgroundColor: Colors.orange.shade700,
                                  ));
                                  return;
                                }
                                if (!mounted) return;
                                final confirmed = await PaymentOverlay.show(
                                  context: ctx2,
                                  method: _ewalletMethod,
                                  onWait: () => sha7nawy.waitForConfirmation(ewResult.refCode!),
                                );
                                if (!confirmed) return;
                              }
                            }
                            final messenger = ScaffoldMessenger.of(this.context);
                            final navigator = Navigator.of(ctx2);
                            try {
                              await ref.read(dashboardControllerProvider.notifier).bookSlot(
                                user: user, slotId: slotId, hours: isOpen ? 0 : hours,
                                payment: payment, vehicle: selectedVehicle!,
                                activeSubscription: activeSubscription, isOpen: isOpen,
                                ewalletPhone: payment == 'ewallet' ? _ewalletPhoneController.text.trim() : null,
                                ewalletMethod: payment == 'ewallet' ? _ewalletMethod : null,
                              );
                              if (!mounted) return;
                              ref.invalidate(myReservationsProvider);
                              ref.invalidate(currentUserProfileProvider);
                              navigator.pop();
                              messenger.showSnackBar(SnackBar(
                                content: Text(t(language: lang, ar: 'تم الحجز بنجاح.', en: 'Spot booked successfully.')),
                              ));
                            } catch (e) {
                              if (!mounted) return;
                              messenger.showSnackBar(SnackBar(content: Text(e.toString())));
                            }
                          },
                        ),
                      ),
                    ]),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _joinQueue({required AppUser user, required String slotId, required VehicleModel? vehicle}) async {
    final lang = ref.read(languageProvider);
    if (vehicle == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t(language: lang, ar: 'أضف سيارة أولاً.', en: 'Add a vehicle before joining queue.')),
      ));
      return;
    }
    final bool alreadyWaiting = await ref.read(queueServiceProvider)
        .userAlreadyWaiting(uid: user.uid, slotId: slotId);
    if (alreadyWaiting) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t(language: lang, ar: 'أنت بالفعل في الطابور.', en: 'You are already waiting for this slot.')),
      ));
      return;
    }

    // ── Show payment method dialog ──
    String queuePayment = 'wallet';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, ss) => AlertDialog(
          backgroundColor: Theme.of(ctx2).colorScheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(t(language: lang, ar: 'طريقة الدفع', en: 'Payment Method')),
          content: Wrap(spacing: 8, children: [
            _PaymentChip(label: t(language: lang, ar: '👜 رصيدي', en: '👜 Wallet'),
              selected: queuePayment == 'wallet', onTap: () => ss(() => queuePayment = 'wallet')),
            _PaymentChip(label: t(language: lang, ar: '📱 محفظة إلكترونية', en: '📱 E-Wallet'),
              selected: queuePayment == 'ewallet', onTap: () => ss(() => queuePayment = 'ewallet')),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx2, false),
              child: Text(t(language: lang, ar: 'إلغاء', en: 'Cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx2, true),
              child: Text(t(language: lang, ar: 'انضمام', en: 'Join'))),
          ],
        ),
      ),
    );
    if (confirmed != true) return;

    await ref.read(queueServiceProvider).joinQueue(<String, dynamic>{
      'userId': user.uid, 'slotId': slotId, 'hours': 2, 'payment': queuePayment,
      'status': 'waiting', 'createdAt': DateTime.now().toIso8601String(),
      'vehiclePlate': vehicle.plate, 'vehicleId': vehicle.id, 'vehicleModel': vehicle.model,
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(t(language: lang, ar: 'تمت إضافتك للطابور.', en: 'Added to queue.')),
    ));
  }

  Future<void> _cancelQueue(AppUser user, String slotId) async {
    final lang = ref.read(languageProvider);
    await ref.read(queueServiceProvider).cancelQueueForUserSlot(uid: user.uid, slotId: slotId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(t(language: lang, ar: 'تم إلغاء الطابور.', en: 'Queue cancelled.')),
    ));
  }

  Future<void> _showCompleteOpenDialog({
    required AppUser user,
    required Reservation reservation,
    required SubscriptionModel? activeSubscription,
  }) async {
    final lang = ref.read(languageProvider);
    final Duration elapsed = DateTime.now().difference(reservation.startTime);
    final int elapsedHours = elapsed.inHours.clamp(1, 999);
    String payment = 'wallet';
    final TextEditingController _ewalletPhoneController = TextEditingController();
    String _ewalletMethod = 'vf_cash';

    int calculateCost() {
      final bool hasPro = activeSubscription?.isValid == true && user.plan == 'pro';
      int cost = elapsedHours * AppConstants.fixedBookingPerHour;
      if (hasPro) {
        final int used = user.planHoursUsed ?? 0;
        final int free = (30 - used).clamp(0, 30);
        if (free >= elapsedHours) return 0;
        if (free > 0) return (elapsedHours - free) * AppConstants.fixedBookingPerHour;
      }
      return cost;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext ctx2, void Function(void Function()) ss) {
            final int cost = calculateCost();
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx2).viewInsets.bottom),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: Theme.of(ctx2).colorScheme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Theme.of(ctx2).colorScheme.primary.withValues(alpha: 0.3)),
                        ),
                        child: Text(_shortSlot(reservation.slotId),
                          style: TextStyle(
                            color: Theme.of(ctx2).colorScheme.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          )),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        t(language: lang, ar: '🔒 إنهاء الحجز المفتوح', en: '🔒 Complete Open Booking'),
                        style: Theme.of(ctx2).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                      ),
                    ]),
                    const SizedBox(height: 20),

                    // Elapsed time display
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.green.withValues(alpha: 0.3)),
                        color: AppColors.green.withValues(alpha: 0.08),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                            Text(
                              t(language: lang, ar: '⏱ الوقت المنقضي', en: '⏱ Elapsed Time'),
                              style: Theme.of(ctx2).textTheme.bodySmall?.copyWith(
                                color: Theme.of(ctx2).colorScheme.onSurface.withValues(alpha: 0.5)),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$elapsedHours ${t(language: lang, ar: 'ساعة', en: 'hour(s)')}',
                              style: Theme.of(ctx2).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: AppColors.green,
                              ),
                            ),
                          ]),
                          Icon(Icons.access_time, color: AppColors.green, size: 28),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Payment methods
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        Text(t(language: lang, ar: 'طريقة الدفع', en: 'Payment Method'),
                          style: Theme.of(ctx2).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(children: <Widget>[
                      Expanded(child: _PaymentChip(
                        label: '👜 ${t(language: lang, ar: 'رصيدي', en: 'Wallet')}',
                        selected: payment == 'wallet',
                        onTap: () => ss(() => payment = 'wallet'),
                      )),
                      const SizedBox(width: 8),
                      Expanded(child: _PaymentChip(
                        label: '📱 ${t(language: lang, ar: 'محفظة إلكترونية', en: 'E-Wallet')}',
                        selected: payment == 'ewallet',
                        onTap: () => ss(() => payment = 'ewallet'),
                      )),
                    ]),

                    // E-Wallet fields
                    if (payment == 'ewallet') ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _ewalletPhoneController,
                        keyboardType: TextInputType.number,
                        maxLength: 11,
                        decoration: InputDecoration(
                          labelText: t(language: lang, ar: '📱 رقم المحفظة', en: '📱 Wallet Number'),
                          hintText: '01012345678',
                          counterText: '',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(t(language: lang, ar: 'نوع المحفظة', en: 'Wallet Type'),
                        style: Theme.of(ctx2).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Wrap(spacing: 6, runSpacing: 6, children: <Widget>[
                        _PaymentChip(
                          label: '📲 Vodafone Cash', selected: _ewalletMethod == 'vf_cash',
                          onTap: () => ss(() => _ewalletMethod = 'vf_cash')),
                        _PaymentChip(
                          label: '🟠 Orange Cash', selected: _ewalletMethod == 'or_cash',
                          onTap: () => ss(() => _ewalletMethod = 'or_cash')),
                        _PaymentChip(
                          label: '🔵 Etisalat Cash', selected: _ewalletMethod == 'et_cash',
                          onTap: () => ss(() => _ewalletMethod = 'et_cash')),
                      ]),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.green.withValues(alpha: 0.15)),
                          color: AppColors.green.withValues(alpha: 0.06),
                        ),
                        child: Text(
                          t(language: lang, ar: '⚡ سيصلك طلب تأكيد الدفع على هاتفك', en: '⚡ Payment confirmation sent to your phone'),
                          style: TextStyle(color: AppColors.green, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],

                    // Wallet balance hint
                    if (payment == 'wallet') ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.green.withValues(alpha: 0.15)),
                          color: AppColors.green.withValues(alpha: 0.06),
                        ),
                        child: Text(
                          '👜 ${lang == AppLanguage.ar ? 'رصيدك: ${user.walletBalance ?? 0} جنيه' : 'Balance: ${user.walletBalance ?? 0} EGP'}',
                          style: TextStyle(color: AppColors.green, fontWeight: FontWeight.w700, fontSize: 12),
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    // Cost summary
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: cost == 0
                            ? AppColors.green.withValues(alpha: 0.3)
                            : Theme.of(ctx2).colorScheme.primary.withValues(alpha: 0.3)),
                        color: (cost == 0 ? AppColors.green : Theme.of(ctx2).colorScheme.primary)
                          .withValues(alpha: 0.08),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Text(
                            cost == 0
                              ? t(language: lang, ar: 'مجاني (Pro) 🎉', en: 'Free (Pro) 🎉')
                              : '$cost EGP',
                            style: Theme.of(ctx2).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                              color: cost == 0 ? AppColors.green : Theme.of(ctx2).colorScheme.primary,
                            ),
                          ),
                          Text(
                            t(language: lang, ar: 'التكلفة المتوقعة', en: 'Expected Cost'),
                            style: Theme.of(ctx2).textTheme.bodySmall?.copyWith(
                              color: Theme.of(ctx2).colorScheme.onSurface.withValues(alpha: 0.5)),
                          ),
                        ],
                      ),
                    ),

                    if (cost > 0 && cost > (user.walletBalance ?? 0) && payment == 'wallet')
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          t(language: lang,
                            ar: '⚠️ رصيد المحفظة لا يكفي، سيتم خصم المتاح والدفع كاش للباقي',
                            en: '⚠️ Insufficient wallet. Available balance will be deducted, rest as cash.'),
                          style: TextStyle(color: AppColors.yellow, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),

                    const SizedBox(height: 20),
                    Row(children: <Widget>[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx2),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          child: Text(t(language: lang, ar: 'إلغاء', en: 'Cancel')),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          icon: const Icon(Icons.lock_outline, size: 18),
                          label: Text(t(language: lang, ar: 'إنهاء 🔒', en: 'Complete 🔒')),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: () async {
                            if (payment == 'ewallet') {
                              final phone = _ewalletPhoneController.text.trim();
                              if (phone.length < 11) {
                                ScaffoldMessenger.of(ctx2).showSnackBar(SnackBar(
                                  content: Text(t(language: lang, ar: 'أدخل رقم المحفظة كاملاً (11 رقم).', en: 'Enter full mobile wallet number (11 digits).')),
                                ));
                                return;
                              }
                              final openCost = calculateCost();
                              if (openCost > 0) {
                                final sha7nawy = ref.read(sha7nawyServiceProvider);
                                final ewResult = await sha7nawy.createPayment(
                                  amount: openCost,
                                  phone: phone,
                                  method: _ewalletMethod,
                                  details: 'إنهاء جلسة - ${reservation.slotId}',
                                  client: user.email ?? user.uid,
                                );
                                if (!ewResult.success) {
                                  String errMsg;
                                  if (ewResult.isRateLimit) {
                                    final w = ewResult.waitSecs;
                                    errMsg = w != null
                                        ? (lang == 'ar'
                                            ? '⏳ انتظر ${w >= 60 ? (w / 60).ceil().toString() + " دقيقة" : "$w ثانية"} أو غيّر رقم المحفظة.'
                                            : '⏳ Wait ${w >= 60 ? "${(w / 60).ceil()}min" : "${w}s"} or use another number.')
                                        : (lang == 'ar'
                                            ? '⏳ في طلب سابق لسه معلق، انتظر دقيقتين.'
                                            : '⏳ Previous request still pending, wait 2 min.');
                                  } else {
                                    errMsg = ewResult.message.isNotEmpty
                                        ? ewResult.message
                                        : (lang == 'ar' ? 'فشل طلب الدفع.' : 'Payment request failed.');
                                  }
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(ctx2).showSnackBar(SnackBar(
                                    content: Text(errMsg),
                                    backgroundColor: Colors.orange.shade700,
                                  ));
                                  return;
                                }
                                if (!mounted) return;
                                final confirmed = await PaymentOverlay.show(
                                  context: ctx2,
                                  method: _ewalletMethod,
                                  onWait: () => sha7nawy.waitForConfirmation(ewResult.refCode!),
                                );
                                if (!confirmed) return;
                              }
                            }
                            final messenger = ScaffoldMessenger.of(this.context);
                            final navigator = Navigator.of(ctx2);
                            try {
                              await ref.read(dashboardControllerProvider.notifier).completeOpenReservation(
                                reservation: reservation,
                                payment: payment,
                                user: user,
                                activeSubscription: activeSubscription,
                                ewalletPhone: payment == 'ewallet' ? _ewalletPhoneController.text.trim() : null,
                                ewalletMethod: payment == 'ewallet' ? _ewalletMethod : null,
                              );
                              if (!mounted) return;
                              ref.invalidate(myReservationsProvider);
                              ref.invalidate(currentUserProfileProvider);
                              navigator.pop();
                              messenger.showSnackBar(SnackBar(
                                content: Text(t(language: lang, ar: 'تم إنهاء الحجز.', en: 'Booking completed.')),
                              ));
                            } catch (e) {
                              if (!mounted) return;
                              messenger.showSnackBar(SnackBar(content: Text(e.toString())));
                            }
                          },
                        ),
                      ),
                    ]),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showExtendReservationDialog({
    required Reservation r,
    required AppUser user,
    required SubscriptionModel? activeSubscription,
  }) async {
    final lang = ref.read(languageProvider);
    final elapsed = DateTime.now().difference(r.startTime).inMinutes;
    final bool hasPro = activeSubscription?.isValid == true && user.plan == 'pro';
    int extraHours = 1;

    int calcExtendCost(int extra) {
      int cost = extra * AppConstants.fixedBookingPerHour;
      if (hasPro) {
        final used = user.planHoursUsed ?? 0;
        final free = (30 - used).clamp(0, 30);
        if (free >= extra) return 0;
        if (free > 0) return (extra - free) * AppConstants.fixedBookingPerHour;
      }
      return cost;
    }

    int calcHoursDeducted(int extra) {
      if (!hasPro) return 0;
      final used = user.planHoursUsed ?? 0;
      final free = (30 - used).clamp(0, 30);
      return free >= extra ? extra : (free > 0 ? free : 0);
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext ctx2, void Function(void Function()) ss) {
            final int extendCost = calcExtendCost(extraHours);
            final bool isFree = extendCost == 0;
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx2).viewInsets.bottom),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: Theme.of(ctx2).colorScheme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Theme.of(ctx2).colorScheme.primary.withValues(alpha: 0.3)),
                        ),
                        child: Text(_shortSlot(r.slotId),
                          style: TextStyle(
                            color: Theme.of(ctx2).colorScheme.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          )),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        t(language: lang, ar: '⏱ إدارة الحجز', en: '⏱ Manage Booking'),
                        style: Theme.of(ctx2).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                      ),
                    ]),
                    const SizedBox(height: 20),
                    // Info card
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Theme.of(ctx2).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(children: <Widget>[
                        _infoRow(ctx2, t(language: lang, ar: 'النوع:', en: 'Type:'),
                          t(language: lang, ar: 'محدد المدة', en: 'Fixed Duration'), false),
                        const SizedBox(height: 8),
                        _infoRow(ctx2, t(language: lang, ar: 'البداية:', en: 'Start:'),
                          '${r.startTime.hour.toString().padLeft(2, '0')}:${r.startTime.minute.toString().padLeft(2, '0')}', false),
                        const SizedBox(height: 8),
                        _infoRow(ctx2, t(language: lang, ar: 'النهاية:', en: 'Ends at:'),
                          r.endTime != null
                            ? '${r.endTime!.hour.toString().padLeft(2, '0')}:${r.endTime!.minute.toString().padLeft(2, '0')}'
                            : '—', false),
                        const SizedBox(height: 8),
                        _infoRow(ctx2, t(language: lang, ar: 'الوقت المنقضي:', en: 'Elapsed:'),
                          '$elapsed ${t(language: lang, ar: 'دقيقة', en: 'min')}', false),
                        const SizedBox(height: 8),
                        _infoRow(ctx2, t(language: lang, ar: 'التكلفة:', en: 'Cost:'),
                          '${r.cost} EGP', true),
                      ]),
                    ),
                    const SizedBox(height: 20),
                    // Extend section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(t(language: lang, ar: 'مدّد بعدد ساعات:', en: 'Extend by hours:'),
                          style: Theme.of(ctx2).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
                        Container(
                          width: 80,
                          child: TextFormField(
                            initialValue: extraHours.toString(),
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 18,
                              color: Theme.of(ctx2).colorScheme.primary,
                            ),
                            decoration: InputDecoration(
                              contentPadding: const EdgeInsets.symmetric(vertical: 8),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onChanged: (v) {
                              final parsed = int.tryParse(v);
                              if (parsed != null && parsed >= 1 && parsed <= 6) {
                                ss(() => extraHours = parsed);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Cost display
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isFree
                            ? AppColors.green.withValues(alpha: 0.3)
                            : Theme.of(ctx2).colorScheme.primary.withValues(alpha: 0.3)),
                        color: (isFree ? AppColors.green : Theme.of(ctx2).colorScheme.primary)
                          .withValues(alpha: 0.08),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Text(
                            isFree
                              ? t(language: lang, ar: 'مجاناً (Pro) 🎉', en: 'FREE (Pro) 🎉')
                              : '+$extendCost EGP',
                            style: Theme.of(ctx2).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                              color: isFree ? AppColors.green : Theme.of(ctx2).colorScheme.primary,
                            ),
                          ),
                          Text(
                            t(language: lang, ar: 'تكلفة التمديد', en: 'Extension Cost'),
                            style: Theme.of(ctx2).textTheme.bodySmall?.copyWith(
                              color: Theme.of(ctx2).colorScheme.onSurface.withValues(alpha: 0.5)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Extend button
                    FilledButton.icon(
                      icon: const Icon(Icons.timer_outlined, size: 18),
                      label: Text(t(language: lang,
                        ar: '⏱ مدّد الحجز (+${AppConstants.fixedBookingPerHour} جنيه/ساعة)',
                        en: '⏱ Extend Booking (+${AppConstants.fixedBookingPerHour} EGP/hr)')),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () async {
                        Navigator.pop(ctx2);
                        try {
                          final deducted = calcHoursDeducted(extraHours);
                          await ref.read(dashboardControllerProvider.notifier).extendReservation(
                            reservationId: r.id,
                            extraHours: extraHours,
                            currentHours: r.hours ?? 0,
                            currentCost: r.cost ?? 0,
                            hoursDeducted: deducted,
                            currentEndTime: r.endTime ?? r.startTime,
                            user: user,
                          );
                          if (!mounted) return;
                          final msg = isFree
                            ? t(language: lang, ar: 'تم تمديد الحجز $extraHours ساعة مجاناً (Pro)! 🎉',
                                en: 'Extended ${extraHours}h FREE (Pro)! 🎉')
                            : t(language: lang, ar: 'تم تمديد الحجز بمقدار $extraHours ساعات — $extendCost جنيه',
                                en: 'Extended by ${extraHours}h — $extendCost EGP');
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                        } catch (e) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    // Cancel (only if elapsed <= 1 min)
                    if (elapsed <= 1)
                      OutlinedButton.icon(
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: Text(t(language: lang, ar: '🗑 إلغاء الحجز', en: '🗑 Cancel Booking')),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.red,
                          side: BorderSide(color: AppColors.red.withValues(alpha: 0.4)),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx2);
                          ref.read(dashboardControllerProvider.notifier).cancelReservation(r);
                          ref.invalidate(myReservationsProvider);
                        },
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.red.withValues(alpha: 0.07),
                          border: Border.all(color: AppColors.red.withValues(alpha: 0.2)),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          t(language: lang, ar: '⏰ لا يمكن إلغاء الحجز بعد بدايته.',
                              en: '⏰ Cannot cancel once the booking has started.'),
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: AppColors.red),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _infoRow(BuildContext ctx, String label, String value, bool accent) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(label, style: TextStyle(fontSize: 13, color: Theme.of(ctx).colorScheme.onSurface.withValues(alpha: 0.6))),
        Text(value, style: TextStyle(
          fontSize: 13,
          fontWeight: accent ? FontWeight.w900 : FontWeight.w700,
          color: accent ? Theme.of(ctx).colorScheme.primary : null,
        )),
      ],
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final DashboardState state = ref.watch(dashboardControllerProvider);
    final AsyncValue<AppUser?> userAsync = ref.watch(currentUserProfileProvider);
    final AsyncValue<List<LocationModel>> locationsAsync = ref.watch(locationsProvider);
    final AsyncValue<List<Reservation>> reservationsAsync = ref.watch(myReservationsProvider);
    final AsyncValue<SubscriptionModel?> subAsync = ref.watch(mySubscriptionProvider);
    final AsyncValue<List<QueueEntry>> queueAsync = ref.watch(myQueueProvider);

    return userAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (Object e, _) => Scaffold(body: Center(child: Text(e.toString()))),
      data: (AppUser? user) {
        if (user == null) {
          return Scaffold(body: Center(
            child: FilledButton(
              onPressed: () => context.go('/login'),
              child: Text(t(language: lang, ar: 'تسجيل الدخول', en: 'Sign In')),
            ),
          ));
        }

        if (user.forceLogout == true && !_handlingForceLogout) {
          _handlingForceLogout = true;
          Future<void>.microtask(() async {
            final String reason = (user.forceLogoutReason ?? '').trim();
            await ref.read(authControllerProvider.notifier).signOut();
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(reason.isNotEmpty ? reason
                : t(language: lang, ar: 'تم تسجيل خروجك من الإدارة.', en: 'You were signed out by admin.')),
            ));
            context.go('/login');
          });
        }

        // ── Plan change detection toast (matches knowyourspot detectWithAlert()) ──
        ref.listen<AsyncValue<AppUser?>>(currentUserProfileProvider, (prev, next) {
          final previousUser = prev?.valueOrNull;
          final currentUser = next.valueOrNull;
          if (previousUser == null || currentUser == null) return;
          final oldPlan = previousUser.plan;
          final newPlan = currentUser.plan;
          if (oldPlan == newPlan) return;
          // Self-subscription is handled by the controller — only show for admin actions
          if (currentUser.planRevokedAt != null &&
              currentUser.planRevokedAt != previousUser.planRevokedAt) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(t(language: lang,
                  ar: 'تم إلغاء الباقة الاحترافية بواسطة الإدارة.',
                  en: 'Your Pro plan was cancelled by admin.')),
              backgroundColor: AppColors.red,
            ));
          } else if (newPlan == 'pro' && currentUser.planGrantedBy != null &&
              currentUser.planGrantedBy != previousUser.planGrantedBy) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(t(language: lang,
                  ar: 'تم تفعيل الباقة الاحترافية بواسطة الإدارة 🎉',
                  en: 'Pro plan activated by admin 🎉')),
              backgroundColor: AppColors.green,
            ));
          }
        });

        final bool isDark = Theme.of(context).brightness == Brightness.dark;
        final List<LocationModel> locations = locationsAsync.valueOrNull ?? <LocationModel>[];
        final List<Reservation> reservations = reservationsAsync.valueOrNull ?? <Reservation>[];
        final SubscriptionModel? subscription = subAsync.valueOrNull;
        final List<QueueEntry> myQueue = queueAsync.valueOrNull ?? <QueueEntry>[];
        final List<VehicleModel> vehicles = _readVehicles(user);

        if (_profileBoundUid != user.uid) {
          _profileBoundUid = user.uid;
          _fnameController.text = user.fname ?? '';
          _lnameController.text = user.lname ?? '';
          _phoneController.text = user.phone ?? '';
          _vehicleController.text = user.vehicle ?? '';
        }

        if (locations.isNotEmpty && state.selectedLocation == null && state.selectedLocationType != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final LocationModel initial = locations.firstWhere(
              (LocationModel l) => l.id == user.workplaceId,
              orElse: () => locations.first,
            );
            ref.read(dashboardControllerProvider.notifier).selectLocation(initial);
          });
        }

        final LocationModel? effectiveLocation = state.selectedLocation;
        if (effectiveLocation != null && locations.isNotEmpty) {
          final bool stillExists = locations.any((LocationModel l) => l.id == effectiveLocation.id);
          if (!stillExists) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              ref.read(dashboardControllerProvider.notifier).selectLocation(locations.first);
            });
          }
        }

        if (_lastLocationId != effectiveLocation?.id) {
          _lastLocationId = effectiveLocation?.id;
          if (effectiveLocation != null && locations.any((LocationModel l) => l.id == effectiveLocation.id)) {
            final LocationModel live = locations.firstWhere((LocationModel l) => l.id == effectiveLocation.id);
            _activeReservationsStream = ref.read(reservationServiceProvider)
                .streamActiveReservationsByLocation(live.id);
          } else {
            _activeReservationsStream = null;
          }
        }

        final int selectedIndex = state.tabIndex.clamp(0, _DashboardTab.values.length - 1);
        final _DashboardTab currentTab = _DashboardTab.values[selectedIndex];
        final Reservation? activeRes = reservations
            .where((Reservation e) => e.status == 'active')
            .cast<Reservation?>()
            .firstOrNull;

        // ── Tab content builders ──────────────────────────────────────────

        Widget buildOverview() {
          final int totalBookings = reservations.length;
          final int totalPaid = reservations.fold(0, (int s, Reservation r) => s + r.cost);
          final bool hasPro = subscription?.isValid == true;

          return RefreshIndicator(
            onRefresh: _onRefresh,
            child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
            children: <Widget>[
              _SectionTitle(
                emoji: '👋',
                title: t(language: lang, ar: 'أهلاً', en: 'Hello'),
                suffix: ' ${user.fname ?? ''}',
              ),
              const SizedBox(height: 16),
              // KPI grid
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.5,
                children: <Widget>[
                  _KpiCard(
                    label: t(language: lang, ar: 'إجمالي حجوزاتك', en: 'Total Bookings'),
                    value: '$totalBookings',
                    sub: t(language: lang, ar: 'حجز مكتمل', en: 'completed'),
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  _KpiCard(
                    label: t(language: lang, ar: 'حجز نشط', en: 'Active Booking'),
                    value: activeRes != null
                        ? (activeRes.endTime != null ? _countdownText(activeRes.endTime!) : '●')
                        : '—',
                    sub: activeRes != null
                        ? _shortSlot(activeRes.slotId)
                        : t(language: lang, ar: 'مفيش حجز نشط', en: 'No active booking'),
                    color: activeRes != null
                        ? AppColors.green
                        : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.35),
                  ),
                  _KpiCard(
                    label: t(language: lang, ar: 'الاشتراك', en: 'Subscription'),
                    value: hasPro ? 'PRO' : '—',
                    sub: hasPro
                        ? t(language: lang, ar: 'نشط', en: 'Active')
                        : t(language: lang, ar: 'بدون اشتراك', en: 'No plan'),
                    color: hasPro
                        ? AppColors.yellow
                        : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.35),
                  ),
                  _KpiCard(
                    label: t(language: lang, ar: 'الإجمالي المدفوع', en: 'Total Paid'),
                    value: '$totalPaid',
                    sub: t(language: lang, ar: 'جنيه مصري', en: 'EGP'),
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                ],
              ),
              // Pro free hours bar
              if (hasPro)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _ProHoursBar(
                    usedHours: user.planHoursUsed ?? subscription?.hoursUsed ?? 0,
                    lang: lang,
                  ),
                ),
              // Active booking banner
              if (activeRes != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.green.withValues(alpha: 0.08), Colors.transparent],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.green.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: <Widget>[
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                        Text(
                          '${_shortSlot(activeRes.slotId)} · ${activeRes.vehiclePlate ?? activeRes.vehicle ?? ''}',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800, color: AppColors.green,
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (activeRes.endTime != null)
                          AppTimer(
                            endTime: activeRes.endTime!,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: AppColors.green,
                            ),
                            onExpired: () {
                              ref.read(dashboardControllerProvider.notifier).cancelReservation(activeRes);
                            },
                          )
                        else
                          Row(children: <Widget>[
                            Icon(Icons.lock_open, size: 14, color: AppColors.green),
                            const SizedBox(width: 4),
                            Text(
                              t(language: lang, ar: 'مفتوح', en: 'Open-ended'),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: AppColors.green,
                              ),
                            ),
                          ]),
                      ]),
                      const Spacer(),
                      if (activeRes.type == 'open')
                        TextButton.icon(
                          onPressed: () => _showCompleteOpenDialog(
                            user: user, reservation: activeRes, activeSubscription: subscription),
                          icon: const Icon(Icons.lock_outline, size: 16),
                          label: Text(t(language: lang, ar: 'إنهاء', en: 'Complete')),
                          style: TextButton.styleFrom(foregroundColor: AppColors.green),
                        ),
                      TextButton.icon(
                        onPressed: () async {
                          try {
                            await ref.read(dashboardControllerProvider.notifier).cancelReservation(activeRes);
                            ref.invalidate(myReservationsProvider);
                          } catch (e) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                          }
                        },
                        icon: const Icon(Icons.cancel_outlined, size: 16),
                        label: Text(t(language: lang, ar: 'إلغاء', en: 'Cancel')),
                        style: TextButton.styleFrom(foregroundColor: AppColors.red),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 24),
              // Recent bookings header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  TextButton(
                    onPressed: () => ref.read(dashboardControllerProvider.notifier).setTab(_DashboardTab.history.index),
                    child: Text(t(language: lang, ar: 'عرض الكل', en: 'View All')),
                  ),
                  Text(
                    t(language: lang, ar: 'آخر الحجوزات', en: 'Recent Bookings'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (reservations.isEmpty)
                _EmptyStateCard(
                  icon: '🅿️',
                  message: t(language: lang, ar: 'مفيش حجوزات لسه\nابدأ باحجز مكانك الأول!',
                    en: 'No bookings yet\nStart by booking your first spot!'),
                  action: FilledButton.icon(
                    onPressed: () => ref.read(dashboardControllerProvider.notifier)
                        .setTab(_DashboardTab.parking.index),
                    icon: const Icon(Icons.local_parking),
                    label: Text(t(language: lang, ar: 'احجز مكان جديد', en: 'Book a New Spot')),
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                )
              else
                ...reservations.take(3).map((Reservation r) => _ReservationCard(
                  reservation: r,
                  lang: lang,
                  statusLabel: _statusLabel(r.status),
                  statusColor: _statusColor(r.status),
                  formattedStart: _formatDate(r.startTime),
                  formattedEnd: r.endTime != null ? _formatDate(r.endTime!) : null,
                  onComplete: r.status == 'active' && r.type == 'open'
                    ? () => _showCompleteOpenDialog(user: user, reservation: r, activeSubscription: subscription)
                    : null,
                  onExtend: r.status == 'active' && r.type != 'open'
                    ? () => _showExtendReservationDialog(r: r, user: user, activeSubscription: subscription)
                    : null,
                  onCancel: r.status == 'active'
                    ? () async {
                        try {
                          await ref.read(dashboardControllerProvider.notifier).cancelReservation(r);
                          ref.invalidate(myReservationsProvider);
                        } catch (e) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                        }
                      }
                    : null,
                )),
            ],
          ),
        );
        }

        Widget buildParking() {
          if (locations.isEmpty) {
            return RefreshIndicator(
              onRefresh: _onRefresh,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
                children: <Widget>[
                  _EmptyStateCard(
                    icon: '📍',
                    message: t(language: lang, ar: 'لا توجد مواقع متاحة حالياً.', en: 'No locations available.'),
                  ),
                ],
              ),
            );
          }

          final List<LocationModel> filteredLocations = state.selectedLocationType == null
              ? locations
              : locations.where((LocationModel l) => l.type == state.selectedLocationType).toList();
          final LocationModel loc = effectiveLocation ?? filteredLocations.firstOrNull ?? locations.first;
          final bool isPending = user.requestedCategory != null;
          final bool isUniversity = loc.isUniversity;

          // Slot IDs per category
          final List<String> empSlots = _slotIdsForLocation(loc, type: 'employee');
          final List<String> stuSlots = isUniversity ? _slotIdsForLocation(loc, type: 'student') : <String>[];
          final List<String> visSlots = _slotIdsForLocation(loc, type: 'visitor');

          final Set<String> mySlots = reservations
              .where((Reservation r) => r.status == 'active' && r.slotId.startsWith('${loc.id}_'))
              .map((Reservation r) => r.slotId)
              .toSet();

          final Set<String> queuedSlots = myQueue
              .where((QueueEntry q) => q.slotId.startsWith('${loc.id}_'))
              .map((QueueEntry q) => q.slotId)
              .toSet();

          final locationReservationsAsync = ref.watch(activeReservationsByLocationProvider(loc.id));
          final List<Reservation> locationReservations =
              locationReservationsAsync.valueOrNull ?? <Reservation>[];
          final Set<String> occupiedSlots = locationReservations
              .where((Reservation r) => r.userId != user.uid && r.slotId.startsWith('${loc.id}_'))
              .map((Reservation r) => r.slotId)
              .toSet();

          Widget buildSlotSection({
            required String label,
            required String icon,
            required Color color,
            required List<String> slots,
            required String category,
          }) {
            if (slots.isEmpty) return const SizedBox.shrink();
            final bool canBookAny = user.isAdmin || slots.any((s) => _canBookSlot(user, category, loc, isPending: isPending));
            return Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: color.withValues(alpha: 0.25)),
                  ),
                  child: Text('$icon $label',
                    style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 13)),
                ),
                const SizedBox(height: 8),
                if (!canBookAny && !user.isAdmin)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      t(language: lang, ar: 'غير متاح لك', en: 'Not available for you'),
                      style: TextStyle(color: color.withValues(alpha: 0.5), fontSize: 11, fontWeight: FontWeight.w600)),
                  ),
                if (canBookAny)
                  Wrap(spacing: 8, runSpacing: 8,
                    children: slots.map((String s) {
                      final bool canTap = mySlots.contains(s) ||
                          _canBookSlot(user, category, loc, isPending: isPending);
                      return AppParkingSlot(
                        slotId: s,
                        occupied: occupiedSlots.contains(s),
                        isMine: mySlots.contains(s),
                        isQueued: queuedSlots.contains(s),
                        isFaculty: category == 'employee',
                        size: 64,
                        onTap: canTap ? () {
                          if (mySlots.contains(s)) return;
                          if (queuedSlots.contains(s)) { _cancelQueue(user, s); return; }
                          if (occupiedSlots.contains(s)) {
                            if (subscription == null || !subscription.isValid) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text(t(language: lang, ar: '⭐ خاص بمشتركي Pro فقط', en: '⭐ Pro subscribers only')),
                              ));
                              return;
                            }
                            if (vehicles.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text(t(language: lang, ar: 'أضف سيارة أولاً.', en: 'Add a vehicle first.')),
                              ));
                              return;
                            }
                            _joinQueue(user: user, slotId: s, vehicle: vehicles.isNotEmpty ? vehicles.first : null);
                            return;
                          }
                          if (vehicles.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(t(language: lang, ar: 'أضف سيارة أولاً.', en: 'Add a vehicle first.')),
                            ));
                            return;
                          }
                          _openBookingDialog(
                            user: user, slotId: s, vehicles: vehicles,
                            activeSubscription: subscription,
                          );
                        } : null,
                      );
                    }).toList(),
                  ),
                const SizedBox(height: 16),
              ],
            );
          }

          return RefreshIndicator(
            onRefresh: _onRefresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
              children: <Widget>[
                _SectionTitle(
                  emoji: '🅿️',
                  title: t(language: lang, ar: 'احجز موقف', en: 'Book a Spot'),
                ),
                const SizedBox(height: 16),
                Text(t(language: lang, ar: 'اختر نوع المكان:', en: 'Select location type:'),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                WorkplaceTypeSelector(
                  selected: state.selectedLocationType,
                  includeAll: true,
                  onChanged: (String? type) => ref.read(dashboardControllerProvider.notifier).selectLocationType(type),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<LocationModel>(
                  value: filteredLocations.contains(loc) ? loc : null,
                  decoration: InputDecoration(
                    labelText: t(language: lang, ar: '📍 الموقع', en: '📍 Location'),
                    prefixIcon: const Icon(Icons.location_on_outlined),
                  ),
                  items: filteredLocations.map((LocationModel l) =>
                    DropdownMenuItem<LocationModel>(value: l, child: Text(l.name)),
                  ).toList(),
                  onChanged: (LocationModel? l) {
                    if (l != null) ref.read(dashboardControllerProvider.notifier).selectLocation(l);
                  },
                ),
                const SizedBox(height: 16),
                // Affiliation notice (matching knowyourspot)
                if (!user.isAdmin && !_isUserAffiliated(user, loc))
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.green.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.green.withValues(alpha: 0.2)),
                    ),
                    child: Text(
                      t(language: lang,
                        ar: '🚗 هتحجز كزائر في ${loc.name} — مواقف الزوار متاحة ليك.',
                        en: '🚗 You will park as a visitor at ${loc.name} — visitor spots available.'),
                      style: TextStyle(color: AppColors.green, fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                if (isPending)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.yellow.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.yellow.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      t(language: lang,
                        ar: '⏳ طلبك قيد المراجعة — تقدر تحجز في مواقف الزوار لحين الموافقة.',
                        en: '⏳ Your request is pending — you can book visitor spots until approved.'),
                      style: TextStyle(color: AppColors.yellow, fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                _LegendRow(
                  lang: lang,
                  available: t(language: lang, ar: 'متاح', en: 'Available'),
                  occupied: t(language: lang, ar: 'مشغول', en: 'Occupied'),
                  yours: t(language: lang, ar: 'حجزي', en: 'Yours'),
                  queued: t(language: lang, ar: 'انتظار', en: 'Queue'),
                ),
                const SizedBox(height: 16),
                // Employee section
                buildSlotSection(
                  label: '${t(language: lang, ar: 'مواقف الموظفين', en: 'Employee Spots')} (${empSlots.length})',
                  icon: '💼', color: AppColors.orange,
                  slots: empSlots, category: 'employee',
                ),
                // Student section (university only)
                buildSlotSection(
                  label: '${t(language: lang, ar: 'مواقف الطلاب', en: 'Student Spots')} (${stuSlots.length})',
                  icon: '🎓', color: AppColors.yellow,
                  slots: stuSlots, category: 'student',
                ),
                // Visitor section
                buildSlotSection(
                  label: '${t(language: lang, ar: 'مواقف الزوار', en: 'Visitor Spots')} (${visSlots.length})',
                  icon: '🚗', color: AppColors.green,
                  slots: visSlots, category: 'visitor',
                ),
                if (empSlots.isEmpty && stuSlots.isEmpty && visSlots.isEmpty)
                  _EmptyStateCard(
                    icon: '🅿️',
                    message: t(language: lang, ar: 'لا توجد مواقف متاحة.', en: 'No slots available.'),
                  ),
              ],
            ),
          );
        }

        Widget buildVehicles() {
          return RefreshIndicator(
            onRefresh: _onRefresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
              children: <Widget>[
                _SectionTitle(
                  emoji: '🚗',
                  title: t(language: lang, ar: 'سياراتي', en: 'My Vehicles'),
                ),
                const SizedBox(height: 16),
                GlassCard(
                  padding: const EdgeInsets.all(16),
                  borderRadius: BorderRadius.circular(16),
                  borderColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: <Widget>[
                    Text(t(language: lang, ar: '➕ إضافة سيارة', en: '➕ Add Vehicle'),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: _newVehiclePlateController,
                      label: t(language: lang, ar: 'رقم اللوحة', en: 'Plate Number'),
                    ),
                    const SizedBox(height: 8),
                    CustomTextField(
                      controller: _newVehicleModelController,
                      label: t(language: lang, ar: 'الموديل', en: 'Model'),
                    ),
                    const SizedBox(height: 8),
                    CustomTextField(
                      controller: _newVehicleColorController,
                      label: t(language: lang, ar: 'اللون', en: 'Color'),
                    ),
                    const SizedBox(height: 8),
                    CustomTextField(
                      controller: _newVehicleDescController,
                      label: t(language: lang, ar: 'وصف', en: 'Description'),
                    ),
                    const SizedBox(height: 12),
                    CustomButton(
                      text: t(language: lang, ar: 'إضافة', en: 'Add'),
                      isLoading: _vehicleSaving,
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: _vehicleSaving ? null : () => _addVehicle(user),
                    ),
                  ]),
                ),
                const SizedBox(height: 16),
                if (vehicles.isEmpty)
                  _EmptyStateCard(
                    icon: '🚗',
                    message: t(language: lang, ar: 'لا توجد سيارات مضافة.\nأضف سيارتك الأولى!',
                      en: 'No vehicles added.\nAdd your first vehicle!'),
                  )
                else
                  ...vehicles.map((VehicleModel v) => _VehicleCard(
                    vehicle: v,
                    onRemove: () => _removeVehicle(user, v),
                  )),
              ],
            ),
          );
        }

        Widget buildHistory() {
          return RefreshIndicator(
            onRefresh: _onRefresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
              children: <Widget>[
                _SectionTitle(
                  emoji: '📋',
                  title: t(language: lang, ar: 'سجل الحجوزات', en: 'Booking History'),
                ),
                const SizedBox(height: 16),
                if (reservations.isEmpty)
                  _EmptyStateCard(
                    icon: '📋',
                    message: t(language: lang, ar: 'لا توجد حجوزات بعد.', en: 'No bookings yet.'),
                    action: FilledButton.icon(
                      onPressed: () => ref.read(dashboardControllerProvider.notifier).setTab(_DashboardTab.parking.index),
                      icon: const Icon(Icons.local_parking),
                      label: Text(t(language: lang, ar: 'احجع مكان', en: 'Book a Spot')),
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  )
                else
                  ...reservations.map((Reservation r) => _ReservationCard(
                    reservation: r,
                    lang: lang,
                    statusLabel: _statusLabel(r.status),
                    statusColor: _statusColor(r.status),
                    formattedStart: _formatDate(r.startTime),
                    formattedEnd: r.endTime != null ? _formatDate(r.endTime!) : null,
                    onComplete: r.status == 'active' && r.type == 'open'
                      ? () => _showCompleteOpenDialog(user: user, reservation: r, activeSubscription: subscription)
                      : null,
                    onExtend: r.status == 'active' && r.type != 'open'
                        ? () => _showExtendReservationDialog(r: r, user: user, activeSubscription: subscription)
                        : null,
                    onCancel: r.status == 'active'
                      ? () async {
                          try {
                            await ref.read(dashboardControllerProvider.notifier).cancelReservation(r);
                            ref.invalidate(myReservationsProvider);
                          } catch (e) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                          }
                        }
                      : null,
                  )),
              ],
            ),
          );
        }

        Widget buildSubscription() {
          final bool hasPro = subscription?.isActive == true;
          final bool isProActive = subscription?.isActive == true && user.plan == 'pro';
          final bool isCancelled = user.planCancelledAt != null;
          final bool autoRenew = user.planAutoRenew ?? true;

          WidgetsBinding.instance.addPostFrameCallback((_) async {
            if (!mounted) return;
            await ref.read(dashboardControllerProvider.notifier)
                .checkSubscriptionExpiry(user);
          });

          return RefreshIndicator(
            onRefresh: _onRefresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
              children: <Widget>[
                _SectionTitle(
                  emoji: '⭐',
                  title: t(language: lang, ar: 'الباقة', en: 'My Plan'),
                ),
                const SizedBox(height: 16),

                // ── Pro Subscription Details ──────────────────────────
                if (isProActive || (user.plan == 'pro' && subscription != null)) ...[
                  GlassCard(
                    padding: const EdgeInsets.all(18),
                    borderRadius: BorderRadius.circular(16),
                    borderColor: isCancelled
                        ? AppColors.orange.withValues(alpha: 0.4)
                        : AppColors.yellow.withValues(alpha: 0.5),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        // Header: Pro badge + status
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            if (isCancelled)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.orange.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  t(language: lang, ar: 'ملغي', en: 'Cancelled'),
                                  style: const TextStyle(
                                    color: AppColors.orange, fontSize: 11, fontWeight: FontWeight.w700),
                                ),
                              )
                            else
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.green.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
                                  const Icon(Icons.check_circle, size: 12, color: AppColors.green),
                                  const SizedBox(width: 4),
                                  Text(
                                    t(language: lang, ar: 'نشط', en: 'Active'),
                                    style: const TextStyle(
                                      color: AppColors.green, fontSize: 11, fontWeight: FontWeight.w700),
                                  ),
                                ]),
                              ),
                            Row(children: <Widget>[
                              const Text('👑', style: TextStyle(fontSize: 18)),
                              const SizedBox(width: 6),
                              Text(
                                t(language: lang, ar: 'Pro', en: 'Pro'),
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w900, color: AppColors.yellow),
                              ),
                            ]),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Start date
                        _InfoRow(
                          icon: '📅',
                          label: t(language: lang, ar: 'تاريخ البدء', en: 'Start Date'),
                          value: user.planStartDate != null
                              ? DateFormat('yyyy-MM-dd').format(
                                  user.planStartDate!.toLocal())
                              : '—',
                          lang: lang,
                        ),
                        const SizedBox(height: 6),

                        // End date + days remaining
                        _InfoRow(
                          icon: '⏳',
                          label: t(language: lang, ar: 'تاريخ الانتهاء', en: 'End Date'),
                          value: user.planEndDate != null
                              ? '${DateFormat('yyyy-MM-dd').format(user.planEndDate!.toLocal())}  (${_daysRemainingText(user.planEndDate!.toIso8601String(), lang)})'
                              : '—',
                          lang: lang,
                        ),
                        const SizedBox(height: 6),

                        // Duration
                        _InfoRow(
                          icon: '📆',
                          label: t(language: lang, ar: 'المدة', en: 'Duration'),
                          value: user.planDurationDays != null
                              ? '${user.planDurationDays} ${t(language: lang, ar: 'يوم', en: 'days')}'
                              : '30 ${t(language: lang, ar: 'يوم', en: 'days')}',
                          lang: lang,
                        ),
                        const SizedBox(height: 6),

                        // Payment method
                        _InfoRow(
                          icon: '💳',
                          label: t(language: lang, ar: 'طريقة الدفع', en: 'Payment'),
                          value: subscription?.payment ?? '—',
                          lang: lang,
                        ),
                        const SizedBox(height: 6),

                        // Auto-renew status
                        _InfoRow(
                          icon: autoRenew ? '🔄' : '⛔',
                          label: t(language: lang, ar: 'التجديد التلقائي', en: 'Auto-Renew'),
                          value: autoRenew
                              ? t(language: lang, ar: 'مفعل', en: 'Enabled')
                              : t(language: lang, ar: 'ملغي', en: 'Disabled'),
                          lang: lang,
                        ),

                        // Hours progress bar
                        const SizedBox(height: 16),
                        _ProHoursBar(
                          usedHours: user.planHoursUsed ?? subscription?.hoursUsed ?? 0,
                          lang: lang,
                        ),

                        const SizedBox(height: 16),

                        // Cancel button (only if not already cancelled)
                        if (!isCancelled)
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.cancel_outlined, size: 18),
                              label: Text(
                                t(language: lang, ar: 'إلغاء التجديد التلقائي', en: 'Cancel Auto-Renew')),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.orange,
                                side: BorderSide(color: AppColors.orange.withValues(alpha: 0.5)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: subscription != null
                                  ? () => _cancelSubscription(user, subscription!)
                                  : null,
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.orange.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.orange.withValues(alpha: 0.2)),
                            ),
                            child: Row(
                              children: <Widget>[
                                const Icon(Icons.info_outline, size: 16, color: AppColors.orange),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    t(language: lang,
                                      ar: 'تم إلغاء التجديد التلقائي — الباقة سارية حتى تاريخ الانتهاء',
                                      en: 'Auto-renew cancelled — plan active until end date'),
                                    style: const TextStyle(
                                      color: AppColors.orange, fontSize: 12, fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ] else ...[
                  // ── No Plan — Show Subscribe Option ──────────────────
                  GlassCard(
                    padding: const EdgeInsets.all(18),
                    borderRadius: BorderRadius.circular(16),
                    borderColor: AppColors.yellow.withValues(alpha: 0.3),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.darkText2.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                t(language: lang, ar: 'بدون اشتراك', en: 'No Plan'),
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                                  fontSize: 11, fontWeight: FontWeight.w700),
                              ),
                            ),
                            Row(children: <Widget>[
                              const Text('👑', style: TextStyle(fontSize: 18)),
                              const SizedBox(width: 6),
                              Text(
                                t(language: lang, ar: 'Pro', en: 'Pro'),
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w900, color: AppColors.yellow),
                              ),
                            ]),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          t(language: lang,
                            ar: '150 جنيه / 30 يوم — 30 ساعة مجانية شهرياً',
                            en: '150 EGP / 30 days — 30 free hours monthly'),
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          t(language: lang,
                            ar: '⭐ أولوية الحجز',
                            en: '⭐ Priority booking'),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.yellow, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            icon: const Icon(Icons.star_outline, size: 18),
                            label: Text(
                              t(language: lang, ar: 'اشتراك في Pro', en: 'Subscribe to Pro')),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.yellow,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              textStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                            ),
                            onPressed: () => _showSubscribeDialog(user),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        }

        Widget buildProfile() {

          final ThemeMode currentMode = ref.watch(themeModeProvider);
          final bool isDark = currentMode == ThemeMode.dark;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
            children: <Widget>[
              _SectionTitle(
                emoji: '👤',
                title: t(language: lang, ar: 'الملف الشخصي', en: 'My Profile'),
              ),
              const SizedBox(height: 16),

              // ── Avatar + wallet ──────────────────────────────────────────
              GlassCard(
                padding: const EdgeInsets.all(18),
                borderRadius: BorderRadius.circular(16),
                borderColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                      // Verified badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.green.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
                          const Icon(Icons.verified, size: 14, color: AppColors.green),
                          const SizedBox(width: 4),
                          Text(
                            t(language: lang, ar: 'حساب موثّق ✓', en: 'Verified Account ✓'),
                            style: const TextStyle(
                              color: AppColors.green,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 10),
                      // Wallet balance
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
                          const Text('👜', style: TextStyle(fontSize: 16)),
                          const SizedBox(width: 6),
                          Text(
                            '${user.walletBalance ?? 0} ${t(language: lang, ar: 'جنيه', en: 'EGP')}',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w900),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        t(language: lang, ar: 'رصيد المحفظة', en: 'Wallet Balance'),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4)),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: 160,
                        child: OutlinedButton.icon(
                          icon: const Text('📱', style: TextStyle(fontSize: 12)),
                          label: Text(
                            t(language: lang, ar: 'شحن بمحفظة إلكترونية', en: 'Top Up via E-Wallet'),
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: () => _openRechargeModal(user),
                        ),
                      ),
                    ]),
                    // Avatar circle with photo upload
                    AppUserAvatar(
                      photoURL: user.photoURL,
                      name: user.displayName,
                      radius: 34,
                      onUpload: () async {
                        try {
                          final service = ref.read(storageServiceProvider);
                          final image = await service.pickImage();
                          if (image == null) return;
                          final url = await service.uploadAvatar(uid: user.uid, image: image);
                          if (url != null && mounted) {
                            await ref.read(userServiceProvider).updateUser(
                              uid: user.uid,
                              data: <String, dynamic>{'photoURL': url},
                            );
                          }
                        } catch (e) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(e.toString())),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // ── Appearance settings card ─────────────────────────────────
              GlassCard(
                padding: const EdgeInsets.all(16),
                borderRadius: BorderRadius.circular(16),
                borderColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // Section label
                    Text(
                      t(language: lang, ar: '🎨 المظهر والإعدادات', en: '🎨 Appearance'),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 14),

                    // ── Dark / Light mode ──────────────────────────────────
                    SettingRow(
                      icon: isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                      iconColor: isDark ? AppColors.darkAccent2 : AppColors.lightAccent,
                      label: t(
                        language: lang,
                        ar: 'وضع الإضاءة',
                        en: 'Appearance Mode',
                      ),
                      child: Row(children: <Widget>[
                        ModeChip(
                          label: t(language: lang, ar: '🌙 داكن', en: '🌙 Dark'),
                          selected: isDark,
                          onTap: () => ref.read(themeModeProvider.notifier).state =
                              ThemeMode.dark,
                        ),
                        const SizedBox(width: 8),
                        ModeChip(
                          label: t(language: lang, ar: '☀️ فاتح', en: '☀️ Light'),
                          selected: !isDark,
                          onTap: () => ref.read(themeModeProvider.notifier).state =
                              ThemeMode.light,
                        ),
                      ]),
                    ),

                    const SizedBox(height: 10),
                    Divider(
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.06)),
                    const SizedBox(height: 10),

                    // ── Language ──────────────────────────────────────────
                    SettingRow(
                      icon: Icons.language_rounded,
                      iconColor: Theme.of(context).colorScheme.primary,
                      label: t(language: lang, ar: 'اللغة', en: 'Language'),
                      child: Row(children: <Widget>[
                        ModeChip(
                          label: 'العربية 🇪🇬',
                          selected: lang == AppLanguage.ar,
                          onTap: () => ref.read(languageProvider.notifier).state =
                              AppLanguage.ar,
                        ),
                        const SizedBox(width: 8),
                        ModeChip(
                          label: 'English 🇬🇧',
                          selected: lang == AppLanguage.en,
                          onTap: () => ref.read(languageProvider.notifier).state =
                              AppLanguage.en,
                        ),
                      ]),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // ── Edit form card ───────────────────────────────────────────
              GlassCard(
                padding: const EdgeInsets.all(16),
                borderRadius: BorderRadius.circular(16),
                borderColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: <Widget>[
                  Text(
                    t(language: lang, ar: '✏️ تعديل البيانات', en: '✏️ Edit Info'),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),
                  CustomTextField(
                    controller: _fnameController,
                    label: t(language: lang, ar: 'الاسم الأول', en: 'First Name'),
                  ),
                  const SizedBox(height: 8),
                  CustomTextField(
                    controller: _lnameController,
                    label: t(language: lang, ar: 'الاسم الأخير', en: 'Last Name'),
                  ),
                  const SizedBox(height: 8),
                  CustomTextField(
                    controller: _phoneController,
                    label: t(language: lang, ar: 'رقم الهاتف', en: 'Phone Number'),
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 8),
                  CustomTextField(
                    controller: _vehicleController,
                    label: t(language: lang, ar: 'رقم لوحة السيارة', en: 'Vehicle Plate'),
                  ),
                  const SizedBox(height: 16),
                  CustomButton(
                    text: t(language: lang, ar: 'حفظ التغييرات', en: 'Save Changes'),
                    isLoading: state.loading,
                    icon: const Icon(Icons.save_outlined),
                    onPressed: state.loading ? null : () => _saveProfile(user),
                  ),
                ]),
              ),

              const SizedBox(height: 14),

              // ── Sign out ─────────────────────────────────────────────────
              CustomButton(
                text: t(language: lang, ar: 'تسجيل الخروج', en: 'Sign Out'),
                type: ButtonType.danger,
                icon: const Icon(Icons.logout, size: 18),
                onPressed: _signOut,
              ),
            ],
          );
        }

        // ── Scaffold ──────────────────────────────────────────────────────

        return Scaffold(
          extendBodyBehindAppBar: false,
          appBar: AppBar(
            centerTitle: false,
            elevation: 0,
            scrolledUnderElevation: 0,
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            surfaceTintColor: Colors.transparent,
            title: Row(children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  'assets/images/2.png',
                  width: 32, height: 32,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 10),
              Text('KYS', style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900, letterSpacing: 2)),
            ]),
            actions: <Widget>[
              // Wallet chip
              Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
                  const Text('👜', style: TextStyle(fontSize: 13)),
                  const SizedBox(width: 5),
                  Text(
                    '${user.walletBalance ?? 0} ${t(language: lang, ar: 'جنيه', en: 'EGP')}',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ]),
              ),
              if (user.isAdmin)
                IconButton(
                  onPressed: () => context.go('/admin'),
                  icon: const Icon(Icons.admin_panel_settings_outlined),
                  tooltip: 'Admin',
                ),
            ],
          ),
          body: Container(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: SafeArea(
              child: Stack(
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 76),
                    child: Column(
                      children: <Widget>[
                        const AppVerifyBanner(),
                        Expanded(
                          child: IndexedStack(
                            index: currentTab.index,
                            children: <Widget>[
                              buildOverview(),
                              buildParking(),
                              buildVehicles(),
                              buildHistory(),
                              buildSubscription(),
                              const ProfileTab(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: FloatingTabBar(
                      selectedIndex: currentTab.index,
                      items: _DashboardTab.values.map((_DashboardTab tab) =>
                        FloatingTabItem(
                          icon: tab.icon,
                          activeIcon: tab.activeIcon,
                          label: t(language: lang, ar: tab.ar, en: tab.en),
                          emoji: tab.emoji,
                        ),
                      ).toList(),
                      onDestinationSelected: (int i) =>
                        ref.read(dashboardControllerProvider.notifier).setTab(i),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ─── Reusable Widgets ─────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.emoji, required this.title, this.suffix = ''});
  final String emoji;
  final String title;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    return Text(
      '$title$suffix $emoji',
      style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.label, required this.value, required this.sub, required this.color});
  final String label;
  final String value;
  final String sub;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final subTextColor = isDark ? AppColors.darkText2 : AppColors.lightText2;

    return GlassCard(
      padding: const EdgeInsets.all(14),
      borderRadius: BorderRadius.circular(14),
      borderColor: color.withValues(alpha: 0.2),
      child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: <Widget>[
        Text(label,
          style: theme.textTheme.bodySmall?.copyWith(color: subTextColor),
          maxLines: 1, overflow: TextOverflow.ellipsis),
        const Spacer(),
        Text(value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w900, color: color),
          maxLines: 1, overflow: TextOverflow.ellipsis),
        Text(sub,
          style: theme.textTheme.labelSmall?.copyWith(color: subTextColor),
          maxLines: 1, overflow: TextOverflow.ellipsis),
      ]),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  const _VehicleCard({required this.vehicle, this.onRemove});
  final VehicleModel vehicle;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        borderRadius: BorderRadius.circular(14),
        borderColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
      child: Row(children: <Widget>[
        IconButton(
          icon: const Icon(Icons.delete_outline, size: 20),
          color: AppColors.red,
          onPressed: onRemove,
        ),
        const Spacer(),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: <Widget>[
            Text(vehicle.plate, overflow: TextOverflow.ellipsis, maxLines: 1,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w900)),
            if ([vehicle.model, vehicle.color, vehicle.desc].any((String? s) => (s ?? '').isNotEmpty))
              Text(
                [vehicle.model, vehicle.color, vehicle.desc]
                    .where((String? s) => (s ?? '').isNotEmpty).join(' · '),
                overflow: TextOverflow.ellipsis, maxLines: 2,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
              ),
          ]),
        ),
        const SizedBox(width: 12),
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Center(child: Text('🚗', style: TextStyle(fontSize: 20))),
        ),
      ]),
    ));
  }
}

class _ReservationCard extends StatelessWidget {
  const _ReservationCard({
    required this.reservation,
    required this.statusLabel,
    required this.statusColor,
    required this.formattedStart,
    required this.lang,
    this.formattedEnd,
    this.onCancel,
    this.onExtend,
    this.onComplete,
  });
  final Reservation reservation;
  final String statusLabel;
  final Color statusColor;
  final String formattedStart;
  final AppLanguage lang;
  final String? formattedEnd;
  final VoidCallback? onCancel;
  final VoidCallback? onExtend;
  final VoidCallback? onComplete;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.darkAccent : AppColors.lightAccent;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        borderRadius: BorderRadius.circular(14),
        borderColor: statusColor.withValues(alpha: 0.2),
      child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: <Widget>[
        Row(children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(statusLabel, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.w700)),
          ),
          const Spacer(),
          Text('🅿️ ${reservation.slotId.split('_').last}',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 6),
        Row(children: [
          Icon(Icons.schedule_outlined, size: 13,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4)),
          const SizedBox(width: 4),
          Text(formattedStart,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4))),
          if (formattedEnd != null) ...[
            const SizedBox(width: 8),
            Icon(Icons.arrow_forward, size: 11,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)),
            const SizedBox(width: 4),
            Expanded(
              child: Text(formattedEnd!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4))),
            ),
          ],
        ]),
        const SizedBox(height: 4),
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: (reservation.type == 'open'
                  ? Theme.of(context).colorScheme.primary
                  : AppColors.orange).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(t(language: lang,
              ar: reservation.type == 'open' ? 'مفتوح' : 'محدد',
              en: reservation.type == 'open' ? 'Open' : 'Fixed'),
              style: TextStyle(
                color: reservation.type == 'open'
                    ? Theme.of(context).colorScheme.primary
                    : AppColors.orange,
                fontSize: 10, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 8),
          Text('${reservation.cost} EGP',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).colorScheme.primary)),
          const Spacer(),
          Icon(Icons.payment_outlined, size: 13,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4)),
          const SizedBox(width: 3),
          Text(_paymentLabel(reservation.payment, lang),
              style: Theme.of(context).textTheme.labelSmall),
        ]),
        if (onCancel != null || onExtend != null || onComplete != null) ...<Widget>[
          const SizedBox(height: 10),
          Row(children: <Widget>[
            if (onComplete != null)
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onComplete,
                  icon: const Icon(Icons.lock_outline, size: 16),
                  label: const Text('Complete'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.green,
                    side: BorderSide(color: AppColors.green.withValues(alpha: 0.5)),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            if (onComplete != null && (onExtend != null || onCancel != null)) const SizedBox(width: 8),
            if (onExtend != null)
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onExtend,
                  icon: const Icon(Icons.timer_outlined, size: 16),
                  label: const Text('Extend'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: accentColor,
                    side: BorderSide(color: accentColor.withValues(alpha: 0.5)),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            if (onExtend != null && onCancel != null) const SizedBox(width: 8),
            if (onComplete != null && onCancel != null && onExtend == null) const SizedBox(width: 8),
            if (onCancel != null)
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onCancel,
                  icon: const Icon(Icons.cancel_outlined, size: 16),
                  label: const Text('Cancel'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.red,
                    side: const BorderSide(color: AppColors.red),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
          ]),
        ],
      ]),
    ));
  }
}

class _EmptyStateCard extends StatelessWidget {
  const _EmptyStateCard({required this.icon, required this.message, this.action});
  final String icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: GlassCard(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
        borderRadius: BorderRadius.circular(16),
        borderColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
      child: Column(children: <Widget>[
        Text(icon, style: const TextStyle(fontSize: 44)),
        const SizedBox(height: 12),
        Text(message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            height: 1.5)),
        if (action != null) ...<Widget>[
          const SizedBox(height: 18),
          action!,
        ],
      ]),
    ));
  }
}

String _paymentLabel(String payment, AppLanguage lang) {
  switch (payment) {
    case 'ewallet':
      return t(language: lang, ar: 'محفظة إلكترونية', en: 'E-Wallet');
    case 'cash':
      return t(language: lang, ar: 'كاش', en: 'Cash');
    default:
      return t(language: lang, ar: 'رصيدي', en: 'Wallet');
  }
}

class _PaymentChip extends StatelessWidget {
  const _PaymentChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected
            ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.12)
            : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Center(
          child: Text(label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              color: selected
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
            )),
        ),
      ),
    );
  }
}

class _PricingCard extends StatelessWidget {
  const _PricingCard({
    required this.title,
    required this.price,
    required this.period,
    required this.description,
    required this.isActive,
    required this.isPro,
    required this.features,
    required this.onSubscribe,
    this.onCancel,
    required this.lang,
  });
  final String title;
  final String price;
  final String period;
  final String description;
  final bool isActive;
  final bool isPro;
  final List<String> features;
  final VoidCallback? onSubscribe;
  final VoidCallback? onCancel;
  final AppLanguage lang;

  @override
  Widget build(BuildContext context) {
    final Color accentColor = isPro ? AppColors.yellow : Theme.of(context).colorScheme.primary;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isPro ? accentColor.withValues(alpha: 0.4) : Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
          width: isPro ? 2 : 1,
        ),
        gradient: isPro
          ? LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.yellow.withValues(alpha: 0.04), Colors.transparent],
            )
          : null,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: <Widget>[
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: <Widget>[
          if (isPro && isActive && onCancel != null)
            FilledButton(
              onPressed: onCancel,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.red.withValues(alpha: 0.12),
                foregroundColor: AppColors.red,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                textStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
              ),
              child: Text(t(language: lang, ar: 'إلغاء الباقة', en: 'Cancel Plan')),
            )
          else if (isPro && !isActive && onSubscribe != null)
            FilledButton(
              onPressed: onSubscribe,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.yellow,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                textStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
              ),
              child: Text(t(language: lang, ar: 'اشتراك', en: 'Subscribe Now')),
            )
          else if (isActive)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.green.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(t(language: lang, ar: '✓ نشط', en: '✓ Active'),
                style: TextStyle(color: AppColors.green, fontWeight: FontWeight.w700, fontSize: 12)),
            )
          else
            const SizedBox.shrink(),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: <Widget>[
            if (isPro)
              Text(description,
                style: TextStyle(color: accentColor, fontSize: 11, fontWeight: FontWeight.w700)),
            Text(title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
          ]),
        ]),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: <Widget>[
            Text(period,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5))),
            const SizedBox(width: 6),
            Text(price,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w900, color: accentColor)),
          ],
        ),
        if (!isPro)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(description,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5))),
          ),
        if (features.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          ...features.map((String f) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(f,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4)),
          )),
        ],
      ]),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.lang,
    required this.available,
    required this.occupied,
    required this.yours,
    required this.queued,
  });

  final AppLanguage lang;
  final String available;
  final String occupied;
  final String yours;
  final String queued;

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 12, runSpacing: 6, children: <Widget>[
      _LegendItem(color: AppColors.green, text: available),
      _LegendItem(color: AppColors.red, text: occupied),
      _LegendItem(color: AppColors.yellow, text: yours),
      _LegendItem(color: AppColors.orange, text: queued),
    ]);
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.text});
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
      Container(
        width: 10, height: 10,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.2),
          border: Border.all(color: color, width: 1.5),
          shape: BoxShape.circle,
        ),
      ),
      const SizedBox(width: 5),
      Text(text, style: Theme.of(context).textTheme.labelSmall),
    ]);
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.lang,
  });
  final String icon;
  final String label;
  final String value;
  final AppLanguage lang;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text('$icon $label',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5))),
        Text(value,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7))),
      ],
    );
  }
}

class _ProHoursBar extends StatelessWidget {
  const _ProHoursBar({
    required this.usedHours,
    required this.lang,
  });

  final int usedHours;
  final AppLanguage lang;

  @override
  Widget build(BuildContext context) {
    const int totalFree = 30;
    final int remaining = (totalFree - usedHours).clamp(0, totalFree);
    final double progress = (usedHours / totalFree).clamp(0.0, 1.0);
    final bool expired = remaining <= 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: expired
              ? AppColors.red.withValues(alpha: 0.3)
              : AppColors.yellow.withValues(alpha: 0.4),
        ),
        color: expired
            ? AppColors.red.withValues(alpha: 0.06)
            : AppColors.yellow.withValues(alpha: 0.06),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                expired
                    ? t(language: lang, ar: '⏰ الساعات المجانية خلصت', en: '⏰ Free hours used up')
                    : t(language: lang, ar: '⭐ الساعات المجانية المتبقية', en: '⭐ Free hours remaining'),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: expired ? AppColors.red : AppColors.yellow,
                ),
              ),
              Text(
                expired
                    ? '0 / $totalFree'
                    : '$remaining / $totalFree',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: expired ? AppColors.red : AppColors.yellow,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.08),
              valueColor: AlwaysStoppedAnimation<Color>(
                expired ? AppColors.red : AppColors.yellow,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            t(language: lang,
              ar: 'استخدمت $usedHours من $totalFree ساعة مجانية',
              en: 'Used $usedHours of $totalFree free hours'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }
}

extension _FirstOrNull<E> on Iterable<E> {
  E? get firstOrNull => isEmpty ? null : first;
}

