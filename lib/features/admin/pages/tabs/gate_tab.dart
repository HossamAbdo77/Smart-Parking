import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/app_text.dart';
import '../../../../services/firebase_providers.dart';
import '../../widgets/admin_common.dart';

const _kEspPaths = 'esp_ips';
const _kStatusPath = 'esp1_status';
const _kCommandsPath = 'esp1_commands';

class GateTab extends ConsumerStatefulWidget {
  const GateTab({super.key});

  @override
  ConsumerState<GateTab> createState() => _GateTabState();
}

class _GateTabState extends ConsumerState<GateTab> {
  Map<String, String> _espIps = {};
  bool _loading = true;

  // Status from RTDB
  bool _servo1 = false;
  bool _servo2 = false;
  bool _relay1 = false;
  int _carsInside = 0;

  bool _statusLoaded = false;

  StreamSubscription<DatabaseEvent>? _rtdbSub;
  StreamSubscription<DatabaseEvent>? _statusSub;

  @override
  void initState() {
    super.initState();
    _listenRtdb();
    _listenStatus();
  }

  @override
  void dispose() {
    _rtdbSub?.cancel();
    _statusSub?.cancel();
    super.dispose();
  }

  void _listenRtdb() {
    final db = ref.read(databaseProvider);
    final rtdbRef = db.ref(_kEspPaths);
    _rtdbSub = rtdbRef.onValue.listen((event) {
      final data = event.snapshot.value;
      final ips = <String, String>{};
      if (data is Map) {
        for (final entry in data.entries) {
          final key = entry.key.toString();
          final val = entry.value?.toString().trim().replaceAll('"', '') ?? '';
          if (val.isNotEmpty) {
            ips[key] = val;
          }
        }
      }
      if (mounted) {
        setState(() { _espIps = ips; _loading = false; });
      }
    }, onError: (_) {
      if (mounted) {
        setState(() => _loading = false);
      }
    });
  }

  void _listenStatus() {
    final db = ref.read(databaseProvider);
    final statusRef = db.ref(_kStatusPath);
    _statusSub = statusRef.onValue.listen((event) {
      final data = event.snapshot.value;
      if (data is Map) {
        if (mounted) {
          setState(() {
            _servo1 = data['servo1'] == true;
            _servo2 = data['servo2'] == true;
            _relay1 = data['relay1'] == true;
            _carsInside = (data['carsInside'] as num?)?.toInt() ?? 0;
            _statusLoaded = true;
          });
        }
      }
    }, onError: (_) {
      if (mounted) {
        setState(() => _statusLoaded = false);
      }
    });
  }

  Future<void> _sendCommand(String cmd, {String val = ''}) async {
    final db = ref.read(databaseProvider);
    final cmdRef = db.ref(_kCommandsPath);
    try {
      await cmdRef.set({
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'cmd': cmd,
        'val': val,
      });
    } catch (e) {
      _showSnack('⚠️ Command failed: $e');
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: () async {},
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          // ── Header ──────────────────────────────────────
          Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  '${t(language: lang, ar: 'التحكم بالبوابة', en: 'Gate Control')} 🚧',
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
                Text(
                  t(
                    language: lang,
                    ar: 'تحكم عبر Firebase RTDB',
                    en: 'Control via Firebase RTDB',
                  ),
                  style: theme.textTheme.bodySmall,
                ),
              ]),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _statusLoaded
                    ? Colors.green.withValues(alpha: 0.12)
                    : Colors.red.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _statusLoaded ? Colors.green : Colors.red,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  _statusLoaded
                      ? t(language: lang, ar: 'متصل', en: 'Connected')
                      : t(language: lang, ar: 'غير متصل', en: 'Disconnected'),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: _statusLoaded ? Colors.green : Colors.red,
                  ),
                ),
              ]),
            ),
          ]),
          const SizedBox(height: 16),

          // ── Discovered ESPs ──────────────────────────────
          if (_espIps.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cs.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: cs.error.withValues(alpha: 0.2)),
                ),
                child: Row(children: [
                  const Icon(Icons.warning_amber_rounded, color: Colors.orange),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      t(
                        language: lang,
                        ar: 'لم يتم العثور على أي ESP في RTDB',
                        en: 'No ESPs found in RTDB',
                      ),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ]),
              ),
            )
          else
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: cs.outline.withValues(alpha: 0.15)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  t(language: lang, ar: '🔍 الأجهزة المكتشفة', en: 'Discovered Devices'),
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                ..._espIps.entries.map((e) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(children: [
                    Container(
                      width: 8, height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: cs.primary.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(e.key, style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFamily: 'monospace',
                    )),
                    const Spacer(),
                    Text(e.value, style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                      color: cs.onSurface.withValues(alpha: 0.7),
                    )),
                  ]),
                )),
              ]),
            ),

          // ── Status Cards ────────────────────────────────
          if (!_statusLoaded)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cs.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: cs.error.withValues(alpha: 0.2)),
                ),
                child: Row(children: [
                  const Icon(Icons.cloud_off, color: Colors.red),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      t(
                        language: lang,
                        ar: 'لم يتم استلام الحالة من ESP1 — تأكد من تشغيل الجهاز',
                        en: 'No status from ESP1 — make sure the device is on',
                      ),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ]),
              ),
            ),

          Row(children: [
            Expanded(
              child: _StatusCard(
                icon: Icons.door_front_door_outlined,
                label: t(language: lang, ar: 'بوابة الدخول', en: 'Entry Gate'),
                value: _servo1 ? '🔓' : '🔒',
                subtitle: _servo1
                    ? t(language: lang, ar: 'مفتوحة', en: 'Open')
                    : t(language: lang, ar: 'مغلقة', en: 'Closed'),
                color: _servo1 ? Colors.green : cs.onSurface.withValues(alpha: 0.4),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatusCard(
                icon: Icons.door_front_door_outlined,
                label: t(language: lang, ar: 'بوابة الخروج', en: 'Exit Gate'),
                value: _servo2 ? '🔓' : '🔒',
                subtitle: _servo2
                    ? t(language: lang, ar: 'مفتوحة', en: 'Open')
                    : t(language: lang, ar: 'مغلقة', en: 'Closed'),
                color: _servo2 ? Colors.green : cs.onSurface.withValues(alpha: 0.4),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatusCard(
                icon: Icons.lightbulb_outline,
                label: t(language: lang, ar: 'الإنارة', en: 'Lighting'),
                value: _relay1 ? '💡' : '🌑',
                subtitle: _relay1
                    ? t(language: lang, ar: 'شغّالة', en: 'On')
                    : t(language: lang, ar: 'مطفية', en: 'Off'),
                color: _relay1 ? Colors.amber : cs.onSurface.withValues(alpha: 0.4),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatusCard(
                icon: Icons.directions_car_outlined,
                label: t(language: lang, ar: 'السيارات بالداخل', en: 'Cars Inside'),
                value: '$_carsInside',
                color: cs.primary,
              ),
            ),
          ]),
          const SizedBox(height: 16),

          // ── Gate 1 Controls (Entry) ────────────────────
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: cs.outline.withValues(alpha: 0.15)),
            ),
            child: Column(children: [
              Row(children: [
                Text('🚧',
                    style: TextStyle(fontSize: 16, color: cs.onSurface)),
                const SizedBox(width: 6),
                Text(
                  t(language: lang, ar: 'بوابة الدخول - Servo 1',
                      en: 'Entry Gate — Servo 1'),
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                AppBadge(
                  label: _servo1
                      ? t(language: lang, ar: 'مفتوح', en: 'Open')
                      : t(language: lang, ar: 'مغلق', en: 'Closed'),
                  color: _servo1 ? Colors.green : Colors.red,
                ),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _sendCommand('gate_open', val: '1'),
                    icon: const Icon(Icons.lock_open_outlined, size: 18),
                    label: Text(t(language: lang, ar: '🔓 فتح بوابة الدخول',
                        en: 'Open Entry Gate')),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.green.shade600,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _sendCommand('gate_close', val: '1'),
                    icon: const Icon(Icons.lock_outline, size: 18),
                    label: Text(t(language: lang, ar: '🔒 قفل بوابة الدخول',
                        en: 'Close Entry Gate')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade600,
                      side: BorderSide(color: Colors.red.shade600),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 6),
              Text(
                t(language: lang, ar: 'سيتم الغلق تلقائياً بعد 5 ثواني',
                    en: 'Auto-closes after 5 seconds'),
                style: theme.textTheme.labelSmall?.copyWith(
                    color: cs.onSurface.withValues(alpha: 0.5)),
              ),
            ]),
          ),
          const SizedBox(height: 12),

          // ── Gate 2 Controls (Exit) ─────────────────────
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: cs.outline.withValues(alpha: 0.15)),
            ),
            child: Column(children: [
              Row(children: [
                Text('🚧',
                    style: TextStyle(fontSize: 16, color: cs.onSurface)),
                const SizedBox(width: 6),
                Text(
                  t(language: lang, ar: 'بوابة الخروج - Servo 2',
                      en: 'Exit Gate — Servo 2'),
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                AppBadge(
                  label: _servo2
                      ? t(language: lang, ar: 'مفتوح', en: 'Open')
                      : t(language: lang, ar: 'مغلق', en: 'Closed'),
                  color: _servo2 ? Colors.green : Colors.red,
                ),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _sendCommand('gate_open', val: '2'),
                    icon: const Icon(Icons.lock_open_outlined, size: 18),
                    label: Text(t(language: lang, ar: '🔓 فتح بوابة الخروج',
                        en: 'Open Exit Gate')),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.green.shade600,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _sendCommand('gate_close', val: '2'),
                    icon: const Icon(Icons.lock_outline, size: 18),
                    label: Text(t(language: lang, ar: '🔒 قفل بوابة الخروج',
                        en: 'Close Exit Gate')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade600,
                      side: BorderSide(color: Colors.red.shade600),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 6),
              Text(
                t(language: lang, ar: 'سيتم الغلق تلقائياً بعد 5 ثواني',
                    en: 'Auto-closes after 5 seconds'),
                style: theme.textTheme.labelSmall?.copyWith(
                    color: cs.onSurface.withValues(alpha: 0.5)),
              ),
            ]),
          ),
          const SizedBox(height: 12),

          // ── Lighting Control ────────────────────────────
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: cs.outline.withValues(alpha: 0.15)),
            ),
            child: Column(children: [
              Row(children: [
                Text('💡',
                    style: TextStyle(fontSize: 16, color: cs.onSurface)),
                const SizedBox(width: 6),
                Text(
                  t(language: lang, ar: 'التحكم في الإنارة',
                      en: 'Lighting Control'),
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                AppBadge(
                  label: _relay1
                      ? t(language: lang, ar: 'مضاء', en: 'On')
                      : t(language: lang, ar: 'مطفأ', en: 'Off'),
                  color: _relay1 ? Colors.amber : Colors.grey,
                ),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _sendCommand('led_on'),
                    icon: const Icon(Icons.lightbulb, size: 18),
                    label: Text(t(language: lang, ar: '💡 تشغيل الإنارة',
                        en: 'Turn Lights On')),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.amber.shade600,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _sendCommand('led_off'),
                    icon: const Icon(Icons.lightbulb_outline, size: 18),
                    label: Text(t(language: lang, ar: '🌑 إيقاف الإنارة',
                        en: 'Turn Lights Off')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.grey.shade600,
                      side: BorderSide(color: Colors.grey.shade600),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ]),
            ]),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.subtitle,
  });
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 6),
        Text(value,
            style: theme.textTheme.titleLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.w900,
            )),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(subtitle!,
              style: theme.textTheme.labelSmall?.copyWith(fontSize: 9),
              textAlign: TextAlign.center),
        ],
        const SizedBox(height: 4),
        Text(label,
            style: theme.textTheme.labelSmall,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis),
      ]),
    );
  }
}
