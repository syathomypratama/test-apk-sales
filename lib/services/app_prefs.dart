import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Satu baris log persetujuan (consent).
class ConsentRecord {
  ConsentRecord({
    required this.userId,
    required this.timestamp,
    required this.policyVersion,
    required this.action,
  });

  final String userId;
  final DateTime timestamp;
  final String policyVersion;

  /// accepted | declined | revoked
  final String action;

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'timestamp': timestamp.toIso8601String(),
        'policy_version': policyVersion,
        'action': action,
      };

  factory ConsentRecord.fromJson(Map<String, dynamic> j) => ConsentRecord(
        userId: j['user_id'] as String,
        timestamp: DateTime.parse(j['timestamp'] as String),
        policyVersion: j['policy_version'] as String,
        action: j['action'] as String,
      );
}

/// Penyimpanan lokal untuk status onboarding, consent, dan izin.
/// Versi test: semua disimpan di perangkat. Di produksi, log consent
/// juga dikirim ke server (lihat README).
class AppPrefs {
  AppPrefs._();

  /// Naikkan versi ini kalau isi kebijakan berubah — user akan diminta
  /// menyetujui ulang.
  static const policyVersion = '1.0.0';

  static const _kOnboarding = 'onboarding_done';
  static const _kConsentVersion = 'consent_version';
  static const _kPermFlow = 'permission_flow_done';
  static const _kUserId = 'user_id';
  static const _kConsentLog = 'consent_log';

  static Future<SharedPreferences> get _p => SharedPreferences.getInstance();

  static Future<String> userId() async {
    final p = await _p;
    var id = p.getString(_kUserId);
    if (id == null) {
      id = const Uuid().v4();
      await p.setString(_kUserId, id);
    }
    return id;
  }

  static Future<bool> onboardingDone() async => (await _p).getBool(_kOnboarding) ?? false;
  static Future<void> setOnboardingDone(bool v) async => (await _p).setBool(_kOnboarding, v);

  static Future<bool> permissionFlowDone() async => (await _p).getBool(_kPermFlow) ?? false;
  static Future<void> setPermissionFlowDone(bool v) async => (await _p).setBool(_kPermFlow, v);

  static Future<String?> acceptedPolicyVersion() async => (await _p).getString(_kConsentVersion);

  static Future<bool> hasCurrentConsent() async => (await acceptedPolicyVersion()) == policyVersion;

  static Future<ConsentRecord> logConsent(String action) async {
    final p = await _p;
    final record = ConsentRecord(
      userId: await userId(),
      timestamp: DateTime.now(),
      policyVersion: policyVersion,
      action: action,
    );
    final list = p.getStringList(_kConsentLog) ?? <String>[];
    list.add(jsonEncode(record.toJson()));
    await p.setStringList(_kConsentLog, list);

    if (action == 'accepted') {
      await p.setString(_kConsentVersion, policyVersion);
    } else {
      await p.remove(_kConsentVersion);
    }
    return record;
  }

  static Future<List<ConsentRecord>> consentLog() async {
    final list = (await _p).getStringList(_kConsentLog) ?? <String>[];
    return list
        .map((s) => ConsentRecord.fromJson(jsonDecode(s) as Map<String, dynamic>))
        .toList()
        .reversed
        .toList();
  }

  /// Untuk testing: ulangi onboarding + alur izin (log consent tetap disimpan).
  static Future<void> resetFlow() async {
    final p = await _p;
    await p.remove(_kOnboarding);
    await p.remove(_kPermFlow);
  }

  // ---- Penyimpanan sederhana untuk data fitur ----

  static Future<List<Map<String, dynamic>>> readList(String key) async {
    final list = (await _p).getStringList(key) ?? <String>[];
    return list.map((s) => jsonDecode(s) as Map<String, dynamic>).toList();
  }

  static Future<void> writeList(String key, List<Map<String, dynamic>> items) async {
    await (await _p).setStringList(key, items.map(jsonEncode).toList());
  }
}
