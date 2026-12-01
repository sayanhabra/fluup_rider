import 'dart:io';

import 'package:adm_rider/core/api/api_service.dart';
import 'package:adm_rider/modules/profile/models/rider_statement_model.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class RiderStatementState {
  final List<RiderStatement> statements;
  final int page;
  final int limit;
  final int total;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final bool isGenerating;
  final int? downloadingStatementId;
  final String? errorMessage;
  final String? successMessage;

  const RiderStatementState({
    this.statements = const [],
    this.page = 1,
    this.limit = 20,
    this.total = 0,
    this.hasMore = false,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.isGenerating = false,
    this.downloadingStatementId,
    this.errorMessage,
    this.successMessage,
  });

  RiderStatementState copyWith({
    List<RiderStatement>? statements,
    int? page,
    int? limit,
    int? total,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    bool? isGenerating,
    int? downloadingStatementId,
    bool clearDownloadingId = false,
    String? errorMessage,
    String? successMessage,
  }) {
    return RiderStatementState(
      statements: statements ?? this.statements,
      page: page ?? this.page,
      limit: limit ?? this.limit,
      total: total ?? this.total,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isGenerating: isGenerating ?? this.isGenerating,
      downloadingStatementId: clearDownloadingId
          ? null
          : (downloadingStatementId ?? this.downloadingStatementId),
      errorMessage: errorMessage,
      successMessage: successMessage,
    );
  }
}

class RiderStatementNotifier extends Notifier<RiderStatementState> {
  late final ApiService _apiService;

  @override
  RiderStatementState build() {
    _apiService = ref.read(apiServiceProvider);

    if (!kIsWeb && !Platform.environment.containsKey('FLUTTER_TEST')) {
      Future.microtask(() => loadStatements());
    }

    return const RiderStatementState();
  }

  Future<void> loadStatements() async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final res = await _apiService.getRiderStatements(
        page: 1,
        limit: state.limit,
      );

      state = state.copyWith(
        statements: res.data,
        page: res.page,
        limit: res.limit,
        total: res.total,
        hasMore: res.data.length < res.total,
        isLoading: false,
      );
    } catch (e) {
      debugPrint('⚠️ Error loading rider statements: $e');
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> loadMoreStatements() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;

    state = state.copyWith(isLoadingMore: true, errorMessage: null);

    try {
      final nextPage = state.page + 1;
      final res = await _apiService.getRiderStatements(
        page: nextPage,
        limit: state.limit,
      );

      final existingIds = state.statements.map((s) => s.id).toSet();
      final merged = [
        ...state.statements,
        ...res.data.where((s) => !existingIds.contains(s.id)),
      ];

      state = state.copyWith(
        statements: merged,
        page: res.page,
        total: res.total,
        hasMore: merged.length < res.total && res.data.isNotEmpty,
        isLoadingMore: false,
      );
    } catch (e) {
      debugPrint('⚠️ Error loading more rider statements: $e');
      state = state.copyWith(
        isLoadingMore: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<bool> generateStatement({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    state = state.copyWith(
      isGenerating: true,
      errorMessage: null,
      successMessage: null,
    );

    try {
      final startStr = DateFormat('yyyy-MM-dd').format(startDate);
      final endStr = DateFormat('yyyy-MM-dd').format(endDate);

      final res = await _apiService.generateRiderStatement(
        startDate: startStr,
        endDate: endStr,
      );

      state = state.copyWith(
        isGenerating: false,
        successMessage: res.message ?? 'Statement generated successfully',
      );

      await loadStatements();
      return true;
    } catch (e) {
      state = state.copyWith(
        isGenerating: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }

  Future<String?> downloadStatement(RiderStatement statement) async {
    if (state.downloadingStatementId != null) return null;

    state = state.copyWith(
      downloadingStatementId: statement.id,
      errorMessage: null,
    );

    try {
      final savePath = await _apiService.downloadRiderStatement(
        statement.id,
        statementNumber: statement.statementNumber,
        customUrl: statement.pdfUrl,
      );
      state = state.copyWith(clearDownloadingId: true);
      return savePath;
    } catch (e) {
      state = state.copyWith(
        clearDownloadingId: true,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
      rethrow;
    }
  }
}

final riderStatementProvider =
    NotifierProvider<RiderStatementNotifier, RiderStatementState>(
  RiderStatementNotifier.new,
);
