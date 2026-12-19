import 'models/cost_models.dart';
import 'models/diagnostic_node.dart';
import 'models/repair_guide.dart';
import 'models/repair_log_entry.dart';
import 'safety_constants.dart';

/// Formats PKR ranges, calculates estimated DIY savings, and builds plain-text
/// electrician/WhatsApp summaries with zero emojis.
class CostSafetyEvaluator {
  /// Creates a cost and safety evaluator.
  const CostSafetyEvaluator();

  /// Maximum safe clamped savings value for a single entry.
  static const int maxSingleEntrySavingsPkr = 10000000;

  /// Formats a non-negative integer amount with comma separators (no symbol).
  static String formatPkrDigits(int value) {
    final safe = value < 0 ? 0 : value;
    final raw = safe.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      final remaining = raw.length - i;
      buffer.write(raw[i]);
      if (remaining > 1 && (remaining - 1) % 3 == 0) {
        buffer.write(',');
      }
    }
    return buffer.toString();
  }

  /// Formats a PKR amount string (for example, `PKR 1,500`).
  static String formatPkr(int value) {
    return 'PKR ${formatPkrDigits(value)}';
  }

  /// Formats a PKR cost range with NO date disclaimer label.
  ///
  /// Handles negative values, swapped bounds (`min > max`), equal bounds
  /// (`min == max`), and zero cleanly.
  static String formatPkrRange(int min, int max) {
    final safeMin = min < 0 ? 0 : min;
    final safeMax = max < 0 ? 0 : max;
    final low = safeMin <= safeMax ? safeMin : safeMax;
    final high = safeMin <= safeMax ? safeMax : safeMin;

    if (low == 0 && high == 0) {
      return 'PKR 0';
    }
    if (low == high) {
      return 'PKR ${formatPkrDigits(low)}';
    }
    return 'PKR ${formatPkrDigits(low)}–${formatPkrDigits(high)}';
  }

  /// Produces formatted DIY and technician cost labels for [guide].
  CostEstimate evaluateGuideCost(RepairGuide guide) {
    final diyLow = guide.diyCostPkrMin < 0 ? 0 : guide.diyCostPkrMin;
    final diyHigh = guide.diyCostPkrMax < 0 ? 0 : guide.diyCostPkrMax;
    final techLow = guide.techCostPkrMin < 0 ? 0 : guide.techCostPkrMin;
    final techHigh = guide.techCostPkrMax < 0 ? 0 : guide.techCostPkrMax;

    final normDiyMin = diyLow <= diyHigh ? diyLow : diyHigh;
    final normDiyMax = diyLow <= diyHigh ? diyHigh : diyLow;
    final normTechMin = techLow <= techHigh ? techLow : techHigh;
    final normTechMax = techLow <= techHigh ? techHigh : techLow;

    return CostEstimate(
      diyMin: normDiyMin,
      diyMax: normDiyMax,
      techMin: normTechMin,
      techMax: normTechMax,
      diyRangeLabel: formatPkrRange(normDiyMin, normDiyMax),
      techRangeLabel: formatPkrRange(normTechMin, normTechMax),
    );
  }

  /// Calculates total estimated PKR saved across all `fixedDiy` log entries.
  ///
  /// Formula per `fixedDiy` entry matching a guide:
  /// `(((techMin + techMax) / 2) - ((diyMin + diyMax) / 2)).round()`,
  /// clamped to `[0, 10000000]`. `inProgress` and `calledTech` entries
  /// contribute `0`.
  SavingsSummary calculateSavings(
    List<RepairLogEntry> entries,
    List<RepairGuide> guides,
  ) {
    final guideById = <String, RepairGuide>{
      for (final g in guides) g.id: g,
    };

    var totalSaved = 0;
    var fixedDiyCount = 0;
    var calledTechCount = 0;
    var inProgressCount = 0;

    for (final entry in entries) {
      switch (entry.status) {
        case RepairLogStatus.fixedDiy:
          fixedDiyCount++;
          final guide = guideById[entry.guideId];
          if (guide != null) {
            final cost = evaluateGuideCost(guide);
            final techMid = (cost.techMin + cost.techMax) / 2.0;
            final diyMid = (cost.diyMin + cost.diyMax) / 2.0;
            final saved = (techMid - diyMid)
                .round()
                .clamp(0, maxSingleEntrySavingsPkr);
            totalSaved += saved;
          }
          break;
        case RepairLogStatus.calledTech:
          calledTechCount++;
          break;
        case RepairLogStatus.inProgress:
          inProgressCount++;
          break;
      }
    }

    return SavingsSummary(
      totalSavedPkr: totalSaved,
      fixedDiyCount: fixedDiyCount,
      calledTechCount: calledTechCount,
      inProgressCount: inProgressCount,
    );
  }

  /// Builds a plain-text WhatsApp / electrician summary (zero emojis).
  String buildTechnicianSummary({
    required RepairGuide guide,
    String? errorCode,
    String? brand,
    String? symptom,
    List<String> completedChecks = const <String>[],
    bool isDangerStopped = false,
    String? notes,
  }) {
    final cost = evaluateGuideCost(guide);
    final lines = <String>[
      'RepairIt Fault Summary',
      'Appliance / Issue: ${guide.title}',
      'Category: ${guide.category}',
    ];

    if ((brand != null && brand.trim().isNotEmpty) ||
        (errorCode != null && errorCode.trim().isNotEmpty)) {
      final codePart = [
        if (brand != null && brand.trim().isNotEmpty) brand.trim(),
        if (errorCode != null && errorCode.trim().isNotEmpty) errorCode.trim(),
      ].join(' ');
      lines.add('Code / Brand: $codePart');
    }

    if (symptom != null && symptom.trim().isNotEmpty) {
      lines.add('Symptom: ${symptom.trim()}');
    }

    final safetyText = isDangerStopped || guide.safetyLevel == SafetyLevel.danger
        ? 'DANGER STOP - Do not attempt DIY. Rescue ${SafetyConstants.rescueEmergencyNumber} / Gas ${SafetyConstants.gasEmergencyNumber}.'
        : 'Risk level: ${guide.safetyLevel.label}';
    lines.add('Safety: $safetyText');

    lines.add('Typical DIY range: ${cost.diyRangeLabel}');
    lines.add('Typical technician range: ${cost.techRangeLabel}');

    if (completedChecks.isNotEmpty) {
      lines.add('Checks completed:');
      for (final check in completedChecks) {
        lines.add('- $check');
      }
    }

    if (notes != null && notes.trim().isNotEmpty) {
      lines.add('Notes: ${notes.trim()}');
    }

    return lines.join('\n');
  }
}
