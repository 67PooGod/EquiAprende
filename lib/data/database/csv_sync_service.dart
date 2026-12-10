import 'package:equiaprende/data/database/app_database.dart';
import 'package:equiaprende/domain/models/inclusion_profile.dart';
import 'package:equiaprende/domain/models/student_case.dart';

class CsvImportResult {
  const CsvImportResult({
    required this.importedCount,
    required this.skippedCount,
    required this.errors,
  });

  final int importedCount;
  final int skippedCount;
  final List<String> errors;
}

class CsvSyncService {
  const CsvSyncService(this._database);

  final AppDatabase _database;

  Future<CsvImportResult> importFromDelimitedText(
    String rawContent, {
    String? forcedSchoolCode,
    String? forcedSchoolName,
  }) async {
    final lines = rawContent
        .split(RegExp(r'\r?\n'))
        .map((String l) => l.trim())
        .where((String l) => l.isNotEmpty)
        .toList();

    if (lines.length < 2) {
      return const CsvImportResult(
        importedCount: 0,
        skippedCount: 0,
        errors: <String>[
          'El texto debe incluir una fila de encabezados y al menos una fila de datos.',
        ],
      );
    }

    final delimiter = _detectDelimiter(lines.first);
    final headers = _parseLine(lines.first, delimiter)
        .map((String h) => h.trim().toLowerCase())
        .toList();

    int imported = 0;
    int skipped = 0;
    final errors = <String>[];

    for (int i = 1; i < lines.length; i++) {
      final values = _parseLine(lines[i], delimiter);
      if (values.every((String v) => v.trim().isEmpty)) {
        skipped++;
        continue;
      }

      final rowMap = <String, String>{};
      for (int c = 0; c < headers.length && c < values.length; c++) {
        rowMap[headers[c]] = values[c].trim();
      }

      try {
        final now = DateTime.now();
        final caseCode = _pickField(rowMap, <String>[
          'case_code',
          'codigo',
          'id_caso',
          'id',
          'folio',
        ], fallback: 'IMP-${now.millisecondsSinceEpoch}-$i');

        final initials = _pickField(rowMap, <String>[
          'student_initials',
          'iniciales',
          'estudiante',
          'alumno',
          'codigo_estudiante',
        ], fallback: 'E.$i.');

        final grade = _pickField(rowMap, <String>[
          'grade_level',
          'curso',
          'nivel',
          'grado',
        ], fallback: 'Sin especificar');

        final schoolFromCsv = _pickField(rowMap, <String>[
          'school_name',
          'colegio',
          'establecimiento',
          'escuela',
        ], fallback: AppDatabase.defaultSchoolName);

        final rawProfile = _pickField(rowMap, <String>[
          'profile_type',
          'perfil',
          'tipo_perfil',
          'categoria',
        ], fallback: 'mixto');

        final rawStatus = _pickField(rowMap, <String>[
          'status',
          'estado',
          'situacion_estado',
        ], fallback: 'abierto');

        final situation = _pickField(rowMap, <String>[
          'initial_situation',
          'situacion',
          'descripcion',
          'observacion',
          'motivo',
        ], fallback: 'Caso importado desde planilla institucional.');

        final teacher = _pickField(rowMap, <String>[
          'teacher_name',
          'docente',
          'profesor',
          'responsable',
        ], fallback: 'Docente de Aula');

        final guardianEmail = _pickField(rowMap, <String>[
          'guardian_email',
          'correo_apoderado',
          'apoderado_correo',
        ], fallback: '');

        final guardianName = _pickField(rowMap, <String>[
          'guardian_name',
          'nombre_apoderado',
          'apoderado',
        ], fallback: '');

        final effectiveSchoolCode = (forcedSchoolCode ?? '').trim().isNotEmpty
            ? forcedSchoolCode!.trim()
            : AppDatabase.defaultSchoolCode;
        final effectiveSchoolName = (forcedSchoolName ?? '').trim().isNotEmpty
            ? forcedSchoolName!.trim()
            : schoolFromCsv;

        final studentCase = StudentCase(
          caseCode: _sanitizeInitialsOrCode(caseCode, maxLen: 28),
          studentInitials: _sanitizeInitialsOrCode(initials, maxLen: 24),
          gradeLevel: grade,
          schoolCode: effectiveSchoolCode,
          schoolName: effectiveSchoolName,
          profileType: InclusionProfileType.fromDbKey(rawProfile),
          status: CaseStatus.fromDbKey(rawStatus),
          initialSituation: situation,
          teacherName: teacher,
          guardianEmail: guardianEmail,
          guardianName: guardianName,
          createdAt: now,
          updatedAt: now,
          isDemoData: false,
        );

        await _database.createCase(studentCase);
        imported++;
      } catch (e) {
        skipped++;
        errors.add('Fila ${i + 1}: no se pudo importar ($e).');
      }
    }

    return CsvImportResult(
      importedCount: imported,
      skippedCount: skipped,
      errors: errors,
    );
  }

  Future<String> exportCasesToCsv({String? schoolCode}) async {
    final cases = await _database.getCases(schoolCode: schoolCode);
    final buffer = StringBuffer();
    buffer.writeln(
      'case_code,student_initials,grade_level,school_name,profile_type,status,completed_steps,total_steps,teacher_name,guardian_email,guardian_name,initial_situation,updated_at',
    );

    for (final c in cases) {
      final row = <String>[
        _escapeCsv(c.caseCode),
        _escapeCsv(c.studentInitials),
        _escapeCsv(c.gradeLevel),
        _escapeCsv(c.schoolName),
        _escapeCsv(c.profileType.dbKey),
        _escapeCsv(c.status.dbKey),
        c.completedStepsCount.toString(),
        c.totalStepsCount.toString(),
        _escapeCsv(c.teacherName),
        _escapeCsv(c.guardianEmail),
        _escapeCsv(c.guardianName),
        _escapeCsv(c.initialSituation),
        _escapeCsv(c.updatedAt.toIso8601String()),
      ];
      buffer.writeln(row.join(','));
    }

    return buffer.toString();
  }

  String _detectDelimiter(String headerLine) {
    if (headerLine.contains('\t')) return '\t';
    final semicolons = ';'.allMatches(headerLine).length;
    final commas = ','.allMatches(headerLine).length;
    return semicolons > commas ? ';' : ',';
  }

  List<String> _parseLine(String line, String delimiter) {
    final result = <String>[];
    final current = StringBuffer();
    bool inQuotes = false;

    for (int i = 0; i < line.length; i++) {
      final char = line[i];
      if (char == '"') {
        if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
          current.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (!inQuotes && char == delimiter) {
        result.add(current.toString());
        current.clear();
      } else {
        current.write(char);
      }
    }
    result.add(current.toString());
    return result;
  }

  String _pickField(
    Map<String, String> row,
    List<String> candidateKeys, {
    required String fallback,
  }) {
    for (final key in candidateKeys) {
      final val = row[key];
      if (val != null && val.trim().isNotEmpty) {
        return val.trim();
      }
    }
    return fallback;
  }

  String _sanitizeInitialsOrCode(String input, {required int maxLen}) {
    final cleaned = input.replaceAll(RegExp(r'[\r\n]'), ' ').trim();
    if (cleaned.length <= maxLen) return cleaned;
    return cleaned.substring(0, maxLen);
  }

  String _escapeCsv(String value) {
    final safe = RegExp(r'^[=+\-@]').hasMatch(value) ? "'$value" : value;
    final cleaned = safe.replaceAll('"', '""');
    if (cleaned.contains('"') ||
        cleaned.contains(',') ||
        cleaned.contains(';') ||
        cleaned.contains('\n') ||
        cleaned.contains('\r')) {
      return '"$cleaned"';
    }
    return cleaned;
  }
}
