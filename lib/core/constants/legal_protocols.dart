import 'package:flutter/material.dart';
import 'package:equiaprende/domain/models/inclusion_profile.dart';

class LegalProtocolsCatalog {
  const LegalProtocolsCatalog._();

  static const List<InclusionProfileProtocol> allProtocols =
      <InclusionProfileProtocol>[
    InclusionProfileProtocol(
      type: InclusionProfileType.migrante,
      title: 'Estudiante Migrante',
      shortLabel: 'Migrante',
      classroomIndicators:
          'Ingreso reciente al pais, sin RUN definitivo (requiere IPE), barrera idiomatica o desfase curricular por trayectoria en otro sistema educativo.',
      icon: Icons.public,
      odsAlignment: 'ODS 4 (Meta 4.5) y ODS 10 (Reduccion de las Desigualdades)',
      steps: <ProtocolStepDefinition>[
        ProtocolStepDefinition(
          stepNumber: 1,
          title: 'Gestionar Identificador Provisorio Escolar (IPE)',
          description:
              'Asegurar matricula provisoria o definitiva inmediata sin exigir documentos apostillados como condicion de ingreso al aula.',
          responsibleRole: 'Inspectoria General / Encargado SIGE',
          slaFrame: 'Primeras 48 horas',
        ),
        ProtocolStepDefinition(
          stepNumber: 2,
          title: 'Realizar entrevista de acogida familiar',
          description:
              'Levantar antecedentes de escolaridad previa, idioma materno y necesidades de apoyo con resguardo de confidencialidad (Ley 19.628).',
          responsibleRole: 'Profesor Jefe / Dupla Psicosocial',
          slaFrame: 'Semana 1',
        ),
        ProtocolStepDefinition(
          stepNumber: 3,
          title: 'Aplicar diagnostico pedagogico flexible (Decreto 67)',
          description:
              'Determinar nivelacion formativa y adecuar tiempos de evaluacion inicial sin calificar punitivamente brechas de origen.',
          responsibleRole: 'Docente de Aula / UTP',
          slaFrame: 'Semanas 1 a 2',
        ),
        ProtocolStepDefinition(
          stepNumber: 4,
          title: 'Activar tutoria entre pares y mediacion linguistica',
          description:
              'Designar estudiantes companeros de acogida en el curso y proveer apoyos visuales para vocabulario escolar cotidiano.',
          responsibleRole: 'Profesor Jefe',
          slaFrame: 'Semana 2',
        ),
        ProtocolStepDefinition(
          stepNumber: 5,
          title: 'Vincular a beneficios JUNAEB con IPE',
          description:
              'Verificar incorporacion en Programa de Alimentacion Escolar (PAE), Tarjeta Nacional Estudiantil (TNE) y utiles escolares.',
          responsibleRole: 'Trabajador Social / Encargado JUNAEB',
          slaFrame: 'Mes 1',
        ),
      ],
      duaRecommendations: <DuaRecommendation>[
        DuaRecommendation(
          principleNumber: 1,
          principleTitle: 'Principio I: Multiples formas de representacion',
          classroomAction:
              'Acompanar instrucciones escritas con apoyos visuales, glosarios de modismos locales y esquemas conceptuales.',
        ),
        DuaRecommendation(
          principleNumber: 2,
          principleTitle: 'Principio II: Multiples formas de accion y expresion',
          classroomAction:
              'Permitir exposiciones orales guiadas, organizadores graficos o apoyo de diccionario en evaluaciones de comprension.',
        ),
        DuaRecommendation(
          principleNumber: 3,
          principleTitle: 'Principio III: Multiples formas de implicacion',
          classroomAction:
              'Integrar ejemplos geograficos, historicos y culturales de America Latina en las actividades para validar su identidad.',
        ),
      ],
      legalReferences: <LegalReference>[
        LegalReference(
          normName: 'Ley N° 20.845 de Inclusion Escolar',
          articleOrScope: 'Principio de no discriminacion arbitraria',
          practicalSummary:
              'Prohibe toda forma de exclusion o condicionamiento de matricula por nacionalidad o situacion migratoria.',
        ),
        LegalReference(
          normName: 'Ley N° 21.325 de Migracion y Extranjeria',
          articleOrScope: 'Articulo 17: Acceso a la educacion',
          practicalSummary:
              'El Estado garantiza el acceso a educacion parvularia, basica y media a ninos, ninas y adolescentes extranjeros en igualdad de condiciones.',
        ),
        LegalReference(
          normName: 'Ordinario N° 894 / Normativa IPE Mineduc',
          articleOrScope: 'Matricula provisoria y reconocimiento de estudios',
          practicalSummary:
              'Habilita el Identificador Provisorio Escolar (IPE) para matricula, subvencion y beneficios estudiantiles sin RUN chileno.',
        ),
        LegalReference(
          normName: 'Decreto N° 67/2018 Mineduc',
          articleOrScope: 'Articulo 5 y diversificacion evaluativa',
          practicalSummary:
              'Faculta al equipo docente a diversificar evaluaciones y acompanar el ingreso tardio o desfase curricular.',
        ),
      ],
    ),
    InclusionProfileProtocol(
      type: InclusionProfileType.nee,
      title: 'Necesidades Educativas Especiales (NEE)',
      shortLabel: 'NEE / PIE',
      classroomIndicators:
          'Barreras permanentes o transitorias para participar y progresar en el curriculum, requerimiento de apoyos especializados PIE o adecuaciones curriculares.',
      icon: Icons.extension,
      odsAlignment: 'ODS 4 (Meta 4.5: Acceso igualitario en educacion)',
      steps: <ProtocolStepDefinition>[
        ProtocolStepDefinition(
          stepNumber: 1,
          title: 'Documentar pauta de observacion en aula',
          description:
              'Registrar barreras detectadas en lectura, calculo, atencion, comunicacion o regulacion sensorial antes de derivar.',
          responsibleRole: 'Docente de Aula',
          slaFrame: 'Semana 1',
        ),
        ProtocolStepDefinition(
          stepNumber: 2,
          title: 'Solicitar consentimiento informado y evaluacion PIE',
          description:
              'Citar al apoderado para autorizar evaluacion diagnostica integral multidisciplinaria conforme al Decreto 170.',
          responsibleRole: 'Coordinacion PIE / Educador Diferencial',
          slaFrame: 'Semanas 1 a 2',
        ),
        ProtocolStepDefinition(
          stepNumber: 3,
          title: 'Planificar co-ensenanza y estrategias Decreto 83',
          description:
              'Acordar entre docente de asignatura y educador diferencial las adecuaciones de acceso (tiempo, formato, entorno).',
          responsibleRole: 'Equipo de Aula (Docente + PIE)',
          slaFrame: 'Semana 3',
        ),
        ProtocolStepDefinition(
          stepNumber: 4,
          title: 'Elaborar PACI si requiere adecuacion a objetivos',
          description:
              'Formalizar el Plan de Adecuacion Curricular Individualizado (PACI) cuando el estudiante requiera ajuste en Objetivos de Aprendizaje.',
          responsibleRole: 'Educador Diferencial / UTP',
          slaFrame: 'Mes 1',
        ),
        ProtocolStepDefinition(
          stepNumber: 5,
          title: 'Monitorear avances y evaluar con Decreto 67',
          description:
              'Aplicar instrumentos evaluativos coherentes con las adecuaciones aplicadas y actualizar bitacora con la familia.',
          responsibleRole: 'Equipo de Aula / UTP',
          slaFrame: 'Trimestral',
        ),
      ],
      duaRecommendations: <DuaRecommendation>[
        DuaRecommendation(
          principleNumber: 1,
          principleTitle: 'Principio I: Multiples formas de representacion',
          classroomAction:
              'Entregar guias con tipografia legible (minimo 12pt), alto contraste, enunciados segmentados y modelamiento paso a paso.',
        ),
        DuaRecommendation(
          principleNumber: 2,
          principleTitle: 'Principio II: Multiples formas de accion y expresion',
          classroomAction:
              'Otorgar tiempo adicional, reducir cantidad de reactivos repetitivos manteniendo el objetivo y permitir uso de material concreto.',
        ),
        DuaRecommendation(
          principleNumber: 3,
          principleTitle: 'Principio III: Multiples formas de implicacion',
          classroomAction:
              'Anticipar cambios de actividad con agenda visible en pizarra y acordar senales discretas para pausas de autorregulacion.',
        ),
      ],
      legalReferences: <LegalReference>[
        LegalReference(
          normName: 'Decreto Exento N° 83/2015 Mineduc',
          articleOrScope: 'Criterios y orientaciones de adecuacion curricular',
          practicalSummary:
              'Mandata el Diseno Universal de Aprendizaje (DUA) en el aula comun y regula las adecuaciones de acceso y de objetivos (PACI).',
        ),
        LegalReference(
          normName: 'Decreto Supremo N° 170/2009 Mineduc',
          articleOrScope: 'Evaluacion diagnostica integral y PIE',
          practicalSummary:
              'Fija normas para determinar alumnos con NEE transitorias y permanentes que acceden a apoyos del Programa de Integracion Escolar.',
        ),
        LegalReference(
          normName: 'Ley N° 20.422 y Ley N° 21.545 (Ley TEA)',
          articleOrScope: 'Ajustes necesarios y acompanamiento emocional',
          practicalSummary:
              'Exige realizar ajustes razonables y contar con protocolos de desregulacion emocional y conductual (DEC) sin medidas expulsivas.',
        ),
      ],
    ),
    InclusionProfileProtocol(
      type: InclusionProfileType.vulnerabilidad,
      title: 'Vulnerabilidad Socioeconomica',
      shortLabel: 'Socioeconomico',
      classroomIndicators:
          'Inasistencias reiteradas, carencia de materiales o uniforme, fatiga o desnutricion en jornada escolar, trabajo infantil o precariedad habitacional.',
      icon: Icons.volunteer_activism,
      odsAlignment: 'ODS 4 (Meta 4.5) y ODS 10 (Proteccion social e inclusion)',
      steps: <ProtocolStepDefinition>[
        ProtocolStepDefinition(
          stepNumber: 1,
          title: 'Asegurar ingreso a clases sin condicionamientos materiales',
          description:
              'Garantizar que la falta de uniforme escolar, utiles o textos nunca impida el ingreso ni la evaluacion del estudiante (Ley 20.845).',
          responsibleRole: 'Docente de Aula / Inspectoria',
          slaFrame: 'Inmediato',
        ),
        ProtocolStepDefinition(
          stepNumber: 2,
          title: 'Derivar reservadamente a Dupla Psicosocial',
          description:
              'Informar a Trabajador Social o Encargado de Convivencia para entrevista familiar sin exponer al estudiante frente al curso.',
          responsibleRole: 'Profesor Jefe / Dupla Psicosocial',
          slaFrame: 'Primeras 72 horas',
        ),
        ProtocolStepDefinition(
          stepNumber: 3,
          title: 'Proveer kit de materiales y recursos SEP',
          description:
              'Entregar de forma confidencial utiles escolares, textos o vestuario adquiridos mediante fondos de Subvencion Escolar Preferencial.',
          responsibleRole: 'Encargado SEP / Direccion',
          slaFrame: 'Semana 1',
        ),
        ProtocolStepDefinition(
          stepNumber: 4,
          title: 'Activar prestaciones JUNAEB y red comunal',
          description:
              'Gestionar cobertura prioritaria en alimentacion (PAE), atencion medica JUNAEB y articulacion con DIDECO si corresponde.',
          responsibleRole: 'Trabajador Social',
          slaFrame: 'Semana 2',
        ),
        ProtocolStepDefinition(
          stepNumber: 5,
          title: 'Instalar plan de retencion y recuperacion pedagogica',
          description:
              'Monitorear asistencia semanalmente y flexibilizar plazos de entrega para prevenir rezago y desercion escolar.',
          responsibleRole: 'Profesor Jefe / UTP',
          slaFrame: 'Mensual',
        ),
      ],
      duaRecommendations: <DuaRecommendation>[
        DuaRecommendation(
          principleNumber: 1,
          principleTitle: 'Principio I: Multiples formas de representacion',
          classroomAction:
              'Facilitar todo texto o guia dentro del aula sin depender de que el estudiante imprima documentos o tenga conectividad en casa.',
        ),
        DuaRecommendation(
          principleNumber: 2,
          principleTitle: 'Principio II: Multiples formas de accion y expresion',
          classroomAction:
              'Evaluar los proyectos practicos durante el bloque de clases utilizando insumos disponibles en el establecimiento.',
        ),
        DuaRecommendation(
          principleNumber: 3,
          principleTitle: 'Principio III: Multiples formas de implicacion',
          classroomAction:
              'Establecer metas de aprendizaje semanales alcanzables dentro del horario escolar con retroalimentacion formativa inmediata.',
        ),
      ],
      legalReferences: <LegalReference>[
        LegalReference(
          normName: 'Ley N° 20.845 de Inclusion Escolar',
          articleOrScope: 'Gratuidad, prohibicion de discriminacion y retencion',
          practicalSummary:
              'Prohibe sancionar, excluir de clases o retener documentos por motivos socioeconomicos o carencia de uniforme y materiales.',
        ),
        LegalReference(
          normName: 'Ley N° 20.248 de Subvencion Escolar Preferencial (SEP)',
          articleOrScope: 'Apoyo a estudiantes prioritarios y preferentes',
          practicalSummary:
              'Destina recursos publicos especificos para financiar apoyos pedagogicos, psicosociales y materiales de estudiantes vulnerables.',
        ),
        LegalReference(
          normName: 'Ley N° 21.430 de Garantias de la Ninez',
          articleOrScope: 'Articulo 41: Derecho a la educacion y permanencia',
          practicalSummary:
              'Obliga a los organos del Estado y establecimientos a adoptar medidas para evitar la desercion y el ausentismo escolar.',
        ),
      ],
    ),
    InclusionProfileProtocol(
      type: InclusionProfileType.convivencia,
      title: 'Discriminacion o Bullying',
      shortLabel: 'Convivencia',
      classroomIndicators:
          'Hostigamiento reiterado fisico, verbal o digital (ciberacoso), aislamiento forzado en recreos o aula, trato discriminatorio o rechazo grupal.',
      icon: Icons.shield_outlined,
      odsAlignment: 'ODS 16 (Paz, justicia e instituciones solidas) y ODS 4',
      steps: <ProtocolStepDefinition>[
        ProtocolStepDefinition(
          stepNumber: 1,
          title: 'Activar protocolo de Reglamento Interno en 24 horas',
          description:
              'Registrar la denuncia o deteccion y abrir expediente reservado conforme a la Circular N° 482 de la Superintendencia de Educacion.',
          responsibleRole: 'Encargado de Convivencia Escolar',
          slaFrame: 'Primeras 24 horas',
        ),
        ProtocolStepDefinition(
          stepNumber: 2,
          title: 'Aplicar medidas de resguardo inmediato al afectado',
          description:
              'Asegurar supervision en recreos, reubicacion estrategica en sala si se requiere y contencion psicologica inicial.',
          responsibleRole: 'Convivencia Escolar / Profesor Jefe',
          slaFrame: 'Primeras 24 a 48 horas',
        ),
        ProtocolStepDefinition(
          stepNumber: 3,
          title: 'Citar por separado a apoderados involucrados',
          description:
              'Informar hechos denunciados, plazos de indagacion y medidas de proteccion adoptadas dejando constancia firmada.',
          responsibleRole: 'Encargado de Convivencia Escolar',
          slaFrame: 'Primeros 3 dias habiles',
        ),
        ProtocolStepDefinition(
          stepNumber: 4,
          title: 'Realizar indagacion con debido proceso y medidas formativas',
          description:
              'Escuchar a todas las partes respetando presuncion de inocencia y definir medidas pedagogicas, reparatorias y formativas.',
          responsibleRole: 'Convivencia Escolar / Direccion',
          slaFrame: 'Plazo Reglamento Interno (5 a 10 dias)',
        ),
        ProtocolStepDefinition(
          stepNumber: 5,
          title: 'Ejecutar intervencion grupal y seguimiento de cierre',
          description:
              'Trabajar convivencia en el curso sin exponer a la victima y verificar durante 30 dias que el hostigamiento haya cesado.',
          responsibleRole: 'Dupla Psicosocial / Profesor Jefe',
          slaFrame: '30 dias de seguimiento',
        ),
      ],
      duaRecommendations: <DuaRecommendation>[
        DuaRecommendation(
          principleNumber: 1,
          principleTitle: 'Principio I: Multiples formas de representacion',
          classroomAction:
              'Explicitar criterios de trabajo colaborativo y respeto mutuo mediante pautas claras antes de cada actividad grupal.',
        ),
        DuaRecommendation(
          principleNumber: 2,
          principleTitle: 'Principio II: Multiples formas de accion y expresion',
          classroomAction:
              'Permitir alternativas individuales o en duplas de confianza cuando una exposicion frente al grupo genere ansiedad aguda.',
        ),
        DuaRecommendation(
          principleNumber: 3,
          principleTitle: 'Principio III: Multiples formas de implicacion',
          classroomAction:
              'Conformar equipos de trabajo designados intencionalmente por el docente con roles definidos para impedir la exclusion social.',
        ),
      ],
      legalReferences: <LegalReference>[
        LegalReference(
          normName: 'Ley N° 20.536 sobre Violencia Escolar',
          articleOrScope: 'Articulo 16 B y 16 D LGE',
          practicalSummary:
              'Define el acoso escolar (bullying) y obliga a todo colegio a contar con Encargado de Convivencia y Plan de Gestion.',
        ),
        LegalReference(
          normName: 'Circular N° 482 Superintendencia de Educacion',
          articleOrScope: 'Anexo de protocolos contra maltrato y acoso',
          practicalSummary:
              'Exige plazos precisos, medidas protectoras inmediatas, debido proceso y enfoque formativo en las sanciones.',
        ),
        LegalReference(
          normName: 'Ley N° 20.609 (Ley Zamudio)',
          articleOrScope: 'Medidas contra la discriminacion arbitraria',
          practicalSummary:
              'Sanciona toda distincion, exclusion o restriccion infundada por origen, situacion socioeconomica, idioma, discapacidad o genero.',
        ),
      ],
    ),
    InclusionProfileProtocol(
      type: InclusionProfileType.mixto,
      title: 'Casos Mixtos (Interseccionales)',
      shortLabel: 'Caso Mixto',
      classroomIndicators:
          'Concurrencia de dos o mas perfiles (por ejemplo, estudiante migrante con NEE, o vulnerabilidad socioeconomica combinada con acoso escolar).',
      icon: Icons.hub_outlined,
      odsAlignment: 'ODS 4 (Meta 4.5), ODS 10 y ODS 16 (Abordaje integral)',
      steps: <ProtocolStepDefinition>[
        ProtocolStepDefinition(
          stepNumber: 1,
          title: 'Constituir mesa tecnica articulada del caso',
          description:
              'Reunir a Profesor Jefe, Coordinacion PIE, Convivencia Escolar y Trabajador Social para disenar un plan unico de intervencion.',
          responsibleRole: 'UTP / Convivencia / PIE',
          slaFrame: 'Primeras 48 horas',
        ),
        ProtocolStepDefinition(
          stepNumber: 2,
          title: 'Jerarquizar urgencia protectora y administrativa',
          description:
              'Asegurar primero el resguardo emocional/fisico y la matricula (IPE/SEP), activando en paralelo la evaluacion pedagogica.',
          responsibleRole: 'Equipo Directivo y Psicosocial',
          slaFrame: 'Semana 1',
        ),
        ProtocolStepDefinition(
          stepNumber: 3,
          title: 'Realizar entrevista familiar unica e integrada',
          description:
              'Unificar la citacion al apoderado para levantar antecedentes y firmar consentimientos en una sola sesion, evitando sobre-intervenir.',
          responsibleRole: 'Profesor Jefe + Profesional referente',
          slaFrame: 'Semana 1 a 2',
        ),
        ProtocolStepDefinition(
          stepNumber: 4,
          title: 'Articular PACI / DUA con plan psicosocial y convivencia',
          description:
              'Vincular las adecuaciones curriculares (Decreto 83) con las medidas de proteccion y entrega de apoyos materiales.',
          responsibleRole: 'Equipo de Aula + Dupla Psicosocial',
          slaFrame: 'Semana 2 a 3',
        ),
        ProtocolStepDefinition(
          stepNumber: 5,
          title: 'Monitoreo quincenal y articulacion con red local',
          description:
              'Evaluar progreso integral en bitacora unica y coordinar con red comunal (Salud, DIDECO, Mejor Ninez) bajo Ley 19.628.',
          responsibleRole: 'Mesa Tecnica del Establecimiento',
          slaFrame: 'Quincenal',
        ),
      ],
      duaRecommendations: <DuaRecommendation>[
        DuaRecommendation(
          principleNumber: 1,
          principleTitle: 'Principio I: Multiples formas de representacion',
          classroomAction:
              'Unificar apoyos visuales, instrucciones simplificadas y entrega de materiales en sala para derribar barreras multiples a la vez.',
        ),
        DuaRecommendation(
          principleNumber: 2,
          principleTitle: 'Principio II: Multiples formas de accion y expresion',
          classroomAction:
              'Articular proyectos interdisciplinarios entre dos o mas asignaturas para evitar sobrecarga evaluativa.',
        ),
        DuaRecommendation(
          principleNumber: 3,
          principleTitle: 'Principio III: Multiples formas de implicacion',
          classroomAction:
              'Asignar un adulto significativo (tutor de vinculo en el colegio) que realice seguimiento breve al inicio y cierre de cada semana.',
        ),
      ],
      legalReferences: <LegalReference>[
        LegalReference(
          normName: 'Ley N° 20.845 + Decreto N° 83/2015 + Ley N° 20.536',
          articleOrScope: 'Coordinacion de sistemas de apoyo escolar',
          practicalSummary:
              'Mandata que los instrumentos de gestion escolar (PME, Plan de Inclusion, Plan de Convivencia y PIE) operen de manera articulada.',
        ),
        LegalReference(
          normName: 'Ley N° 21.430 sobre Garantias de la Ninez',
          articleOrScope: 'Interes superior del nino y proteccion integral',
          practicalSummary:
              'Obliga a abordar la situacion del estudiante de forma holistica, evitando la revictimizacion y la fragmentacion de intervenciones.',
        ),
        LegalReference(
          normName: 'Ley N° 19.628 sobre Proteccion de la Vida Privada',
          articleOrScope: 'Tratamiento reservado de datos sensibles de menores',
          practicalSummary:
              'Exige que los antecedentes de salud, situacion migratoria o socioeconomica sean tratados con estricta confidencialidad.',
        ),
      ],
    ),
  ];

  static InclusionProfileProtocol byType(InclusionProfileType type) {
    for (final protocol in allProtocols) {
      if (protocol.type == type) {
        return protocol;
      }
    }
    return allProtocols.last;
  }
}
