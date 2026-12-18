// Compares two rule-probe reports (markdown) case by case and writes a
// comparison report: did the compressed rules produce the same action for
// every phrasing as the full rules?
//
// Usage:
//   dart run tool/compare_probe_reports.dart \
//     docs/rule_ai_responses.md docs/rule_ai_responses_compact.md \
//     --out=docs/rule_compression_comparison.md

import 'dart:io';

class Entry {
  final String rule;
  final String utterance;
  final String verdict;
  final String reply;
  final int elapsedMs;

  const Entry({
    required this.rule,
    required this.utterance,
    required this.verdict,
    required this.reply,
    required this.elapsedMs,
  });

  String? get action =>
      RegExp(r'Action\s*:\s*([A-Z][A-Z0-9_]*)', caseSensitive: false)
          .firstMatch(reply)
          ?.group(1)
          ?.toUpperCase();
}

Map<String, Entry> parseReport(String content) {
  final entries = <String, Entry>{};

  String rule = '';
  String? utterance;
  var verdict = '';
  var elapsedMs = 0;
  final reply = StringBuffer();
  var inReply = false;

  void flush() {
    final asked = utterance;
    if (asked == null || rule.isEmpty) return;
    entries['$rule|$asked'] = Entry(
      rule: rule,
      utterance: asked,
      verdict: verdict,
      reply: reply.toString().trim(),
      elapsedMs: elapsedMs,
    );
  }

  for (final line in content.split('\n')) {
    if (line.startsWith('### ')) {
      rule = line.substring(4).trim();
      continue;
    }
    if (line.startsWith('- **Asked:** ')) {
      flush();
      utterance = line.substring('- **Asked:** '.length).trim();
      verdict = '';
      reply.clear();
      inReply = false;
      continue;
    }
    final trimmed = line.trimLeft();
    if (utterance != null && trimmed.startsWith('- Verdict: ')) {
      final raw = trimmed.substring('- Verdict: '.length).trim();
      final match = RegExp(r'^(.*?)\s*\((\d+(?:\.\d+)?)s\)$').firstMatch(raw);
      verdict = match?.group(1) ?? raw;
      elapsedMs =
          match != null ? (double.parse(match.group(2)!) * 1000).round() : 0;
      continue;
    }
    if (line.trim() == '```') {
      inReply = !inReply;
      continue;
    }
    if (inReply && line.startsWith('    ')) {
      reply.writeln(line.substring(4));
    }
  }
  flush();
  return entries;
}

String _classify(Entry baseline, Entry candidate) {
  final a = baseline.action;
  final b = candidate.action;
  if (a == null && b == null) return 'same (no action)';
  if (a == b) return 'same';
  if (a == null) return 'NEW ACTION';
  if (b == null) return 'LOST ACTION';
  return 'DIFFERENT';
}

void main(List<String> args) {
  final positional = args.where((a) => !a.startsWith('--')).toList();
  if (positional.length < 2) {
    stderr.writeln(
      'usage: compare_probe_reports.dart <baseline.md> <candidate.md> [--out=file.md]',
    );
    exitCode = 2;
    return;
  }
  final outPath = args
          .where((a) => a.startsWith('--out='))
          .map((a) => a.substring('--out='.length))
          .firstOrNull ??
      'docs/rule_compression_comparison.md';

  final baseline = parseReport(File(positional[0]).readAsStringSync());
  final candidate = parseReport(File(positional[1]).readAsStringSync());

  final keys = <String>{...baseline.keys, ...candidate.keys}.toList()..sort();
  final rows = StringBuffer();
  final counts = <String, int>{};
  var compared = 0;

  for (final key in keys) {
    final b = baseline[key];
    final c = candidate[key];
    String status;
    if (b == null) {
      status = 'ONLY IN CANDIDATE';
    } else if (c == null) {
      status = 'ONLY IN BASELINE';
    } else {
      status = _classify(b, c);
      compared++;
    }
    counts[status] = (counts[status] ?? 0) + 1;
    final rule = (b ?? c)!.rule;
    final utterance = (b ?? c)!.utterance;
    rows.writeln(
      '| $rule | ${utterance.replaceAll('|', r'\|')} '
      '| ${b?.action ?? '–'} | ${c?.action ?? '–'} | $status |',
    );
  }

  double avgMs(Iterable<Entry> entries) {
    final timed = entries.where((e) => e.elapsedMs > 0).toList();
    if (timed.isEmpty) return 0;
    final sum = timed.fold<int>(0, (a, e) => a + e.elapsedMs);
    return sum / timed.length;
  }

  final baselineAvg = avgMs(baseline.values);
  final candidateAvg = avgMs(candidate.values);
  final summary = [
    ...counts.entries.map((e) => '- **${e.key}**: ${e.value}'),
    '- Average latency: baseline ${(baselineAvg / 1000).toStringAsFixed(1)}s, '
        'candidate ${(candidateAvg / 1000).toStringAsFixed(1)}s',
  ].join('\n');
  final buf = StringBuffer()
    ..writeln('# Rule compression comparison')
    ..writeln()
    ..writeln('- Baseline: `${positional[0]}`')
    ..writeln('- Compressed: `${positional[1]}`')
    ..writeln('- Generated: ${DateTime.now().toIso8601String()}')
    ..writeln('- Cases compared: $compared')
    ..writeln()
    ..writeln('## Summary')
    ..writeln()
    ..writeln(summary)
    ..writeln()
    ..writeln('## Case by case')
    ..writeln()
    ..writeln('| Rule | Asked | Full rules | Compressed rules | Result |')
    ..writeln('|------|-------|------------|------------------|--------|')
    ..write(rows);

  File(outPath).writeAsStringSync(buf.toString());
  stdout.writeln('[compare] wrote $outPath ($compared cases compared)');
  for (final entry in counts.entries) {
    stdout.writeln('[compare] ${entry.key}: ${entry.value}');
  }
}
