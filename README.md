# EquiAprende

Aplicación móvil Android para el acompañamiento de estudiantes que requieren apoyos educativos, psicosociales o de convivencia escolar en establecimientos de Chile. Conecta el trabajo del equipo docente y PIE con las familias, resguardando la privacidad de cada estudiante bajo la Ley N° 19.628.

## Qué resuelve

En muchos colegios el seguimiento de casos se reparte entre cuadernos, planillas y chats informales. Ese desorden dificulta cumplir los pasos que exige la normativa escolar y deja a las familias sin información oportuna sobre avances o reuniones. EquiAprende centraliza el registro por establecimiento, guía los protocolos paso a paso y avisa al apoderado cada vez que el docente sube un cambio.

## Perfiles de acceso

La aplicación separa el trabajo en dos perfiles con credenciales individuales y aislamiento por colegio. Ningún establecimiento puede consultar los datos de otro.

- Los docentes y profesionales PIE gestionan los expedientes de su colegio, marcan el avance en los protocolos legales, registran observaciones en una bitácora interna privada, publican informes para la familia y programan citas en el calendario.
- Los apoderados consultan únicamente el caso vinculado a su correo, revisan el avance general de su pupilo, leen los informes docentes confirmando lectura y revisan sus próximas citas confirmando asistencia. La bitácora interna del colegio nunca queda visible para las familias.

## Funciones principales

### Expedientes y protocolos chilenos

Cada expediente identifica al estudiante solo por sus iniciales y código de caso, sin pedir nombre completo ni RUN. Según la necesidad registrada, el equipo cuenta con rutas de cinco etapas y recomendaciones de Diseño Universal para el Aprendizaje para cinco perfiles: necesidades educativas especiales, estudiantes migrantes, vulnerabilidad socioeconómica, convivencia escolar y casos mixtos.

### Informes familiares y calendario de citas

Cuando un docente publica un informe con avances y recomendaciones para el hogar, o agenda una reunión indicando fecha, hora, docente a cargo, resumen de la sesión e información relevante, el apoderado lo ve ordenado en sus pestañas de Informes y Calendario.

### Notificaciones automáticas

Cada vez que un docente crea o modifica un caso, completa una etapa del protocolo, sube un informe o agenda una cita, el sistema genera un aviso automático. El teléfono del apoderado muestra un banner en pantalla y una notificación nativa de Android que abre la sección correspondiente al tocarla.

### Operación sin conexión y respaldo

Los registros se guardan primero en el dispositivo para trabajar en sectores sin señal y se sincronizan con el servidor apenas vuelve la conexión. Desde Ajustes, el equipo docente también puede importar y exportar listados en formato CSV o TSV.

## Administración y seguridad

La creación de colegios, docentes y apoderados se administra directamente desde la base de datos en Supabase, sin panel de administración expuesto dentro de la aplicación móvil. Las contraseñas se almacenan cifradas con bcrypt en un esquema privado inaccesible desde el cliente, y la aplicación se comunica únicamente por HTTPS contra una pasarela de servidor sin incluir claves API en el código del dispositivo.

## Capturas de la aplicación

| Acceso por perfil | Panel docente | Catálogo de protocolos |
| :---: | :---: | :---: |
| <img src="screenshots/app_login.png" width="220" alt="Pantalla de acceso de EquiAprende"> | <img src="screenshots/app_dashboard.png" width="220" alt="Panel de inicio docente con indicadores"> | <img src="screenshots/app_protocolos.png" width="220" alt="Catálogo de protocolos legales y rutas DUA"> |

| Resumen familiar y avisos | Informes publicados | Calendario de citas |
| :---: | :---: | :---: |
| <img src="screenshots/app_apoderado_resumen.png" width="220" alt="Panel familiar de seguimiento y avisos"> | <img src="screenshots/app_apoderado_informes.png" width="220" alt="Informes docentes con confirmación de lectura"> | <img src="screenshots/app_apoderado_calendario.png" width="220" alt="Calendario mensual de citas escolares"> |

## Estructura del proyecto

- `lib/` contiene la lógica de la aplicación, las pantallas de docentes y apoderados, el almacenamiento local y el cliente de sincronización.
- `android/` agrupa la configuración nativa de Android y el canal de notificaciones del sistema.
- `cloud/` guarda el esquema relacional en español, las políticas de aislamiento por colegio y los triggers de Supabase.
- `screenshots/` reúne las capturas de pantalla mostradas en este documento.
