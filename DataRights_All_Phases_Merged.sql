CREATE DATABASE IF NOT EXISTS DataRights;



USE DataRights;



SHOW DATABASES;

SELECT DATABASE() AS currently_selected_database;




CREATE TEMPORARY TABLE phase1_sql_practice (
    practice_id INT PRIMARY KEY,
    topic_name VARCHAR(100) NOT NULL,
    topic_category VARCHAR(50),
    is_completed BOOLEAN DEFAULT FALSE
);



INSERT INTO phase1_sql_practice
    (practice_id, topic_name, topic_category, is_completed)
VALUES
    (1, 'Database creation', 'DDL', TRUE),
    (2, 'Table creation', 'DDL', TRUE),
    (3, 'Insert records', 'DML', TRUE),
    (4, 'Retrieve records', 'DQL', FALSE),
    (5, 'Update records', 'DML', FALSE);



SELECT *
FROM phase1_sql_practice;


SELECT practice_id, topic_name
FROM phase1_sql_practice
WHERE topic_category = 'DML';




SELECT *
FROM phase1_sql_practice
ORDER BY practice_id ASC;




UPDATE phase1_sql_practice
SET is_completed = TRUE
WHERE practice_id = 4;

SELECT *
FROM phase1_sql_practice
WHERE practice_id = 4;




DELETE FROM phase1_sql_practice
WHERE practice_id = 5;

SELECT *
FROM phase1_sql_practice;



SELECT COUNT(*) AS total_practice_topics
FROM phase1_sql_practice;

SELECT topic_category, COUNT(*) AS topics_in_category
FROM phase1_sql_practice
GROUP BY topic_category;




DROP TEMPORARY TABLE IF EXISTS phase1_sql_practice;



SELECT DATABASE() AS final_selected_database;


SHOW TABLES;

CREATE DATABASE IF NOT EXISTS DataRights;
USE DataRights;






CREATE TABLE IF NOT EXISTS data_owner (
    owner_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    owner_type VARCHAR(20) NOT NULL,
    first_name VARCHAR(100),
    last_name VARCHAR(100),
    organization_name VARCHAR(200),
    email VARCHAR(255) NOT NULL UNIQUE,
    registration_date DATE NOT NULL,
    owner_status VARCHAR(20) NOT NULL DEFAULT 'Active',

    CONSTRAINT chk_owner_type
        CHECK (owner_type IN ('Individual', 'Organization')),

    CONSTRAINT chk_owner_status
        CHECK (owner_status IN ('Active', 'Inactive', 'Suspended')),

    CONSTRAINT chk_owner_name CHECK (
        (owner_type = 'Individual'
            AND first_name IS NOT NULL
            AND last_name IS NOT NULL)
        OR
        (owner_type = 'Organization'
            AND organization_name IS NOT NULL)
    )
) ENGINE=InnoDB;







CREATE TABLE IF NOT EXISTS data_owner_phone (
    owner_id BIGINT NOT NULL,
    phone_number VARCHAR(20) NOT NULL,

    PRIMARY KEY (owner_id, phone_number),

    CONSTRAINT fk_owner_phone_owner
        FOREIGN KEY (owner_id)
        REFERENCES data_owner(owner_id)
        ON DELETE CASCADE
) ENGINE=InnoDB;






CREATE TABLE IF NOT EXISTS data_item (
    data_item_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    owner_id BIGINT NOT NULL,
    data_title VARCHAR(200) NOT NULL,
    data_type VARCHAR(30) NOT NULL,
    description TEXT,
    source_reference VARCHAR(500),
    creation_date DATE,
    registration_date DATE NOT NULL,
    sensitivity_level VARCHAR(20) NOT NULL,

    CONSTRAINT fk_data_item_owner
        FOREIGN KEY (owner_id) REFERENCES data_owner(owner_id),

    CONSTRAINT chk_data_item_type
        CHECK (data_type IN ('Image', 'Text', 'Audio', 'Video', 'Document', 'Other')),

    CONSTRAINT chk_data_item_sensitivity
        CHECK (sensitivity_level IN ('Public', 'Internal', 'Confidential', 'Restricted'))
) ENGINE=InnoDB;







CREATE TABLE IF NOT EXISTS dataset (
    dataset_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    dataset_name VARCHAR(200) NOT NULL,
    dataset_description TEXT,
    dataset_purpose TEXT NOT NULL,
    dataset_modality VARCHAR(50) NOT NULL,
    dataset_version VARCHAR(50) NOT NULL,
    creation_date DATE NOT NULL,
    dataset_status VARCHAR(20) NOT NULL DEFAULT 'Draft',

    CONSTRAINT chk_dataset_status
        CHECK (dataset_status IN ('Draft', 'Active', 'Archived', 'Restricted'))
) ENGINE=InnoDB;






CREATE TABLE IF NOT EXISTS dataset_tag (
    dataset_id BIGINT NOT NULL,
    tag VARCHAR(100) NOT NULL,

    PRIMARY KEY (dataset_id, tag),

    CONSTRAINT fk_dataset_tag_dataset
        FOREIGN KEY (dataset_id)
        REFERENCES dataset(dataset_id)
        ON DELETE CASCADE
) ENGINE=InnoDB;







CREATE TABLE IF NOT EXISTS dataset_item (
    dataset_id BIGINT NOT NULL,
    data_item_id BIGINT NOT NULL,
    inclusion_date DATE NOT NULL,
    inclusion_status VARCHAR(20) NOT NULL,
    item_role VARCHAR(100),
    dataset_item_version VARCHAR(50) NOT NULL,

    PRIMARY KEY (dataset_id, data_item_id),

    CONSTRAINT fk_dataset_item_dataset
        FOREIGN KEY (dataset_id) REFERENCES dataset(dataset_id),

    CONSTRAINT fk_dataset_item_data_item
        FOREIGN KEY (data_item_id) REFERENCES data_item(data_item_id),

    CONSTRAINT chk_dataset_item_inclusion
        CHECK (inclusion_status IN ('Included', 'Removed', 'Pending'))
) ENGINE=InnoDB;






CREATE TABLE IF NOT EXISTS license (
    license_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    license_name VARCHAR(150) NOT NULL,
    license_version VARCHAR(50) NOT NULL,
    commercial_use_allowed BOOLEAN NOT NULL DEFAULT FALSE,
    modification_allowed BOOLEAN NOT NULL DEFAULT FALSE,
    attribution_required BOOLEAN NOT NULL DEFAULT TRUE,
    license_description TEXT,
    license_status VARCHAR(20) NOT NULL DEFAULT 'Active',

    CONSTRAINT uq_license_name_version
        UNIQUE (license_name, license_version),

    CONSTRAINT chk_license_status
        CHECK (license_status IN ('Active', 'Retired', 'Suspended'))
) ENGINE=InnoDB;








CREATE TABLE IF NOT EXISTS consent_agreement (
    consent_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    data_item_id BIGINT NOT NULL,
    license_id BIGINT NOT NULL,
    consent_date DATE NOT NULL,
    permitted_purpose TEXT NOT NULL,
    commercial_use_permission BOOLEAN NOT NULL DEFAULT FALSE,
    attribution_required BOOLEAN NOT NULL DEFAULT TRUE,
    modification_permission BOOLEAN NOT NULL DEFAULT FALSE,
    valid_from DATE NOT NULL,
    valid_until DATE,
    consent_status VARCHAR(20) NOT NULL DEFAULT 'Active',

    CONSTRAINT fk_consent_data_item
        FOREIGN KEY (data_item_id) REFERENCES data_item(data_item_id),

    CONSTRAINT fk_consent_license
        FOREIGN KEY (license_id) REFERENCES license(license_id),

    CONSTRAINT chk_consent_dates
        CHECK (valid_until IS NULL OR valid_until >= valid_from),

    CONSTRAINT chk_consent_status
        CHECK (consent_status IN ('Active', 'Expired', 'Withdrawn', 'Suspended'))
) ENGINE=InnoDB;






CREATE TABLE IF NOT EXISTS ai_organization (
    organization_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    organization_name VARCHAR(200) NOT NULL,
    organization_type VARCHAR(100) NOT NULL,
    registration_country VARCHAR(100) NOT NULL,
    contact_email VARCHAR(255) NOT NULL UNIQUE,
    registration_date DATE NOT NULL,
    organization_status VARCHAR(20) NOT NULL DEFAULT 'Active',

    CONSTRAINT chk_organization_status
        CHECK (organization_status IN ('Active', 'Suspended', 'Inactive'))
) ENGINE=InnoDB;






CREATE TABLE IF NOT EXISTS training_project (
    project_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    organization_id BIGINT NOT NULL,
    project_name VARCHAR(200) NOT NULL,
    project_description TEXT,
    intended_purpose TEXT NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE,
    project_status VARCHAR(20) NOT NULL DEFAULT 'Planned',

    CONSTRAINT fk_project_organization
        FOREIGN KEY (organization_id) REFERENCES ai_organization(organization_id),

    CONSTRAINT chk_project_dates
        CHECK (end_date IS NULL OR end_date >= start_date),

    CONSTRAINT chk_project_status
        CHECK (project_status IN ('Planned', 'Active', 'Completed', 'Suspended', 'Cancelled'))
) ENGINE=InnoDB;






CREATE TABLE IF NOT EXISTS ai_model (
    model_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    project_id BIGINT NOT NULL,
    model_name VARCHAR(200) NOT NULL,
    model_version VARCHAR(50) NOT NULL,
    model_type VARCHAR(100) NOT NULL,
    development_date DATE NOT NULL,
    model_status VARCHAR(20) NOT NULL DEFAULT 'Development',
    intended_function TEXT NOT NULL,

    CONSTRAINT fk_model_project
        FOREIGN KEY (project_id) REFERENCES training_project(project_id),

    CONSTRAINT chk_model_status
        CHECK (model_status IN ('Development', 'Testing', 'Active', 'Retired'))
) ENGINE=InnoDB;






CREATE TABLE IF NOT EXISTS data_usage_record (
    usage_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    dataset_id BIGINT NOT NULL,
    model_id BIGINT NOT NULL,
    usage_date DATETIME NOT NULL,
    usage_purpose TEXT NOT NULL,
    dataset_version_used VARCHAR(50) NOT NULL,
    permission_verification_status VARCHAR(20) NOT NULL,
    verification_date DATETIME,
    usage_status VARCHAR(20) NOT NULL DEFAULT 'Proposed',
    restriction_notes TEXT,

    CONSTRAINT fk_usage_dataset
        FOREIGN KEY (dataset_id) REFERENCES dataset(dataset_id),

    CONSTRAINT fk_usage_model
        FOREIGN KEY (model_id) REFERENCES ai_model(model_id),

    CONSTRAINT chk_usage_verification
        CHECK (permission_verification_status IN ('Pending', 'Approved', 'Rejected', 'Blocked')),

    CONSTRAINT chk_usage_status
        CHECK (usage_status IN ('Proposed', 'Active', 'Completed', 'Blocked')),

    CONSTRAINT chk_active_usage_approved
        CHECK (usage_status <> 'Active' OR permission_verification_status = 'Approved')
) ENGINE=InnoDB;






CREATE TABLE IF NOT EXISTS consent_withdrawal (
    withdrawal_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    consent_id BIGINT NOT NULL,
    request_date DATE NOT NULL,
    effective_date DATE,
    withdrawal_reason TEXT NOT NULL,
    withdrawal_status VARCHAR(30) NOT NULL DEFAULT 'Requested',

    CONSTRAINT fk_withdrawal_consent
        FOREIGN KEY (consent_id) REFERENCES consent_agreement(consent_id),

    CONSTRAINT chk_withdrawal_dates
        CHECK (effective_date IS NULL OR effective_date >= request_date),

    CONSTRAINT chk_withdrawal_status
        CHECK (withdrawal_status IN ('Requested', 'Under Review', 'Approved', 'Rejected', 'Effective'))
) ENGINE=InnoDB;






CREATE TABLE IF NOT EXISTS compensation_record (
    compensation_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    usage_id BIGINT NOT NULL,
    owner_id BIGINT NOT NULL,
    compensation_type VARCHAR(100) NOT NULL,
    amount DECIMAL(12,2) NOT NULL,
    currency CHAR(3) NOT NULL DEFAULT 'INR',
    due_date DATE,
    payment_date DATE,
    compensation_status VARCHAR(20) NOT NULL DEFAULT 'Pending',

    CONSTRAINT fk_compensation_usage
        FOREIGN KEY (usage_id) REFERENCES data_usage_record(usage_id),

    CONSTRAINT fk_compensation_owner
        FOREIGN KEY (owner_id) REFERENCES data_owner(owner_id),

    CONSTRAINT chk_compensation_amount
        CHECK (amount > 0),

    CONSTRAINT chk_compensation_status
        CHECK (compensation_status IN ('Pending', 'Approved', 'Paid', 'Cancelled'))
) ENGINE=InnoDB;






CREATE TABLE IF NOT EXISTS system_event (
    event_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    event_type VARCHAR(100) NOT NULL,
    event_date_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    actor_reference VARCHAR(200) NOT NULL,
    affected_record_type VARCHAR(100) NOT NULL,
    affected_record_id BIGINT NOT NULL,
    event_result VARCHAR(100) NOT NULL
) ENGINE=InnoDB;






CREATE TABLE IF NOT EXISTS audit_record (
    audit_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    event_id BIGINT NOT NULL,
    action_description TEXT NOT NULL,

    CONSTRAINT fk_audit_event
        FOREIGN KEY (event_id) REFERENCES system_event(event_id)
) ENGINE=InnoDB;








SELECT DATABASE() AS selected_database;

SHOW TABLES;

SELECT COUNT(*) AS total_tables
FROM information_schema.tables
WHERE table_schema = 'DataRights'
  AND table_type = 'BASE TABLE';

USE DataRights;


SELECT DATABASE() AS selected_database;

























START TRANSACTION;


INSERT INTO data_owner
(owner_id, owner_type, first_name, last_name, email, registration_date, owner_status)
VALUES
(1, 'Individual', 'Rahul', 'Sharma', 'rahul@example.com', '2026-01-10', 'Active');


INSERT INTO data_owner_phone (owner_id, phone_number)
VALUES
(1, '9876543210'),
(1, '9876543211');


INSERT INTO data_item
(owner_id, data_title, data_type, description, source_reference,
 creation_date, registration_date, sensitivity_level)
VALUES
(1, 'Training Image Dataset Sample', 'Image',
 'Images registered for AI training purposes', 'SRC-IMG-001',
 '2025-12-01', '2026-01-15', 'Public');


INSERT INTO dataset
(dataset_name, dataset_description, dataset_purpose, dataset_modality,
 dataset_version, creation_date, dataset_status)
VALUES
('Image Dataset Alpha', 'Sample image dataset for AI research',
 'Computer vision training', 'Image', '1.0', '2026-01-20', 'Active');


INSERT INTO dataset_tag (dataset_id, tag)
VALUES
(1, 'Computer Vision'),
(1, 'AI Training');


INSERT INTO dataset_item
(dataset_id, data_item_id, inclusion_date, inclusion_status,
 item_role, dataset_item_version)
VALUES
(1, 1, '2026-01-21', 'Included', 'Training Image', '1.0');


INSERT INTO license
(license_name, license_version, commercial_use_allowed,
 modification_allowed, attribution_required, license_description, license_status)
VALUES
('Creative Commons Attribution', '4.0', TRUE, TRUE, TRUE,
 'Sample license for permitted data usage', 'Active');



INSERT INTO consent_agreement
(data_item_id, license_id, consent_date, permitted_purpose,
 commercial_use_permission, attribution_required, modification_permission,
 valid_from, valid_until, consent_status)
VALUES
(1, 1, '2026-01-25', 'AI model training and research',
 TRUE, TRUE, TRUE, '2026-01-25', '2027-01-25', 'Active');


INSERT INTO ai_organization
(organization_name, organization_type, registration_country, contact_email,
 registration_date, organization_status)
VALUES
('TechAI Solutions', 'AI Development Company', 'India',
 'contact@techai.example', '2025-11-01', 'Active');


INSERT INTO training_project
(organization_id, project_name, project_description, intended_purpose,
 start_date, end_date, project_status)
VALUES
(1, 'Vision AI Project', 'AI project for image recognition',
 'Image classification', '2026-02-01', '2026-12-31', 'Active');


INSERT INTO ai_model
(project_id, model_name, model_version, model_type, development_date,
 model_status, intended_function)
VALUES
(1, 'VisionNet', '1.0', 'CNN', '2026-02-10', 'Development',
 'Image classification and recognition');



INSERT INTO data_usage_record
(dataset_id, model_id, usage_date, usage_purpose, dataset_version_used,
 permission_verification_status, verification_date, usage_status, restriction_notes)
VALUES
(1, 1, '2026-03-01 10:00:00', 'Training image classification model',
 '1.0', 'Approved', '2026-03-01 09:30:00', 'Active',
 'Attribution must be maintained');


INSERT INTO consent_withdrawal
(consent_id, request_date, effective_date, withdrawal_reason, withdrawal_status)
VALUES
(1, '2026-06-01', NULL, 'Owner requested review of consent', 'Requested');


INSERT INTO compensation_record
(usage_id, owner_id, compensation_type, amount, currency, due_date,
 payment_date, compensation_status)
VALUES
(1, 1, 'Data Usage Compensation', 5000.00, 'INR',
 '2026-06-30', NULL, 'Approved');


INSERT INTO system_event
(event_type, event_date_time, actor_reference, affected_record_type,
 affected_record_id, event_result)
VALUES
('DATA_USAGE_APPROVED', '2026-03-01 09:30:00', 'ADMIN-001',
 'DATA_USAGE_RECORD', 1, 'SUCCESS');


INSERT INTO audit_record (event_id, action_description)
VALUES
(1, 'Data usage permission verified and approved');


COMMIT;



SELECT 'data_owner' AS table_name, COUNT(*) AS total_rows FROM data_owner
UNION ALL SELECT 'data_owner_phone', COUNT(*) FROM data_owner_phone
UNION ALL SELECT 'data_item', COUNT(*) FROM data_item
UNION ALL SELECT 'dataset', COUNT(*) FROM dataset
UNION ALL SELECT 'dataset_tag', COUNT(*) FROM dataset_tag
UNION ALL SELECT 'dataset_item', COUNT(*) FROM dataset_item
UNION ALL SELECT 'license', COUNT(*) FROM license
UNION ALL SELECT 'consent_agreement', COUNT(*) FROM consent_agreement
UNION ALL SELECT 'ai_organization', COUNT(*) FROM ai_organization
UNION ALL SELECT 'training_project', COUNT(*) FROM training_project
UNION ALL SELECT 'ai_model', COUNT(*) FROM ai_model
UNION ALL SELECT 'data_usage_record', COUNT(*) FROM data_usage_record
UNION ALL SELECT 'consent_withdrawal', COUNT(*) FROM consent_withdrawal
UNION ALL SELECT 'compensation_record', COUNT(*) FROM compensation_record
UNION ALL SELECT 'system_event', COUNT(*) FROM system_event
UNION ALL SELECT 'audit_record', COUNT(*) FROM audit_record;




SELECT o.owner_id, o.first_name, o.last_name, d.data_title
FROM data_owner AS o
JOIN data_item AS d ON o.owner_id = d.owner_id;


SELECT ds.dataset_name, di.data_title, dsi.inclusion_status
FROM dataset AS ds
JOIN dataset_item AS dsi ON ds.dataset_id = dsi.dataset_id
JOIN data_item AS di ON dsi.data_item_id = di.data_item_id;


SELECT ao.organization_name, tp.project_name, am.model_name
FROM ai_organization AS ao
JOIN training_project AS tp ON ao.organization_id = tp.organization_id
JOIN ai_model AS am ON tp.project_id = am.project_id;


SELECT dur.usage_id, ds.dataset_name, am.model_name, cr.amount, cr.currency
FROM data_usage_record AS dur
JOIN dataset AS ds ON dur.dataset_id = ds.dataset_id
JOIN ai_model AS am ON dur.model_id = am.model_id
LEFT JOIN compensation_record AS cr ON dur.usage_id = cr.usage_id;


SELECT ca.consent_id, o.owner_id, o.first_name, o.last_name,
       di.data_title, ca.consent_status
FROM consent_agreement AS ca
JOIN data_item AS di ON ca.data_item_id = di.data_item_id
JOIN data_owner AS o ON di.owner_id = o.owner_id;



















SELECT DATABASE() AS selected_database;
SHOW TABLES;

USE DataRights;

SELECT DATABASE() AS selected_database;







DELIMITER $$

DROP FUNCTION IF EXISTS fn_consent_is_valid$$

CREATE FUNCTION fn_consent_is_valid(p_consent_id BIGINT)
RETURNS TINYINT
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_count INT DEFAULT 0;


    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        RESIGNAL;
    END;

    SELECT COUNT(*) INTO v_count
    FROM consent_agreement AS ca
    JOIN license AS l ON l.license_id = ca.license_id
    WHERE ca.consent_id = p_consent_id
      AND UPPER(ca.consent_status) = 'ACTIVE'
      AND UPPER(l.license_status) = 'ACTIVE'
      AND ca.valid_from <= CURRENT_DATE()
      AND (ca.valid_until IS NULL OR ca.valid_until >= CURRENT_DATE())
      AND NOT EXISTS (
          SELECT 1
          FROM consent_withdrawal AS cw
          WHERE cw.consent_id = ca.consent_id
            AND UPPER(cw.withdrawal_status) = 'EFFECTIVE'
            AND cw.effective_date IS NOT NULL
            AND cw.effective_date <= CURRENT_DATE()
      );

    RETURN IF(v_count > 0, 1, 0);
END$$







DROP FUNCTION IF EXISTS fn_valid_consent_item_count$$

CREATE FUNCTION fn_valid_consent_item_count(p_dataset_id BIGINT)
RETURNS INT
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_count INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        RESIGNAL;
    END;

    SELECT COUNT(DISTINCT dsi.data_item_id) INTO v_count
    FROM dataset_item AS dsi
    JOIN consent_agreement AS ca
      ON ca.data_item_id = dsi.data_item_id
    WHERE dsi.dataset_id = p_dataset_id
      AND UPPER(dsi.inclusion_status) = 'INCLUDED'
      AND fn_consent_is_valid(ca.consent_id) = 1;

    RETURN v_count;
END$$

DELIMITER ;







DELIMITER $$

DROP PROCEDURE IF EXISTS sp_cursor_dataset_consent_report$$

CREATE PROCEDURE sp_cursor_dataset_consent_report(
    IN p_dataset_id BIGINT,
    OUT p_dataset_rows INT
)
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_id BIGINT;
    DECLARE v_name VARCHAR(200);
    DECLARE v_status VARCHAR(20);
    DECLARE v_items INT DEFAULT 0;
    DECLARE v_valid INT DEFAULT 0;
    DECLARE v_owners INT DEFAULT 0;


    DECLARE cur_dataset_consent CURSOR FOR
        SELECT
            ds.dataset_id,
            ds.dataset_name,
            ds.dataset_status,
            COUNT(DISTINCT CASE
                WHEN UPPER(dsi.inclusion_status) = 'INCLUDED'
                THEN dsi.data_item_id
            END),
            fn_valid_consent_item_count(ds.dataset_id),
            COUNT(DISTINCT CASE
                WHEN UPPER(dsi.inclusion_status) = 'INCLUDED'
                THEN di.owner_id
            END)
        FROM dataset AS ds
        LEFT JOIN dataset_item AS dsi
            ON dsi.dataset_id = ds.dataset_id
        LEFT JOIN data_item AS di
            ON di.data_item_id = dsi.data_item_id
        WHERE p_dataset_id IS NULL OR ds.dataset_id = p_dataset_id
        GROUP BY ds.dataset_id, ds.dataset_name, ds.dataset_status
        ORDER BY ds.dataset_id;


    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;


    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        DROP TEMPORARY TABLE IF EXISTS tmp_dataset_consent_report;
        SET p_dataset_rows = 0;
        RESIGNAL;
    END;

    SET p_dataset_rows = 0;

    DROP TEMPORARY TABLE IF EXISTS tmp_dataset_consent_report;

    CREATE TEMPORARY TABLE tmp_dataset_consent_report (
        dataset_id BIGINT,
        dataset_name VARCHAR(200),
        dataset_status VARCHAR(20),
        included_items INT,
        valid_consent_items INT,
        owner_count INT,
        review_result VARCHAR(40)
    );

    OPEN cur_dataset_consent;

    dataset_loop: LOOP
        FETCH cur_dataset_consent
        INTO v_id, v_name, v_status, v_items, v_valid, v_owners;

        IF v_done = 1 THEN
            LEAVE dataset_loop;
        END IF;

        INSERT INTO tmp_dataset_consent_report
        VALUES (
            v_id,
            v_name,
            v_status,
            v_items,
            v_valid,
            v_owners,
            CASE
                WHEN v_items = 0 THEN 'NO INCLUDED ITEMS'
                WHEN v_valid = v_items THEN 'CONSENT COVERED'
                ELSE 'REVIEW REQUIRED'
            END
        );

        SET p_dataset_rows = p_dataset_rows + 1;
    END LOOP;

    CLOSE cur_dataset_consent;

    SELECT *
    FROM tmp_dataset_consent_report
    ORDER BY dataset_id;

    DROP TEMPORARY TABLE IF EXISTS tmp_dataset_consent_report;
END$$







DROP PROCEDURE IF EXISTS sp_cursor_owner_compensation_report$$

CREATE PROCEDURE sp_cursor_owner_compensation_report(
    IN p_owner_id BIGINT,
    OUT p_owner_rows INT,
    OUT p_total_paid DECIMAL(12,2)
)
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_id BIGINT;
    DECLARE v_name VARCHAR(250);
    DECLARE v_usages INT DEFAULT 0;
    DECLARE v_records INT DEFAULT 0;
    DECLARE v_approved DECIMAL(12,2) DEFAULT 0;
    DECLARE v_paid DECIMAL(12,2) DEFAULT 0;

    DECLARE cur_owner_compensation CURSOR FOR
        SELECT
            o.owner_id,
            CASE
                WHEN UPPER(o.owner_type) = 'ORGANIZATION'
                    THEN o.organization_name
                ELSE CONCAT(o.first_name, ' ', o.last_name)
            END,
            COUNT(DISTINCT dur.usage_id),
            COUNT(DISTINCT cr.compensation_id),
            COALESCE(SUM(CASE
                WHEN UPPER(cr.compensation_status) IN ('PENDING', 'APPROVED')
                THEN cr.amount ELSE 0
            END), 0),
            COALESCE(SUM(CASE
                WHEN UPPER(cr.compensation_status) = 'PAID'
                THEN cr.amount ELSE 0
            END), 0)
        FROM data_owner AS o
        LEFT JOIN compensation_record AS cr
            ON cr.owner_id = o.owner_id
        LEFT JOIN data_usage_record AS dur
            ON dur.usage_id = cr.usage_id
        LEFT JOIN dataset AS ds
            ON ds.dataset_id = dur.dataset_id
        WHERE p_owner_id IS NULL OR o.owner_id = p_owner_id
        GROUP BY
            o.owner_id, o.owner_type, o.first_name,
            o.last_name, o.organization_name
        ORDER BY o.owner_id;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        DROP TEMPORARY TABLE IF EXISTS tmp_owner_compensation_report;
        SET p_owner_rows = 0;
        SET p_total_paid = 0;
        RESIGNAL;
    END;

    SET p_owner_rows = 0;
    SET p_total_paid = 0;

    DROP TEMPORARY TABLE IF EXISTS tmp_owner_compensation_report;

    CREATE TEMPORARY TABLE tmp_owner_compensation_report (
        owner_id BIGINT,
        owner_name VARCHAR(250),
        usage_count INT,
        compensation_count INT,
        pending_or_approved_amount DECIMAL(12,2),
        paid_amount DECIMAL(12,2)
    );

    OPEN cur_owner_compensation;

    owner_loop: LOOP
        FETCH cur_owner_compensation
        INTO v_id, v_name, v_usages, v_records, v_approved, v_paid;

        IF v_done = 1 THEN
            LEAVE owner_loop;
        END IF;

        INSERT INTO tmp_owner_compensation_report
        VALUES (v_id, v_name, v_usages, v_records, v_approved, v_paid);

        SET p_owner_rows = p_owner_rows + 1;
        SET p_total_paid = p_total_paid + v_paid;
    END LOOP;

    CLOSE cur_owner_compensation;

    SELECT *
    FROM tmp_owner_compensation_report
    ORDER BY owner_id;

    DROP TEMPORARY TABLE IF EXISTS tmp_owner_compensation_report;
END$$







DROP PROCEDURE IF EXISTS sp_submit_consent_withdrawal$$

CREATE PROCEDURE sp_submit_consent_withdrawal(
    IN p_consent_id BIGINT,
    IN p_reason TEXT,
    OUT p_new_withdrawal_id BIGINT
)
BEGIN
    DECLARE v_count INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_new_withdrawal_id = NULL;
        RESIGNAL;
    END;

    SET p_new_withdrawal_id = NULL;

    SELECT COUNT(*) INTO v_count
    FROM consent_agreement
    WHERE consent_id = p_consent_id;

    IF v_count = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Withdrawal request rejected: consent does not exist';
    END IF;

    IF p_reason IS NULL OR CHAR_LENGTH(TRIM(p_reason)) = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Withdrawal request rejected: reason is required';
    END IF;

    INSERT INTO consent_withdrawal
        (consent_id, request_date, effective_date,
         withdrawal_reason, withdrawal_status)
    VALUES
        (p_consent_id, CURRENT_DATE(), NULL, p_reason, 'Requested');

    SET p_new_withdrawal_id = LAST_INSERT_ID();
END$$







DROP PROCEDURE IF EXISTS sp_verify_data_usage$$

CREATE PROCEDURE sp_verify_data_usage(
    IN p_usage_id BIGINT,
    IN p_verification_status VARCHAR(20),
    OUT p_result_message VARCHAR(255)
)
BEGIN
    DECLARE v_count INT DEFAULT 0;
    DECLARE v_dataset_id BIGINT;
    DECLARE v_items INT DEFAULT 0;
    DECLARE v_valid INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_result_message = 'Verification failed due to a database error';
        RESIGNAL;
    END;

    SET p_result_message = NULL;

    IF p_verification_status IS NULL
       OR UPPER(p_verification_status) NOT IN
          ('PENDING', 'APPROVED', 'REJECTED', 'BLOCKED') THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid permission verification status';
    END IF;

    SELECT COUNT(*) INTO v_count
    FROM data_usage_record
    WHERE usage_id = p_usage_id;

    IF v_count = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Usage record does not exist';
    END IF;

    SELECT dataset_id INTO v_dataset_id
    FROM data_usage_record
    WHERE usage_id = p_usage_id;

    IF UPPER(p_verification_status) = 'APPROVED' THEN

        SELECT COUNT(*) INTO v_items
        FROM dataset_item
        WHERE dataset_id = v_dataset_id
          AND UPPER(inclusion_status) = 'INCLUDED';

        SET v_valid = fn_valid_consent_item_count(v_dataset_id);

        IF v_items = 0 OR v_valid < v_items THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT =
                'Approval rejected: all included items need valid consent';
        END IF;

        UPDATE data_usage_record
        SET permission_verification_status = 'Approved',
            verification_date = CURRENT_TIMESTAMP(),
            usage_status = 'Active'
        WHERE usage_id = p_usage_id;

        SET p_result_message = 'Verification approved; usage is Active';

    ELSEIF UPPER(p_verification_status) IN ('REJECTED', 'BLOCKED') THEN

        UPDATE data_usage_record
        SET permission_verification_status =
                CASE
                    WHEN UPPER(p_verification_status) = 'REJECTED'
                        THEN 'Rejected'
                    ELSE 'Blocked'
                END,
            verification_date = CURRENT_TIMESTAMP(),
            usage_status = 'Blocked'
        WHERE usage_id = p_usage_id;

        SET p_result_message =
            'Verification not approved; usage is Blocked';

    ELSE

        UPDATE data_usage_record
        SET permission_verification_status = 'Pending',
            verification_date = NULL,
            usage_status = 'Proposed'
        WHERE usage_id = p_usage_id;

        SET p_result_message =
            'Verification is Pending; usage remains Proposed';
    END IF;
END$$

DELIMITER ;









DELIMITER $$

DROP TRIGGER IF EXISTS trg_validate_active_usage_update$$

CREATE TRIGGER trg_validate_active_usage_update
BEFORE UPDATE ON data_usage_record
FOR EACH ROW
BEGIN
    DECLARE v_dataset_status VARCHAR(20);
    DECLARE v_items INT DEFAULT 0;
    DECLARE v_valid INT DEFAULT 0;

    IF UPPER(NEW.usage_status) = 'ACTIVE'
       AND UPPER(OLD.usage_status) <> 'ACTIVE' THEN

        IF UPPER(NEW.permission_verification_status) <> 'APPROVED' THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT =
                'Activation rejected: permission verification must be Approved';
        END IF;

        SELECT dataset_status INTO v_dataset_status
        FROM dataset
        WHERE dataset_id = NEW.dataset_id;

        IF UPPER(v_dataset_status) <> 'ACTIVE' THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT =
                'Activation rejected: dataset must be Active';
        END IF;

        SELECT COUNT(*) INTO v_items
        FROM dataset_item
        WHERE dataset_id = NEW.dataset_id
          AND UPPER(inclusion_status) = 'INCLUDED';

        SET v_valid = fn_valid_consent_item_count(NEW.dataset_id);

        IF v_items = 0 OR v_valid < v_items THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT =
                'Activation rejected: all included items need valid consent';
        END IF;
    END IF;
END$$









DROP TRIGGER IF EXISTS trg_audit_effective_consent_withdrawal$$

CREATE TRIGGER trg_audit_effective_consent_withdrawal
AFTER UPDATE ON consent_withdrawal
FOR EACH ROW
BEGIN
    DECLARE v_event_id BIGINT;

    IF UPPER(OLD.withdrawal_status) <> 'EFFECTIVE'
       AND UPPER(NEW.withdrawal_status) = 'EFFECTIVE'
       AND NEW.effective_date IS NOT NULL
       AND NEW.effective_date <= CURRENT_DATE() THEN

        UPDATE consent_agreement
        SET consent_status = 'Withdrawn'
        WHERE consent_id = NEW.consent_id;

        INSERT INTO system_event (
            event_type, event_date_time, actor_reference,
            affected_record_type, affected_record_id, event_result
        )
        VALUES (
            'CONSENT_WITHDRAWAL_EFFECTIVE', CURRENT_TIMESTAMP(),
            'DATABASE_TRIGGER', 'CONSENT_WITHDRAWAL',
            NEW.withdrawal_id, 'SUCCESS'
        );

        SET v_event_id = LAST_INSERT_ID();

        INSERT INTO audit_record (event_id, action_description)
        VALUES (
            v_event_id,
            CONCAT(
                'Consent ', NEW.consent_id,
                ' withdrawal ', NEW.withdrawal_id,
                ' became Effective; consent status changed to Withdrawn'
            )
        );
    END IF;
END$$

DELIMITER ;






SHOW FUNCTION STATUS
WHERE Db = 'DataRights';

SHOW PROCEDURE STATUS
WHERE Db = 'DataRights';

SHOW TRIGGERS FROM DataRights;
