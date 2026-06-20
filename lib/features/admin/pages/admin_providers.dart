import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/app_user.dart';
import '../../../models/reservation.dart';
import '../../../services/firebase_providers.dart';
import '../../admin/widgets/admin_common.dart';

// ─── Tab enum ─────────────────────────────────────────────────────────────────

enum AdminTab {
  overview(Icons.dashboard_outlined, Icons.dashboard, '📊', 'Overview', 'نظرة عامة'),
  users(Icons.people_outline, Icons.people, '👥', 'Users', 'مستخدمين'),
  pending(Icons.hourglass_empty_outlined, Icons.hourglass_empty, '⏳', 'Pending', 'بالإنتظار'),
  reservations(Icons.calendar_today_outlined, Icons.calendar_today, '📋', 'Bookings', 'الحجوزات'),
  wallets(Icons.account_balance_wallet_outlined, Icons.account_balance_wallet, '👜', 'Wallets', 'المحافظ'),
  suspicious(Icons.warning_amber_outlined, Icons.warning, '🚨', 'Suspicious', 'مشبوهة'),
  locations(Icons.location_on_outlined, Icons.location_on, '📍', 'Locations', 'أماكن'),
  rfidCards(Icons.credit_card_outlined, Icons.credit_card, '💳', 'RFID', 'كروت RFID'),
  gate(Icons.door_front_door_outlined, Icons.door_front_door, '🚧', 'Gate Control', 'التحكم بالبوابة'),
  logs(Icons.article_outlined, Icons.article, '📝', 'Logs', 'السجل');

  const AdminTab(this.icon, this.activeIcon, this.emoji, this.en, this.ar);
  final IconData icon;
  final IconData activeIcon;
  final String emoji;
  final String en;
  final String ar;
}

// ─── Providers ────────────────────────────────────────────────────────────────

final adminUsersProvider =
    FutureProvider.autoDispose<List<AppUser>>((ref) async {
  return ref.watch(adminServiceProvider).fetchRecentUsers();
});

final adminReservationsProvider =
    FutureProvider.autoDispose<List<Reservation>>((ref) async {
  return ref.watch(adminServiceProvider).fetchRecentReservations();
});

final walletLogsProvider =
    StreamProvider.autoDispose<List<WalletLogEntry>>((ref) {
  return ref
      .watch(firestoreProvider)
      .collection('walletLogs')
      .limit(200)
      .snapshots()
      .map((QuerySnapshot<Map<String, dynamic>> snap) {
    final List<WalletLogEntry> list =
        snap.docs.map(WalletLogEntry.fromDoc).toList();
    list.sort(
      (WalletLogEntry a, WalletLogEntry b) => b.time.compareTo(a.time),
    );
    return list;
  });
});
