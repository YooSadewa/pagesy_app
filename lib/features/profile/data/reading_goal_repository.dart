import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql_flutter/graphql_flutter.dart';

import '../../../core/network/graphql_client.dart';
import 'profile_repository.dart';
import 'reading_goal_model.dart';

final readingGoalRepositoryProvider = Provider<ReadingGoalRepository>((ref) {
  final clientNotifier = ref.watch(graphQLClientProvider);
  return ReadingGoalRepository(clientNotifier);
});

final readingGoalsProvider = FutureProvider.autoDispose<List<ReadingGoalModel>>(
  (ref) async {
    final repo = ref.watch(readingGoalRepositoryProvider);
    return repo.fetchReadingGoals();
  },
);

final readingGoalControllerProvider = Provider<ReadingGoalController>((ref) {
  return ReadingGoalController(ref);
});

class ReadingGoalController {
  ReadingGoalController(this._ref);
  final Ref _ref;

  ReadingGoalRepository get _repo => _ref.read(readingGoalRepositoryProvider);

  void _invalidateRelatedProviders() {
    _ref.invalidate(readingGoalsProvider);
    _ref.invalidate(profileOverviewProvider(null));
  }

  Future<ReadingGoalModel> createGoal({
    required String title,
    required ReadingGoalMetric metricType,
    required ReadingGoalPeriod periodType,
    required int targetValue,
    required DateTime startDate,
    required DateTime endDate,
    bool isActive = true,
  }) async {
    final created = await _repo.createReadingGoal(
      title: title,
      metricType: metricType,
      periodType: periodType,
      targetValue: targetValue,
      startDate: startDate,
      endDate: endDate,
      isActive: isActive,
    );
    _invalidateRelatedProviders();
    return created;
  }

  Future<ReadingGoalModel> updateGoal({
    required String id,
    String? title,
    ReadingGoalMetric? metricType,
    ReadingGoalPeriod? periodType,
    int? targetValue,
    DateTime? startDate,
    DateTime? endDate,
    bool? isActive,
  }) async {
    final updated = await _repo.updateReadingGoal(
      id: id,
      title: title,
      metricType: metricType,
      periodType: periodType,
      targetValue: targetValue,
      startDate: startDate,
      endDate: endDate,
      isActive: isActive,
    );
    _invalidateRelatedProviders();
    return updated;
  }

  Future<void> deleteGoal(String id) async {
    await _repo.deleteReadingGoal(id);
    _invalidateRelatedProviders();
  }
}

class ReadingGoalRepository {
  ReadingGoalRepository(this._clientNotifier);
  final ValueNotifier<GraphQLClient> _clientNotifier;

  GraphQLClient get _client => _clientNotifier.value;

  static const String _goalFields = '''
    id
    user_id
    title
    metric_type
    period_type
    target_value
    current_value
    progress_percent
    on_track
    start_date
    end_date
    is_active
  ''';

  static const String _listQuery =
      '''
    query ReadingGoals(\$onlyActive: Boolean) {
      readingGoals(onlyActive: \$onlyActive) {
        $_goalFields
      }
    }
  ''';

  static const String _createMutation =
      '''
    mutation CreateReadingGoal(\$input: CreateReadingGoalInput!) {
      createReadingGoal(input: \$input) {
        $_goalFields
      }
    }
  ''';

  static const String _updateMutation =
      '''
    mutation UpdateReadingGoal(\$id: ID!, \$input: UpdateReadingGoalInput!) {
      updateReadingGoal(id: \$id, input: \$input) {
        $_goalFields
      }
    }
  ''';

  static const String _deleteMutation = '''
    mutation DeleteReadingGoal(\$id: ID!) {
      deleteReadingGoal(id: \$id)
    }
  ''';

  String _formatDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _extractError(OperationException ex, String fallback) {
    if (ex.graphqlErrors.isNotEmpty) {
      final first = ex.graphqlErrors.first;
      final validation = first.extensions?['validation'];
      if (validation is Map && validation.isNotEmpty) {
        final firstFieldErrors = validation.values.first;
        if (firstFieldErrors is List && firstFieldErrors.isNotEmpty) {
          return '${firstFieldErrors.first}';
        }
      }
      return first.message;
    }
    if (ex.linkException != null) {
      return ex.linkException.toString();
    }
    return fallback;
  }

  Future<List<ReadingGoalModel>> fetchReadingGoals({
    bool onlyActive = false,
  }) async {
    final result = await _client.query(
      QueryOptions(
        document: gql(_listQuery),
        variables: {'onlyActive': onlyActive},
        fetchPolicy: FetchPolicy.networkOnly,
      ),
    );

    if (result.hasException) {
      throw ProfileRepositoryException(
        _extractError(result.exception!, 'Gagal memuat daftar target baca.'),
      );
    }

    final list = result.data?['readingGoals'] as List? ?? [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(ReadingGoalModel.fromJson)
        .toList();
  }

  Future<ReadingGoalModel> createReadingGoal({
    required String title,
    required ReadingGoalMetric metricType,
    required ReadingGoalPeriod periodType,
    required int targetValue,
    required DateTime startDate,
    required DateTime endDate,
    bool isActive = true,
  }) async {
    final result = await _client.mutate(
      MutationOptions(
        document: gql(_createMutation),
        variables: {
          'input': {
            'title': title.trim(),
            'metric_type': metricType.apiValue,
            'period_type': periodType.apiValue,
            'target_value': targetValue,
            'start_date': _formatDate(startDate),
            'end_date': _formatDate(endDate),
            'is_active': isActive,
          },
        },
        fetchPolicy: FetchPolicy.noCache,
      ),
    );

    if (result.hasException) {
      throw ProfileRepositoryException(
        _extractError(result.exception!, 'Gagal membuat target baca.'),
      );
    }

    final data = result.data?['createReadingGoal'] as Map<String, dynamic>?;
    if (data == null) {
      throw const ProfileRepositoryException(
        'Respons pembuatan target kosong.',
      );
    }
    return ReadingGoalModel.fromJson(data);
  }

  Future<ReadingGoalModel> updateReadingGoal({
    required String id,
    String? title,
    ReadingGoalMetric? metricType,
    ReadingGoalPeriod? periodType,
    int? targetValue,
    DateTime? startDate,
    DateTime? endDate,
    bool? isActive,
  }) async {
    final input = <String, dynamic>{
      if (title != null) 'title': title.trim(),
      'metric_type': ?metricType?.apiValue,
      'period_type': ?periodType?.apiValue,
      'target_value': ?targetValue,
      'start_date': ?(startDate == null ? null : _formatDate(startDate)),
      'end_date': ?(endDate == null ? null : _formatDate(endDate)),
      'is_active': ?isActive,
    };

    final result = await _client.mutate(
      MutationOptions(
        document: gql(_updateMutation),
        variables: {'id': id, 'input': input},
        fetchPolicy: FetchPolicy.noCache,
      ),
    );

    if (result.hasException) {
      throw ProfileRepositoryException(
        _extractError(result.exception!, 'Gagal memperbarui target baca.'),
      );
    }

    final data = result.data?['updateReadingGoal'] as Map<String, dynamic>?;
    if (data == null) {
      throw const ProfileRepositoryException(
        'Respons pembaruan target kosong.',
      );
    }
    return ReadingGoalModel.fromJson(data);
  }

  Future<void> deleteReadingGoal(String id) async {
    final result = await _client.mutate(
      MutationOptions(
        document: gql(_deleteMutation),
        variables: {'id': id},
        fetchPolicy: FetchPolicy.noCache,
      ),
    );

    if (result.hasException) {
      throw ProfileRepositoryException(
        _extractError(result.exception!, 'Gagal menghapus target baca.'),
      );
    }
  }
}
