/*
===============================================================================
PROJECT: DataRights
FILE: Phase_3_Normalization_and_Sample_Data.sql
DATABASE: DataRights
MYSQL VERSION: MySQL 8.0+

PHASE 3 PURPOSE
---------------
1. Document the normalization decisions from the Phase 3 report.
2. Insert the report's sample records into the 16 tables created in Phase 2.
3. Verify table contents and demonstrate the relationships using JOINs.
4. Provide optional constraint tests.

IMPORTANT
---------
- Run Phase 2 first. This script DOES NOT create or drop tables.
- This script assumes the DataRights tables are empty.
- Run this sample-data section only once. Running it again will cause duplicate
  primary-key / unique-key errors.
- The owner_id, data_item_id, dataset_id, license_id, and other generated IDs
  in the report's sample records are expected to begin at 1 in a fresh database.
- The final Phase 3 schema removes owner_id from consent_agreement. The owner
  is found through consent_agreement.data_item_id -> data_item.owner_id.
===============================================================================
*/

-- STEP 1: Select the database created in Phase 1 and tables created in Phase 2.
USE DataRights;

-- Confirm that the correct database is selected.
SELECT DATABASE() AS selected_database;

-- STEP 2: NORMALIZATION NOTES
-- 1NF: Store each value atomically. Phone numbers and dataset tags are moved
--      into separate rows in data_owner_phone and dataset_tag.
-- 2NF: Remove partial dependencies from relations with composite keys.
--      dataset_item stores attributes of the Dataset-Data Item relationship.
-- 3NF: Remove transitive/redundant facts. consent_agreement does not repeat
--      owner_id because the owner is determined through data_item.
-- BCNF: Each determinant in the final component relations is a candidate key
--       under the functional dependencies documented in the Phase 3 report.
--
-- Important multivalued / M:N decompositions:
-- data_owner_phone  : one row per owner phone number
-- dataset_tag       : one row per dataset tag
-- dataset_item      : resolves Dataset <-> Data Item (M:N)
-- data_usage_record : records Dataset <-> AI Model usage events
--
-- The Phase 3 report treats U_DataRights as a conceptual attribute inventory.
-- It does not claim one minimal candidate key for a universal joined row,
-- because independent 1:M and M:N branches can multiply rows. Candidate keys
-- are therefore considered for each actual component relation.

-- STEP 3: INSERT THE PHASE 3 SAMPLE RECORDS
-- Parent rows are inserted before child rows to satisfy foreign keys.
-- A transaction keeps the sample-data insertion together.
START TRANSACTION;

-- 1. Data owner
INSERT INTO data_owner
(owner_id, owner_type, first_name, last_name, email, registration_date, owner_status)
VALUES
(1, 'Individual', 'Rahul', 'Sharma', 'rahul@example.com', '2026-01-10', 'Active');

-- 2. Two phone numbers for the same owner (multivalued attribute)
INSERT INTO data_owner_phone (owner_id, phone_number)
VALUES
(1, '9876543210'),
(1, '9876543211');

-- 3. Data item owned by Rahul Sharma
INSERT INTO data_item
(owner_id, data_title, data_type, description, source_reference,
 creation_date, registration_date, sensitivity_level)
VALUES
(1, 'Training Image Dataset Sample', 'Image',
 'Images registered for AI training purposes', 'SRC-IMG-001',
 '2025-12-01', '2026-01-15', 'Public');

-- 4. Dataset
INSERT INTO dataset
(dataset_name, dataset_description, dataset_purpose, dataset_modality,
 dataset_version, creation_date, dataset_status)
VALUES
('Image Dataset Alpha', 'Sample image dataset for AI research',
 'Computer vision training', 'Image', '1.0', '2026-01-20', 'Active');

-- 5. Two tags for the dataset (multivalued attribute)
INSERT INTO dataset_tag (dataset_id, tag)
VALUES
(1, 'Computer Vision'),
(1, 'AI Training');

-- 6. Link the dataset and data item (M:N associative relation)
INSERT INTO dataset_item
(dataset_id, data_item_id, inclusion_date, inclusion_status,
 item_role, dataset_item_version)
VALUES
(1, 1, '2026-01-21', 'Included', 'Training Image', '1.0');

-- 7. License
INSERT INTO license
(license_name, license_version, commercial_use_allowed,
 modification_allowed, attribution_required, license_description, license_status)
VALUES
('Creative Commons Attribution', '4.0', TRUE, TRUE, TRUE,
 'Sample license for permitted data usage', 'Active');

-- 8. Consent agreement
-- Notice: owner_id is not stored here; it is derived through data_item.
INSERT INTO consent_agreement
(data_item_id, license_id, consent_date, permitted_purpose,
 commercial_use_permission, attribution_required, modification_permission,
 valid_from, valid_until, consent_status)
VALUES
(1, 1, '2026-01-25', 'AI model training and research',
 TRUE, TRUE, TRUE, '2026-01-25', '2027-01-25', 'Active');

-- 9. AI organization
INSERT INTO ai_organization
(organization_name, organization_type, registration_country, contact_email,
 registration_date, organization_status)
VALUES
('TechAI Solutions', 'AI Development Company', 'India',
 'contact@techai.example', '2025-11-01', 'Active');

-- 10. Training project
INSERT INTO training_project
(organization_id, project_name, project_description, intended_purpose,
 start_date, end_date, project_status)
VALUES
(1, 'Vision AI Project', 'AI project for image recognition',
 'Image classification', '2026-02-01', '2026-12-31', 'Active');

-- 11. AI model
INSERT INTO ai_model
(project_id, model_name, model_version, model_type, development_date,
 model_status, intended_function)
VALUES
(1, 'VisionNet', '1.0', 'CNN', '2026-02-10', 'Development',
 'Image classification and recognition');

-- 12. Data usage record
-- Active usage is allowed because permission_verification_status is Approved.
INSERT INTO data_usage_record
(dataset_id, model_id, usage_date, usage_purpose, dataset_version_used,
 permission_verification_status, verification_date, usage_status, restriction_notes)
VALUES
(1, 1, '2026-03-01 10:00:00', 'Training image classification model',
 '1.0', 'Approved', '2026-03-01 09:30:00', 'Active',
 'Attribution must be maintained');

-- 13. Consent withdrawal request (not yet effective)
INSERT INTO consent_withdrawal
(consent_id, request_date, effective_date, withdrawal_reason, withdrawal_status)
VALUES
(1, '2026-06-01', NULL, 'Owner requested review of consent', 'Requested');

-- 14. Compensation record
INSERT INTO compensation_record
(usage_id, owner_id, compensation_type, amount, currency, due_date,
 payment_date, compensation_status)
VALUES
(1, 1, 'Data Usage Compensation', 5000.00, 'INR',
 '2026-06-30', NULL, 'Approved');

-- 15. System event
INSERT INTO system_event
(event_type, event_date_time, actor_reference, affected_record_type,
 affected_record_id, event_result)
VALUES
('DATA_USAGE_APPROVED', '2026-03-01 09:30:00', 'ADMIN-001',
 'DATA_USAGE_RECORD', 1, 'SUCCESS');

-- 16. Audit record linked to the system event
INSERT INTO audit_record (event_id, action_description)
VALUES
(1, 'Data usage permission verified and approved');

-- Save all sample records.
COMMIT;

-- STEP 4: VERIFY THAT SAMPLE DATA WAS INSERTED
-- Expected: 1 row in each main table; 2 rows in data_owner_phone and dataset_tag.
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

-- STEP 5: JOIN QUERIES TO DEMONSTRATE RELATIONSHIPS

-- 5.1 Owner and the data item registered by that owner.
SELECT o.owner_id, o.first_name, o.last_name, d.data_title
FROM data_owner AS o
JOIN data_item AS d ON o.owner_id = d.owner_id;

-- 5.2 Dataset and the data items included in it.
SELECT ds.dataset_name, di.data_title, dsi.inclusion_status
FROM dataset AS ds
JOIN dataset_item AS dsi ON ds.dataset_id = dsi.dataset_id
JOIN data_item AS di ON dsi.data_item_id = di.data_item_id;

-- 5.3 AI organization, its project, and the model developed by that project.
SELECT ao.organization_name, tp.project_name, am.model_name
FROM ai_organization AS ao
JOIN training_project AS tp ON ao.organization_id = tp.organization_id
JOIN ai_model AS am ON tp.project_id = am.project_id;

-- 5.4 Dataset usage and any compensation associated with that usage.
SELECT dur.usage_id, ds.dataset_name, am.model_name, cr.amount, cr.currency
FROM data_usage_record AS dur
JOIN dataset AS ds ON dur.dataset_id = ds.dataset_id
JOIN ai_model AS am ON dur.model_id = am.model_id
LEFT JOIN compensation_record AS cr ON dur.usage_id = cr.usage_id;

-- 5.5 Consent and its data owner, using the normalized relationship.
SELECT ca.consent_id, o.owner_id, o.first_name, o.last_name,
       di.data_title, ca.consent_status
FROM consent_agreement AS ca
JOIN data_item AS di ON ca.data_item_id = di.data_item_id
JOIN data_owner AS o ON di.owner_id = o.owner_id;

-- STEP 6: OPTIONAL CONSTRAINT TESTS
-- These statements are intentionally commented out because they are expected
-- to FAIL. Uncomment and execute each test separately to demonstrate that
-- primary-key and foreign-key constraints protect the database.

-- TEST A: Duplicate primary key (expected duplicate-key error).
-- INSERT INTO data_owner
-- (owner_id, owner_type, first_name, last_name, email, registration_date, owner_status)
-- VALUES
-- (1, 'Individual', 'Test', 'User', 'test@example.com', '2026-01-01', 'Active');

-- TEST B: Foreign key references a non-existent owner (expected FK error).
-- INSERT INTO data_item
-- (owner_id, data_title, data_type, registration_date, sensitivity_level)
-- VALUES
-- (9999, 'Invalid Item', 'Image', '2026-01-01', 'Public');

-- STEP 7: FINAL DATABASE AND TABLE CHECK
SELECT DATABASE() AS selected_database;
SHOW TABLES;

-- END OF PHASE 3
