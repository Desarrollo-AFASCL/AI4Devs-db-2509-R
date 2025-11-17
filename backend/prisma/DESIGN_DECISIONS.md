# Decisiones de Diseño - Recruiting Database

## Resumen Ejecutivo

Este documento explica las decisiones técnicas tomadas en el diseño del esquema de base de datos para el sistema de reclutamiento, basado en el ERD proporcionado. El diseño sigue principios de normalización, integridad referencial y optimización de consultas.

---

## 1. Normalización (3NF)

### 1.1 Forma Normal Aplicada

El esquema está normalizado hasta la **Tercera Forma Normal (3NF)**:

- **1NF**: Todos los atributos son atómicos (sin valores multivaluados)
- **2NF**: Eliminación de dependencias parciales (todos los atributos no clave dependen completamente de la clave primaria)
- **3NF**: Eliminación de dependencias transitivas

**Ejemplos de normalización aplicada:**
- `InterviewStep` está separado de `InterviewFlow` para permitir reutilización de pasos
- `InterviewType` es una entidad independiente para evitar redundancia
- Información de salario y beneficios en `Position` está normalizada (no duplicada en `Application`)

### 1.2 Desnormalización Estratégica

Se mantiene información redundante mínima y controlada:
- `created_at` y `updated_at` en todas las tablas para auditoría
- Índices compuestos para optimizar consultas frecuentes

---

## 2. Enums (Tipos Enumerados)

### 2.1 Justificación del Uso de Enums

Se utilizan enums PostgreSQL para:

1. **Integridad de Datos**: Restringe valores válidos a nivel de base de datos
2. **Rendimiento**: Más eficiente que VARCHAR con CHECK constraints
3. **Claridad**: Documenta explícitamente los valores permitidos
4. **Mantenibilidad**: Cambios centralizados en un solo lugar

### 2.2 Enums Definidos

| Enum | Valores | Justificación |
|------|---------|---------------|
| `position_status_enum` | draft, open, closed, cancelled, filled | Estados del ciclo de vida de una posición |
| `employment_type_enum` | full_time, part_time, contract, internship, temporary | Tipos de empleo estándar de la industria |
| `application_status_enum` | pending, reviewing, shortlisted, interviewing, rejected, accepted, withdrawn | Pipeline completo de aplicación |
| `interview_result_enum` | pending, passed, failed, cancelled, no_show | Resultados posibles de una entrevista |
| `employee_role_enum` | recruiter, hiring_manager, interviewer, admin, coordinator | Roles organizacionales |

### 2.3 Mapeo Prisma

Los enums se mapean usando `@@map` para mantener consistencia con la convención snake_case de PostgreSQL:

```prisma
enum PositionStatus {
  draft
  open
  // ...
  @@map("position_status_enum")
}
```

---

## 3. Claves Foráneas (Foreign Keys) y Restricciones de Integridad

### 3.1 Estrategias onDelete y onUpdate

#### **CASCADE** (Eliminación en cascada)
- `Company → Employee`: Si se elimina una empresa, se eliminan sus empleados
- `Company → Position`: Si se elimina una empresa, se eliminan sus posiciones
- `Position → Application`: Si se elimina una posición, se eliminan las aplicaciones
- `Application → Interview`: Si se elimina una aplicación, se eliminan las entrevistas
- `InterviewFlow → InterviewStep`: Si se elimina un flujo, se eliminan sus pasos

**Justificación**: Mantiene la integridad referencial y evita registros huérfanos.

#### **RESTRICT** (Prevenir eliminación)
- `InterviewType → InterviewStep`: No se puede eliminar un tipo de entrevista si está en uso
- `InterviewStep → Interview`: No se puede eliminar un paso si tiene entrevistas asociadas
- `Employee → Interview`: No se puede eliminar un empleado si ha conducido entrevistas
- `InterviewFlow → Position`: No se puede eliminar un flujo si está asignado a posiciones

**Justificación**: Protege datos históricos críticos y mantiene la trazabilidad.

### 3.2 Restricciones UNIQUE

| Tabla | Restricción | Justificación |
|-------|-------------|---------------|
| `company` | `name` | Evita duplicados de empresas |
| `employee` | `email` | Un email por empleado (autenticación) |
| `candidate` | `email` | Un email por candidato (identificación única) |
| `interview_type` | `name` | Nombres de tipos únicos |
| `application` | `(position_id, candidate_id)` | Un candidato solo puede aplicar una vez por posición |
| `interview_step` | `(interview_flow_id, order_index)` | Orden único dentro del flujo |

### 3.3 Restricciones CHECK

| Tabla | Restricción | Validación |
|-------|-------------|------------|
| `position` | `salary_range` | `salary_min <= salary_max` |
| `position` | `salary_positive` | `salary_min >= 0` |
| `interview` | `score_range` | `score BETWEEN 0 AND 100` |
| `interview_step` | `order_positive` | `order_index > 0` |
| `employee` | `email_format` | Validación de formato de email (regex) |
| `candidate` | `email_format` | Validación de formato de email (regex) |

---

## 4. Índices

### 4.1 Estrategia de Indexación

Los índices se crean para:

1. **Claves Foráneas**: Todas las FKs tienen índices para optimizar JOINs
2. **Búsquedas Frecuentes**: Campos usados en WHERE, ORDER BY, GROUP BY
3. **Unicidad**: Índices únicos para restricciones UNIQUE
4. **Índices Compuestos**: Para consultas que filtran por múltiples columnas

### 4.2 Índices por Tabla

#### **Company**
- `idx_company_name`: Búsqueda por nombre de empresa

#### **Employee**
- `idx_employee_company`: JOINs con Company
- `idx_employee_email`: Búsqueda por email (único)
- `idx_employee_role`: Filtrado por rol
- `idx_employee_active`: Filtrado de empleados activos

#### **Position**
- `idx_position_company`: JOINs con Company
- `idx_position_interview_flow`: JOINs con InterviewFlow
- `idx_position_status`: Filtrado por estado (open, closed, etc.)
- `idx_position_visible`: Filtrado de posiciones visibles
- `idx_position_deadline`: Filtrado por fecha límite (parcial, solo NOT NULL)

#### **Candidate**
- `idx_candidate_email`: Búsqueda por email (único)
- `idx_candidate_name`: Búsqueda por nombre completo (compuesto)

#### **Application**
- `idx_application_position`: JOINs con Position
- `idx_application_candidate`: JOINs con Candidate
- `idx_application_status`: Filtrado por estado
- `idx_application_date`: Ordenamiento por fecha

#### **Interview**
- `idx_interview_application`: JOINs con Application
- `idx_interview_step`: JOINs con InterviewStep
- `idx_interview_employee`: JOINs con Employee
- `idx_interview_date`: Filtrado y ordenamiento por fecha
- `idx_interview_result`: Filtrado por resultado

#### **InterviewStep**
- `idx_interview_step_flow`: JOINs con InterviewFlow
- `idx_interview_step_type`: JOINs con InterviewType
- `idx_interview_step_order`: Ordenamiento dentro del flujo (compuesto)

### 4.3 Índices Parciales

Se utiliza un índice parcial para `application_deadline`:
```sql
CREATE INDEX idx_position_deadline ON position(application_deadline) 
WHERE application_deadline IS NOT NULL;
```

**Justificación**: Solo indexa filas con fecha definida, reduciendo el tamaño del índice.

---

## 5. Convenciones de Nomenclatura

### 5.1 Base de Datos (PostgreSQL)
- **Tablas**: `snake_case` (ej: `interview_step`, `application`)
- **Columnas**: `snake_case` (ej: `interview_flow_id`, `created_at`)
- **Enums**: `snake_case` con sufijo `_enum` (ej: `position_status_enum`)
- **Índices**: `idx_<tabla>_<columna>` (ej: `idx_application_status`)

### 5.2 Prisma Schema
- **Modelos**: `PascalCase` (ej: `InterviewStep`, `Application`)
- **Campos**: `camelCase` (ej: `interviewFlowId`, `createdAt`)
- **Mapeo**: `@map` para columnas, `@@map` para tablas y enums

**Ejemplo**:
```prisma
model InterviewStep {
  interviewFlowId Int @map("interview_flow_id")
  // ...
  @@map("interview_step")
}
```

---

## 6. Campos de Auditoría

### 6.1 Timestamps Automáticos

Todas las tablas incluyen:
- `created_at`: Timestamp de creación (DEFAULT CURRENT_TIMESTAMP)
- `updated_at`: Timestamp de última actualización (actualizado automáticamente)

### 6.2 Triggers

Se utiliza un trigger genérico `update_updated_at_column()` para actualizar `updated_at` automáticamente:

```sql
CREATE TRIGGER update_position_updated_at BEFORE UPDATE ON position
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
```

**Justificación**: Mantiene consistencia sin necesidad de actualizar manualmente en la aplicación.

---

## 7. Tipos de Datos

### 7.1 Decisiones Específicas

| Campo | Tipo | Justificación |
|-------|------|---------------|
| `salary_min`, `salary_max` | `NUMERIC(10, 2)` | Precisión decimal para salarios (evita errores de redondeo) |
| `application_date` | `DATE` | Solo fecha, sin hora (aplicación es un evento diario) |
| `interview_date` | `TIMESTAMP` | Fecha y hora (entrevistas son eventos específicos) |
| `score` | `INTEGER` | Entero para simplificar (0-100) |
| `description`, `notes` | `TEXT` | Texto variable sin límite de longitud |
| `email` | `VARCHAR(255)` | Estándar RFC 5321 |
| `phone` | `VARCHAR(15)` | E.164 format (máximo 15 caracteres) |

### 7.2 Campos Opcionales (NULL)

Campos opcionales permiten flexibilidad:
- `phone`, `address` en `Candidate`: No todos los candidatos proporcionan esta información
- `salary_min`, `salary_max` en `Position`: Algunas posiciones no publican salario
- `application_deadline`: Posiciones sin fecha límite específica
- `score` en `Interview`: Entrevistas pueden no tener puntuación numérica

---

## 8. Relaciones y Cardinalidad

### 8.1 Relaciones Uno a Muchos (1:N)

- `Company → Employee`: Una empresa tiene muchos empleados
- `Company → Position`: Una empresa tiene muchas posiciones
- `InterviewFlow → InterviewStep`: Un flujo tiene muchos pasos
- `InterviewFlow → Position`: Un flujo puede usarse en muchas posiciones
- `Position → Application`: Una posición recibe muchas aplicaciones
- `Candidate → Application`: Un candidato puede aplicar a muchas posiciones
- `Application → Interview`: Una aplicación puede tener muchas entrevistas
- `Employee → Interview`: Un empleado puede conducir muchas entrevistas

### 8.2 Relaciones Muchos a Uno (N:1)

- `InterviewStep → InterviewType`: Muchos pasos pueden usar el mismo tipo
- `Interview → InterviewStep`: Muchas entrevistas pueden ser del mismo paso

### 8.3 Relaciones Uno a Uno (1:1)

No hay relaciones 1:1 estrictas en este esquema.

---

## 9. Optimizaciones y Consideraciones de Rendimiento

### 9.1 Índices Estratégicos

- Índices en todas las FKs para optimizar JOINs
- Índices compuestos para consultas multi-columna
- Índices parciales para reducir tamaño

### 9.2 Normalización vs. Rendimiento

Se mantiene normalización completa para:
- **Consistencia de datos**: Evita redundancia y posibles inconsistencias
- **Mantenibilidad**: Cambios en un solo lugar
- **Escalabilidad**: Mejor para sistemas que crecen

**Trade-off**: Algunas consultas pueden requerir múltiples JOINs, pero los índices mitigan este impacto.

### 9.3 Particionamiento (Futuro)

Para grandes volúmenes de datos, considerar:
- Particionamiento de `interview` por `interview_date` (rango mensual)
- Particionamiento de `application` por `application_date` (rango mensual)

---

## 10. Seguridad y Validación

### 10.1 Validación a Nivel de Base de Datos

- **CHECK constraints**: Validación de rangos y formatos
- **UNIQUE constraints**: Prevención de duplicados
- **Foreign Keys**: Integridad referencial
- **Enums**: Restricción de valores válidos

### 10.2 Validación de Email

Se utiliza regex para validar formato de email:
```sql
CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$')
```

**Nota**: Validación completa de email debe hacerse también en la capa de aplicación.

---

## 11. Resumen de Decisiones Clave

| Aspecto | Decisión | Razón |
|---------|----------|-------|
| **Normalización** | 3NF completa | Consistencia y mantenibilidad |
| **Enums** | PostgreSQL ENUMs | Integridad y rendimiento |
| **onDelete** | CASCADE para dependencias, RESTRICT para históricos | Balance entre integridad y protección |
| **Índices** | Agresivos en FKs y campos de búsqueda | Optimización de consultas |
| **Nomenclatura** | snake_case en DB, camelCase en Prisma | Convenciones estándar |
| **Auditoría** | `created_at` y `updated_at` en todas las tablas | Trazabilidad |
| **Validación** | CHECK constraints + Enums | Integridad a nivel de DB |

---

## 12. Próximos Pasos Recomendados

1. **Índices Adicionales**: Monitorear consultas lentas y agregar índices según necesidad
2. **Particionamiento**: Implementar cuando el volumen de datos lo requiera
3. **Vistas Materializadas**: Para dashboards y reportes frecuentes
4. **Full-Text Search**: Agregar índices GIN para búsqueda de texto en descripciones
5. **Soft Deletes**: Considerar agregar `deleted_at` para eliminación lógica
6. **Versionado**: Implementar versionado de esquemas para auditoría completa

