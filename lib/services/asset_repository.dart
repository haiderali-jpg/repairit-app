import 'dart:convert';

import 'package:flutter/services.dart';

import '../engine/engine.dart';

/// Loads and caches the bundled Pakistani repair guides and error code catalog.
class AssetRepository {
  /// Creates an asset repository using [bundle] (defaults to [rootBundle]).
  AssetRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  /// Asset path for bundled repair guides.
  static const String guidesAssetPath = 'assets/data/guides.json';

  /// Asset path for bundled appliance error codes and router LED states.
  static const String errorCodesAssetPath = 'assets/data/error_codes.json';

  final AssetBundle _bundle;
  List<RepairGuide>? _cachedGuides;
  List<ApplianceErrorCode>? _cachedErrorCodes;

  /// Loads and parses all 24 repair guides from [guidesAssetPath].
  Future<List<RepairGuide>> loadGuides({bool forceReload = false}) async {
    if (!forceReload && _cachedGuides != null) {
      return _cachedGuides!;
    }

    final rawText = await _bundle.loadString(guidesAssetPath);
    final decoded = jsonDecode(rawText);
    if (decoded is! List) {
      throw const FormatException('guides.json must contain a JSON array.');
    }

    final guides = <RepairGuide>[];
    for (final item in decoded) {
      if (item is Map<String, dynamic>) {
        guides.add(RepairGuide.fromJson(item));
      } else if (item is Map) {
        guides.add(RepairGuide.fromJson(Map<String, dynamic>.from(item)));
      }
    }

    _cachedGuides = List<RepairGuide>.unmodifiable(guides);
    return _cachedGuides!;
  }

  /// Loads and parses all 30 error codes from [errorCodesAssetPath].
  Future<List<ApplianceErrorCode>> loadErrorCodes({
    bool forceReload = false,
  }) async {
    if (!forceReload && _cachedErrorCodes != null) {
      return _cachedErrorCodes!;
    }

    final rawText = await _bundle.loadString(errorCodesAssetPath);
    final decoded = jsonDecode(rawText);
    if (decoded is! List) {
      throw const FormatException(
        'error_codes.json must contain a JSON array.',
      );
    }

    final codes = <ApplianceErrorCode>[];
    for (final item in decoded) {
      if (item is Map<String, dynamic>) {
        codes.add(ApplianceErrorCode.fromJson(item));
      } else if (item is Map) {
        codes.add(
          ApplianceErrorCode.fromJson(Map<String, dynamic>.from(item)),
        );
      }
    }

    _cachedErrorCodes = List<ApplianceErrorCode>.unmodifiable(codes);
    return _cachedErrorCodes!;
  }

  /// Loads both bundled JSON datasets in parallel.
  Future<({List<RepairGuide> guides, List<ApplianceErrorCode> errorCodes})>
      loadAll({bool forceReload = false}) async {
    final results = await Future.wait<Object>(<Future<Object>>[
      loadGuides(forceReload: forceReload),
      loadErrorCodes(forceReload: forceReload),
    ]);

    return (
      guides: results[0] as List<RepairGuide>,
      errorCodes: results[1] as List<ApplianceErrorCode>,
    );
  }
}
