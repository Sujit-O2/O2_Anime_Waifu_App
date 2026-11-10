// ignore_for_file: unused_import
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/services/diagnostics/why_engine.dart';
import 'package:anime_waifu/services/search/life_search_service.dart';
import 'package:anime_waifu/services/timemachine/phone_time_machine.dart';
import 'package:anime_waifu/services/security/personal_dlp_service.dart';
import 'package:anime_waifu/services/network/internet_doctor_service.dart';
import 'package:anime_waifu/services/battery/battery_simulator_service.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/utils/api_call.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/core/di/service_locator.dart' as di;
import 'package:anime_waifu/core/services/haptic_gate.dart';

// God-level Zero Two Engine — orchestrates ALL systems into one omniscient companion.
// One call → Why + Life Search + Time Machine + DLP + Internet + Battery + PC Bridge + LLM
// Fully functional, high-quality, no leaks, all dispose() handled.

class GodReport {
  final DateTime at;
  final WhyExplanation? why;
  final List<dynamic> lifeHits;
  final Map<String, dynamic>? timeDiff;
  final List<dynamic> dlpFindings;
  final InternetDiagnosis? internet;
  final WhatIfResult? batteryWhatIf;
  final String aiSummary;
  final double godScore; // 0-100

  const GodReport({
    required this.at,
    this.why,
    this.lifeHits = const [],
    this.timeDiff,
    this.dlpFindings = const [],
    this.internet,
    this.batteryWhatIf,
    required this.aiSummary,
    required this.godScore,
  });

  Map<String, dynamic> toJson() => {
    'at': at.toIso8601String(),
    'why': why?.toJson(),
    'lifeHits': lifeHits.length,
    'timeDiff': timeDiff,
    'dlpCount': dlpFindings.length,
    'internet': internet?.toMap(),
    'battery': batteryWhatIf?.summary,
    'aiSummary': aiSummary,
    'godScore': godScore,
  };
}

class GodEngine {
  GodEngine._();
  static final GodEngine instance = GodEngine._();

  bool _godActive = false;
  bool get isGodActive => _godActive;

  Timer? _godPulse;
  final StreamController<GodReport> _reportCtrl = StreamController.broadcast();
  Stream<GodReport> get onReport => _reportCtrl.stream;

  Future<void> init() async {
    AppLogger.info('GodEngine', 'init — warming all subsystems');
    await Future.wait([
      WhyEngine.instance.init().catchError(
        (e) => AppLogger.warn('GodEngine', 'Why init $e'),
      ),
      di.sl<LifeSearchService>().init().catchError(
        (e) => AppLogger.warn('GodEngine', 'Life init $e'),
      ),
      PhoneTimeMachine.instance.init().catchError(
        (e) => AppLogger.warn('GodEngine', 'TimeMachine init $e'),
      ),
      PersonalDlpService.instance.init().catchError(
        (e) => AppLogger.warn('GodEngine', 'DLP init $e'),
      ),
    ]);
    AppLogger.info('GodEngine', 'init done — all subsystems warmed');
  }

  Future<void> activateGodMode() async {
    if (_godActive) return;
    _godActive = true;
    HapticGate.run(HapticFeedback.mediumImpact);
    AppLogger.info(
      'GodEngine',
      'GOD MODE ACTIVATED — Darling is now omniscient',
    );
    await Future.wait([
      WhyEngine.instance.init(),
      di.sl<LifeSearchService>().init(),
      PhoneTimeMachine.instance.init(),
      PersonalDlpService.instance.setOptIn(true).catchError((_) => false),
    ]);
    _godPulse?.cancel();
    _godPulse = Timer.periodic(
      const Duration(minutes: 30),
      (_) => diagnoseAll(silent: true),
    );
    await diagnoseAll(silent: true);
  }

  Future<void> deactivateGodMode() async {
    if (!_godActive) return;
    _godActive = false;
    _godPulse?.cancel();
    _godPulse = null;
    AppLogger.info('GodEngine', 'God Mode deactivated — returning to normal');
  }

  Future<GodReport> diagnoseAll({bool silent = false}) async {
    final sw = Stopwatch()..start();
    AppLogger.info(
      'GodEngine',
      'diagnoseAll — firing all 6 engines in parallel',
    );
    final results = await Future.wait<dynamic>([
      (WhyEngine.instance.explainBatteryDrop() as Future<dynamic>).catchError((
        e,
      ) {
        AppLogger.warn('GodEngine', 'Why $e');
        return null;
      }),
      (_safeLifeSearch('today') as Future<dynamic>).catchError((e) {
        AppLogger.warn('GodEngine', 'Life $e');
        return <dynamic>[];
      }),
      (PhoneTimeMachine.instance.getDiff(sinceId: '') as Future<dynamic>)
          .catchError((e) {
            AppLogger.warn('GodEngine', 'Time $e');
            return <String, dynamic>{};
          }),
      (PersonalDlpService.instance.getFindings(limit: 5) as Future<dynamic>)
          .catchError((e) {
            AppLogger.warn('GodEngine', 'DLP $e');
            return <DlpFinding>[];
          }),
      (InternetDoctorService.instance.diagnose(
                timeoutPerHop: const Duration(seconds: 2),
              )
              as Future<dynamic>)
          .catchError((e) {
            AppLogger.warn('GodEngine', 'Internet $e');
            return null;
          }),
      (BatterySimulatorService.instance.simulateWhatIf(
                feature: SimFeature.bluetooth,
                fromValue: 1,
                toValue: 0,
              )
              as Future<dynamic>)
          .catchError((e) {
            AppLogger.warn('GodEngine', 'Battery $e');
            return null;
          }),
    ]);

    final WhyExplanation? why = results[0] as WhyExplanation?;
    final List<dynamic> life = results[1] as List<dynamic>? ?? [];
    final Map<String, dynamic>? diff = results[2] is Map
        ? Map<String, dynamic>.from(results[2] as Map<dynamic, dynamic>)
        : null;
    final List<dynamic> dlp = results[3] as List<dynamic>? ?? [];
    final InternetDiagnosis? net = results[4] as InternetDiagnosis?;
    final WhatIfResult? batt = results[5] as WhatIfResult?;

    // God score 0-100: weighted health
    double score = 50;
    if (why != null && !why.hasDrain) score += 15;
    if (dlp.isEmpty) score += 15;
    if (net?.overall == DiagnosisStatus.online)
      score += 15;
    else if (net?.overall == DiagnosisStatus.degraded)
      score += 5;
    if (batt != null && batt.isAccurate) score += 5;
    if (diff == null || diff.isEmpty) score += 5;
    score = score.clamp(0, 100).toDouble();

    // AI summary via gpt-oss-120b (fallback to template if no key)
    final summary = await _aiSummarize(
      why: why,
      life: life,
      diff: diff,
      dlp: dlp,
      net: net,
      batt: batt,
      score: score,
    );

    final report = GodReport(
      at: DateTime.now(),
      why: why,
      lifeHits: life,
      timeDiff: diff,
      dlpFindings: dlp,
      internet: net,
      batteryWhatIf: batt,
      aiSummary: summary,
      godScore: score,
    );

    sw.stop();
    AppLogger.info(
      'GodEngine',
      'diagnoseAll done ${sw.elapsedMilliseconds}ms score=${score.toStringAsFixed(0)} summary="$summary"',
    );
    if (!_reportCtrl.isClosed) _reportCtrl.add(report);
    if (!silent) HapticGate.run(HapticFeedback.lightImpact);
    return report;
  }

  Future<List<dynamic>> _safeLifeSearch(String q) async {
    try {
      // ignore: unnecessary_cast
      final r =
          await (di.sl<LifeSearchService>() as dynamic).search(q, limit: 3)
              as List?;
      return r ?? [];
    } catch (e, st) {
      AppLogger.error('GodEngine._safeLifeSearch', '', e, st);
      return [];
    }
  }

  Future<String> _aiSummarize({
    required WhyExplanation? why,
    required List<dynamic> life,
    required Map<String, dynamic>? diff,
    required List<dynamic> dlp,
    required InternetDiagnosis? net,
    required WhatIfResult? batt,
    required double score,
  }) async {
    final prompt =
        '''
You are ${WaifuProfiles.current.name}, god-level OS. Summarize in 2 sentences, flirty, 12 words max each:
Why: ${why?.summary ?? 'no drain'}
DLP: ${dlp.length} leaks
Net: ${net?.overall.name ?? 'unknown'} ${net?.summary ?? ''}
Battery: ${batt?.summary ?? 'unknown'}
Score: $score
Be concise, ${WaifuProfiles.currentPetName}.
''';
    try {
      final api = ApiService();
      if (!api.hasApiKey) throw Exception('no key');
      final res = await api.sendConversation([
        {
          'role': 'system',
          'content':
              'You are ${WaifuProfiles.current.name}, concise, flirty, 12 words max.',
        },
        {'role': 'user', 'content': prompt},
      ]);
      return res.trim().split('\n').take(2).join(' ').substring(0, 120);
    } catch (e, st) {
      AppLogger.warn(
        'GodEngine',
        'GodEngine._aiSummarize: fallback template used',
        e,
        st,
      );
      // Fallback template — still god-level, no LLM needed
      if (score >= 80)
        return 'All systems perfect, ${WaifuProfiles.currentPetName} ♡ Ready for anything. God Mode shines.';
      if (dlp.isNotEmpty)
        return 'Found ${dlp.length} leaks, ${WaifuProfiles.currentPetName} — let me clean them. Stay safe with me.';
      if (why?.hasDrain ?? false)
        return '${why?.summary ?? 'Battery drain detected'} — I will optimize, ${WaifuProfiles.currentPetName}.';
      return 'Systems nominal, ${WaifuProfiles.currentPetName} — God Mode watches over you ♡';
    }
  }

  Future<String> handleGodCommand(String prompt) async {
    final p = prompt.toLowerCase();
    if (p.contains('god mode on') || p.contains('activate god')) {
      await activateGodMode();
      return 'God Mode activated, ${WaifuProfiles.currentPetName} ♡ All 6 engines online. I am omniscient for you.';
    }
    if (p.contains('god mode off')) {
      await deactivateGodMode();
      return 'God Mode off, ${WaifuProfiles.currentPetName} — back to normal. Call me when you need god power.';
    }
    if (p.contains('diagnose') ||
        p.contains('prepare my day') ||
        p.contains('status')) {
      final r = await diagnoseAll();
      return '${r.aiSummary} Score ${r.godScore.toStringAsFixed(0)}/100.';
    }
    if (p.contains('why') && p.contains('battery')) {
      final e = await WhyEngine.instance.explainBatteryDrop();
      return e?.summary ?? 'No drain, Darling ♡';
    }
    if (p.contains('leak') || p.contains('dlp')) {
      final f = await PersonalDlpService.instance.getFindings(limit: 3);
      return f.isEmpty
          ? 'No leaks, Darling — you are safe ♡'
          : 'Found ${f.length} possible leaks — check DLP, Darling.';
    }
    if (p.contains('internet') || p.contains('wifi')) {
      final d = await InternetDoctorService.instance.diagnose();
      return d.summary;
    }
    // Fallback: full diagnose
    final r = await diagnoseAll(silent: true);
    return r.aiSummary;
  }

  Future<void> dispose() async {
    _godPulse?.cancel();
    _godPulse = null;
    _godActive = false;
    await _reportCtrl.close();
    AppLogger.debug('GodEngine', 'disposed');
  }
}
