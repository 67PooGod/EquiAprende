import 'package:flutter/foundation.dart';
import 'package:equiaprende/domain/models/inclusion_profile.dart';

@immutable
class KpiSummary {
  const KpiSummary({
    required this.totalCases,
    required this.openCases,
    required this.inFollowupCases,
    required this.resolvedCases,
    required this.casesWithActiveProtocol,
    required this.totalFollowupEntries,
    required this.profileDistribution,
    required this.hasDemoData,
    this.pendingSyncCount = 0,
  });

  final int totalCases;
  final int openCases;
  final int inFollowupCases;
  final int resolvedCases;
  final int casesWithActiveProtocol;
  final int totalFollowupEntries;
  final Map<InclusionProfileType, int> profileDistribution;
  final bool hasDemoData;
  final int pendingSyncCount;

  factory KpiSummary.empty() {
    return const KpiSummary(
      totalCases: 0,
      openCases: 0,
      inFollowupCases: 0,
      resolvedCases: 0,
      casesWithActiveProtocol: 0,
      totalFollowupEntries: 0,
      profileDistribution: <InclusionProfileType, int>{
        InclusionProfileType.migrante: 0,
        InclusionProfileType.nee: 0,
        InclusionProfileType.vulnerabilidad: 0,
        InclusionProfileType.convivencia: 0,
        InclusionProfileType.mixto: 0,
      },
      hasDemoData: false,
      pendingSyncCount: 0,
    );
  }

  double get resolutionRatePercent {
    if (totalCases == 0) return 0.0;
    return (resolvedCases / totalCases) * 100.0;
  }

  double get protocolCoveragePercent {
    if (totalCases == 0) return 0.0;
    return (casesWithActiveProtocol / totalCases) * 100.0;
  }

  int get activeCasesCount => openCases + inFollowupCases;

  // Estimacion conservadora de produccion limpia: 4 hojas por ficha inicial y
  // protocolo impreso + 1 hoja por cada acta de seguimiento en bitacora.
  int get estimatedPaperSheetsSaved {
    return (totalCases * 4) + totalFollowupEntries;
  }

  // Factor estandar aproximado: 4.5 gramos de CO2 equivalente por hoja A4/Carta.
  double get estimatedCo2GramsSaved {
    return estimatedPaperSheetsSaved * 4.5;
  }
}
