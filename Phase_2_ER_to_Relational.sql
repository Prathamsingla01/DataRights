/*
===============================================================================
PROJECT: DataRights
FILE: Phase_2_ER_to_Relational.sql
DATABASE: DataRights
MYSQL VERSION: MySQL 8.0+
ENGINE: InnoDB

PHASE 2 PURPOSE
---------------
Convert the DataRights ER model into relational tables.

This script creates the 16 relations in dependency order:
1. data_owner
2. data_owner_phone
3. data_item
4. dataset
5. dataset_tag
6. dataset_item
7. license
8. consent_agreement
9. ai_organization
10. training_project
11. ai_model
12. data_usage_record
13. consent_withdrawal
14. compensation_record
15. system_event
16. audit_record

IMPORTANT DESIGN NOTE
---------------------
The Phase 3 normalization report corrects the initial ER mapping by removing
owner_id from consent_agreement. The owner of a consent is determined through:
consent_agreement.data_item_id -> data_item.owner_id.

This avoids storing the same ownership fact twice. The schema below uses this
corrected relationship so that the database created now is compatible with
the final Phase 3 sample-data and Phase 4 stored-program scripts.

Run Phase 1 first. Then run this file once in MySQL Workbench.
===============================================================================
*/

-- STEP 1: Select the database created in Phase 1.
CREATE DATABASE IF NOT EXISTS DataRights;
USE DataRights;


/* ---------------------------------------------------------------------------
   TABLE 1: DATA_OWNER
   Stores individuals or organizations that own/control registered data.
   --------------------------------------------------------------------------- */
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


/* ---------------------------------------------------------------------------
   TABLE 2: DATA_OWNER_PHONE
   Phone number is multivalued, so it is stored in a separate relation.
   Composite primary key: (owner_id, phone_number).
   --------------------------------------------------------------------------- */
CREATE TABLE IF NOT EXISTS data_owner_phone (
    owner_id BIGINT NOT NULL,
    phone_number VARCHAR(20) NOT NULL,

    PRIMARY KEY (owner_id, phone_number),

    CONSTRAINT fk_owner_phone_owner
        FOREIGN KEY (owner_id)
        REFERENCES data_owner(owner_id)
        ON DELETE CASCADE
) ENGINE=InnoDB;


/* ---------------------------------------------------------------------------
   TABLE 3: DATA_ITEM
   Every data item belongs to exactly one data owner.
   --------------------------------------------------------------------------- */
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


/* ---------------------------------------------------------------------------
   TABLE 4: DATASET
   Stores dataset metadata. Item_Count is derived from dataset_item and is
   therefore not stored as a redundant column.
   --------------------------------------------------------------------------- */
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


/* ---------------------------------------------------------------------------
   TABLE 5: DATASET_TAG
   Dataset tags are multivalued, so each tag is stored as a separate row.
   --------------------------------------------------------------------------- */
CREATE TABLE IF NOT EXISTS dataset_tag (
    dataset_id BIGINT NOT NULL,
    tag VARCHAR(100) NOT NULL,

    PRIMARY KEY (dataset_id, tag),

    CONSTRAINT fk_dataset_tag_dataset
        FOREIGN KEY (dataset_id)
        REFERENCES dataset(dataset_id)
        ON DELETE CASCADE
) ENGINE=InnoDB;


/* ---------------------------------------------------------------------------
   TABLE 6: DATASET_ITEM
   Resolves the M:N relationship between Data Item and Dataset.
   Relationship attributes are stored here.
   --------------------------------------------------------------------------- */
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


/* ---------------------------------------------------------------------------
   TABLE 7: LICENSE
   Stores the license conditions that can be applied to consent agreements.
   --------------------------------------------------------------------------- */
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


/* ---------------------------------------------------------------------------
   TABLE 8: CONSENT_AGREEMENT
   Each consent governs one data item and follows one license.
   The data item's owner is obtained through data_item.owner_id; owner_id is
   intentionally not duplicated in this table.
   --------------------------------------------------------------------------- */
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


/* ---------------------------------------------------------------------------
   TABLE 9: AI_ORGANIZATION
   Stores organizations responsible for AI projects and models.
   --------------------------------------------------------------------------- */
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


/* ---------------------------------------------------------------------------
   TABLE 10: TRAINING_PROJECT
   Every training project belongs to one AI organization.
   --------------------------------------------------------------------------- */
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


/* ---------------------------------------------------------------------------
   TABLE 11: AI_MODEL
   Every AI model belongs to one training project.
   --------------------------------------------------------------------------- */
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


/* ---------------------------------------------------------------------------
   TABLE 12: DATA_USAGE_RECORD
   Associative business-event table linking a Dataset and an AI Model.
   --------------------------------------------------------------------------- */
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


/* ---------------------------------------------------------------------------
   TABLE 13: CONSENT_WITHDRAWAL
   Each withdrawal record refers to one existing consent agreement.
   --------------------------------------------------------------------------- */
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


/* ---------------------------------------------------------------------------
   TABLE 14: COMPENSATION_RECORD
   Every compensation record identifies one usage and one receiving owner.
   --------------------------------------------------------------------------- */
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


/* ---------------------------------------------------------------------------
   TABLE 15: SYSTEM_EVENT
   Supporting entity that records significant system events.
   --------------------------------------------------------------------------- */
CREATE TABLE IF NOT EXISTS system_event (
    event_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    event_type VARCHAR(100) NOT NULL,
    event_date_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    actor_reference VARCHAR(200) NOT NULL,
    affected_record_type VARCHAR(100) NOT NULL,
    affected_record_id BIGINT NOT NULL,
    event_result VARCHAR(100) NOT NULL
) ENGINE=InnoDB;


/* ---------------------------------------------------------------------------
   TABLE 16: AUDIT_RECORD
   Each audit record references one system event.
   --------------------------------------------------------------------------- */
CREATE TABLE IF NOT EXISTS audit_record (
    audit_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    event_id BIGINT NOT NULL,
    action_description TEXT NOT NULL,

    CONSTRAINT fk_audit_event
        FOREIGN KEY (event_id) REFERENCES system_event(event_id)
) ENGINE=InnoDB;


/* ---------------------------------------------------------------------------
   FINAL VERIFICATION
   ---------------------------------------------------------------------------
   SHOW TABLES should list all 16 DataRights relations.
   The tables are intentionally empty. Sample rows are inserted in Phase 3.
*/
SELECT DATABASE() AS selected_database;

SHOW TABLES;

SELECT COUNT(*) AS total_tables
FROM information_schema.tables
WHERE table_schema = 'DataRights'
  AND table_type = 'BASE TABLE';


/*
PHASE 2 COMPLETION CHECKLIST
[ ] DataRights selected.
[ ] All 16 relational tables created.
[ ] Primary keys and foreign keys created.
[ ] Multivalued attributes separated into data_owner_phone and dataset_tag.
[ ] M:N relationships resolved through dataset_item and data_usage_record.
[ ] Derived Item_Count not stored redundantly.
[ ] Tables verified using SHOW TABLES.

NEXT PHASE:
Phase 3 will document normalization, insert sample records, demonstrate JOINs,
and verify constraints and relationships.
===============================================================================
*/
