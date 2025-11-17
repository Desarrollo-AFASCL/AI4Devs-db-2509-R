-- =====================================================
-- RECRUITING DATABASE - Seed Data
-- Minimal test data for validation
-- =====================================================

-- Clear existing data (in reverse dependency order)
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

-- =====================================================
-- COMPANIES
-- =====================================================

INSERT INTO company (name) VALUES
    ('TechCorp Solutions'),
    ('InnovateHub Inc.'),
    ('DataDriven Systems');

-- =====================================================
-- INTERVIEW TYPES
-- =====================================================

INSERT INTO interview_type (name, description) VALUES
    ('HR Screening', 'Initial human resources screening interview'),
    ('Technical Interview', 'Technical skills assessment interview'),
    ('Behavioral Interview', 'Behavioral and cultural fit assessment'),
    ('Final Round', 'Final decision-making interview with leadership');

-- =====================================================
-- INTERVIEW FLOWS
-- =====================================================

INSERT INTO interview_flow (description) VALUES
    ('Standard Engineering Flow: HR -> Technical -> Final'),
    ('Quick Hiring Flow: HR -> Technical'),
    ('Executive Flow: HR -> Behavioral -> Final');

-- =====================================================
-- INTERVIEW STEPS
-- =====================================================

-- Standard Engineering Flow (Flow ID 1)
INSERT INTO interview_step (interview_flow_id, interview_type_id, name, order_index) VALUES
    (1, 1, 'HR Screening', 1),
    (1, 2, 'Technical Assessment', 2),
    (1, 4, 'Final Round', 3);

-- Quick Hiring Flow (Flow ID 2)
INSERT INTO interview_step (interview_flow_id, interview_type_id, name, order_index) VALUES
    (2, 1, 'HR Screening', 1),
    (2, 2, 'Technical Interview', 2);

-- Executive Flow (Flow ID 3)
INSERT INTO interview_step (interview_flow_id, interview_type_id, name, order_index) VALUES
    (3, 1, 'HR Screening', 1),
    (3, 3, 'Behavioral Assessment', 2),
    (3, 4, 'Executive Final Round', 3);

-- =====================================================
-- EMPLOYEES
-- =====================================================

INSERT INTO employee (company_id, name, email, role, is_active) VALUES
    -- TechCorp Solutions employees
    (1, 'John Recruiter', 'john.recruiter@techcorp.com', 'recruiter', true),
    (1, 'Sarah Manager', 'sarah.manager@techcorp.com', 'hiring_manager', true),
    (1, 'Mike Interviewer', 'mike.interviewer@techcorp.com', 'interviewer', true),
    -- InnovateHub Inc. employees
    (2, 'Emma Coordinator', 'emma.coordinator@innovatehub.com', 'coordinator', true),
    (2, 'David Admin', 'david.admin@innovatehub.com', 'admin', true),
    -- DataDriven Systems employees
    (3, 'Lisa Recruiter', 'lisa.recruiter@datadriven.com', 'recruiter', true);

-- =====================================================
-- POSITIONS
-- =====================================================

INSERT INTO position (
    company_id, 
    interview_flow_id, 
    title, 
    description, 
    status, 
    is_visible,
    location,
    job_description,
    requirements,
    responsibilities,
    salary_min,
    salary_max,
    employment_type,
    benefits,
    company_description,
    application_deadline,
    contact_info
) VALUES
    (
        1, -- TechCorp Solutions
        1, -- Standard Engineering Flow
        'Senior Software Engineer',
        'Looking for an experienced software engineer',
        'open',
        true,
        'San Francisco, CA',
        'Develop and maintain high-quality software solutions',
        '5+ years experience, Node.js, TypeScript, PostgreSQL',
        'Design APIs, write tests, collaborate with team',
        120000.00,
        180000.00,
        'full_time',
        'Health insurance, 401k, remote work options',
        'TechCorp is a leading technology company',
        '2024-12-31',
        'hr@techcorp.com'
    ),
    (
        2, -- InnovateHub Inc.
        2, -- Quick Hiring Flow
        'Frontend Developer',
        'Frontend developer position',
        'open',
        true,
        'Remote',
        'Build responsive web applications',
        'React, TypeScript, CSS',
        80000.00,
        120000.00,
        'full_time',
        'Flexible hours, learning budget',
        'InnovateHub focuses on innovation',
        '2024-11-30',
        'careers@innovatehub.com'
    ),
    (
        3, -- DataDriven Systems
        1, -- Standard Engineering Flow
        'Data Engineer',
        'Data engineering role',
        'draft',
        false,
        'New York, NY',
        'Build data pipelines and infrastructure',
        'Python, SQL, AWS, Spark',
        100000.00,
        150000.00,
        'full_time',
        'Stock options, gym membership',
        'DataDriven specializes in big data',
        NULL,
        'jobs@datadriven.com'
    );

-- =====================================================
-- CANDIDATES
-- =====================================================

INSERT INTO candidate (first_name, last_name, email, phone, address) VALUES
    ('Alice', 'Johnson', 'alice.johnson@email.com', '555-0101', '123 Main St, San Francisco, CA'),
    ('Bob', 'Smith', 'bob.smith@email.com', '555-0102', '456 Oak Ave, Los Angeles, CA'),
    ('Carol', 'Williams', 'carol.williams@email.com', '555-0103', '789 Pine Rd, Seattle, WA'),
    ('David', 'Brown', 'david.brown@email.com', '555-0104', '321 Elm St, Austin, TX');

-- =====================================================
-- APPLICATIONS
-- =====================================================

INSERT INTO application (position_id, candidate_id, application_date, status, notes) VALUES
    -- Alice applies to TechCorp Senior Software Engineer
    (1, 1, '2024-01-15', 'interviewing', 'Strong background in Node.js'),
    -- Bob applies to TechCorp Senior Software Engineer
    (1, 2, '2024-01-16', 'shortlisted', 'Good technical skills'),
    -- Carol applies to InnovateHub Frontend Developer
    (2, 3, '2024-01-17', 'reviewing', 'Recent graduate with React experience'),
    -- David applies to TechCorp Senior Software Engineer
    (1, 4, '2024-01-18', 'pending', 'Application just received');

-- =====================================================
-- INTERVIEWS
-- =====================================================

INSERT INTO interview (
    application_id,
    interview_step_id,
    employee_id,
    interview_date,
    result,
    score,
    notes
) VALUES
    -- Alice's HR Screening (Step 1 of Flow 1)
    (1, 1, 1, '2024-01-20 10:00:00', 'passed', 85, 'Good communication skills'),
    -- Alice's Technical Assessment (Step 2 of Flow 1)
    (1, 2, 3, '2024-01-25 14:00:00', 'passed', 90, 'Excellent technical knowledge'),
    -- Bob's HR Screening (Step 1 of Flow 1)
    (2, 1, 1, '2024-01-21 11:00:00', 'passed', 80, 'Professional candidate'),
    -- Carol's HR Screening (Step 1 of Flow 2)
    (3, 4, 4, '2024-01-22 09:00:00', 'pending', NULL, 'Scheduled for review');

-- =====================================================
-- VERIFICATION QUERIES
-- =====================================================

-- Count records per table
SELECT 'Companies' as table_name, COUNT(*) as count FROM company
UNION ALL
SELECT 'Interview Types', COUNT(*) FROM interview_type
UNION ALL
SELECT 'Interview Flows', COUNT(*) FROM interview_flow
UNION ALL
SELECT 'Interview Steps', COUNT(*) FROM interview_step
UNION ALL
SELECT 'Employees', COUNT(*) FROM employee
UNION ALL
SELECT 'Positions', COUNT(*) FROM position
UNION ALL
SELECT 'Candidates', COUNT(*) FROM candidate
UNION ALL
SELECT 'Applications', COUNT(*) FROM application
UNION ALL
SELECT 'Interviews', COUNT(*) FROM interview;

