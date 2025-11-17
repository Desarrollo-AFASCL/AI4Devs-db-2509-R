-- =====================================================
-- RECRUITING DATABASE - Validation Queries
-- 3 SQL queries for database validation
-- =====================================================

-- =====================================================
-- QUERY 1: Posiciones Abiertas con Detalles
-- =====================================================
-- Objetivo: Listar todas las posiciones abiertas y visibles
-- con información de la empresa, flujo de entrevistas,
-- y número de aplicaciones recibidas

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
    COUNT(DISTINCT CASE WHEN a.status = 'interviewing' THEN a.id END) AS interviewing_count,
    COUNT(DISTINCT CASE WHEN a.status = 'accepted' THEN a.id END) AS accepted_count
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
    p.application_deadline ASC NULLS LAST,
    total_applications DESC;

-- =====================================================
-- QUERY 2: Entrevistas por Candidato con Progreso
-- =====================================================
-- Objetivo: Mostrar todas las entrevistas de un candidato
-- con detalles del proceso, resultados, y progreso en el flujo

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
    e.role AS interviewer_role,
    i.interview_date,
    i.result AS interview_result,
    i.score,
    i.notes AS interview_notes,
    -- Calcular progreso en el flujo
    ist.order_index || '/' || (
        SELECT COUNT(*) 
        FROM interview_step ist2 
        WHERE ist2.interview_flow_id = ist.interview_flow_id
    ) AS progress_in_flow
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
-- Objetivo: Dashboard con métricas clave del proceso de reclutamiento
-- por empresa, incluyendo tasas de conversión y tiempos promedio

SELECT 
    c.id AS company_id,
    c.name AS company_name,
    -- Estadísticas de posiciones
    COUNT(DISTINCT p.id) AS total_positions,
    COUNT(DISTINCT CASE WHEN p.status = 'open' THEN p.id END) AS open_positions,
    COUNT(DISTINCT CASE WHEN p.status = 'filled' THEN p.id END) AS filled_positions,
    -- Estadísticas de aplicaciones
    COUNT(DISTINCT a.id) AS total_applications,
    COUNT(DISTINCT CASE WHEN a.status = 'accepted' THEN a.id END) AS accepted_applications,
    COUNT(DISTINCT CASE WHEN a.status = 'rejected' THEN a.id END) AS rejected_applications,
    COUNT(DISTINCT CASE WHEN a.status = 'interviewing' THEN a.id END) AS interviewing_applications,
    -- Tasa de conversión (aceptados / total aplicaciones)
    CASE 
        WHEN COUNT(DISTINCT a.id) > 0 
        THEN ROUND(
            (COUNT(DISTINCT CASE WHEN a.status = 'accepted' THEN a.id END)::NUMERIC / 
             COUNT(DISTINCT a.id)::NUMERIC) * 100, 
            2
        )
        ELSE 0 
    END AS acceptance_rate_percent,
    -- Estadísticas de entrevistas
    COUNT(DISTINCT i.id) AS total_interviews,
    COUNT(DISTINCT CASE WHEN i.result = 'passed' THEN i.id END) AS passed_interviews,
    COUNT(DISTINCT CASE WHEN i.result = 'failed' THEN i.id END) AS failed_interviews,
    COUNT(DISTINCT CASE WHEN i.result = 'pending' THEN i.id END) AS pending_interviews,
    -- Tasa de aprobación de entrevistas
    CASE 
        WHEN COUNT(DISTINCT i.id) > 0 
        THEN ROUND(
            (COUNT(DISTINCT CASE WHEN i.result = 'passed' THEN i.id END)::NUMERIC / 
             COUNT(DISTINCT i.id)::NUMERIC) * 100, 
            2
        )
        ELSE 0 
    END AS interview_pass_rate_percent,
    -- Promedio de score de entrevistas
    ROUND(AVG(i.score), 2) AS average_interview_score,
    -- Empleados activos
    COUNT(DISTINCT CASE WHEN e.is_active = true THEN e.id END) AS active_employees
FROM 
    company c
    LEFT JOIN position p ON c.id = p.company_id
    LEFT JOIN application a ON p.id = a.position_id
    LEFT JOIN interview i ON a.id = i.application_id
    LEFT JOIN employee e ON c.id = e.company_id
GROUP BY 
    c.id, c.name
ORDER BY 
    total_applications DESC,
    c.name;

-- =====================================================
-- QUERIES ADICIONALES DE VALIDACIÓN
-- =====================================================

-- Validar integridad referencial: Aplicaciones sin entrevistas programadas
SELECT 
    a.id AS application_id,
    cand.first_name || ' ' || cand.last_name AS candidate_name,
    p.title AS position_title,
    a.status AS application_status,
    a.application_date,
    COUNT(i.id) AS interview_count
FROM 
    application a
    INNER JOIN candidate cand ON a.candidate_id = cand.id
    INNER JOIN position p ON a.position_id = p.id
    LEFT JOIN interview i ON a.id = i.application_id
WHERE 
    a.status IN ('interviewing', 'shortlisted')
GROUP BY 
    a.id, cand.first_name, cand.last_name, p.title, a.status, a.application_date
HAVING 
    COUNT(i.id) = 0
ORDER BY 
    a.application_date DESC;

-- Validar flujos de entrevistas: Pasos faltantes en aplicaciones activas
SELECT 
    a.id AS application_id,
    p.title AS position_title,
    if.description AS interview_flow,
    ist.order_index AS expected_step,
    ist.name AS step_name,
    CASE 
        WHEN i.id IS NULL THEN 'MISSING'
        ELSE 'COMPLETED'
    END AS status
FROM 
    application a
    INNER JOIN position p ON a.position_id = p.id
    INNER JOIN interview_flow if ON p.interview_flow_id = if.id
    INNER JOIN interview_step ist ON if.id = ist.interview_flow_id
    LEFT JOIN interview i ON a.id = i.application_id 
        AND ist.id = i.interview_step_id
WHERE 
    a.status IN ('interviewing', 'shortlisted')
ORDER BY 
    a.id, ist.order_index;

