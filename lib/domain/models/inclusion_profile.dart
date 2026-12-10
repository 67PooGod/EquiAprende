import 'package:flutter/material.dart';

enum InclusionProfileType {
  migrante,
  nee,
  vulnerabilidad,
  convivencia,
  mixto;

  String get dbKey => name;

  static InclusionProfileType fromDbKey(String value) {
    final normalized = value.trim().toLowerCase();
    for (final item in InclusionProfileType.values) {
      if (item.name == normalized) {
        return item;
      }
    }
    if (normalized.contains('migra')) return InclusionProfileType.migrante;
    if (normalized.contains('nee') || normalized.contains('especial')) {
      return InclusionProfileType.nee;
    }
    if (normalized.contains('vulnera') || normalized.contains('socio')) {
      return InclusionProfileType.vulnerabilidad;
    }
    if (normalized.contains('bully') ||
        normalized.contains('discrim') ||
        normalized.contains('conviv')) {
      return InclusionProfileType.convivencia;
    }
    return InclusionProfileType.mixto;
  }
}

@immutable
class LegalReference {
  const LegalReference({
    required this.normName,
    required this.articleOrScope,
    required this.practicalSummary,
  });

  final String normName;
  final String articleOrScope;
  final String practicalSummary;
}

@immutable
class DuaRecommendation {
  const DuaRecommendation({
    required this.principleNumber,
    required this.principleTitle,
    required this.classroomAction,
  });

  final int principleNumber;
  final String principleTitle;
  final String classroomAction;
}

@immutable
class ProtocolStepDefinition {
  const ProtocolStepDefinition({
    required this.stepNumber,
    required this.title,
    required this.description,
    required this.responsibleRole,
    required this.slaFrame,
  });

  final int stepNumber;
  final String title;
  final String description;
  final String responsibleRole;
  final String slaFrame;
}

@immutable
class InclusionProfileProtocol {
  const InclusionProfileProtocol({
    required this.type,
    required this.title,
    required this.shortLabel,
    required this.classroomIndicators,
    required this.icon,
    required this.steps,
    required this.duaRecommendations,
    required this.legalReferences,
    required this.odsAlignment,
  });

  final InclusionProfileType type;
  final String title;
  final String shortLabel;
  final String classroomIndicators;
  final IconData icon;
  final List<ProtocolStepDefinition> steps;
  final List<DuaRecommendation> duaRecommendations;
  final List<LegalReference> legalReferences;
  final String odsAlignment;
}
