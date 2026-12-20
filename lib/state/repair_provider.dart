import 'package:flutter/foundation.dart';

import '../engine/engine.dart';
import '../services/services.dart';

/// Holds a deleted log entry temporarily while the Undo SnackBar is visible.
class PendingDeletedEntry {
  /// Creates a pending deleted entry snapshot.
  const PendingDeletedEntry({
    required this.entry,
    required this.originalIndex,
  });

  /// Deleted log entry kept for potential Undo restoration.
  final RepairLogEntry entry;

  /// Original list position so Undo restores order cleanly.
  final int originalIndex;
}

/// Manages bundled repair data, bookmarks, drafts, filters, logs, and delayed
/// thumbnail cleanup on Undo delete.
///
/// Owned under Member 3 (`lib/state/`).
class RepairProvider extends ChangeNotifier {
  /// Creates a repair state controller.
  RepairProvider({
    required AssetRepository assetRepository,
    required StorageService storageService,
    required MediaService mediaService,
    CostSafetyEvaluator costEvaluator = const CostSafetyEvaluator(),
  })  : _assetRepository = assetRepository,
        _storageService = storageService,
        _mediaService = mediaService,
        _costEvaluator = costEvaluator;

  final AssetRepository _assetRepository;
  final StorageService _storageService;
  final MediaService _mediaService;
  final CostSafetyEvaluator _costEvaluator;

  List<RepairGuide> _guides = const <RepairGuide>[];
  List<ApplianceErrorCode> _errorCodes = const <ApplianceErrorCode>[];
  bool _isLoadingAssets = true;
  String? _assetLoadError;

  List<String> _bookmarkedGuideIds = <String>[];
  List<RepairLogEntry> _logEntries = <RepairLogEntry>[];
  DiagnosticDraft? _activeDraft;
  bool _dismissedSafetyNotice = false;
  bool _didRecoverFromCorruption = false;

  String _searchQuery = '';
  String? _selectedCategory;
  SkillTag? _selectedSkillTag;
  RepairLogStatus? _logStatusFilter;

  PendingDeletedEntry? _pendingDelete;

  /// All loaded repair guides.
  List<RepairGuide> get guides => _guides;

  /// All loaded error code entries.
  List<ApplianceErrorCode> get errorCodes => _errorCodes;

  /// True while bundled JSON datasets are loading.
  bool get isLoadingAssets => _isLoadingAssets;

  /// Non-null if loading bundled assets failed.
  String? get assetLoadError => _assetLoadError;

  /// Saved bookmarked guide IDs.
  List<String> get bookmarkedGuideIds =>
      List<String>.unmodifiable(_bookmarkedGuideIds);

  /// Saved repair history entries ordered newest first.
  List<RepairLogEntry> get logEntries => List<RepairLogEntry>.unmodifiable(_logEntries);

  /// Auto-saved mid-tree diagnostic draft, if any.
  DiagnosticDraft? get activeDraft => _activeDraft;

  /// Whether the first-launch safety notice card was dismissed.
  bool get dismissedSafetyNotice => _dismissedSafetyNotice;

  /// True if persisted app data recovered from corruption or wrong schema.
  bool get didRecoverFromCorruption => _didRecoverFromCorruption;

  /// Current Diagnose tab search query.
  String get searchQuery => _searchQuery;

  /// Active category filter, or null when showing all categories.
  String? get selectedCategory => _selectedCategory;

  /// Active skill-tag filter, or null when showing all skill levels.
  SkillTag? get selectedSkillTag => _selectedSkillTag;

  /// Active Log status filter, or null when showing all statuses.
  RepairLogStatus? get logStatusFilter => _logStatusFilter;

  /// Bookmarked guide objects resolved from [_guides].
  List<RepairGuide> get bookmarkedGuides {
    final ids = _bookmarkedGuideIds.toSet();
    return _guides.where((g) => ids.contains(g.id)).toList();
  }

  /// Log entries filtered by [_logStatusFilter].
  List<RepairLogEntry> get filteredLogEntries {
    if (_logStatusFilter == null) return _logEntries;
    return _logEntries.where((e) => e.status == _logStatusFilter).toList();
  }

  /// Aggregated PKR savings and status counts across all saved log entries.
  SavingsSummary get savingsSummary {
    return _costEvaluator.calculateSavings(_logEntries, _guides);
  }

  /// Guide referenced by [activeDraft], or null if none exists.
  RepairGuide? get activeDraftGuide {
    final draft = _activeDraft;
    if (draft == null) return null;
    return guideById(draft.guideId);
  }

  /// Returns filtered guides matching active category, skill tag, and query.
  ///
  /// Matches English/Roman Urdu keywords and synonyms as well as any guide
  /// linked to a matching normalized appliance error code (for example `UE` or
  /// `e-06`) for instant offline lookup.
  List<RepairGuide> get filteredGuides {
    final query = _searchQuery.trim().toLowerCase();
    final expanded = query.isEmpty
        ? const <String>{}
        : ErrorCodeMatcher.expandTokens(
            query.split(RegExp(r'[\s,./\-_]+')).where((t) => t.isNotEmpty),
          );
    final codeLinkedGuideIds = query.isEmpty
        ? const <String>{}
        : const ErrorCodeMatcher()
            .search(query, _errorCodes)
            .where((hit) => hit.score >= 0.72)
            .map((hit) => hit.errorCode.linkedGuideId)
            .toSet();

    return _guides.where((guide) {
      if (_selectedCategory != null && guide.category != _selectedCategory) {
        return false;
      }
      if (_selectedSkillTag != null && guide.skillTag != _selectedSkillTag) {
        return false;
      }
      if (query.isEmpty) return true;
      if (codeLinkedGuideIds.contains(guide.id)) return true;

      final haystack = <String>[
        guide.title,
        guide.category,
        ...guide.keywords,
        ...guide.synonyms,
      ].join(' ').toLowerCase();

      if (haystack.contains(query)) return true;
      return expanded.any((token) => token.length >= 2 && haystack.contains(token));
    }).toList();
  }

  /// Finds a bundled guide by [id], or returns null if missing.
  RepairGuide? guideById(String id) {
    for (final guide in _guides) {
      if (guide.id == id) return guide;
    }
    return null;
  }

  /// Returns true when [guideId] is bookmarked.
  bool isBookmarked(String guideId) => _bookmarkedGuideIds.contains(guideId);

  /// Loads bundled JSON assets and persisted app data on startup.
  Future<void> initialize() async {
    _isLoadingAssets = true;
    _assetLoadError = null;
    notifyListeners();

    try {
      final loaded = await _assetRepository.loadAll();
      _guides = loaded.guides;
      _errorCodes = loaded.errorCodes;

      final stored = await _storageService.loadAppData();
      _bookmarkedGuideIds = List<String>.from(stored.bookmarkedGuideIds);
      _logEntries = List<RepairLogEntry>.from(stored.logEntries);
      _activeDraft = stored.activeDraft;
      _dismissedSafetyNotice = stored.dismissedSafetyNotice;
      _didRecoverFromCorruption = stored.didRecoverFromCorruption;
    } catch (_) {
      _assetLoadError = 'Could not load offline repair guides.';
    } finally {
      _isLoadingAssets = false;
      notifyListeners();
    }
  }

  /// Updates the Diagnose search query.
  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  /// Updates the selected category filter (null clears).
  void setCategoryFilter(String? category) {
    final normalized = (category == null || category.isEmpty) ? null : category;
    if (_selectedCategory == normalized) return;
    _selectedCategory = normalized;
    notifyListeners();
  }

  /// Toggles or sets the selected skill-tag filter.
  void setSkillTagFilter(SkillTag? skillTag) {
    if (_selectedSkillTag == skillTag) return;
    _selectedSkillTag = skillTag;
    notifyListeners();
  }

  /// Clears search query, category filter, and skill filter together.
  void clearDiagnoseFilters() {
    _searchQuery = '';
    _selectedCategory = null;
    _selectedSkillTag = null;
    notifyListeners();
  }

  /// Sets the Log tab status filter chip (null shows all).
  void setLogStatusFilter(RepairLogStatus? status) {
    if (_logStatusFilter == status) return;
    _logStatusFilter = status;
    notifyListeners();
  }

  /// Dismisses the one-time corruption recovery SnackBar flag.
  void dismissCorruptionNotice() {
    if (!_didRecoverFromCorruption) return;
    _didRecoverFromCorruption = false;
    notifyListeners();
  }

  /// Dismisses the one-time first-launch safety notice card permanently.
  Future<void> dismissSafetyNotice() async {
    if (_dismissedSafetyNotice) return;
    _dismissedSafetyNotice = true;
    await _persist();
    notifyListeners();
  }

  /// Toggles bookmark state for [guideId] and persists immediately.
  Future<void> toggleBookmark(String guideId) async {
    if (_bookmarkedGuideIds.contains(guideId)) {
      _bookmarkedGuideIds.remove(guideId);
    } else {
      _bookmarkedGuideIds.add(guideId);
    }
    await _persist();
    notifyListeners();
  }

  /// Auto-saves an in-progress diagnostic tree draft.
  Future<void> saveDraft(DiagnosticDraft draft) async {
    _activeDraft = draft;
    await _persist();
    notifyListeners();
  }

  /// Clears any saved diagnostic draft.
  Future<void> clearDraft() async {
    if (_activeDraft == null) return;
    _activeDraft = null;
    await _persist();
    notifyListeners();
  }

  /// Inserts a new log entry or updates an existing entry matching [entry.id].
  Future<void> saveOrUpdateLogEntry(RepairLogEntry entry) async {
    final index = _logEntries.indexWhere((e) => e.id == entry.id);
    if (index >= 0) {
      _logEntries[index] = entry;
    } else {
      _logEntries.insert(0, entry);
    }
    await _persist();
    notifyListeners();
  }

  /// Removes a log entry from memory and storage immediately while keeping its
  /// thumbnail on disk until [finalizePendingDelete] runs after Undo closes.
  Future<RepairLogEntry?> deleteLogEntryForUndo(String entryId) async {
    // Finalize any earlier pending delete before starting a new undo window.
    if (_pendingDelete != null) {
      await finalizePendingDelete();
    }

    final index = _logEntries.indexWhere((e) => e.id == entryId);
    if (index < 0) return null;

    final removed = _logEntries.removeAt(index);
    _pendingDelete = PendingDeletedEntry(entry: removed, originalIndex: index);
    await _persist();
    notifyListeners();
    return removed;
  }

  /// Restores the most recently deleted entry and cancels thumbnail deletion.
  Future<bool> undoLastDelete() async {
    final pending = _pendingDelete;
    if (pending == null) return false;

    _pendingDelete = null;
    final insertIndex = pending.originalIndex.clamp(0, _logEntries.length);
    _logEntries.insert(insertIndex, pending.entry);
    await _persist();
    notifyListeners();
    return true;
  }

  /// Physically removes the pending deleted thumbnail if no active entry uses it.
  ///
  /// Call this in the Undo SnackBar's `closed` callback (when reason != action).
  Future<bool> finalizePendingDelete({String? entryId}) async {
    final pending = _pendingDelete;
    if (pending == null) return false;
    if (entryId != null && pending.entry.id != entryId) return false;

    _pendingDelete = null;
    return _mediaService.deleteThumbnailIfUnused(
      pending.entry.thumbnailPath,
      _logEntries,
    );
  }

  /// Seeds 3 realistic Pakistani sample entries for clean viva demonstrations.
  Future<void> seedSampleLog() async {
    final seeded = await _storageService.seedSampleLog();
    _logEntries = List<RepairLogEntry>.from(seeded);
    _pendingDelete = null;
    notifyListeners();
  }

  /// Resets bookmarks, logs, drafts, safety notice flag, and thumbnail files.
  Future<void> resetLocalData() async {
    _pendingDelete = null;
    await _storageService.resetAllData(mediaService: _mediaService);
    _bookmarkedGuideIds = <String>[];
    _logEntries = <RepairLogEntry>[];
    _activeDraft = null;
    _dismissedSafetyNotice = false;
    _logStatusFilter = null;
    notifyListeners();
  }

  Future<void> _persist() {
    return _storageService.saveAppData(
      bookmarkedGuideIds: _bookmarkedGuideIds,
      logEntries: _logEntries,
      dismissedSafetyNotice: _dismissedSafetyNotice,
      activeDraft: _activeDraft,
    );
  }
}
