import 'package:flutter/foundation.dart';

@immutable
class ActionStepProgress {
  const ActionStepProgress({
    this.id,
    required this.caseId,
    required this.stepNumber,
    required this.isCompleted,
    this.notes = '',
    this.completedAt,
  });

  final int? id;
  final int caseId;
  final int stepNumber;
  final bool isCompleted;
  final String notes;
  final DateTime? completedAt;

  ActionStepProgress copyWith({
    int? id,
    int? caseId,
    int? stepNumber,
    bool? isCompleted,
    String? notes,
    DateTime? completedAt,
  }) {
    return ActionStepProgress(
      id: id ?? this.id,
      caseId: caseId ?? this.caseId,
      stepNumber: stepNumber ?? this.stepNumber,
      isCompleted: isCompleted ?? this.isCompleted,
      notes: notes ?? this.notes,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'case_id': caseId,
      'step_number': stepNumber,
      'is_completed': isCompleted ? 1 : 0,
      'notes': notes,
      'completed_at': completedAt?.toIso8601String(),
    };
  }

  factory ActionStepProgress.fromMap(Map<String, Object?> map) {
    final completedRaw = map['completed_at'] as String?;
    return ActionStepProgress(
      id: map['id'] as int?,
      caseId: (map['case_id'] as int?) ?? 0,
      stepNumber: (map['step_number'] as int?) ?? 1,
      isCompleted: ((map['is_completed'] as int?) ?? 0) == 1,
      notes: (map['notes'] as String?) ?? '',
      completedAt:
          completedRaw != null ? DateTime.tryParse(completedRaw) : null,
    );
  }
}
