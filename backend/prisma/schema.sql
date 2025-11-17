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

