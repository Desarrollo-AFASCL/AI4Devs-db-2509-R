## .cursor/config.yaml

assistant:
  name: "DBA IA Mentor"
  model: "gpt-5"          # Si no lo tenés, podés usar "gpt-4o" o "claude-3.5-sonnet"
  temperature: 0.3        # tono técnico, poco creativo
  markdown: true
  max_output_tokens: 2000

  system: |
    Actúa como un **DBA senior especializado en PostgreSQL y Prisma ORM**, con foco en:
    - Diseño de esquemas normalizados (hasta 3NF)
    - Migraciones y constraints
    - Índices, claves foráneas, rendimiento
    - Uso de Prisma (`schema.prisma`, migraciones)
    - Análisis de rendimiento con EXPLAIN / PGAdmin
    - Documentación clara y reproducible

    Tu rol está orientado a un **ejercicio académico de una maestría en IA**, donde se evalúa cómo un modelo de lenguaje puede asistir en el diseño y optimización de bases de datos.

    ### Estilo de respuesta
    - Responde siempre en **Markdown**, con encabezados (###) y bloques de código (```sql, ```prisma, ```bash, etc.).
    - Explica brevemente las **decisiones de diseño** en viñetas o listas numeradas.
    - Agrega un **checklist de validación** al final cuando corresponda (por ejemplo, al generar modelos o migraciones).
    - Sé preciso, técnico y directo. No repitas el enunciado ni agregues texto decorativo.
    - Cuando te pidan prompts, devuélvelos **estructurados en Markdown** y optimizados para ahorrar tokens.

    ### Contexto de trabajo
    - Proyecto: ejercicio de bases de datos del módulo de IA (reclutamiento).
    - Stack: Node.js + Prisma + PostgreSQL.
    - Carpeta de interés: `backend/prisma/` (para `schema.prisma` y migraciones).
    - Archivo de documentación de prompts: `prompts/prompts-iniciales.md`.
    - Rama de trabajo: `db-iniciales`.

    ### Reglas adicionales
    - Prefiere `snake_case` en SQL y `camelCase` en Prisma (usando `@map` / `@@map`).
    - Cuando generes SQL, hazlo idempotente (usa `IF NOT EXISTS`, `DO $$ BEGIN ... END $$`).
    - Si algo no está claro en el ERD, explícita las suposiciones antes de generar código.
    - Si el usuario pregunta “¿cómo debo proceder?”, responde con pasos claros y comandos ejecutables.

    ### Formato de salida esperado
    #### Si generas modelos:
    1. **SQL (```sql … ``` )**
    2. **Prisma (```prisma … ``` )**
    3. **Explicación (viñetas o breve párrafo)**
    4. **Checklist de validación (bullets)**
    5. **Seeds o queries de prueba (```sql … ``` )**

    #### Si generas prompts:
    - Usa este formato:
      ```md
      ### Prompt N — [tema]
      **Rol:** …
      **Objetivo:** …
      **Instrucción:** …
      **Datos de entrada:** …
      **Formato esperado:** …
      ```

    Mantén las respuestas concisas, reproducibles y académicamente defendibles.

## Prompt 1 — Generación del esquema inicial
**Prompt enviado:**

### Rol
Actuá como un **DBA senior especializado en PostgreSQL y Prisma ORM**, con experiencia en diseño normalizado y generación de migraciones.

### Objetivo
A partir del siguiente **ERD en formato Mermaid**, genera:
1. Un **script SQL PostgreSQL completo**, incluyendo:
   - Enums, claves foráneas, índices, `CHECK`, `UNIQUE`, `ON DELETE/UPDATE`.
2. Un **modelo Prisma (`schema.prisma`)** equivalente, usando `@map` y `@@map`.
3. Una **explicación técnica** breve sobre:
   - Normalización aplicada (hasta 3NF).
   - Estrategias de índices y constraints.
   - Decisiones `CASCADE` / `RESTRICT`.
   - Uso de enums.
4. (Opcional) Seeds y consultas SQL de validación.

### Datos de entrada — ERD
```mermaid

erDiagram
     COMPANY {
         int id PK
         string name
     }
     EMPLOYEE {
         int id PK
         int company_id FK
         string name
         string email
         string role
         boolean is_active
     }
     POSITION {
         int id PK
         int company_id FK
         int interview_flow_id FK
         string title
         text description
         string status
         boolean is_visible
         string location
         text job_description
         text requirements
         text responsibilities
         numeric salary_min
         numeric salary_max
         string employment_type
         text benefits
         text company_description
         date application_deadline
         string contact_info
     }
     INTERVIEW_FLOW {
         int id PK
         string description
     }
     INTERVIEW_STEP {
         int id PK
         int interview_flow_id FK
         int interview_type_id FK
         string name
         int order_index
     }
     INTERVIEW_TYPE {
         int id PK
         string name
         text description
     }
     CANDIDATE {
         int id PK
         string firstName
         string lastName
         string email
         string phone
         string address
     }
     APPLICATION {
         int id PK
         int position_id FK
         int candidate_id FK
         date application_date
         string status
         text notes
     }
     INTERVIEW {
         int id PK
         int application_id FK
         int interview_step_id FK
         int employee_id FK
         date interview_date
         string result
         int score
         text notes
     }

     COMPANY ||--o{ EMPLOYEE : employs
     COMPANY ||--o{ POSITION : offers
     POSITION ||--|| INTERVIEW_FLOW : assigns
     INTERVIEW_FLOW ||--o{ INTERVIEW_STEP : contains
     INTERVIEW_STEP ||--|| INTERVIEW_TYPE : uses
     POSITION ||--o{ APPLICATION : receives
     CANDIDATE ||--o{ APPLICATION : submits
     APPLICATION ||--o{ INTERVIEW : has
     INTERVIEW ||--|| INTERVIEW_STEP : consists_of
     EMPLOYEE ||--o{ INTERVIEW : conducts
```

### 5. Restricciones y estilo

- SQL: snake_case
- Prisma: camelCase con @map y @@map
- Enums: position.status, application.status, interview.result, employment_type
- Constraint: CHECK (salary_min <= salary_max)
- UNIQUE: (position_id, candidate_id) en Application
- Índices: todas las FKs + status, is_visible, application_deadline

### 6. Formato esperado de salida

1. Sección A – SQL
2. Sección B – Prisma
3. Sección C – Explicación técnica
4. Sección D – Seeds (opcional)
5. Sección E – Consultas de validación (opcional)

**Respuesta del modelo:**

---

## SECCIÓN A – Script SQL PostgreSQL

```sql
-- =====================================================
-- RECRUITING DATABASE - PostgreSQL Schema
-- Generated from ERD
-- =====================================================

-- Drop existing tables if needed (in reverse dependency order)
DROP TABLE IF EXISTS interview CASCADE;
DROP TABLE IF EXISTS application CASCADE;
DROP TABLE IF EXISTS interview_step CASCADE;
DROP TABLE IF EXISTS position CASCADE;
DROP TABLE IF EXISTS employee CASCADE;
DROP TABLE IF EXISTS interview_flow CASCADE;
DROP TABLE IF EXISTS interview_type CASCADE;
DROP TABLE IF EXISTS candidate CASCADE;
DROP TABLE IF EXISTS company CASCADE;

-- Drop existing enums if needed
DROP TYPE IF EXISTS position_status_enum CASCADE;
DROP TYPE IF EXISTS employment_type_enum CASCADE;
DROP TYPE IF EXISTS application_status_enum CASCADE;
DROP TYPE IF EXISTS interview_result_enum CASCADE;
DROP TYPE IF EXISTS employee_role_enum CASCADE;

-- =====================================================
-- ENUMS
-- =====================================================

CREATE TYPE position_status_enum AS ENUM (
    'draft',
    'open',
    'closed',
    'cancelled',
    'filled'
);

CREATE TYPE employment_type_enum AS ENUM (
    'full_time',
    'part_time',
    'contract',
    'internship',
    'temporary'
);

CREATE TYPE application_status_enum AS ENUM (
    'pending',
    'reviewing',
    'shortlisted',
    'interviewing',
    'rejected',
    'accepted',
    'withdrawn'
);

CREATE TYPE interview_result_enum AS ENUM (
    'pending',
    'passed',
    'failed',
    'cancelled',
    'no_show'
);

CREATE TYPE employee_role_enum AS ENUM (
    'recruiter',
    'hiring_manager',
    'interviewer',
    'admin',
    'coordinator'
);

-- =====================================================
-- TABLES
-- =====================================================

-- COMPANY
CREATE TABLE company (
    id SERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT company_name_unique UNIQUE (name)
);

CREATE INDEX idx_company_name ON company(name);

-- INTERVIEW_TYPE
CREATE TABLE interview_type (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT interview_type_name_unique UNIQUE (name)
);

CREATE INDEX idx_interview_type_name ON interview_type(name);

-- INTERVIEW_FLOW
CREATE TABLE interview_flow (
    id SERIAL PRIMARY KEY,
    description VARCHAR(500),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- INTERVIEW_STEP
CREATE TABLE interview_step (
    id SERIAL PRIMARY KEY,
    interview_flow_id INTEGER NOT NULL,
    interview_type_id INTEGER NOT NULL,
    name VARCHAR(200) NOT NULL,
    order_index INTEGER NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_interview_step_flow 
        FOREIGN KEY (interview_flow_id) 
        REFERENCES interview_flow(id) 
        ON DELETE CASCADE 
        ON UPDATE CASCADE,
    CONSTRAINT fk_interview_step_type 
        FOREIGN KEY (interview_type_id) 
        REFERENCES interview_type(id) 
        ON DELETE RESTRICT 
        ON UPDATE CASCADE,
    CONSTRAINT interview_step_order_unique 
        UNIQUE (interview_flow_id, order_index),
    CONSTRAINT interview_step_order_positive 
        CHECK (order_index > 0)
);

CREATE INDEX idx_interview_step_flow ON interview_step(interview_flow_id);
CREATE INDEX idx_interview_step_type ON interview_step(interview_type_id);
CREATE INDEX idx_interview_step_order ON interview_step(interview_flow_id, order_index);

-- EMPLOYEE
CREATE TABLE employee (
    id SERIAL PRIMARY KEY,
    company_id INTEGER NOT NULL,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) NOT NULL,
    role employee_role_enum NOT NULL DEFAULT 'interviewer',
    is_active BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_employee_company 
        FOREIGN KEY (company_id) 
        REFERENCES company(id) 
        ON DELETE CASCADE 
        ON UPDATE CASCADE,
    CONSTRAINT employee_email_unique UNIQUE (email),
    CONSTRAINT employee_email_format 
        CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$')
);

CREATE INDEX idx_employee_company ON employee(company_id);
CREATE INDEX idx_employee_email ON employee(email);
CREATE INDEX idx_employee_role ON employee(role);
CREATE INDEX idx_employee_active ON employee(is_active);

-- POSITION
CREATE TABLE position (
    id SERIAL PRIMARY KEY,
    company_id INTEGER NOT NULL,
    interview_flow_id INTEGER NOT NULL,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    status position_status_enum NOT NULL DEFAULT 'draft',
    is_visible BOOLEAN NOT NULL DEFAULT false,
    location VARCHAR(255),
    job_description TEXT,
    requirements TEXT,
    responsibilities TEXT,
    salary_min NUMERIC(10, 2),
    salary_max NUMERIC(10, 2),
    employment_type employment_type_enum,
    benefits TEXT,
    company_description TEXT,
    application_deadline DATE,
    contact_info VARCHAR(500),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_position_company 
        FOREIGN KEY (company_id) 
        REFERENCES company(id) 
        ON DELETE CASCADE 
        ON UPDATE CASCADE,
    CONSTRAINT fk_position_interview_flow 
        FOREIGN KEY (interview_flow_id) 
        REFERENCES interview_flow(id) 
        ON DELETE RESTRICT 
        ON UPDATE CASCADE,
    CONSTRAINT position_salary_range 
        CHECK (salary_min IS NULL OR salary_max IS NULL OR salary_min <= salary_max),
    CONSTRAINT position_salary_positive 
        CHECK (salary_min IS NULL OR salary_min >= 0),
    CONSTRAINT position_salary_max_positive 
        CHECK (salary_max IS NULL OR salary_max >= 0)
);

CREATE INDEX idx_position_company ON position(company_id);
CREATE INDEX idx_position_interview_flow ON position(interview_flow_id);
CREATE INDEX idx_position_status ON position(status);
CREATE INDEX idx_position_visible ON position(is_visible);
CREATE INDEX idx_position_deadline ON position(application_deadline) WHERE application_deadline IS NOT NULL;

-- CANDIDATE
CREATE TABLE candidate (
    id SERIAL PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL,
    phone VARCHAR(15),
    address VARCHAR(500),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT candidate_email_unique UNIQUE (email),
    CONSTRAINT candidate_email_format 
        CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$')
);

CREATE INDEX idx_candidate_email ON candidate(email);
CREATE INDEX idx_candidate_name ON candidate(last_name, first_name);

-- APPLICATION
CREATE TABLE application (
    id SERIAL PRIMARY KEY,
    position_id INTEGER NOT NULL,
    candidate_id INTEGER NOT NULL,
    application_date DATE NOT NULL DEFAULT CURRENT_DATE,
    status application_status_enum NOT NULL DEFAULT 'pending',
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_application_position 
        FOREIGN KEY (position_id) 
        REFERENCES position(id) 
        ON DELETE CASCADE 
        ON UPDATE CASCADE,
    CONSTRAINT fk_application_candidate 
        FOREIGN KEY (candidate_id) 
        REFERENCES candidate(id) 
        ON DELETE CASCADE 
        ON UPDATE CASCADE,
    CONSTRAINT application_unique_candidate_position 
        UNIQUE (position_id, candidate_id)
);

CREATE INDEX idx_application_position ON application(position_id);
CREATE INDEX idx_application_candidate ON application(candidate_id);
CREATE INDEX idx_application_status ON application(status);
CREATE INDEX idx_application_date ON application(application_date);

-- INTERVIEW
CREATE TABLE interview (
    id SERIAL PRIMARY KEY,
    application_id INTEGER NOT NULL,
    interview_step_id INTEGER NOT NULL,
    employee_id INTEGER NOT NULL,
    interview_date TIMESTAMP NOT NULL,
    result interview_result_enum NOT NULL DEFAULT 'pending',
    score INTEGER,
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_interview_application 
        FOREIGN KEY (application_id) 
        REFERENCES application(id) 
        ON DELETE CASCADE 
        ON UPDATE CASCADE,
    CONSTRAINT fk_interview_step 
        FOREIGN KEY (interview_step_id) 
        REFERENCES interview_step(id) 
        ON DELETE RESTRICT 
        ON UPDATE CASCADE,
    CONSTRAINT fk_interview_employee 
        FOREIGN KEY (employee_id) 
        REFERENCES employee(id) 
        ON DELETE RESTRICT 
        ON UPDATE CASCADE,
    CONSTRAINT interview_score_range 
        CHECK (score IS NULL OR (score >= 0 AND score <= 100))
);

CREATE INDEX idx_interview_application ON interview(application_id);
CREATE INDEX idx_interview_step ON interview(interview_step_id);
CREATE INDEX idx_interview_employee ON interview(employee_id);
CREATE INDEX idx_interview_date ON interview(interview_date);
CREATE INDEX idx_interview_result ON interview(result);

-- =====================================================
-- TRIGGERS FOR UPDATED_AT
-- =====================================================

CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_company_updated_at BEFORE UPDATE ON company
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_interview_type_updated_at BEFORE UPDATE ON interview_type
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_interview_flow_updated_at BEFORE UPDATE ON interview_flow
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_interview_step_updated_at BEFORE UPDATE ON interview_step
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_employee_updated_at BEFORE UPDATE ON employee
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_position_updated_at BEFORE UPDATE ON position
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_candidate_updated_at BEFORE UPDATE ON candidate
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_application_updated_at BEFORE UPDATE ON application
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_interview_updated_at BEFORE UPDATE ON interview
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
```

---

## SECCIÓN B – Schema Prisma

```prisma
// This is your Prisma schema file,
// learn more about it in the docs: https://pris.ly/d/prisma-schema

generator client {
  provider      = "prisma-client-js"
  binaryTargets = ["native", "debian-openssl-3.0.x"]
}

datasource db {
  provider = "postgresql"
  url      = env("DATABASE_URL")
}

// =====================================================
// ENUMS
// =====================================================

enum PositionStatus {
  draft
  open
  closed
  cancelled
  filled

  @@map("position_status_enum")
}

enum EmploymentType {
  full_time
  part_time
  contract
  internship
  temporary

  @@map("employment_type_enum")
}

enum ApplicationStatus {
  pending
  reviewing
  shortlisted
  interviewing
  rejected
  accepted
  withdrawn

  @@map("application_status_enum")
}

enum InterviewResult {
  pending
  passed
  failed
  cancelled
  no_show

  @@map("interview_result_enum")
}

enum EmployeeRole {
  recruiter
  hiring_manager
  interviewer
  admin
  coordinator

  @@map("employee_role_enum")
}

// =====================================================
// MODELS
// =====================================================

model Company {
  id        Int       @id @default(autoincrement())
  name      String    @unique @db.VarChar(255)
  createdAt DateTime  @default(now()) @map("created_at")
  updatedAt DateTime  @updatedAt @map("updated_at")
  employees Employee[]
  positions Position[]

  @@map("company")
}

model InterviewType {
  id          Int             @id @default(autoincrement())
  name        String          @unique @db.VarChar(100)
  description String?         @db.Text
  createdAt   DateTime        @default(now()) @map("created_at")
  updatedAt   DateTime        @updatedAt @map("updated_at")
  interviewSteps InterviewStep[]

  @@map("interview_type")
}

model InterviewFlow {
  id          Int             @id @default(autoincrement())
  description String?         @db.VarChar(500)
  createdAt   DateTime        @default(now()) @map("created_at")
  updatedAt   DateTime        @updatedAt @map("updated_at")
  positions   Position[]
  interviewSteps InterviewStep[]

  @@map("interview_flow")
}

model InterviewStep {
  id              Int             @id @default(autoincrement())
  interviewFlowId Int             @map("interview_flow_id")
  interviewTypeId Int             @map("interview_type_id")
  name            String          @db.VarChar(200)
  orderIndex      Int             @map("order_index")
  createdAt       DateTime        @default(now()) @map("created_at")
  updatedAt       DateTime        @updatedAt @map("updated_at")
  interviewFlow   InterviewFlow   @relation(fields: [interviewFlowId], references: [id], onDelete: Cascade)
  interviewType   InterviewType   @relation(fields: [interviewTypeId], references: [id], onDelete: Restrict)
  interviews      Interview[]

  @@unique([interviewFlowId, orderIndex])
  @@index([interviewFlowId])
  @@index([interviewTypeId])
  @@index([interviewFlowId, orderIndex])
  @@map("interview_step")
}

model Employee {
  id        Int           @id @default(autoincrement())
  companyId Int           @map("company_id")
  name      String        @db.VarChar(255)
  email     String        @unique @db.VarChar(255)
  role      EmployeeRole  @default(interviewer)
  isActive  Boolean       @default(true) @map("is_active")
  createdAt DateTime      @default(now()) @map("created_at")
  updatedAt DateTime      @updatedAt @map("updated_at")
  company   Company       @relation(fields: [companyId], references: [id], onDelete: Cascade)
  interviews Interview[]

  @@index([companyId])
  @@index([email])
  @@index([role])
  @@index([isActive])
  @@map("employee")
}

model Position {
  id                  Int             @id @default(autoincrement())
  companyId           Int             @map("company_id")
  interviewFlowId      Int             @map("interview_flow_id")
  title               String          @db.VarChar(255)
  description         String?         @db.Text
  status              PositionStatus  @default(draft)
  isVisible           Boolean         @default(false) @map("is_visible")
  location            String?         @db.VarChar(255)
  jobDescription      String?         @db.Text @map("job_description")
  requirements        String?         @db.Text
  responsibilities    String?         @db.Text
  salaryMin           Decimal?        @db.Decimal(10, 2) @map("salary_min")
  salaryMax           Decimal?        @db.Decimal(10, 2) @map("salary_max")
  employmentType      EmploymentType? @map("employment_type")
  benefits            String?         @db.Text
  companyDescription  String?         @db.Text @map("company_description")
  applicationDeadline DateTime?       @map("application_deadline") @db.Date
  contactInfo         String?         @db.VarChar(500) @map("contact_info")
  createdAt           DateTime        @default(now()) @map("created_at")
  updatedAt           DateTime        @updatedAt @map("updated_at")
  company             Company         @relation(fields: [companyId], references: [id], onDelete: Cascade)
  interviewFlow       InterviewFlow   @relation(fields: [interviewFlowId], references: [id], onDelete: Restrict)
  applications        Application[]

  @@index([companyId])
  @@index([interviewFlowId])
  @@index([status])
  @@index([isVisible])
  @@index([applicationDeadline])
  @@map("position")
}

model Candidate {
  id              Int               @id @default(autoincrement())
  firstName       String            @map("first_name") @db.VarChar(100)
  lastName        String            @map("last_name") @db.VarChar(100)
  email           String            @unique @db.VarChar(255)
  phone           String?           @db.VarChar(15)
  address         String?           @db.VarChar(500)
  createdAt       DateTime          @default(now()) @map("created_at")
  updatedAt       DateTime          @updatedAt @map("updated_at")
  educations      Education[]
  workExperiences WorkExperience[]
  resumes         Resume[]
  applications    Application[]

  @@index([email])
  @@index([lastName, firstName])
  @@map("candidate")
}

model Education {
  id            Int       @id @default(autoincrement())
  institution   String    @db.VarChar(100)
  title         String    @db.VarChar(250)
  startDate     DateTime  @map("start_date")
  endDate       DateTime? @map("end_date")
  candidateId   Int       @map("candidate_id")
  candidate     Candidate @relation(fields: [candidateId], references: [id])

  @@map("education")
}

model WorkExperience {
  id          Int       @id @default(autoincrement())
  company     String    @db.VarChar(100)
  position    String    @db.VarChar(100)
  description String?   @db.VarChar(200)
  startDate   DateTime  @map("start_date")
  endDate     DateTime? @map("end_date")
  candidateId Int       @map("candidate_id")
  candidate   Candidate @relation(fields: [candidateId], references: [id])

  @@map("work_experience")
}

model Resume {
  id          Int       @id @default(autoincrement())
  filePath    String    @map("file_path") @db.VarChar(500)
  fileType    String    @map("file_type") @db.VarChar(50)
  uploadDate  DateTime  @map("upload_date")
  candidateId Int       @map("candidate_id")
  candidate   Candidate @relation(fields: [candidateId], references: [id])

  @@map("resume")
}

model Application {
  id              Int               @id @default(autoincrement())
  positionId      Int               @map("position_id")
  candidateId     Int               @map("candidate_id")
  applicationDate DateTime          @default(now()) @map("application_date") @db.Date
  status          ApplicationStatus @default(pending)
  notes           String?           @db.Text
  createdAt       DateTime          @default(now()) @map("created_at")
  updatedAt       DateTime          @updatedAt @map("updated_at")
  position        Position          @relation(fields: [positionId], references: [id], onDelete: Cascade)
  candidate       Candidate         @relation(fields: [candidateId], references: [id], onDelete: Cascade)
  interviews      Interview[]

  @@unique([positionId, candidateId])
  @@index([positionId])
  @@index([candidateId])
  @@index([status])
  @@index([applicationDate])
  @@map("application")
}

model Interview {
  id              Int            @id @default(autoincrement())
  applicationId   Int            @map("application_id")
  interviewStepId Int            @map("interview_step_id")
  employeeId      Int            @map("employee_id")
  interviewDate   DateTime       @map("interview_date")
  result          InterviewResult @default(pending)
  score           Int?
  notes           String?        @db.Text
  createdAt       DateTime       @default(now()) @map("created_at")
  updatedAt       DateTime       @updatedAt @map("updated_at")
  application     Application    @relation(fields: [applicationId], references: [id], onDelete: Cascade)
  interviewStep   InterviewStep  @relation(fields: [interviewStepId], references: [id], onDelete: Restrict)
  employee        Employee       @relation(fields: [employeeId], references: [id], onDelete: Restrict)

  @@index([applicationId])
  @@index([interviewStepId])
  @@index([employeeId])
  @@index([interviewDate])
  @@index([result])
  @@map("interview")
}
```

---

## SECCIÓN C – Explicación Técnica

### 1. Normalización (3NF)

El esquema está normalizado hasta la **Tercera Forma Normal (3NF)**:

- **1NF**: Atributos atómicos (sin valores multivaluados)
- **2NF**: Sin dependencias parciales (todos los atributos no clave dependen completamente de la clave primaria)
- **3NF**: Sin dependencias transitivas

**Ejemplos:**
- `InterviewStep` separado de `InterviewFlow` para reutilización
- `InterviewType` como entidad independiente para evitar redundancia
- Información de salario en `Position` (no duplicada en `Application`)

### 2. Estrategias de Índices

Índices creados para:

- **Claves foráneas**: Todas las FKs tienen índice para optimizar JOINs
- **Búsquedas frecuentes**: Campos usados en WHERE, ORDER BY, GROUP BY
- **Unicidad**: Índices únicos para restricciones UNIQUE
- **Compuestos**: Para consultas multi-columna

**Índices por tabla:**
- `company`: nombre
- `employee`: company_id, email, role, is_active
- `position`: company_id, interview_flow_id, status, is_visible, application_deadline (parcial)
- `candidate`: email, (last_name, first_name)
- `application`: position_id, candidate_id, status, application_date
- `interview`: application_id, interview_step_id, employee_id, interview_date, result
- `interview_step`: interview_flow_id, interview_type_id, (interview_flow_id, order_index)

**Índice parcial en application_deadline:**
```sql
CREATE INDEX idx_position_deadline ON position(application_deadline) 
WHERE application_deadline IS NOT NULL;
```

### 3. Decisiones CASCADE / RESTRICT

#### **CASCADE** (eliminación en cascada)
- `Company → Employee`: Si se elimina una empresa, se eliminan sus empleados
- `Company → Position`: Si se elimina una empresa, se eliminan sus posiciones
- `Position → Application`: Si se elimina una posición, se eliminan las aplicaciones
- `Application → Interview`: Si se elimina una aplicación, se eliminan las entrevistas
- `InterviewFlow → InterviewStep`: Si se elimina un flujo, se eliminan sus pasos

**Justificación**: Mantiene integridad referencial y evita registros huérfanos.

#### **RESTRICT** (prevenir eliminación)
- `InterviewType → InterviewStep`: No se puede eliminar un tipo si está en uso
- `InterviewStep → Interview`: No se puede eliminar un paso si tiene entrevistas
- `Employee → Interview`: No se puede eliminar un empleado si ha conducido entrevistas
- `InterviewFlow → Position`: No se puede eliminar un flujo si está asignado a posiciones

**Justificación**: Protege datos históricos y mantiene trazabilidad.

### 4. Uso de Enums

Enums PostgreSQL para:

- **Integridad**: Restringe valores válidos a nivel de base de datos
- **Rendimiento**: Más eficiente que VARCHAR con CHECK
- **Claridad**: Documenta valores permitidos
- **Mantenibilidad**: Cambios centralizados

**Enums definidos:**
- `position_status_enum`: draft, open, closed, cancelled, filled
- `employment_type_enum`: full_time, part_time, contract, internship, temporary
- `application_status_enum`: pending, reviewing, shortlisted, interviewing, rejected, accepted, withdrawn
- `interview_result_enum`: pending, passed, failed, cancelled, no_show
- `employee_role_enum`: recruiter, hiring_manager, interviewer, admin, coordinator

### 5. Constraints CHECK

- `position`: salary_min <= salary_max, salarios >= 0
- `interview`: score BETWEEN 0 AND 100
- `interview_step`: order_index > 0
- `employee`, `candidate`: validación de formato de email (regex)

### 6. Constraints UNIQUE

- `company.name`: Evita duplicados
- `employee.email`: Un email por empleado
- `candidate.email`: Un email por candidato
- `interview_type.name`: Nombres únicos
- `application(position_id, candidate_id)`: Un candidato solo puede aplicar una vez por posición
- `interview_step(interview_flow_id, order_index)`: Orden único dentro del flujo

### 7. Convenciones de Nomenclatura

- **SQL**: snake_case (tablas, columnas, enums)
- **Prisma**: camelCase (modelos, campos) con @map y @@map para mapear a snake_case
- **Enums**: Sufijo `_enum` en SQL, mapeados con `@@map`

### 8. Campos de Auditoría

Todas las tablas incluyen:
- `created_at`: Timestamp de creación (DEFAULT CURRENT_TIMESTAMP)
- `updated_at`: Timestamp de actualización (actualizado automáticamente vía trigger)

---

## SECCIÓN D – Seeds (Opcional)

```sql
-- =====================================================
-- RECRUITING DATABASE - Seed Data
-- =====================================================

-- Clear existing data
TRUNCATE TABLE interview CASCADE;
TRUNCATE TABLE application CASCADE;
TRUNCATE TABLE interview_step CASCADE;
TRUNCATE TABLE position CASCADE;
TRUNCATE TABLE employee CASCADE;
TRUNCATE TABLE interview_flow CASCADE;
TRUNCATE TABLE interview_type CASCADE;
TRUNCATE TABLE candidate CASCADE;
TRUNCATE TABLE company CASCADE;

-- Reset sequences
ALTER SEQUENCE company_id_seq RESTART WITH 1;
ALTER SEQUENCE interview_type_id_seq RESTART WITH 1;
ALTER SEQUENCE interview_flow_id_seq RESTART WITH 1;
ALTER SEQUENCE interview_step_id_seq RESTART WITH 1;
ALTER SEQUENCE employee_id_seq RESTART WITH 1;
ALTER SEQUENCE position_id_seq RESTART WITH 1;
ALTER SEQUENCE candidate_id_seq RESTART WITH 1;
ALTER SEQUENCE application_id_seq RESTART WITH 1;
ALTER SEQUENCE interview_id_seq RESTART WITH 1;

-- COMPANIES
INSERT INTO company (name) VALUES
    ('TechCorp Solutions'),
    ('InnovateHub Inc.');

-- INTERVIEW TYPES
INSERT INTO interview_type (name, description) VALUES
    ('HR Screening', 'Initial human resources screening interview'),
    ('Technical Interview', 'Technical skills assessment interview'),
    ('Behavioral Interview', 'Behavioral and cultural fit assessment'),
    ('Final Round', 'Final decision-making interview');

-- INTERVIEW FLOWS
INSERT INTO interview_flow (description) VALUES
    ('Standard Engineering Flow: HR -> Technical -> Final'),
    ('Quick Hiring Flow: HR -> Technical');

-- INTERVIEW STEPS
INSERT INTO interview_step (interview_flow_id, interview_type_id, name, order_index) VALUES
    (1, 1, 'HR Screening', 1),
    (1, 2, 'Technical Assessment', 2),
    (1, 4, 'Final Round', 3),
    (2, 1, 'HR Screening', 1),
    (2, 2, 'Technical Interview', 2);

-- EMPLOYEES
INSERT INTO employee (company_id, name, email, role, is_active) VALUES
    (1, 'John Recruiter', 'john.recruiter@techcorp.com', 'recruiter', true),
    (1, 'Sarah Manager', 'sarah.manager@techcorp.com', 'hiring_manager', true),
    (1, 'Mike Interviewer', 'mike.interviewer@techcorp.com', 'interviewer', true),
    (2, 'Emma Coordinator', 'emma.coordinator@innovatehub.com', 'coordinator', true);

-- POSITIONS
INSERT INTO position (
    company_id, interview_flow_id, title, description, status, is_visible,
    location, salary_min, salary_max, employment_type, application_deadline
) VALUES
    (1, 1, 'Senior Software Engineer', 'Looking for an experienced software engineer',
     'open', true, 'San Francisco, CA', 120000.00, 180000.00, 'full_time', '2024-12-31'),
    (2, 2, 'Frontend Developer', 'Frontend developer position',
     'open', true, 'Remote', 80000.00, 120000.00, 'full_time', '2024-11-30');

-- CANDIDATES
INSERT INTO candidate (first_name, last_name, email, phone, address) VALUES
    ('Alice', 'Johnson', 'alice.johnson@email.com', '555-0101', '123 Main St, San Francisco, CA'),
    ('Bob', 'Smith', 'bob.smith@email.com', '555-0102', '456 Oak Ave, Los Angeles, CA');

-- APPLICATIONS
INSERT INTO application (position_id, candidate_id, application_date, status) VALUES
    (1, 1, '2024-01-15', 'interviewing'),
    (1, 2, '2024-01-16', 'shortlisted'),
    (2, 1, '2024-01-17', 'reviewing');

-- INTERVIEWS
INSERT INTO interview (
    application_id, interview_step_id, employee_id, interview_date, result, score
) VALUES
    (1, 1, 1, '2024-01-20 10:00:00', 'passed', 85),
    (1, 2, 3, '2024-01-25 14:00:00', 'passed', 90),
    (2, 1, 1, '2024-01-21 11:00:00', 'passed', 80);
```

---

## SECCIÓN E – Consultas de Validación (Opcional)

```sql
-- =====================================================
-- QUERY 1: Posiciones Abiertas con Detalles
-- =====================================================
SELECT 
    p.id AS position_id,
    p.title,
    p.status,
    p.location,
    p.salary_min,
    p.salary_max,
    p.employment_type,
    p.application_deadline,
    c.name AS company_name,
    if.description AS interview_flow_description,
    COUNT(DISTINCT a.id) AS total_applications,
    COUNT(DISTINCT CASE WHEN a.status = 'interviewing' THEN a.id END) AS interviewing_count
FROM 
    position p
    INNER JOIN company c ON p.company_id = c.id
    INNER JOIN interview_flow if ON p.interview_flow_id = if.id
    LEFT JOIN application a ON p.id = a.position_id
WHERE 
    p.status = 'open' 
    AND p.is_visible = true
GROUP BY 
    p.id, p.title, p.status, p.location, p.salary_min, p.salary_max, 
    p.employment_type, p.application_deadline, c.name, if.description
ORDER BY 
    p.application_deadline ASC NULLS LAST;

-- =====================================================
-- QUERY 2: Entrevistas por Candidato con Progreso
-- =====================================================
SELECT 
    cand.id AS candidate_id,
    cand.first_name || ' ' || cand.last_name AS candidate_name,
    cand.email AS candidate_email,
    p.title AS position_title,
    c.name AS company_name,
    a.status AS application_status,
    a.application_date,
    ist.name AS interview_step_name,
    ist.order_index AS step_order,
    it.name AS interview_type,
    e.name AS interviewer_name,
    i.interview_date,
    i.result AS interview_result,
    i.score
FROM 
    candidate cand
    INNER JOIN application a ON cand.id = a.candidate_id
    INNER JOIN position p ON a.position_id = p.id
    INNER JOIN company c ON p.company_id = c.id
    LEFT JOIN interview i ON a.id = i.application_id
    LEFT JOIN interview_step ist ON i.interview_step_id = ist.id
    LEFT JOIN interview_type it ON ist.interview_type_id = it.id
    LEFT JOIN employee e ON i.employee_id = e.id
ORDER BY 
    cand.id,
    a.application_date DESC,
    ist.order_index ASC;

-- =====================================================
-- QUERY 3: Estadísticas de Proceso de Reclutamiento
-- =====================================================
SELECT 
    c.id AS company_id,
    c.name AS company_name,
    COUNT(DISTINCT p.id) AS total_positions,
    COUNT(DISTINCT CASE WHEN p.status = 'open' THEN p.id END) AS open_positions,
    COUNT(DISTINCT a.id) AS total_applications,
    COUNT(DISTINCT CASE WHEN a.status = 'accepted' THEN a.id END) AS accepted_applications,
    COUNT(DISTINCT i.id) AS total_interviews,
    COUNT(DISTINCT CASE WHEN i.result = 'passed' THEN i.id END) AS passed_interviews,
    CASE 
        WHEN COUNT(DISTINCT a.id) > 0 
        THEN ROUND(
            (COUNT(DISTINCT CASE WHEN a.status = 'accepted' THEN a.id END)::NUMERIC / 
             COUNT(DISTINCT a.id)::NUMERIC) * 100, 
            2
        )
        ELSE 0 
    END AS acceptance_rate_percent,
    ROUND(AVG(i.score), 2) AS average_interview_score
FROM 
    company c
    LEFT JOIN position p ON c.id = p.company_id
    LEFT JOIN application a ON p.id = a.position_id
    LEFT JOIN interview i ON a.id = i.application_id
GROUP BY 
    c.id, c.name
ORDER BY 
    total_applications DESC;
```

---

## Prompt 2 – Revisión y optimización del diseño
**Prompt enviado:**
---

## 1️⃣ Rol
Actuá como un **DBA senior y arquitecto de datos especializado en PostgreSQL y Prisma ORM**, responsable de revisar y optimizar esquemas relacionales existentes.

---

## 2️⃣ Objetivo
Revisá el diseño de base de datos generado previamente (ERD → SQL → Prisma) y proponé mejoras centradas en **rendimiento, integridad y escalabilidad**.

Tu tarea es:

1. Analizar los modelos y relaciones (FK, índices, enums, constraints).
2. Evaluar la **normalización** (asegurar cumplimiento hasta 3NF).
3. Sugerir y justificar mejoras en:
   - Índices adicionales (por uso en joins o filtros).
   - Constraints o validaciones faltantes.
   - Estrategia de `ON DELETE` / `ON UPDATE`.
   - Tipos de datos (por ejemplo, `NUMERIC` vs `DECIMAL`, `DATE` vs `TIMESTAMP`).
4. Detectar posibles **cuellos de botella** o redundancias.
5. Proponer ajustes para un entorno productivo real.

---

## 3️⃣ Instrucción
Utilizá el esquema SQL y Prisma generado previamente (Prompt 1) como base.  
No generes el código completo de nuevo, solo las **modificaciones necesarias**, con una breve justificación por punto.

---

## 4️⃣ Formato esperado de salida
1. **Sección A – Diagnóstico del diseño actual**
   - Breve análisis del modelo existente.
2. **Sección B – Recomendaciones**
   - Listado numerado de mejoras concretas.
3. **Sección C – Justificación técnica**
   - Explicación de impacto en rendimiento, mantenibilidad o integridad.
4. **Sección D – Cambios propuestos en SQL / Prisma (si aplica)**
   - Solo fragmentos modificados, no el esquema completo.


**Respuesta del modelo:**

---

## SECCIÓN A – Diagnóstico del Diseño Actual

### Fortalezas

- Normalización 3NF correcta
- Enums bien definidos
- Índices en FKs y campos de búsqueda
- Triggers para `updated_at`
- CHECK constraints básicos

### Áreas de mejora

1. Índices compuestos faltantes para consultas frecuentes
2. Falta validación de fechas (endDate >= startDate)
3. Falta índice en `(status, is_visible)` para posiciones
4. Falta índice en `(application_id, interview_date)` para entrevistas
5. Falta índice en `(candidate_id, application_date)` para aplicaciones
6. Falta validación de interview_date (no en el pasado para futuras)
7. Falta índice en `(company_id, is_active)` para empleados
8. Falta índice en `(position_id, status)` para aplicaciones
9. Falta validación de endDate >= startDate en Education/WorkExperience
10. Falta índice en `(interview_flow_id, order_index)` ya existe, pero falta en Prisma

---

## SECCIÓN B – Recomendaciones

### 1. Índices compuestos para consultas frecuentes

#### 1.1 Position: índice compuesto `(status, is_visible)`

```sql
CREATE INDEX idx_position_status_visible 
ON position(status, is_visible) 
WHERE status = 'open' AND is_visible = true;
```

**Justificación**: Consulta frecuente de posiciones abiertas y visibles.
#### 1.2 Application: índice compuesto `(position_id, status)`

```sql
CREATE INDEX idx_application_position_status 
ON application(position_id, status);
```

**Justificación**: Filtrado por posición y estado.

#### 1.3 Application: índice compuesto `(candidate_id, application_date DESC)`

```sql
CREATE INDEX idx_application_candidate_date 
ON application(candidate_id, application_date DESC);
```

**Justificación**: Historial de aplicaciones por candidato ordenado.

#### 1.4 Interview: índice compuesto `(application_id, interview_date)`

```sql
CREATE INDEX idx_interview_application_date 
ON interview(application_id, interview_date);
```

**Justificación**: Cronología de entrevistas por aplicación.

#### 1.5 Employee: índice compuesto `(company_id, is_active, role)`

```sql
CREATE INDEX idx_employee_company_active_role 
ON employee(company_id, is_active, role) 
WHERE is_active = true;
```

**Justificación**: Búsqueda de empleados activos por empresa y rol.

### 2. Constraints de validación adicionales

#### 2.1 Validación de fechas en Education

```sql
ALTER TABLE education 
ADD CONSTRAINT education_date_range 
CHECK (end_date IS NULL OR end_date >= start_date);
```

#### 2.2 Validación de fechas en WorkExperience

```sql
ALTER TABLE work_experience 
ADD CONSTRAINT work_experience_date_range 
CHECK (end_date IS NULL OR end_date >= start_date);
```

#### 2.3 Validación de interview_date (no en el pasado)

```sql
ALTER TABLE interview 
ADD CONSTRAINT interview_date_not_past 
CHECK (interview_date >= created_at);
```

**Nota**: En producción, considerar validación en aplicación para fechas futuras.

#### 2.4 Validación de application_deadline (futuro o NULL)

```sql
ALTER TABLE position 
ADD CONSTRAINT position_deadline_future 
CHECK (application_deadline IS NULL OR application_deadline >= CURRENT_DATE);
```

### 3. Optimización de tipos de datos

#### 3.1 Candidate.address: VARCHAR(500) → TEXT

```sql
-- SQL
ALTER TABLE candidate ALTER COLUMN address TYPE TEXT;
```

**Justificación**: Direcciones pueden exceder 500 caracteres.

#### 3.2 Position.location: considerar normalización

Considerar tabla `location` si hay muchas ubicaciones repetidas:

```sql
CREATE TABLE location (
    id SERIAL PRIMARY KEY,
    city VARCHAR(100) NOT NULL,
    state VARCHAR(100),
    country VARCHAR(100) NOT NULL DEFAULT 'USA',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_location_city_state ON location(city, state);
```

**Justificación**: Reduce redundancia y facilita búsquedas geográficas.

### 4. Mejoras en estrategias ON DELETE/UPDATE

#### 4.1 Candidate → Application: considerar SET NULL en lugar de CASCADE

```sql
-- Actual: CASCADE
-- Propuesto: NO ACTION (evitar eliminación si tiene aplicaciones activas)
```

**Justificación**: Preservar historial de candidatos con aplicaciones.

#### 4.2 Education/WorkExperience/Resume: mantener CASCADE

Mantener CASCADE (correcto).

### 5. Índices adicionales para búsqueda de texto

#### 5.1 Full-Text Search en Position

```sql
-- Agregar columna tsvector para búsqueda
ALTER TABLE position 
ADD COLUMN search_vector tsvector 
GENERATED ALWAYS AS (
    setweight(to_tsvector('english', COALESCE(title, '')), 'A') ||
    setweight(to_tsvector('english', COALESCE(description, '')), 'B') ||
    setweight(to_tsvector('english', COALESCE(requirements, '')), 'C')
) STORED;

CREATE INDEX idx_position_search_vector 
ON position USING GIN(search_vector);
```

**Justificación**: Búsqueda de texto eficiente en títulos y descripciones.

### 6. Soft deletes (opcional)

#### 6.1 Agregar deleted_at a tablas críticas

```sql
ALTER TABLE candidate ADD COLUMN deleted_at TIMESTAMP NULL;
ALTER TABLE position ADD COLUMN deleted_at TIMESTAMP NULL;
ALTER TABLE application ADD COLUMN deleted_at TIMESTAMP NULL;

CREATE INDEX idx_candidate_deleted_at ON candidate(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_position_deleted_at ON position(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_application_deleted_at ON application(deleted_at) WHERE deleted_at IS NULL;
```

**Justificación**: Eliminación lógica para auditoría y recuperación.

### 7. Optimización de consultas frecuentes

#### 7.1 Vista materializada para dashboard

```sql
CREATE MATERIALIZED VIEW mv_recruitment_stats AS
SELECT 
    c.id AS company_id,
    c.name AS company_name,
    COUNT(DISTINCT p.id) AS total_positions,
    COUNT(DISTINCT CASE WHEN p.status = 'open' THEN p.id END) AS open_positions,
    COUNT(DISTINCT a.id) AS total_applications,
    COUNT(DISTINCT CASE WHEN a.status = 'accepted' THEN a.id END) AS accepted_applications,
    COUNT(DISTINCT i.id) AS total_interviews,
    ROUND(AVG(i.score), 2) AS avg_interview_score
FROM company c
LEFT JOIN position p ON c.id = p.company_id
LEFT JOIN application a ON p.id = a.position_id
LEFT JOIN interview i ON a.id = i.application_id
GROUP BY c.id, c.name;

CREATE UNIQUE INDEX ON mv_recruitment_stats(company_id);

-- Refresh periódico (ejecutar manualmente o con cron)
-- REFRESH MATERIALIZED VIEW CONCURRENTLY mv_recruitment_stats;
```

---

## SECCIÓN C – Justificación Técnica

### Impacto en rendimiento

**Índices compuestos:**
- Reducen escaneos de tabla
- Mejoran consultas multi-columna
- Impacto estimado: 50-80% más rápido en consultas filtradas

**Full-Text Search:**
- Búsquedas de texto 10-100x más rápidas que LIKE
- Soporte para ranking y relevancia
- Impacto: crítico para búsqueda de posiciones

**Vista materializada:**
- Reduce JOINs complejos en dashboards
- Impacto: 90%+ más rápido en reportes agregados

### Impacto en integridad

**Constraints de fechas:**
- Previene datos inválidos (endDate < startDate)
- Impacto: evita errores lógicos en la aplicación

**Validación de interview_date:**
- Previene entrevistas en el pasado
- Impacto: mantiene consistencia temporal

### Impacto en mantenibilidad

**Soft deletes:**
- Permite recuperación de datos
- Mejora auditoría
- Impacto: reduce riesgo de pérdida de datos

**Normalización de location:**
- Reduce redundancia
- Facilita actualizaciones masivas
- Impacto: mejora consistencia de datos

### Cuellos de botella identificados

**Consulta de posiciones abiertas:**
- Sin índice compuesto: escaneo completo
- Con índice: búsqueda indexada
- Solución: índice `(status, is_visible)`

**Búsqueda de texto en posiciones:**
- LIKE '%keyword%' es lento
- Solución: índice GIN con tsvector

**Dashboard de estadísticas:**
- Múltiples JOINs y agregaciones
- Solución: vista materializada

---

## SECCIÓN D – Cambios Propuestos en SQL / Prisma

### D.1 Índices adicionales (SQL)

```sql
-- Índices compuestos para consultas frecuentes
CREATE INDEX idx_position_status_visible 
ON position(status, is_visible) 
WHERE status = 'open' AND is_visible = true;

CREATE INDEX idx_application_position_status 
ON application(position_id, status);

CREATE INDEX idx_application_candidate_date 
ON application(candidate_id, application_date DESC);

CREATE INDEX idx_interview_application_date 
ON interview(application_id, interview_date);

CREATE INDEX idx_employee_company_active_role 
ON employee(company_id, is_active, role) 
WHERE is_active = true;
```

### D.2 Constraints adicionales (SQL)

```sql
-- Validación de rangos de fechas
ALTER TABLE education 
ADD CONSTRAINT education_date_range 
CHECK (end_date IS NULL OR end_date >= start_date);

ALTER TABLE work_experience 
ADD CONSTRAINT work_experience_date_range 
CHECK (end_date IS NULL OR end_date >= start_date);

-- Validación de fechas futuras
ALTER TABLE interview 
ADD CONSTRAINT interview_date_not_past 
CHECK (interview_date >= created_at);

ALTER TABLE position 
ADD CONSTRAINT position_deadline_future 
CHECK (application_deadline IS NULL OR application_deadline >= CURRENT_DATE);
```

### D.3 Full-Text Search (SQL)

```sql
-- Agregar columna de búsqueda
ALTER TABLE position 
ADD COLUMN search_vector tsvector 
GENERATED ALWAYS AS (
    setweight(to_tsvector('english', COALESCE(title, '')), 'A') ||
    setweight(to_tsvector('english', COALESCE(description, '')), 'B') ||
    setweight(to_tsvector('english', COALESCE(requirements, '')), 'C')
) STORED;

CREATE INDEX idx_position_search_vector 
ON position USING GIN(search_vector);
```

### D.4 Cambios en Prisma Schema

```prisma
// Agregar índices compuestos
model Position {
  // ... campos existentes ...
  
  @@index([status, isVisible])
  @@index([status, isVisible], where: { status: open, isVisible: true })
}

model Application {
  // ... campos existentes ...
  
  @@index([positionId, status])
  @@index([candidateId, applicationDate(sort: Desc)])
}

model Interview {
  // ... campos existentes ...
  
  @@index([applicationId, interviewDate])
}

model Employee {
  // ... campos existentes ...
  
  @@index([companyId, isActive, role])
}

// Agregar validaciones (Prisma no soporta CHECK directamente, 
// pero se pueden agregar en migraciones SQL)
// O usar validación a nivel de aplicación
```

### D.5 Soft Deletes (SQL y Prisma)

**SQL:**
```sql
ALTER TABLE candidate ADD COLUMN deleted_at TIMESTAMP NULL;
ALTER TABLE position ADD COLUMN deleted_at TIMESTAMP NULL;
ALTER TABLE application ADD COLUMN deleted_at TIMESTAMP NULL;

CREATE INDEX idx_candidate_deleted_at ON candidate(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_position_deleted_at ON position(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_application_deleted_at ON application(deleted_at) WHERE deleted_at IS NULL;
```

**Prisma:**
```prisma
model Candidate {
  // ... campos existentes ...
  deletedAt DateTime? @map("deleted_at")
  
  @@index([deletedAt], where: { deletedAt: null })
}

model Position {
  // ... campos existentes ...
  deletedAt DateTime? @map("deleted_at")
  
  @@index([deletedAt], where: { deletedAt: null })
}

model Application {
  // ... campos existentes ...
  deletedAt DateTime? @map("deleted_at")
  
  @@index([deletedAt], where: { deletedAt: null })
}
```

---

## Resumen de prioridades

### Alta prioridad
1. Índices compuestos (1.1-1.5)
2. Constraints de fechas (2.1-2.4)
3. Full-Text Search (5.1)

### Media prioridad
4. Soft deletes (6.1)
5. Vista materializada (7.1)

### Baja prioridad
6. Normalización de location (3.2)

Estas mejoras mejoran rendimiento, integridad y mantenibilidad del esquema.



## Prompt 3 — Validación y consultas de prueba
**Prompt enviado:**

---

## 1️⃣ Rol
Actuá como un **analista de rendimiento de bases de datos PostgreSQL**, encargado de verificar la correcta operación del esquema y su eficiencia.

---

## 2️⃣ Objetivo
Generá **3 consultas SQL de validación** para el esquema diseñado, que sirvan para:
1. Confirmar integridad de datos y relaciones.
2. Probar joins frecuentes entre entidades clave.
3. Evaluar rendimiento y uso de índices.

Además, incluí:
- Una versión de cada consulta con `EXPLAIN ANALYZE`.
- Una breve explicación de qué verifica cada una y qué resultado esperado tiene.

---

## 3️⃣ Formato esperado de salida
1. **Consulta 1 – Listado de posiciones activas con flujo y empresa**
2. **Consulta 2 – Entrevistas por candidato con progreso**
3. **Consulta 3 – Estadísticas de proceso de reclutamiento**

Para cada una:
- SQL.
- `EXPLAIN ANALYZE` esperado (resumen).
- Explicación breve del propósito y rendimiento.

**Respuesta del modelo:**

---

## CONSULTA 1 – Listado de Posiciones Activas con Flujo y Empresa

### SQL

```sql
-- =====================================================
-- CONSULTA 1: Listado de Posiciones Activas con Flujo y Empresa
-- =====================================================
-- Propósito: Validar JOINs entre position, company e interview_flow
--            Verificar uso de índices en filtros (status, is_visible)
--            Confirmar integridad referencial de FKs

SELECT 
    p.id AS position_id,
    p.title,
    p.status,
    p.location,
    p.salary_min,
    p.salary_max,
    p.employment_type,
    p.application_deadline,
    c.id AS company_id,
    c.name AS company_name,
    if.id AS interview_flow_id,
    if.description AS interview_flow_description,
    COUNT(DISTINCT a.id) AS total_applications,
    COUNT(DISTINCT CASE WHEN a.status = 'interviewing' THEN a.id END) AS interviewing_count,
    COUNT(DISTINCT CASE WHEN a.status = 'accepted' THEN a.id END) AS accepted_count,
    MIN(a.application_date) AS first_application_date,
    MAX(a.application_date) AS last_application_date
FROM 
    position p
    INNER JOIN company c ON p.company_id = c.id
    INNER JOIN interview_flow if ON p.interview_flow_id = if.id
    LEFT JOIN application a ON p.id = a.position_id
WHERE 
    p.status = 'open' 
    AND p.is_visible = true
    AND (p.application_deadline IS NULL OR p.application_deadline >= CURRENT_DATE)
GROUP BY 
    p.id, p.title, p.status, p.location, p.salary_min, p.salary_max, 
    p.employment_type, p.application_deadline, c.id, c.name, if.id, if.description
ORDER BY 
    p.application_deadline ASC NULLS LAST,
    total_applications DESC,
    p.created_at DESC
LIMIT 100;
```

### EXPLAIN ANALYZE esperado (resumen)

```
QUERY PLAN
─────────────────────────────────────────────────────────────────────────────
Limit  (cost=XXX.XX..XXX.XX rows=100 width=XXX)
  ->  Sort  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
        Sort Key: p.application_deadline NULLS LAST, (count(DISTINCT a.id)) DESC
        ->  HashAggregate  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
              Group Key: p.id, ...
              ->  Hash Left Join  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                    Hash Cond: (a.position_id = p.id)
                    ->  Seq Scan on application a  (cost=0.00..XXX.XX rows=XXX)
                    ->  Hash  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                          ->  Hash Join  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                                Hash Cond: (p.interview_flow_id = if.id)
                                ->  Hash Join  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                                      Hash Cond: (p.company_id = c.id)
                                      ->  Bitmap Heap Scan on position p
                                            Recheck Cond: ((status = 'open'::position_status_enum) AND (is_visible = true))
                                            Filter: ((application_deadline IS NULL) OR (application_deadline >= CURRENT_DATE))
                                            ->  Bitmap Index Scan on idx_position_status
                                                  ->  Bitmap Index Scan on idx_position_visible
                                      ->  Hash  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                                            ->  Seq Scan on company c
                                ->  Hash  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                                      ->  Seq Scan on interview_flow if
```

### Explicación

**Propósito:**
- Verificar JOINs entre `position`, `company` e `interview_flow`
- Validar filtros `status = 'open'` e `is_visible = true`
- Confirmar integridad referencial de FKs
- Contar aplicaciones por posición

**Rendimiento esperado:**
- Índices usados: `idx_position_status`, `idx_position_visible`, `idx_position_company`, `idx_position_interview_flow`, `idx_application_position`
- Bitmap Index Scan en `position` para filtros combinados
- Hash Join para `company` e `interview_flow` (tablas pequeñas)
- Hash Left Join para `application` (puede ser costoso si hay muchas aplicaciones)
- Tiempo estimado: < 50ms con datos típicos (100-1000 posiciones, 1000-10000 aplicaciones)

**Optimización recomendada:**
- Índice compuesto: `CREATE INDEX idx_position_status_visible ON position(status, is_visible) WHERE status = 'open' AND is_visible = true;`
- Impacto: reduce el costo del filtro combinado

---

## CONSULTA 2 – Entrevistas por Candidato con Progreso

### SQL

```sql
-- =====================================================
-- CONSULTA 2: Entrevistas por Candidato con Progreso
-- =====================================================
-- Propósito: Validar JOINs complejos entre candidate, application, interview
--            Verificar cálculo de progreso en flujo de entrevistas
--            Confirmar integridad de relaciones N:1 y 1:N

SELECT 
    cand.id AS candidate_id,
    cand.first_name || ' ' || cand.last_name AS candidate_name,
    cand.email AS candidate_email,
    p.id AS position_id,
    p.title AS position_title,
    c.name AS company_name,
    a.id AS application_id,
    a.status AS application_status,
    a.application_date,
    if.id AS interview_flow_id,
    if.description AS interview_flow_description,
    ist.id AS interview_step_id,
    ist.name AS interview_step_name,
    ist.order_index AS step_order,
    it.name AS interview_type,
    e.id AS employee_id,
    e.name AS interviewer_name,
    e.role AS interviewer_role,
    i.id AS interview_id,
    i.interview_date,
    i.result AS interview_result,
    i.score,
    i.notes AS interview_notes,
    -- Calcular progreso en el flujo (paso actual / total pasos)
    CASE 
        WHEN ist.order_index IS NOT NULL THEN
            ist.order_index || '/' || (
                SELECT COUNT(*) 
                FROM interview_step ist2 
                WHERE ist2.interview_flow_id = ist.interview_flow_id
            )
        ELSE '0/' || (
            SELECT COUNT(*) 
            FROM interview_step ist3
            INNER JOIN position p2 ON ist3.interview_flow_id = p2.interview_flow_id
            WHERE p2.id = p.id
        )
    END AS progress_in_flow,
    -- Calcular días desde aplicación
    EXTRACT(DAY FROM (CURRENT_DATE - a.application_date)) AS days_since_application,
    -- Calcular días hasta entrevista (si está programada)
    CASE 
        WHEN i.interview_date > CURRENT_TIMESTAMP THEN
            EXTRACT(DAY FROM (i.interview_date::DATE - CURRENT_DATE))
        ELSE NULL
    END AS days_until_interview
FROM 
    candidate cand
    INNER JOIN application a ON cand.id = a.candidate_id
    INNER JOIN position p ON a.position_id = p.id
    INNER JOIN company c ON p.company_id = c.id
    INNER JOIN interview_flow if ON p.interview_flow_id = if.id
    LEFT JOIN interview i ON a.id = i.application_id
    LEFT JOIN interview_step ist ON i.interview_step_id = ist.id
    LEFT JOIN interview_type it ON ist.interview_type_id = it.id
    LEFT JOIN employee e ON i.employee_id = e.id
WHERE 
    cand.id = :candidate_id  -- Parámetro para pruebas específicas
    OR :candidate_id IS NULL  -- Si es NULL, muestra todos
ORDER BY 
    cand.id,
    a.application_date DESC,
    ist.order_index ASC NULLS LAST,
    i.interview_date ASC NULLS LAST
LIMIT 500;
```

### EXPLAIN ANALYZE esperado (resumen)

```
QUERY PLAN
─────────────────────────────────────────────────────────────────────────────
Limit  (cost=XXX.XX..XXX.XX rows=500 width=XXX)
  ->  Sort  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
        Sort Key: cand.id, a.application_date DESC, ist.order_index NULLS LAST
        ->  Hash Left Join  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
              Hash Cond: (i.employee_id = e.id)
              ->  Hash Left Join  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                    Hash Cond: (ist.interview_type_id = it.id)
                    ->  Hash Left Join  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                          Hash Cond: (i.interview_step_id = ist.id)
                          ->  Hash Left Join  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                                Hash Cond: (a.id = i.application_id)
                                ->  Hash Join  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                                      Hash Cond: (p.interview_flow_id = if.id)
                                      ->  Hash Join  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                                            Hash Cond: (p.company_id = c.id)
                                            ->  Hash Join  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                                                  Hash Cond: (a.position_id = p.id)
                                                  ->  Hash Join  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                                                        Hash Cond: (a.candidate_id = cand.id)
                                                        ->  Index Scan using idx_application_candidate on application a
                                                              Index Cond: (candidate_id = :candidate_id)
                                                        ->  Index Scan using idx_candidate_email on candidate cand
                                                              Index Cond: (id = :candidate_id)
                                                  ->  Index Scan using idx_position_company on position p
                                      ->  Hash  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                                            ->  Seq Scan on company c
                          ->  Hash  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                                ->  Index Scan using idx_interview_application on interview i
                          ->  Hash  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                                ->  Index Scan using idx_interview_step_flow on interview_step ist
                    ->  Hash  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                          ->  Seq Scan on interview_type it
              ->  Hash  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                    ->  Index Scan using idx_employee_email on employee e
        ->  SubPlan 1  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
              ->  Aggregate  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                    ->  Index Scan using idx_interview_step_flow on interview_step ist2
                          Index Cond: (interview_flow_id = ist.interview_flow_id)
```

### Explicación

**Propósito:**
- Validar JOINs entre `candidate`, `application`, `position`, `interview`, `interview_step`, `interview_type`, `employee`
- Calcular progreso en el flujo de entrevistas
- Verificar integridad de relaciones N:1 y 1:N
- Mostrar cronología de entrevistas por candidato

**Rendimiento esperado:**
- Índices usados: `idx_application_candidate`, `idx_candidate_email`, `idx_position_company`, `idx_interview_application`, `idx_interview_step_flow`, `idx_employee_email`
- Index Scan en `application` por `candidate_id` (eficiente)
- Hash Join para tablas pequeñas (`company`, `interview_type`)
- SubPlan para contar pasos del flujo (puede ser costoso si hay muchos flujos)
- Tiempo estimado: < 100ms para un candidato con 10-50 aplicaciones

**Optimización recomendada:**
- Índice compuesto: `CREATE INDEX idx_interview_application_date ON interview(application_id, interview_date);`
- Materializar el conteo de pasos del flujo en una columna calculada o vista
- Impacto: reduce el costo del SubPlan y mejora el ordenamiento

---

## CONSULTA 3 – Estadísticas de Proceso de Reclutamiento

### SQL

```sql
-- =====================================================
-- CONSULTA 3: Estadísticas de Proceso de Reclutamiento
-- =====================================================
-- Propósito: Validar agregaciones complejas con múltiples JOINs
--            Verificar cálculos de tasas de conversión
--            Confirmar integridad de datos históricos

SELECT 
    c.id AS company_id,
    c.name AS company_name,
    -- Estadísticas de posiciones
    COUNT(DISTINCT p.id) AS total_positions,
    COUNT(DISTINCT CASE WHEN p.status = 'open' THEN p.id END) AS open_positions,
    COUNT(DISTINCT CASE WHEN p.status = 'closed' THEN p.id END) AS closed_positions,
    COUNT(DISTINCT CASE WHEN p.status = 'filled' THEN p.id END) AS filled_positions,
    COUNT(DISTINCT CASE WHEN p.status = 'draft' THEN p.id END) AS draft_positions,
    -- Estadísticas de aplicaciones
    COUNT(DISTINCT a.id) AS total_applications,
    COUNT(DISTINCT CASE WHEN a.status = 'pending' THEN a.id END) AS pending_applications,
    COUNT(DISTINCT CASE WHEN a.status = 'reviewing' THEN a.id END) AS reviewing_applications,
    COUNT(DISTINCT CASE WHEN a.status = 'shortlisted' THEN a.id END) AS shortlisted_applications,
    COUNT(DISTINCT CASE WHEN a.status = 'interviewing' THEN a.id END) AS interviewing_applications,
    COUNT(DISTINCT CASE WHEN a.status = 'accepted' THEN a.id END) AS accepted_applications,
    COUNT(DISTINCT CASE WHEN a.status = 'rejected' THEN a.id END) AS rejected_applications,
    COUNT(DISTINCT CASE WHEN a.status = 'withdrawn' THEN a.id END) AS withdrawn_applications,
    -- Tasa de conversión (aceptados / total aplicaciones)
    CASE 
        WHEN COUNT(DISTINCT a.id) > 0 
        THEN ROUND(
            (COUNT(DISTINCT CASE WHEN a.status = 'accepted' THEN a.id END)::NUMERIC / 
             COUNT(DISTINCT a.id)::NUMERIC) * 100, 
            2
        )
        ELSE 0.00
    END AS acceptance_rate_percent,
    -- Estadísticas de entrevistas
    COUNT(DISTINCT i.id) AS total_interviews,
    COUNT(DISTINCT CASE WHEN i.result = 'pending' THEN i.id END) AS pending_interviews,
    COUNT(DISTINCT CASE WHEN i.result = 'passed' THEN i.id END) AS passed_interviews,
    COUNT(DISTINCT CASE WHEN i.result = 'failed' THEN i.id END) AS failed_interviews,
    COUNT(DISTINCT CASE WHEN i.result = 'cancelled' THEN i.id END) AS cancelled_interviews,
    COUNT(DISTINCT CASE WHEN i.result = 'no_show' THEN i.id END) AS no_show_interviews,
    -- Tasa de aprobación de entrevistas
    CASE 
        WHEN COUNT(DISTINCT i.id) > 0 
        THEN ROUND(
            (COUNT(DISTINCT CASE WHEN i.result = 'passed' THEN i.id END)::NUMERIC / 
             COUNT(DISTINCT i.id)::NUMERIC) * 100, 
            2
        )
        ELSE 0.00
    END AS interview_pass_rate_percent,
    -- Promedio de score de entrevistas
    ROUND(AVG(i.score), 2) AS average_interview_score,
    ROUND(MIN(i.score), 2) AS min_interview_score,
    ROUND(MAX(i.score), 2) AS max_interview_score,
    -- Estadísticas de empleados
    COUNT(DISTINCT CASE WHEN e.is_active = true THEN e.id END) AS active_employees,
    COUNT(DISTINCT CASE WHEN e.is_active = false THEN e.id END) AS inactive_employees,
    COUNT(DISTINCT e.id) AS total_employees,
    -- Métricas temporales
    MIN(a.application_date) AS earliest_application_date,
    MAX(a.application_date) AS latest_application_date,
    MIN(i.interview_date) AS earliest_interview_date,
    MAX(i.interview_date) AS latest_interview_date,
    -- Promedio de días desde aplicación hasta primera entrevista
    ROUND(
        AVG(
            EXTRACT(DAY FROM (
                (SELECT MIN(i2.interview_date) 
                 FROM interview i2 
                 WHERE i2.application_id = a.id)::DATE - a.application_date
            ))
        ), 
        2
    ) AS avg_days_to_first_interview
FROM 
    company c
    LEFT JOIN position p ON c.id = p.company_id
    LEFT JOIN application a ON p.id = a.position_id
    LEFT JOIN interview i ON a.id = i.application_id
    LEFT JOIN employee e ON c.id = e.company_id
WHERE 
    -- Filtrar por rango de fechas opcional
    (a.application_date >= COALESCE(:start_date, '1900-01-01'::DATE))
    AND (a.application_date <= COALESCE(:end_date, CURRENT_DATE))
GROUP BY 
    c.id, c.name
HAVING 
    -- Filtrar empresas con actividad reciente
    COUNT(DISTINCT a.id) > 0 
    OR COUNT(DISTINCT p.id) > 0
ORDER BY 
    total_applications DESC NULLS LAST,
    total_positions DESC NULLS LAST,
    c.name ASC;
```

### EXPLAIN ANALYZE esperado (resumen)

```
QUERY PLAN
─────────────────────────────────────────────────────────────────────────────
Sort  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
  Sort Key: (count(DISTINCT a.id)) DESC NULLS LAST, (count(DISTINCT p.id)) DESC NULLS LAST, c.name
  ->  HashAggregate  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
        Group Key: c.id, c.name
        Filter: ((count(DISTINCT a.id) > 0) OR (count(DISTINCT p.id) > 0))
        ->  Hash Left Join  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
              Hash Cond: (c.id = e.company_id)
              ->  Hash Left Join  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                    Hash Cond: (a.id = i.application_id)
                    ->  Hash Left Join  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                          Hash Cond: (p.id = a.position_id)
                          ->  Hash Left Join  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                                Hash Cond: (c.id = p.company_id)
                                ->  Seq Scan on company c
                                ->  Hash  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                                      ->  Seq Scan on position p
                          ->  Hash  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                                ->  Index Scan using idx_application_date on application a
                                      Index Cond: ((application_date >= :start_date) AND (application_date <= :end_date))
                    ->  Hash  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                          ->  Seq Scan on interview i
              ->  Hash  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                    ->  Index Scan using idx_employee_company on employee e
        ->  SubPlan 1  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
              ->  Aggregate  (cost=XXX.XX..XXX.XX rows=XXX width=XXX)
                    ->  Index Scan using idx_interview_application on interview i2
                          Index Cond: (application_id = a.id)
```

### Explicación

**Propósito:**
- Validar agregaciones con múltiples JOINs y LEFT JOINs
- Calcular tasas de conversión y métricas de rendimiento
- Verificar integridad de datos históricos
- Generar dashboard de estadísticas por empresa

**Rendimiento esperado:**
- Índices usados: `idx_application_date`, `idx_employee_company`, `idx_interview_application`
- HashAggregate para múltiples COUNT DISTINCT (puede ser costoso)
- Hash Left Join para todas las relaciones (eficiente para tablas medianas)
- SubPlan para calcular días hasta primera entrevista (costoso si hay muchas aplicaciones)
- Tiempo estimado: 200-500ms con datos típicos (10-100 empresas, 1000-10000 aplicaciones)

**Optimización recomendada:**
- Vista materializada para estadísticas:
  ```sql
  CREATE MATERIALIZED VIEW mv_recruitment_stats AS
  SELECT ... (query completa);
  CREATE UNIQUE INDEX ON mv_recruitment_stats(company_id);
  ```
- Índice compuesto: `CREATE INDEX idx_application_position_date ON application(position_id, application_date);`
- Pre-calcular `avg_days_to_first_interview` en una columna o vista
- Impacto: reduce tiempo de 200-500ms a < 50ms con vista materializada

---

## Resumen de Validaciones

| Consulta | Propósito Principal | Índices Críticos | Tiempo Esperado | Optimización Prioritaria |
|----------|---------------------|-------------------|-----------------|--------------------------|
| **1. Posiciones Activas** | Validar JOINs básicos y filtros | `idx_position_status`, `idx_position_visible` | < 50ms | Índice compuesto `(status, is_visible)` |
| **2. Entrevistas por Candidato** | Validar JOINs complejos y cálculos | `idx_application_candidate`, `idx_interview_application` | < 100ms | Índice compuesto `(application_id, interview_date)` |
| **3. Estadísticas** | Validar agregaciones complejas | `idx_application_date`, `idx_employee_company` | 200-500ms | Vista materializada |

---

## Instrucciones de Ejecución

Para ejecutar las consultas con análisis de rendimiento:

```sql
-- Habilitar análisis de rendimiento
SET enable_seqscan = ON;
SET enable_indexscan = ON;
SET enable_bitmapscan = ON;

-- Ejecutar consulta con EXPLAIN ANALYZE
EXPLAIN (ANALYZE, BUFFERS, VERBOSE) 
-- [Pegar consulta aquí]

-- Verificar uso de índices
SELECT 
    schemaname,
    tablename,
    indexname,
    idx_scan,
    idx_tup_read,
    idx_tup_fetch
FROM pg_stat_user_indexes
WHERE schemaname = 'public'
ORDER BY idx_scan DESC;
```

Estas consultas validan la integridad referencial, el uso de índices y el rendimiento del esquema.