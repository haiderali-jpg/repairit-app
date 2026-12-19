/// Formatted DIY and technician cost comparison for a single repair guide.
class CostEstimate {
  /// Creates a cost estimate.
  const CostEstimate({
    required this.diyMin,
    required this.diyMax,
    required this.techMin,
    required this.techMax,
    required this.diyRangeLabel,
    required this.techRangeLabel,
  });

  /// Lower DIY estimate in PKR (`>= 0`).
  final int diyMin;

  /// Upper DIY estimate in PKR (`>= diyMin`).
  final int diyMax;

  /// Lower technician estimate in PKR (`>= 0`).
  final int techMin;

  /// Upper technician estimate in PKR (`>= techMin`).
  final int techMax;

  /// Formatted DIY range string (for example, `PKR 200–600`).
  final String diyRangeLabel;

  /// Formatted technician range string (for example, `PKR 1,500–4,500`).
  final String techRangeLabel;
}

/// Aggregated PKR savings and status counts displayed on the Log ledger strip.
class SavingsSummary {
  /// Creates a savings summary.
  const SavingsSummary({
    required this.totalSavedPkr,
    required this.fixedDiyCount,
    required this.calledTechCount,
    required this.inProgressCount,
  });

  /// Total estimated PKR saved across all `fixedDiy` log entries.
  final int totalSavedPkr;

  /// Number of log entries marked `fixedDiy`.
  final int fixedDiyCount;

  /// Number of log entries marked `calledTech`.
  final int calledTechCount;

  /// Number of log entries marked `inProgress`.
  final int inProgressCount;
}
