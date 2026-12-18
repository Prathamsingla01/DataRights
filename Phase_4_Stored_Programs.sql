/*
===============================================================================
PROJECT: DataRights
FILE: Phase_4_Stored_Programs.sql
DATABASE: DataRights
MYSQL VERSION: MySQL 8.0+

PHASE 4 DELIVERABLES (8 TOTAL)
------------------------------
1. Cursor procedure: Dataset consent coverage report
2. Cursor procedure: Data owner compensation report
3. Stored procedure: Submit consent withdrawal request
4. Stored procedure: Verify data usage
5. Function: Check consent validity
6. Function: Count dataset items with valid consent
7. Trigger: Validate data-usage activation
8. Trigger: Audit effective consent withdrawal

IMPORTANT
---------
- Run Phase 2 and Phase 3 first.
- This file uses the existing DataRights database and its 16 tables.
- It does NOT create, drop, or recreate project tables.
- It creates/replaces only the stored functions, procedures, and triggers below.
- Execute the object-creation section first. Run the testing statements separately.
- The test examples use transactions and ROLLBACK so test changes are not saved.
===============================================================================
*/

USE DataRights;

SELECT DATABASE() AS selected_database;

-- ============================================================================
-- PROGRAM 5: FUNCTION 1 - CHECK CONSENT VALIDITY
-- Returns 1 when the consent and license are active, the date range is valid,
-- and no effective withdrawal exists. Otherwise, returns 0.
-- ============================================================================

DELIMITER $$

DROP FUNCTION IF EXISTS fn_consent_is_valid$$

CREATE FUNCTION fn_consent_is_valid(p_consent_id BIGINT)
RETURNS TINYINT
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_count INT DEFAULT 0;

    -- If a database exception occurs, pass the original error to the caller.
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

-- ============================================================================
-- PROGRAM 6: FUNCTION 2 - COUNT ITEMS WITH VALID CONSENT
-- Counts distinct INCLUDED items in a dataset that have at least one valid
-- consent. It reuses fn_consent_is_valid().
-- ============================================================================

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

-- ============================================================================
-- PROGRAM 1: CURSOR PROCEDURE - DATASET CONSENT COVERAGE REPORT
-- Pass NULL to review all datasets, or pass a Dataset_ID to review one.
-- The OUT parameter returns how many dataset rows were processed.
-- ============================================================================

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

    -- Cursor query: one summary row per dataset.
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

    -- NOT FOUND is raised when FETCH has no more rows.
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    -- On a database error, clean up and pass the original error back.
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

-- ============================================================================
-- PROGRAM 2: CURSOR PROCEDURE - DATA OWNER COMPENSATION REPORT
-- Pass NULL to review all owners, or pass an Owner_ID to review one.
-- OUT parameters return the number of owners processed and total paid amount.
-- ============================================================================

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

-- ============================================================================
-- PROGRAM 3: STORED PROCEDURE - SUBMIT CONSENT WITHDRAWAL REQUEST
-- Checks that the consent exists and the reason is not empty, inserts a new
-- Requested withdrawal, and returns its generated Withdrawal_ID.
-- ============================================================================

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

-- ============================================================================
-- PROGRAM 4: STORED PROCEDURE - VERIFY DATA USAGE
-- Validates the requested status. Before approval, all included dataset items
-- must have valid consent. Updates permission and usage status accordingly.
-- ============================================================================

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

-- ============================================================================
-- PROGRAM 7: TRIGGER 1 - VALIDATE ACTIVATION OF DATA USAGE
-- A usage record cannot change to Active unless:
-- 1. Permission verification is Approved.
-- 2. The related dataset is Active.
-- 3. Every included item has valid consent.
-- ============================================================================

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

-- ============================================================================
-- PROGRAM 8: TRIGGER 2 - AUDIT EFFECTIVE CONSENT WITHDRAWAL
-- When a withdrawal becomes Effective with an effective date today or earlier:
-- 1. Mark the related consent as Withdrawn.
-- 2. Insert a system_event.
-- 3. Insert an audit_record linked to that event.
-- ============================================================================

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

-- ============================================================================
-- PHASE 4 OBJECT CREATION CHECK
-- These statements list the stored functions, procedures and triggers created.
-- ============================================================================

SHOW FUNCTION STATUS
WHERE Db = 'DataRights';

SHOW PROCEDURE STATUS
WHERE Db = 'DataRights';

SHOW TRIGGERS FROM DataRights;

-- ============================================================================
-- TESTING SECTION
-- Run each test separately after the object-creation section succeeds.
-- The transaction examples end with ROLLBACK to preserve the sample data.
-- ============================================================================

-- TEST 1: Dataset consent coverage cursor.
-- Expected for the supplied Phase 3 sample: Dataset 1 has 1 included item,
-- 1 valid-consent item, 1 owner, and review_result = CONSENT COVERED.
-- CALL sp_cursor_dataset_consent_report(NULL, @dataset_rows);
-- SELECT @dataset_rows AS datasets_processed;

-- TEST 2: Owner compensation cursor.
-- Expected for the supplied Phase 3 sample: Rahul Sharma has an approved
-- compensation amount of INR 5000; paid_amount is 0.
-- CALL sp_cursor_owner_compensation_report(NULL, @owner_rows, @total_paid);
-- SELECT @owner_rows AS owners_processed, @total_paid AS total_paid_amount;

-- TEST 3: Submit a withdrawal request safely.
-- START TRANSACTION;
-- CALL sp_submit_consent_withdrawal(
--     1, 'Owner requested withdrawal review', @new_withdrawal_id
-- );
-- SELECT @new_withdrawal_id AS new_withdrawal_id;
-- SELECT * FROM consent_withdrawal WHERE consent_id = 1;
-- ROLLBACK;

-- TEST 4: Verify data usage safely.
-- The first call sets the usage to Pending/Proposed.
-- The second call should approve it if consent coverage is valid.
-- START TRANSACTION;
-- CALL sp_verify_data_usage(1, 'Pending', @message);
-- SELECT @message AS pending_result;
-- CALL sp_verify_data_usage(1, 'Approved', @message);
-- SELECT @message AS approval_result;
-- SELECT usage_id, permission_verification_status, usage_status
-- FROM data_usage_record WHERE usage_id = 1;
-- ROLLBACK;

-- TEST 5: Consent validity function.
-- For the unchanged Phase 3 sample, consent 1 should currently return 1.
-- SELECT fn_consent_is_valid(1) AS consent_1_is_valid;

-- TEST 6: Valid-consent item count function.
-- For the unchanged Phase 3 sample, dataset 1 should return 1.
-- SELECT fn_valid_consent_item_count(1) AS dataset_1_valid_consent_items;

-- TEST 7: Trigger 1 - demonstrate rejection of invalid activation.
-- Run this test separately. The final UPDATE is EXPECTED TO FAIL with
-- SQLSTATE 45000 because permission verification is Pending.
-- START TRANSACTION;
-- UPDATE data_usage_record
-- SET permission_verification_status = 'Pending',
--     verification_date = NULL,
--     usage_status = 'Proposed'
-- WHERE usage_id = 1;
-- UPDATE data_usage_record
-- SET usage_status = 'Active'
-- WHERE usage_id = 1;
-- ROLLBACK;

-- TEST 8: Trigger 2 - demonstrate effective withdrawal and audit.
-- Run this test separately. Before ROLLBACK, consent should become Withdrawn
-- and one system_event plus one audit_record should be created.
-- START TRANSACTION;
-- UPDATE consent_withdrawal
-- SET withdrawal_status = 'Effective',
--     effective_date = CURRENT_DATE()
-- WHERE withdrawal_id = 1;
-- SELECT consent_id, consent_status
-- FROM consent_agreement WHERE consent_id = 1;
-- SELECT * FROM system_event
-- WHERE event_type = 'CONSENT_WITHDRAWAL_EFFECTIVE';
-- SELECT ar.*
-- FROM audit_record AS ar
-- JOIN system_event AS se ON se.event_id = ar.event_id
-- WHERE se.event_type = 'CONSENT_WITHDRAWAL_EFFECTIVE';
-- ROLLBACK;

-- END OF PHASE 4
