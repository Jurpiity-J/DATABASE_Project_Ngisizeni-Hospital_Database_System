-- =========================================
-- NGISIZENI PUBLIC HOSPITAL
-- CMPG311 - PHASE 3: PHYSICAL DESIGN
-- FINAL UPDATED SCRIPT
-- =========================================

SET SERVEROUTPUT ON;

-- =========================================
-- BLOCK 1: DROP STATEMENTS / CLEANUP
-- =========================================

BEGIN
   FOR tr IN (
      SELECT trigger_name
      FROM user_triggers
      WHERE trigger_name IN (
         'TRG_BED_OCCUPIED',
         'TRG_BED_AVAILABLE',
         'TRG_AUTO_INVOICE',
         'TRG_NO_DOUBLE_BOOKING',
         'TRG_CHECK_STOCK',
         'TRG_UPDATE_STOCK'
      )
   ) LOOP
      EXECUTE IMMEDIATE 'DROP TRIGGER ' || tr.trigger_name;
   END LOOP;
END;
/

BEGIN
   FOR p IN (
      SELECT object_name
      FROM user_objects
      WHERE object_type = 'PROCEDURE'
      AND object_name IN (
         'SP_ADMIT_PATIENT',
         'SP_DISCHARGE_PATIENT',
         'SP_RESOLVE_FEEDBACK',
         'SP_RECORD_PAYMENT'
      )
   ) LOOP
      EXECUTE IMMEDIATE 'DROP PROCEDURE ' || p.object_name;
   END LOOP;
END;
/

BEGIN
   FOR v IN (
      SELECT view_name
      FROM user_views
      WHERE view_name IN (
         'VW_BED_AVAILABILITY',
         'VW_PATIENT_SUMMARY',
         'VW_CURRENT_ADMISSIONS',
         'VW_DOCTOR_WORKLOAD',
         'VW_LOW_STOCK_ALERT',
         'VW_OUTSTANDING_INVOICES',
         'VW_PRESCRIPTION_STATUS',
         'VW_PATIENT_TRANSFER_HISTORY',
         'VW_FEEDBACK_SUMMARY',
         'VW_STAFF_SUMMARY',
         'VW_INVOICE_BREAKDOWN'
      )
   ) LOOP
      EXECUTE IMMEDIATE 'DROP VIEW ' || v.view_name;
   END LOOP;
END;
/

BEGIN
   FOR t IN (
      SELECT table_name
      FROM user_tables
      WHERE table_name IN (
         'PAYMENT',
         'INVOICE_LINE',
         'INVOICE',
         'FEEDBACK',
         'TRANSFER',
         'ADMISSION',
         'MED_SUPPLIER',
         'PRESC_MED',
         'MEDICATION',
         'SUPPLIER',
         'PRESCRIPTION',
         'TREATMENT',
         'APPOINTMENT',
         'MEDICAL_RECORD',
         'STAFF',
         'DOCTOR',
         'PATIENT',
         'BED',
         'WARD'
      )
   ) LOOP
      EXECUTE IMMEDIATE 'DROP TABLE ' || t.table_name || ' CASCADE CONSTRAINTS';
   END LOOP;
END;
/

BEGIN
   FOR s IN (
      SELECT sequence_name
      FROM user_sequences
      WHERE sequence_name IN (
         'SEQ_PATIENT',
         'SEQ_DOCTOR',
         'SEQ_WARD',
         'SEQ_BED',
         'SEQ_STAFF',
         'SEQ_FEEDBACK',
         'SEQ_MEDICAL_RECORD',
         'SEQ_APPOINTMENT',
         'SEQ_TREATMENT',
         'SEQ_PRESCRIPTION',
         'SEQ_MEDICATION',
         'SEQ_SUPPLIER',
         'SEQ_ADMISSION',
         'SEQ_TRANSFER',
         'SEQ_INVOICE',
         'SEQ_INVOICE_LINE',
         'SEQ_PAYMENT',

         'SEQ_PATIENT_ID',
         'SEQ_APPOINTMENT_ID',
         'SEQ_INVOICE_ID',
         'SEQ_PRESCRIPTION_ID',
         'SEQ_PAYMENT_ID',
         'SEQ_FEEDBACK_ID',
         'SEQ_TREATMENT_ID',
         'SEQ_ADMISSION_ID'
      )
   ) LOOP
      EXECUTE IMMEDIATE 'DROP SEQUENCE ' || s.sequence_name;
   END LOOP;
END;
/

-- =========================================
-- BLOCK 2: CREATE TABLES
-- =========================================

CREATE TABLE Ward (
    ward_id   NUMBER PRIMARY KEY,
    ward_name VARCHAR2(50) NOT NULL,
    capacity  NUMBER NOT NULL CHECK (capacity > 0),
    ward_type VARCHAR2(30) NOT NULL CHECK (
        ward_type IN ('medical', 'surgical', 'pediatric', 'maternity', 'emergency')
    )
);

CREATE TABLE Bed (
    bed_id     NUMBER PRIMARY KEY,
    ward_id    NUMBER NOT NULL,
    bed_number VARCHAR2(10) UNIQUE NOT NULL,
    bed_status VARCHAR2(20) DEFAULT 'available' NOT NULL CHECK (
        bed_status IN ('available', 'occupied', 'maintenance')
    ),
    CONSTRAINT fk_bed_ward
        FOREIGN KEY (ward_id) REFERENCES Ward(ward_id)
);

CREATE TABLE Patient (
    patient_id   NUMBER PRIMARY KEY,
    first_name   VARCHAR2(50) NOT NULL,
    last_name    VARCHAR2(50) NOT NULL,
    date_of_birth DATE,
    gender        VARCHAR2(10) CHECK (gender IN ('male', 'female', 'other')),
    id_number     VARCHAR2(20) UNIQUE,
    phone         VARCHAR2(20),
    email         VARCHAR2(100) UNIQUE,
    blood_type    VARCHAR2(5),
    allergies     VARCHAR2(300),
    medical_aid   VARCHAR2(100),
    emergency_contact_name  VARCHAR2(100),
    emergency_contact_phone VARCHAR2(20)
);

CREATE TABLE Doctor (
    doctor_id      NUMBER PRIMARY KEY,
    first_name     VARCHAR2(50) NOT NULL,
    last_name      VARCHAR2(50) NOT NULL,
    specialization VARCHAR2(80) NOT NULL,
    email          VARCHAR2(100) UNIQUE,
    phone          VARCHAR2(20),
    department     VARCHAR2(80)
);

CREATE TABLE Staff (
    staff_id       NUMBER PRIMARY KEY,
    first_name     VARCHAR2(50) NOT NULL,
    last_name      VARCHAR2(50) NOT NULL,
    role           VARCHAR2(50) NOT NULL,
    department     VARCHAR2(80),
    phone          VARCHAR2(20),
    email          VARCHAR2(100) UNIQUE,
    schedule       VARCHAR2(200),
    login_username VARCHAR2(50) UNIQUE,
    password_hash  VARCHAR2(100) NOT NULL,
    access_level   VARCHAR2(20) DEFAULT 'user' CHECK (
        access_level IN ('admin', 'doctor', 'nurse', 'pharmacist', 'receptionist', 'user')
    ),
    hire_date      DATE DEFAULT SYSDATE
);

CREATE TABLE Medical_Record (
    record_id   NUMBER PRIMARY KEY,
    patient_id  NUMBER NOT NULL,
    record_date DATE DEFAULT SYSDATE NOT NULL,
    notes       VARCHAR2(500),
    created_by  VARCHAR2(100),
    CONSTRAINT fk_record_patient
        FOREIGN KEY (patient_id) REFERENCES Patient(patient_id)
);

CREATE TABLE Appointment (
    appointment_id    NUMBER PRIMARY KEY,
    patient_id        NUMBER NOT NULL,
    doctor_id         NUMBER NOT NULL,
    appointment_date  DATE NOT NULL,
    appointment_time  VARCHAR2(10),
    duration_minutes  NUMBER CHECK (duration_minutes > 0),
    status            VARCHAR2(20) DEFAULT 'scheduled' NOT NULL CHECK (
        status IN ('scheduled', 'completed', 'cancelled', 'missed')
    ),
    reason             VARCHAR2(200),
    consultation_notes VARCHAR2(500),
    follow_up_required VARCHAR2(3) CHECK (
        follow_up_required IN ('yes', 'no')
    ),
    CONSTRAINT fk_appointment_patient
        FOREIGN KEY (patient_id) REFERENCES Patient(patient_id),
    CONSTRAINT fk_appointment_doctor
        FOREIGN KEY (doctor_id) REFERENCES Doctor(doctor_id)
);

CREATE TABLE Treatment (
    treatment_id   NUMBER PRIMARY KEY,
    patient_id     NUMBER NOT NULL,
    doctor_id      NUMBER NOT NULL,
    diagnosis      VARCHAR2(200) NOT NULL,
    treatment_plan VARCHAR2(500),
    start_date     DATE NOT NULL,
    end_date       DATE,
    CONSTRAINT fk_treatment_patient
        FOREIGN KEY (patient_id) REFERENCES Patient(patient_id),
    CONSTRAINT fk_treatment_doctor
        FOREIGN KEY (doctor_id) REFERENCES Doctor(doctor_id),
    CONSTRAINT chk_treatment_dates
        CHECK (end_date IS NULL OR end_date >= start_date)
);

CREATE TABLE Prescription (
    prescription_id NUMBER PRIMARY KEY,
    treatment_id    NUMBER NOT NULL,
    date_issued     DATE DEFAULT SYSDATE NOT NULL,
    status          VARCHAR2(20) DEFAULT 'issued' CHECK (
        status IN ('issued', 'dispensed', 'completed')
    ),
    duration_days   NUMBER CHECK (duration_days > 0),
    notes           VARCHAR2(300),
    CONSTRAINT fk_prescription_treatment
        FOREIGN KEY (treatment_id) REFERENCES Treatment(treatment_id)
);

CREATE TABLE Medication (
    med_id        NUMBER PRIMARY KEY,
    name          VARCHAR2(80) NOT NULL,
    category      VARCHAR2(50),
    batch_number  VARCHAR2(50),
    description   VARCHAR2(300),
    unit_price    NUMBER(10,2) NOT NULL CHECK (unit_price >= 0),
    stock_level   NUMBER DEFAULT 0 CHECK (stock_level >= 0),
    reorder_level NUMBER DEFAULT 10 CHECK (reorder_level >= 0),
    expiry_date   DATE
);

CREATE TABLE Presc_Med (
    prescription_id NUMBER NOT NULL,
    med_id          NUMBER NOT NULL,
    presc_date      DATE DEFAULT SYSDATE NOT NULL,
    quantity        NUMBER NOT NULL CHECK (quantity > 0),
    dosage          VARCHAR2(50),
    frequency       VARCHAR2(50),
    CONSTRAINT pk_presc_med
        PRIMARY KEY (prescription_id, med_id),
    CONSTRAINT fk_prescmed_prescription
        FOREIGN KEY (prescription_id) REFERENCES Prescription(prescription_id),
    CONSTRAINT fk_prescmed_medication
        FOREIGN KEY (med_id) REFERENCES Medication(med_id)
);

CREATE TABLE Supplier (
    supplier_id NUMBER PRIMARY KEY,
    first_name  VARCHAR2(50) NOT NULL,
    last_name   VARCHAR2(50) NOT NULL,
    company     VARCHAR2(100),
    phone       VARCHAR2(20),
    email       VARCHAR2(100) UNIQUE
);

CREATE TABLE Med_Supplier (
    supplier_id       NUMBER NOT NULL,
    med_id            NUMBER NOT NULL,
    supply_date       DATE DEFAULT SYSDATE NOT NULL,
    quantity_supplied NUMBER CHECK (quantity_supplied > 0),
    CONSTRAINT pk_med_supplier
        PRIMARY KEY (supplier_id, med_id),
    CONSTRAINT fk_medsupplier_supplier
        FOREIGN KEY (supplier_id) REFERENCES Supplier(supplier_id),
    CONSTRAINT fk_medsupplier_medication
        FOREIGN KEY (med_id) REFERENCES Medication(med_id)
);

CREATE TABLE Admission (
    admission_id     NUMBER PRIMARY KEY,
    patient_id       NUMBER NOT NULL,
    bed_id           NUMBER NOT NULL,
    admission_date   DATE NOT NULL,
    discharge_date   DATE,
    admission_reason VARCHAR2(300),
    admission_type   VARCHAR2(20) DEFAULT 'general' CHECK (
        admission_type IN ('general', 'emergency', 'elective', 'maternity')
    ),
    CONSTRAINT fk_admission_patient
        FOREIGN KEY (patient_id) REFERENCES Patient(patient_id),
    CONSTRAINT fk_admission_bed
        FOREIGN KEY (bed_id) REFERENCES Bed(bed_id),
    CONSTRAINT chk_admission_dates
        CHECK (discharge_date IS NULL OR discharge_date >= admission_date)
);

CREATE TABLE Transfer (
    transfer_id     NUMBER PRIMARY KEY,
    admission_id    NUMBER NOT NULL,
    patient_id      NUMBER NOT NULL,
    from_ward_id    NUMBER NOT NULL,
    to_ward_id      NUMBER NOT NULL,
    transfer_date   DATE NOT NULL,
    transfer_reason VARCHAR2(200),
    CONSTRAINT fk_transfer_admission
        FOREIGN KEY (admission_id) REFERENCES Admission(admission_id),
    CONSTRAINT fk_transfer_patient
        FOREIGN KEY (patient_id) REFERENCES Patient(patient_id),
    CONSTRAINT fk_transfer_from_ward
        FOREIGN KEY (from_ward_id) REFERENCES Ward(ward_id),
    CONSTRAINT fk_transfer_to_ward
        FOREIGN KEY (to_ward_id) REFERENCES Ward(ward_id)
);

CREATE TABLE Invoice (
    invoice_id     NUMBER PRIMARY KEY,
    patient_id     NUMBER NOT NULL,
    admission_id   NUMBER NOT NULL,
    total_amount   NUMBER(10,2) DEFAULT 0 NOT NULL CHECK (total_amount >= 0),
    issue_date     DATE DEFAULT SYSDATE NOT NULL,
    due_date       DATE,
    invoice_status VARCHAR2(20) DEFAULT 'unpaid' CHECK (
        invoice_status IN ('unpaid', 'partially_paid', 'paid', 'waived')
    ),
    CONSTRAINT fk_invoice_patient
        FOREIGN KEY (patient_id) REFERENCES Patient(patient_id),
    CONSTRAINT fk_invoice_admission
        FOREIGN KEY (admission_id) REFERENCES Admission(admission_id)
);

CREATE TABLE Invoice_Line (
    invoice_line_id NUMBER PRIMARY KEY,
    invoice_id      NUMBER NOT NULL,
    charge_category VARCHAR2(30) NOT NULL CHECK (
        charge_category IN ('consultation', 'treatment', 'medication', 'ward', 'other')
    ),
    description     VARCHAR2(200),
    amount          NUMBER(10,2) NOT NULL CHECK (amount >= 0),
    CONSTRAINT fk_invoice_line_invoice
        FOREIGN KEY (invoice_id) REFERENCES Invoice(invoice_id)
);

CREATE TABLE Payment (
    payment_id       NUMBER PRIMARY KEY,
    invoice_id       NUMBER NOT NULL,
    payment_date     DATE DEFAULT SYSDATE NOT NULL,
    payment_method   VARCHAR2(30) NOT NULL CHECK (
        payment_method IN ('cash', 'card', 'medical_aid', 'eft')
    ),
    amount           NUMBER(10,2) NOT NULL CHECK (amount > 0),
    reference_number VARCHAR2(50),
    CONSTRAINT fk_payment_invoice
        FOREIGN KEY (invoice_id) REFERENCES Invoice(invoice_id)
);

CREATE TABLE Feedback (
    feedback_id          NUMBER PRIMARY KEY,
    patient_id           NUMBER NOT NULL,
    feedback_date        DATE DEFAULT SYSDATE NOT NULL,
    category             VARCHAR2(50) NOT NULL,
    comments             VARCHAR2(500) NOT NULL,
    response_status      VARCHAR2(20) DEFAULT 'pending' CHECK (
        response_status IN ('pending', 'reviewed', 'resolved', 'closed')
    ),
    resolution           VARCHAR2(300),
    resolved_by_staff_id NUMBER,
    resolution_date      DATE,
    CONSTRAINT fk_feedback_patient
        FOREIGN KEY (patient_id) REFERENCES Patient(patient_id),
    CONSTRAINT fk_feedback_staff
        FOREIGN KEY (resolved_by_staff_id) REFERENCES Staff(staff_id)
);

-- =========================================
-- BLOCK 3: CREATE SEQUENCES
-- =========================================

CREATE SEQUENCE seq_patient        START WITH 9  INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_doctor         START WITH 6  INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_ward           START WITH 6  INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_bed            START WITH 11 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_staff          START WITH 5  INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_feedback       START WITH 7  INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_medical_record START WITH 9  INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_appointment    START WITH 9  INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_treatment      START WITH 9  INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_prescription   START WITH 9  INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_medication     START WITH 11 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_supplier       START WITH 4  INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_admission      START WITH 8  INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_transfer       START WITH 3  INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_invoice        START WITH 8  INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_invoice_line   START WITH 21 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_payment        START WITH 6  INCREMENT BY 1 NOCACHE NOCYCLE;

-- =========================================
-- BLOCK 4: SAMPLE DATA - FOUNDATION
-- =========================================

INSERT INTO Ward VALUES (1, 'General Ward',    20, 'medical');
INSERT INTO Ward VALUES (2, 'Surgical Ward',   15, 'surgical');
INSERT INTO Ward VALUES (3, 'Emergency Ward',  10, 'emergency');
INSERT INTO Ward VALUES (4, 'Maternity Ward',  12, 'maternity');
INSERT INTO Ward VALUES (5, 'Pediatric Ward',  10, 'pediatric');

INSERT INTO Bed VALUES (1,  1, 'B101', 'available');
INSERT INTO Bed VALUES (2,  1, 'B102', 'occupied');
INSERT INTO Bed VALUES (3,  2, 'S201', 'available');
INSERT INTO Bed VALUES (4,  2, 'S202', 'maintenance');
INSERT INTO Bed VALUES (5,  3, 'E301', 'occupied');
INSERT INTO Bed VALUES (6,  3, 'E302', 'available');
INSERT INTO Bed VALUES (7,  4, 'M401', 'available');
INSERT INTO Bed VALUES (8,  4, 'M402', 'occupied');
INSERT INTO Bed VALUES (9,  5, 'P501', 'available');
INSERT INTO Bed VALUES (10, 5, 'P502', 'occupied');

INSERT INTO Patient VALUES (1, 'Nkosana', 'Ntombela', DATE '1985-03-12', 'male',   '8503121234081', '0711234567', 'nkosana@example.com', 'O+',  'Penicillin',  'Discovery', 'Mary Ntombela', '0729876543');
INSERT INTO Patient VALUES (2, 'Jane',    'Smith',    DATE '1992-07-25', 'female', '9207251234082', '0722345678', 'jane@example.com',    'A+',  NULL,          'Momentum',  'Tom Smith',     '0731234567');
INSERT INTO Patient VALUES (3, 'Thabo',   'Mokoena',  DATE '1978-11-05', 'male',   '7811051234083', '0733456789', 'thabo@example.com',   'B-',  'Aspirin',     NULL,        'Sonto Mokoena', '0741234567');
INSERT INTO Patient VALUES (4, 'Lerato',  'Dlamini',  DATE '1995-02-18', 'female', '9502181234084', '0744567890', 'lerato@example.com',  'AB+', NULL,          'Bonitas',   'Sipho Dlamini', '0751234567');
INSERT INTO Patient VALUES (5, 'Sipho',   'Nkosi',    DATE '1960-09-30', 'male',   '6009301234085', '0755678901', 'sipho@example.com',   'O-',  'Sulfa drugs', NULL,        'Busi Nkosi',    '0761234567');
INSERT INTO Patient VALUES (6, 'Amina',   'Patel',    DATE '2000-04-14', 'female', '0004141234086', '0766789012', 'amina@example.com',   'A-',  NULL,          'Medihelp',  'Raj Patel',     '0771234567');
INSERT INTO Patient VALUES (7, 'Peter',   'Mabena',   DATE '1975-12-22', 'male',   '7512221234087', '0777890123', 'peter@example.com',   'B+',  NULL,          NULL,        'Thandi Mabena', '0781234567');
INSERT INTO Patient VALUES (8, 'Naledi',  'Khumalo',  DATE '1988-06-08', 'female', '8806081234088', '0788901234', 'naledi@example.com',  'O+',  'Codeine',     'Fedhealth', 'Bonga Khumalo', '0791234567');

INSERT INTO Doctor VALUES (1, 'James',   'Adams',   'Cardiology',         'adams@hospital.com',   '0110001111', 'Cardiology');
INSERT INTO Doctor VALUES (2, 'Sarah',   'Brown',   'Surgery',            'brown@hospital.com',   '0110002222', 'Surgery');
INSERT INTO Doctor VALUES (3, 'Priya',   'Naidoo',  'Emergency Medicine', 'naidoo@hospital.com',  '0110003333', 'Emergency');
INSERT INTO Doctor VALUES (4, 'Thembi',  'Mthembu', 'Pediatrics',         'mthembu@hospital.com', '0110004444', 'Pediatrics');
INSERT INTO Doctor VALUES (5, 'Michael', 'Van Wyk', 'Obstetrics',         'vanwyk@hospital.com',  '0110005555', 'Maternity');

INSERT INTO Staff VALUES (1, 'Admin', 'User',  'System Administrator', 'IT',           '0110009999', 'admin@hospital.com',       'Mon-Fri 08:00-17:00', 'admin',  'HASH_ADMIN123', 'admin',        DATE '2024-01-01');
INSERT INTO Staff VALUES (2, 'Nurse', 'Smith', 'Head Nurse',           'General Ward', '0110008888', 'nurse.smith@hospital.com', 'Rotating shifts',     'nurse1', 'HASH_PASS123',  'nurse',        DATE '2024-02-15');
INSERT INTO Staff VALUES (3, 'Pharm', 'Doe',   'Pharmacist',           'Pharmacy',     '0110007777', 'pharm.doe@hospital.com',   'Mon-Fri 09:00-18:00', 'pharm1', 'HASH_PHARM123', 'pharmacist',   DATE '2024-03-01');
INSERT INTO Staff VALUES (4, 'Recep', 'Jones', 'Receptionist',         'Front Desk',   '0110006666', 'recep.jones@hospital.com', 'Mon-Fri 08:00-16:00', 'recep1', 'HASH_RECEP123', 'receptionist', DATE '2024-03-15');

COMMIT;

-- =========================================
-- BLOCK 5: SAMPLE DATA - CLINICAL
-- =========================================

INSERT INTO Medical_Record VALUES (1, 1, SYSDATE - 10, 'Flu symptoms, prescribed rest and Paracetamol',      'Dr Adams');
INSERT INTO Medical_Record VALUES (2, 2, SYSDATE - 5,  'Appendicitis confirmed via scan, pre-op notes',      'Dr Brown');
INSERT INTO Medical_Record VALUES (3, 3, SYSDATE - 3,  'High fever 39.5C, suspected viral infection',        'Dr Naidoo');
INSERT INTO Medical_Record VALUES (4, 4, SYSDATE - 1,  'Routine antenatal visit, 32 weeks',                  'Dr Van Wyk');
INSERT INTO Medical_Record VALUES (5, 5, SYSDATE - 7,  'Hypertension follow-up, adjusted medication dosage', 'Dr Adams');
INSERT INTO Medical_Record VALUES (6, 6, SYSDATE - 2,  'Asthma attack managed in emergency',                 'Dr Naidoo');
INSERT INTO Medical_Record VALUES (7, 7, SYSDATE - 4,  'Chest pain investigated, ECG normal',                'Dr Adams');
INSERT INTO Medical_Record VALUES (8, 8, SYSDATE,      'Post-surgical check, wound healing well',            'Dr Brown');

INSERT INTO Appointment VALUES (1, 1, 1, SYSDATE,     '09:00', 30, 'completed', 'Cardiology checkup',      'Patient stable, routine check completed', 'no');
INSERT INTO Appointment VALUES (2, 2, 2, SYSDATE - 1, '10:00', 45, 'completed', 'Surgery consultation',    'Appendicitis confirmed, surgery planned', 'yes');
INSERT INTO Appointment VALUES (3, 3, 3, SYSDATE + 1, '08:30', 30, 'scheduled', 'Emergency follow-up',     NULL, 'yes');
INSERT INTO Appointment VALUES (4, 4, 5, SYSDATE + 2, '11:00', 30, 'scheduled', 'Antenatal checkup',       NULL, 'yes');
INSERT INTO Appointment VALUES (5, 5, 1, SYSDATE - 2, '14:00', 30, 'completed', 'Hypertension review',     'Blood pressure improved', 'yes');
INSERT INTO Appointment VALUES (6, 6, 2, SYSDATE + 3, '09:30', 45, 'cancelled', 'Surgery review',          NULL, 'no');
INSERT INTO Appointment VALUES (7, 7, 3, SYSDATE,     '15:00', 30, 'scheduled', 'Chest pain assessment',   NULL, 'yes');
INSERT INTO Appointment VALUES (8, 8, 4, SYSDATE + 4, '10:30', 30, 'missed',    'Pediatric consultation',  NULL, 'no');

INSERT INTO Treatment VALUES (1, 1, 1, 'Influenza',             'Rest, fluids and Paracetamol 500mg',          SYSDATE - 10, SYSDATE - 3);
INSERT INTO Treatment VALUES (2, 2, 2, 'Acute Appendicitis',    'Laparoscopic appendectomy and observation',   SYSDATE - 5,  NULL);
INSERT INTO Treatment VALUES (3, 3, 3, 'Viral Fever',           'IV fluids, antipyretics and monitoring',      SYSDATE - 3,  NULL);
INSERT INTO Treatment VALUES (4, 4, 5, 'Antenatal Care',        'Routine prenatal vitamins and monitoring',    SYSDATE - 30, NULL);
INSERT INTO Treatment VALUES (5, 5, 1, 'Hypertension',          'Amlodipine 5mg daily, low-sodium diet',       SYSDATE - 60, NULL);
INSERT INTO Treatment VALUES (6, 6, 3, 'Asthma Exacerbation',   'Nebuliser, Inhaler and corticosteroids',      SYSDATE - 2,  NULL);
INSERT INTO Treatment VALUES (7, 7, 1, 'Chest Pain Assessment', 'ECG monitoring, aspirin therapy',             SYSDATE - 4,  SYSDATE - 1);
INSERT INTO Treatment VALUES (8, 8, 2, 'Post-Surgical Care',    'Wound care, antibiotics and pain management', SYSDATE - 5,  NULL);

INSERT INTO Prescription VALUES (1, 1, SYSDATE - 10, 'dispensed', 7,  'Take after meals');
INSERT INTO Prescription VALUES (2, 2, SYSDATE - 5,  'dispensed', 7,  'Post-op medication course');
INSERT INTO Prescription VALUES (3, 3, SYSDATE - 3,  'dispensed', 5,  'Continue until fever subsides');
INSERT INTO Prescription VALUES (4, 4, SYSDATE - 1,  'issued',    30, 'Prenatal supplement regime');
INSERT INTO Prescription VALUES (5, 5, SYSDATE - 7,  'dispensed', 30, 'Long-term hypertension management');
INSERT INTO Prescription VALUES (6, 6, SYSDATE - 2,  'dispensed', 7,  'Emergency asthma treatment');
INSERT INTO Prescription VALUES (7, 7, SYSDATE - 4,  'completed', 7,  'Short aspirin course');
INSERT INTO Prescription VALUES (8, 8, SYSDATE - 5,  'dispensed', 10, 'Post-surgical antibiotic course');

COMMIT;

-- =========================================
-- BLOCK 6: SAMPLE DATA - MEDICATION + SUPPLIER
-- =========================================

INSERT INTO Medication VALUES (1,  'Paracetamol',   'Analgesic',      'PARA-2027-A', 'Pain and fever relief',         22.50, 500, 50,  DATE '2027-06-30');
INSERT INTO Medication VALUES (2,  'Amoxicillin',   'Antibiotic',     'AMOX-2026-B', 'Broad-spectrum antibiotic',     85.00, 300, 30,  DATE '2026-12-31');
INSERT INTO Medication VALUES (3,  'Cough Syrup',   'Respiratory',    'COUG-2026-C', 'Cough and throat relief',       45.75, 150, 20,  DATE '2026-08-15');
INSERT INTO Medication VALUES (4,  'Salbutamol',    'Respiratory',    'SALB-2027-D', 'Asthma bronchodilator inhaler', 250.00,100, 15,  DATE '2027-03-01');
INSERT INTO Medication VALUES (5,  'Vitamin C',     'Supplement',     'VITC-2028-E', 'Immune system supplement',      18.00, 800, 100, DATE '2028-01-01');
INSERT INTO Medication VALUES (6,  'Amlodipine',    'Cardiovascular', 'AMLO-2027-F', 'Calcium channel blocker',       120.00,200, 25,  DATE '2027-09-30');
INSERT INTO Medication VALUES (7,  'Metronidazole', 'Antibiotic',     'METR-2026-G', 'Antiprotozoal antibiotic',      65.00, 180, 20,  DATE '2026-11-30');
INSERT INTO Medication VALUES (8,  'Folic Acid',    'Supplement',     'FOLI-2028-H', 'Prenatal supplement',           15.00, 600, 50,  DATE '2028-06-01');
INSERT INTO Medication VALUES (9,  'Ibuprofen',     'Analgesic',      'IBUP-2027-I', 'Anti-inflammatory pain relief', 30.00, 400, 40,  DATE '2027-04-15');
INSERT INTO Medication VALUES (10, 'Aspirin',       'Cardiovascular', 'ASPI-2027-J', 'Antiplatelet / pain relief',    12.00, 350, 30,  DATE '2027-07-31');

INSERT INTO Presc_Med VALUES (1, 1,  SYSDATE - 10, 20, '500mg',  'Every 6 hours');
INSERT INTO Presc_Med VALUES (1, 3,  SYSDATE - 10, 1,  '10ml',   'Every 8 hours');
INSERT INTO Presc_Med VALUES (2, 2,  SYSDATE - 5,  14, '500mg',  'Three times daily');
INSERT INTO Presc_Med VALUES (2, 9,  SYSDATE - 5,  10, '400mg',  'Twice daily with food');
INSERT INTO Presc_Med VALUES (3, 1,  SYSDATE - 3,  12, '500mg',  'Every 6 hours');
INSERT INTO Presc_Med VALUES (3, 5,  SYSDATE - 3,  7,  '1000mg', 'Once daily');
INSERT INTO Presc_Med VALUES (4, 8,  SYSDATE - 1,  30, '5mg',    'Once daily');
INSERT INTO Presc_Med VALUES (5, 6,  SYSDATE - 7,  30, '5mg',    'Once daily');
INSERT INTO Presc_Med VALUES (6, 4,  SYSDATE - 2,  1,  '2 puffs','Every 4 hours as needed');
INSERT INTO Presc_Med VALUES (7, 10, SYSDATE - 4,  7,  '150mg',  'Once daily');
INSERT INTO Presc_Med VALUES (8, 2,  SYSDATE - 5,  14, '500mg',  'Three times daily');
INSERT INTO Presc_Med VALUES (8, 7,  SYSDATE - 5,  10, '400mg',  'Twice daily');

INSERT INTO Supplier VALUES (1, 'Health', 'Supplies',     'HealthSupplies', '0110101010', 'supplier@health.com');
INSERT INTO Supplier VALUES (2, 'Medi',   'Distributors', 'MediDistrib',    '0110202020', 'medi@supplier.com');
INSERT INTO Supplier VALUES (3, 'Care',   'Pharma',       'CarePharma',     '0110303030', 'care@pharma.com');

INSERT INTO Med_Supplier VALUES (1, 1,  SYSDATE - 30, 1000);
INSERT INTO Med_Supplier VALUES (1, 3,  SYSDATE - 30, 500);
INSERT INTO Med_Supplier VALUES (1, 5,  SYSDATE - 20, 2000);
INSERT INTO Med_Supplier VALUES (2, 2,  SYSDATE - 15, 600);
INSERT INTO Med_Supplier VALUES (2, 4,  SYSDATE - 15, 200);
INSERT INTO Med_Supplier VALUES (2, 6,  SYSDATE - 10, 400);
INSERT INTO Med_Supplier VALUES (3, 7,  SYSDATE - 25, 300);
INSERT INTO Med_Supplier VALUES (3, 8,  SYSDATE - 25, 1000);
INSERT INTO Med_Supplier VALUES (3, 9,  SYSDATE - 5,  800);
INSERT INTO Med_Supplier VALUES (3, 10, SYSDATE - 5,  700);

COMMIT;

-- =========================================
-- BLOCK 7: SAMPLE DATA - ADMISSIONS, TRANSFERS, BILLING, FEEDBACK
-- =========================================

INSERT INTO Admission VALUES (1, 1, 2, SYSDATE - 10, SYSDATE - 3, 'Influenza complications',    'general');
INSERT INTO Admission VALUES (2, 2, 5, SYSDATE - 5,  NULL,        'Appendicitis surgery',       'elective');
INSERT INTO Admission VALUES (3, 3, 5, SYSDATE - 3,  NULL,        'High fever management',      'emergency');
INSERT INTO Admission VALUES (4, 4, 8, SYSDATE - 2,  NULL,        'Maternity - 32 weeks',       'maternity');
INSERT INTO Admission VALUES (5, 5, 2, SYSDATE - 7,  SYSDATE - 4, 'Hypertensive crisis',        'emergency');
INSERT INTO Admission VALUES (6, 6, 5, SYSDATE - 2,  SYSDATE - 1, 'Asthma management',          'emergency');
INSERT INTO Admission VALUES (7, 8, 3, SYSDATE - 5,  NULL,        'Post-appendectomy recovery', 'general');

INSERT INTO Transfer VALUES (1, 3, 3, 1, 3, SYSDATE - 2, 'Moved from General Ward to Emergency Ward for closer monitoring');
INSERT INTO Transfer VALUES (2, 5, 5, 3, 1, SYSDATE - 5, 'Transferred from Emergency Ward to General Ward after stabilisation');

INSERT INTO Invoice VALUES (1, 1, 1, 3500.00,  SYSDATE - 3, SYSDATE + 27, 'paid');
INSERT INTO Invoice VALUES (2, 2, 2, 12500.00, SYSDATE,     SYSDATE + 30, 'unpaid');
INSERT INTO Invoice VALUES (3, 3, 3, 2200.00,  SYSDATE,     SYSDATE + 30, 'unpaid');
INSERT INTO Invoice VALUES (4, 4, 4, 1800.00,  SYSDATE,     SYSDATE + 30, 'partially_paid');
INSERT INTO Invoice VALUES (5, 5, 5, 5000.00,  SYSDATE - 4, SYSDATE + 26, 'paid');
INSERT INTO Invoice VALUES (6, 6, 6, 1500.00,  SYSDATE - 1, SYSDATE + 29, 'paid');
INSERT INTO Invoice VALUES (7, 8, 7, 8000.00,  SYSDATE,     SYSDATE + 30, 'partially_paid');

INSERT INTO Invoice_Line VALUES (1, 1, 'ward',         'Ward stay',             1500.00);
INSERT INTO Invoice_Line VALUES (2, 1, 'consultation', 'Doctor consultation',   800.00);
INSERT INTO Invoice_Line VALUES (3, 1, 'medication',   'Medication issued',     1200.00);

INSERT INTO Invoice_Line VALUES (4, 2, 'treatment',    'Appendectomy surgery',  9500.00);
INSERT INTO Invoice_Line VALUES (5, 2, 'ward',         'Surgical ward stay',    2000.00);
INSERT INTO Invoice_Line VALUES (6, 2, 'medication',   'Post-op medication',    1000.00);

INSERT INTO Invoice_Line VALUES (7, 3, 'ward',         'Emergency ward stay',   1200.00);
INSERT INTO Invoice_Line VALUES (8, 3, 'treatment',    'Emergency monitoring',  700.00);
INSERT INTO Invoice_Line VALUES (9, 3, 'medication',   'Medication issued',     300.00);

INSERT INTO Invoice_Line VALUES (10, 4, 'ward',        'Maternity ward stay',   1000.00);
INSERT INTO Invoice_Line VALUES (11, 4, 'consultation','Antenatal consultation',800.00);

INSERT INTO Invoice_Line VALUES (12, 5, 'ward',        'Emergency admission',   2000.00);
INSERT INTO Invoice_Line VALUES (13, 5, 'treatment',   'Hypertension treatment',2500.00);
INSERT INTO Invoice_Line VALUES (14, 5, 'medication',  'Medication issued',     500.00);

INSERT INTO Invoice_Line VALUES (15, 6, 'ward',        'Emergency bed use',     700.00);
INSERT INTO Invoice_Line VALUES (16, 6, 'treatment',   'Asthma management',     500.00);
INSERT INTO Invoice_Line VALUES (17, 6, 'medication',  'Inhaler medication',    300.00);

INSERT INTO Invoice_Line VALUES (18, 7, 'ward',        'Recovery ward stay',    4000.00);
INSERT INTO Invoice_Line VALUES (19, 7, 'treatment',   'Post-surgical care',    2500.00);
INSERT INTO Invoice_Line VALUES (20, 7, 'medication',  'Antibiotics',           1500.00);

INSERT INTO Payment VALUES (1, 1, SYSDATE - 3, 'medical_aid', 3500.00, 'DISC-2025-001');
INSERT INTO Payment VALUES (2, 4, SYSDATE,     'cash',        800.00,  'CASH-2025-001');
INSERT INTO Payment VALUES (3, 5, SYSDATE - 4, 'eft',         5000.00, 'EFT-2025-001');
INSERT INTO Payment VALUES (4, 6, SYSDATE - 1, 'card',        1500.00, 'CARD-2025-001');
INSERT INTO Payment VALUES (5, 7, SYSDATE,     'medical_aid', 4000.00, 'FED-2025-001');

INSERT INTO Feedback VALUES (1, 1, SYSDATE - 5, 'Cleanliness',     'Ward was very clean and staff were helpful',     'resolved', 'Cleaning schedule updated',       1, SYSDATE - 2);
INSERT INTO Feedback VALUES (2, 2, SYSDATE - 3, 'Wait Time',       'Long wait for admission process',                'reviewed', 'Process improvement initiated',   NULL, NULL);
INSERT INTO Feedback VALUES (3, 3, SYSDATE - 1, 'Staff Attitude',  'Doctor was very professional and caring',         'pending',  NULL,                              NULL, NULL);
INSERT INTO Feedback VALUES (4, 4, SYSDATE - 7, 'Food Quality',    'Hospital food could be improved',                'reviewed', 'Menu review scheduled',           1, NULL);
INSERT INTO Feedback VALUES (5, 5, SYSDATE - 2, 'Communication',   'Clear explanation of treatment options',         'resolved', 'Patient satisfied',               2, SYSDATE - 1);
INSERT INTO Feedback VALUES (6, 6, SYSDATE - 4, 'Billing',         'Billing process was confusing',                  'reviewed', 'Additional billing guidance given',NULL, NULL);

COMMIT;

-- =========================================
-- BLOCK 8: VIEWS
-- =========================================

CREATE OR REPLACE VIEW vw_bed_availability AS
SELECT
    w.ward_id,
    w.ward_name,
    w.ward_type,
    w.capacity,
    COUNT(b.bed_id) AS total_beds,
    SUM(CASE WHEN b.bed_status = 'available' THEN 1 ELSE 0 END) AS available_beds,
    SUM(CASE WHEN b.bed_status = 'occupied' THEN 1 ELSE 0 END) AS occupied_beds,
    SUM(CASE WHEN b.bed_status = 'maintenance' THEN 1 ELSE 0 END) AS maintenance_beds
FROM Ward w
LEFT JOIN Bed b ON w.ward_id = b.ward_id
GROUP BY w.ward_id, w.ward_name, w.ward_type, w.capacity;

CREATE OR REPLACE VIEW vw_patient_summary AS
SELECT
    p.patient_id,
    p.first_name || ' ' || p.last_name AS patient_name,
    p.medical_aid,
    (SELECT COUNT(*) FROM Appointment a WHERE a.patient_id = p.patient_id) AS total_appointments,
    (SELECT COUNT(*) FROM Admission ad WHERE ad.patient_id = p.patient_id) AS total_admissions,
    NVL((SELECT SUM(i.total_amount) FROM Invoice i WHERE i.patient_id = p.patient_id), 0) AS total_billed,
    NVL((
        SELECT SUM(pay.amount)
        FROM Invoice i
        JOIN Payment pay ON i.invoice_id = pay.invoice_id
        WHERE i.patient_id = p.patient_id
    ), 0) AS total_paid,
    NVL((SELECT SUM(i.total_amount) FROM Invoice i WHERE i.patient_id = p.patient_id), 0)
    -
    NVL((
        SELECT SUM(pay.amount)
        FROM Invoice i
        JOIN Payment pay ON i.invoice_id = pay.invoice_id
        WHERE i.patient_id = p.patient_id
    ), 0) AS outstanding_balance
FROM Patient p;

CREATE OR REPLACE VIEW vw_current_admissions AS
SELECT
    p.patient_id,
    p.first_name || ' ' || p.last_name AS patient_name,
    p.blood_type,
    p.allergies,
    w.ward_name,
    w.ward_type,
    b.bed_number,
    ad.admission_date,
    ad.admission_reason,
    ad.admission_type,
    TRUNC(SYSDATE - ad.admission_date) AS days_admitted
FROM Admission ad
JOIN Patient p ON ad.patient_id = p.patient_id
JOIN Bed b ON ad.bed_id = b.bed_id
JOIN Ward w ON b.ward_id = w.ward_id
WHERE ad.discharge_date IS NULL;

CREATE OR REPLACE VIEW vw_doctor_workload AS
SELECT
    d.doctor_id,
    d.first_name || ' ' || d.last_name AS doctor_name,
    d.specialization,
    d.department,
    COUNT(a.appointment_id) AS total_appointments,
    SUM(CASE WHEN a.status = 'completed' THEN 1 ELSE 0 END) AS completed,
    SUM(CASE WHEN a.status = 'scheduled' THEN 1 ELSE 0 END) AS upcoming,
    SUM(CASE WHEN a.status = 'cancelled' THEN 1 ELSE 0 END) AS cancelled,
    SUM(CASE WHEN a.status = 'missed' THEN 1 ELSE 0 END) AS missed
FROM Doctor d
LEFT JOIN Appointment a ON d.doctor_id = a.doctor_id
GROUP BY d.doctor_id, d.first_name, d.last_name, d.specialization, d.department;

CREATE OR REPLACE VIEW vw_low_stock_alert AS
SELECT
    m.med_id,
    m.name AS medication_name,
    m.category,
    m.batch_number,
    m.stock_level,
    m.reorder_level,
    m.expiry_date,
    s.first_name || ' ' || s.last_name AS supplier_name,
    s.email AS supplier_email,
    s.phone AS supplier_phone
FROM Medication m
JOIN Med_Supplier ms ON m.med_id = ms.med_id
JOIN Supplier s ON ms.supplier_id = s.supplier_id
WHERE m.stock_level <= m.reorder_level
   OR m.expiry_date <= ADD_MONTHS(SYSDATE, 3);

CREATE OR REPLACE VIEW vw_outstanding_invoices AS
SELECT
    i.invoice_id,
    p.first_name || ' ' || p.last_name AS patient_name,
    p.email,
    p.medical_aid,
    i.total_amount,
    NVL(SUM(pay.amount), 0) AS amount_paid,
    i.total_amount - NVL(SUM(pay.amount), 0) AS balance_due,
    i.issue_date,
    i.due_date,
    TRUNC(SYSDATE - i.due_date) AS days_overdue,
    i.invoice_status
FROM Invoice i
JOIN Patient p ON p.patient_id = i.patient_id
LEFT JOIN Payment pay ON i.invoice_id = pay.invoice_id
WHERE i.invoice_status IN ('unpaid', 'partially_paid')
GROUP BY i.invoice_id, p.first_name, p.last_name, p.email,
         p.medical_aid, i.total_amount, i.issue_date, i.due_date, i.invoice_status;

CREATE OR REPLACE VIEW vw_prescription_status AS
SELECT
    pr.prescription_id,
    p.first_name || ' ' || p.last_name AS patient_name,
    d.first_name || ' ' || d.last_name AS prescribing_doctor,
    t.diagnosis,
    pr.date_issued,
    pr.status AS prescription_status,
    pr.duration_days,
    m.name AS medication,
    m.category,
    pm.quantity,
    pm.dosage,
    pm.frequency
FROM Prescription pr
JOIN Treatment t ON pr.treatment_id = t.treatment_id
JOIN Patient p ON t.patient_id = p.patient_id
JOIN Doctor d ON t.doctor_id = d.doctor_id
JOIN Presc_Med pm ON pr.prescription_id = pm.prescription_id
JOIN Medication m ON pm.med_id = m.med_id;

CREATE OR REPLACE VIEW vw_patient_transfer_history AS
SELECT
    t.transfer_id,
    p.patient_id,
    p.first_name || ' ' || p.last_name AS patient_name,
    a.admission_id,
    from_w.ward_name AS transferred_from_ward,
    to_w.ward_name AS transferred_to_ward,
    t.transfer_date,
    t.transfer_reason
FROM Transfer t
JOIN Patient p ON t.patient_id = p.patient_id
JOIN Admission a ON t.admission_id = a.admission_id
JOIN Ward from_w ON t.from_ward_id = from_w.ward_id
JOIN Ward to_w ON t.to_ward_id = to_w.ward_id;

CREATE OR REPLACE VIEW vw_feedback_summary AS
SELECT
    f.feedback_id,
    p.first_name || ' ' || p.last_name AS patient_name,
    f.category,
    f.comments,
    f.feedback_date,
    f.response_status,
    f.resolution,
    s.first_name || ' ' || s.last_name AS resolved_by_staff,
    f.resolution_date,
    CASE
        WHEN f.response_status = 'resolved' THEN 'CLOSED'
        WHEN f.response_status = 'reviewed' THEN 'IN PROGRESS'
        ELSE 'PENDING'
    END AS status_label
FROM Feedback f
JOIN Patient p ON f.patient_id = p.patient_id
LEFT JOIN Staff s ON f.resolved_by_staff_id = s.staff_id;

CREATE OR REPLACE VIEW vw_staff_summary AS
SELECT
    staff_id,
    first_name || ' ' || last_name AS staff_name,
    role,
    department,
    phone,
    email,
    schedule,
    access_level,
    hire_date,
    TRUNC(MONTHS_BETWEEN(SYSDATE, hire_date)) AS months_employed
FROM Staff;

CREATE OR REPLACE VIEW vw_invoice_breakdown AS
SELECT
    i.invoice_id,
    p.first_name || ' ' || p.last_name AS patient_name,
    il.charge_category,
    il.description,
    il.amount,
    i.total_amount,
    i.invoice_status
FROM Invoice i
JOIN Patient p ON i.patient_id = p.patient_id
JOIN Invoice_Line il ON i.invoice_id = il.invoice_id;

-- =========================================
-- BLOCK 9: INDEXES
-- =========================================

CREATE INDEX idx_patient_last_name ON Patient(last_name);
CREATE INDEX idx_patient_full_name ON Patient(last_name, first_name);
CREATE INDEX idx_patient_id_suffix_lastname ON Patient(SUBSTR(id_number, -3), last_name);

CREATE INDEX idx_appt_patient ON Appointment(patient_id);
CREATE INDEX idx_appt_doctor ON Appointment(doctor_id);
CREATE INDEX idx_appt_date ON Appointment(appointment_date);
CREATE INDEX idx_appt_status ON Appointment(status);

CREATE INDEX idx_admission_patient ON Admission(patient_id);
CREATE INDEX idx_admission_bed ON Admission(bed_id);
CREATE INDEX idx_admission_date ON Admission(admission_date);

CREATE INDEX idx_med_name ON Medication(name);
CREATE INDEX idx_med_category ON Medication(category);
CREATE INDEX idx_med_stock ON Medication(stock_level);

CREATE INDEX idx_invoice_patient ON Invoice(patient_id);
CREATE INDEX idx_invoice_status ON Invoice(invoice_status);
CREATE INDEX idx_invoice_line_invoice ON Invoice_Line(invoice_id);

CREATE INDEX idx_payment_invoice ON Payment(invoice_id);
CREATE INDEX idx_payment_date ON Payment(payment_date);

CREATE INDEX idx_treatment_patient ON Treatment(patient_id);
CREATE INDEX idx_treatment_doctor ON Treatment(doctor_id);

CREATE INDEX idx_transfer_patient ON Transfer(patient_id);
CREATE INDEX idx_transfer_from_to ON Transfer(from_ward_id, to_ward_id);

CREATE INDEX idx_staff_role ON Staff(role);
CREATE INDEX idx_staff_department ON Staff(department);

CREATE INDEX idx_feedback_patient ON Feedback(patient_id);
CREATE INDEX idx_feedback_status ON Feedback(response_status);
CREATE INDEX idx_feedback_date ON Feedback(feedback_date);

-- =========================================
-- BLOCK 10: TRIGGERS
-- =========================================

CREATE OR REPLACE TRIGGER trg_bed_occupied
AFTER INSERT ON Admission
FOR EACH ROW
BEGIN
    UPDATE Bed
    SET bed_status = 'occupied'
    WHERE bed_id = :NEW.bed_id;
END;
/

CREATE OR REPLACE TRIGGER trg_bed_available
AFTER UPDATE OF discharge_date ON Admission
FOR EACH ROW
WHEN (NEW.discharge_date IS NOT NULL)
BEGIN
    UPDATE Bed
    SET bed_status = 'available'
    WHERE bed_id = :NEW.bed_id;
END;
/

CREATE OR REPLACE TRIGGER trg_auto_invoice
AFTER INSERT ON Admission
FOR EACH ROW
BEGIN
    INSERT INTO Invoice (
        invoice_id,
        patient_id,
        admission_id,
        total_amount,
        issue_date,
        due_date,
        invoice_status
    ) VALUES (
        seq_invoice.NEXTVAL,
        :NEW.patient_id,
        :NEW.admission_id,
        0,
        SYSDATE,
        ADD_MONTHS(SYSDATE, 1),
        'unpaid'
    );
END;
/

CREATE OR REPLACE TRIGGER trg_no_double_booking
BEFORE INSERT ON Appointment
FOR EACH ROW
DECLARE
    v_count NUMBER;
BEGIN
    SELECT COUNT(*)
    INTO v_count
    FROM Appointment
    WHERE doctor_id = :NEW.doctor_id
      AND appointment_date = :NEW.appointment_date
      AND appointment_time = :NEW.appointment_time
      AND status NOT IN ('cancelled', 'missed');

    IF v_count > 0 THEN
        RAISE_APPLICATION_ERROR(-20001,
            'Doctor already has an appointment at this date and time.');
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_check_stock
BEFORE INSERT ON Presc_Med
FOR EACH ROW
DECLARE
    v_stock NUMBER;
BEGIN
    SELECT stock_level
    INTO v_stock
    FROM Medication
    WHERE med_id = :NEW.med_id;

    IF v_stock < :NEW.quantity THEN
        RAISE_APPLICATION_ERROR(-20002,
            'Insufficient stock for medication ID ' || :NEW.med_id ||
            '. Available: ' || v_stock || ', Requested: ' || :NEW.quantity);
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_update_stock
AFTER INSERT ON Presc_Med
FOR EACH ROW
BEGIN
    UPDATE Medication
    SET stock_level = stock_level - :NEW.quantity
    WHERE med_id = :NEW.med_id;
END;
/

-- =========================================
-- BLOCK 11: STORED PROCEDURES
-- =========================================

CREATE OR REPLACE PROCEDURE sp_discharge_patient (
    p_admission_id IN NUMBER,
    p_total_amount IN NUMBER
) AS
    v_bed_id NUMBER;
    v_patient_name VARCHAR2(100);
BEGIN
    SELECT a.bed_id, p.first_name || ' ' || p.last_name
    INTO v_bed_id, v_patient_name
    FROM Admission a
    JOIN Patient p ON a.patient_id = p.patient_id
    WHERE a.admission_id = p_admission_id;

    UPDATE Admission
    SET discharge_date = SYSDATE
    WHERE admission_id = p_admission_id;

    UPDATE Invoice
    SET total_amount = p_total_amount,
        invoice_status = 'unpaid'
    WHERE admission_id = p_admission_id;

    DBMS_OUTPUT.PUT_LINE('Patient ' || v_patient_name || ' discharged. Bed ' || v_bed_id || ' is now available.');
    COMMIT;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('Admission ID not found.');
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('Error: ' || SQLERRM);
END;
/

CREATE OR REPLACE PROCEDURE sp_admit_patient (
    p_patient_id IN NUMBER,
    p_bed_id     IN NUMBER,
    p_reason     IN VARCHAR2,
    p_type       IN VARCHAR2
) AS
    v_bed_status VARCHAR2(20);
    v_patient_name VARCHAR2(100);
BEGIN
    SELECT bed_status
    INTO v_bed_status
    FROM Bed
    WHERE bed_id = p_bed_id;

    IF v_bed_status != 'available' THEN
        RAISE_APPLICATION_ERROR(-20003,
            'Bed ' || p_bed_id || ' is not available. Status: ' || v_bed_status);
    END IF;

    SELECT first_name || ' ' || last_name
    INTO v_patient_name
    FROM Patient
    WHERE patient_id = p_patient_id;

    INSERT INTO Admission (
        admission_id,
        patient_id,
        bed_id,
        admission_date,
        discharge_date,
        admission_reason,
        admission_type
    ) VALUES (
        seq_admission.NEXTVAL,
        p_patient_id,
        p_bed_id,
        SYSDATE,
        NULL,
        p_reason,
        p_type
    );

    DBMS_OUTPUT.PUT_LINE('Patient ' || v_patient_name || ' admitted to bed ' || p_bed_id);
    COMMIT;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('Patient or bed not found.');
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('Error: ' || SQLERRM);
END;
/

CREATE OR REPLACE PROCEDURE sp_resolve_feedback (
    p_feedback_id IN NUMBER,
    p_resolution IN VARCHAR2,
    p_resolved_by_staff_id IN NUMBER
) AS
BEGIN
    UPDATE Feedback
    SET response_status = 'resolved',
        resolution = p_resolution,
        resolved_by_staff_id = p_resolved_by_staff_id,
        resolution_date = SYSDATE
    WHERE feedback_id = p_feedback_id;

    DBMS_OUTPUT.PUT_LINE('Feedback ' || p_feedback_id || ' marked as resolved.');
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('Error: ' || SQLERRM);
END;
/

CREATE OR REPLACE PROCEDURE sp_record_payment (
    p_invoice_id IN NUMBER,
    p_payment_method IN VARCHAR2,
    p_amount IN NUMBER,
    p_reference_number IN VARCHAR2
) AS
    v_total_paid NUMBER;
    v_invoice_total NUMBER;
BEGIN
    INSERT INTO Payment (
        payment_id,
        invoice_id,
        payment_date,
        payment_method,
        amount,
        reference_number
    ) VALUES (
        seq_payment.NEXTVAL,
        p_invoice_id,
        SYSDATE,
        p_payment_method,
        p_amount,
        p_reference_number
    );

    SELECT total_amount
    INTO v_invoice_total
    FROM Invoice
    WHERE invoice_id = p_invoice_id;

    SELECT NVL(SUM(amount), 0)
    INTO v_total_paid
    FROM Payment
    WHERE invoice_id = p_invoice_id;

    IF v_total_paid >= v_invoice_total THEN
        UPDATE Invoice
        SET invoice_status = 'paid'
        WHERE invoice_id = p_invoice_id;
    ELSIF v_total_paid > 0 THEN
        UPDATE Invoice
        SET invoice_status = 'partially_paid'
        WHERE invoice_id = p_invoice_id;
    END IF;

    DBMS_OUTPUT.PUT_LINE('Payment recorded for invoice ' || p_invoice_id);
    COMMIT;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('Invoice not found.');
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('Error: ' || SQLERRM);
END;
/

-- =========================================
-- BLOCK 12: QUERIES
-- =========================================

-- Q1: LIMIT ROWS AND COLUMNS
SELECT patient_id, first_name, last_name, gender, blood_type, medical_aid
FROM Patient
WHERE ROWNUM <= 5;

-- Q2: SORTING
SELECT appointment_id, appointment_date, appointment_time, status, reason
FROM Appointment
ORDER BY appointment_date DESC, appointment_time ASC;

-- Q3: LIKE, AND, OR
SELECT patient_id, first_name, last_name, email, allergies, medical_aid
FROM Patient
WHERE (email LIKE '%example%' OR medical_aid IS NOT NULL)
  AND allergies IS NOT NULL;

-- Q4: UNIQUE PATIENT SEARCH BY ID NUMBER
SELECT
    patient_id,
    INITCAP(first_name) AS first_name,
    UPPER(last_name) AS last_name,
    LOWER(email) AS email,
    id_number,
    LENGTH(first_name || ' ' || last_name) AS full_name_length,
    SUBSTR(id_number, 1, 6) AS dob_from_id
FROM Patient
WHERE id_number = '&patient_ID_number';
-- Q5: ROUND AND TRUNC
SELECT
    med_id,
    name AS medication_name,
    unit_price AS price_excl_vat,
    ROUND(unit_price * 1.15, 2) AS price_incl_vat,
    TRUNC(unit_price * 1.15, 0) AS price_rounded_down,
    ROUND(unit_price * 1.15 * 0.1, 2) AS vat_portion
FROM Medication
ORDER BY unit_price DESC;

-- Q6: DATE FUNCTIONS
SELECT
    appointment_id,
    appointment_date,
    ADD_MONTHS(appointment_date, 3) AS suggested_followup,
    MONTHS_BETWEEN(SYSDATE, appointment_date) AS months_since_or_until,
    TRUNC(SYSDATE - appointment_date) AS days_ago,
    TO_CHAR(appointment_date, 'DD Month YYYY') AS formatted_date
FROM Appointment
ORDER BY appointment_date;

-- Q7: AGGREGATE FUNCTIONS
SELECT
    COUNT(*) AS total_invoices,
    SUM(total_amount) AS total_billed,
    ROUND(AVG(total_amount), 2) AS average_invoice,
    MIN(total_amount) AS smallest_invoice,
    MAX(total_amount) AS largest_invoice
FROM Invoice;

-- Q8: GROUP BY AND HAVING
SELECT
    d.first_name || ' ' || d.last_name AS doctor_name,
    d.specialization,
    COUNT(a.appointment_id) AS total_appointments
FROM Doctor d
JOIN Appointment a ON d.doctor_id = a.doctor_id
GROUP BY d.doctor_id, d.first_name, d.last_name, d.specialization
HAVING COUNT(a.appointment_id) > 1
ORDER BY total_appointments DESC;

-- Q9: JOIN
SELECT
    p.first_name || ' ' || p.last_name AS patient_name,
    p.phone,
    d.first_name || ' ' || d.last_name AS doctor_name,
    d.specialization,
    a.appointment_date,
    a.appointment_time,
    a.duration_minutes,
    a.status,
    a.reason,
    a.follow_up_required
FROM Appointment a
JOIN Patient p ON a.patient_id = p.patient_id
JOIN Doctor d ON a.doctor_id = d.doctor_id
ORDER BY a.appointment_date DESC;

-- Q10: MULTI-TABLE JOIN
SELECT
    p.first_name || ' ' || p.last_name AS patient_name,
    d.first_name || ' ' || d.last_name AS prescribing_doctor,
    t.diagnosis,
    pr.date_issued,
    pr.status AS prescription_status,
    m.name AS medication,
    m.category,
    pm.quantity,
    pm.dosage,
    pm.frequency,
    ROUND(pm.quantity * m.unit_price, 2) AS medication_cost
FROM Presc_Med pm
JOIN Prescription pr ON pm.prescription_id = pr.prescription_id
JOIN Treatment t ON pr.treatment_id = t.treatment_id
JOIN Patient p ON t.patient_id = p.patient_id
JOIN Doctor d ON t.doctor_id = d.doctor_id
JOIN Medication m ON pm.med_id = m.med_id
ORDER BY p.last_name, pr.date_issued;

-- Q11: SUBQUERY
SELECT first_name, last_name, email, phone, blood_type
FROM Patient
WHERE patient_id IN (
    SELECT patient_id
    FROM Admission
    WHERE discharge_date IS NULL
);

-- Q12: SUBQUERY - MOST EXPENSIVE MEDICATION
SELECT name, category, unit_price, stock_level, expiry_date
FROM Medication
WHERE unit_price = (
    SELECT MAX(unit_price)
    FROM Medication
);

-- Q13: BED AVAILABILITY REPORT
SELECT *
FROM vw_bed_availability
ORDER BY available_beds DESC;

-- Q14: CURRENT ADMISSIONS
SELECT patient_name, blood_type, allergies, ward_name,
       bed_number, admission_date, days_admitted
FROM vw_current_admissions
ORDER BY days_admitted DESC;

-- Q15: OUTSTANDING BALANCES
SELECT *
FROM vw_outstanding_invoices
ORDER BY balance_due DESC;

-- Q16: LOW STOCK MEDICATIONS
SELECT medication_name, category, batch_number, stock_level, reorder_level,
       expiry_date, supplier_name, supplier_phone
FROM vw_low_stock_alert;

-- Q17: CASE EXPRESSION + GROUP BY
SELECT
    admission_type,
    COUNT(*) AS total_admissions,
    CASE admission_type
        WHEN 'emergency' THEN 'HIGH PRIORITY'
        WHEN 'maternity' THEN 'MATERNITY UNIT'
        WHEN 'elective' THEN 'PLANNED'
        ELSE 'GENERAL WARD'
    END AS priority_label
FROM Admission
GROUP BY admission_type
ORDER BY total_admissions DESC;

-- Q18: EXISTS SUBQUERY
SELECT s.first_name || ' ' || s.last_name AS supplier_name,
       s.company, s.email, s.phone
FROM Supplier s
WHERE EXISTS (
    SELECT 1
    FROM Med_Supplier ms
    WHERE ms.supplier_id = s.supplier_id
);

-- Q19: IN AND BETWEEN
SELECT name, category, unit_price, stock_level, expiry_date
FROM Medication
WHERE unit_price BETWEEN 20 AND 150
  AND med_id IN (
      SELECT DISTINCT med_id
      FROM Presc_Med
  )
ORDER BY unit_price;

-- Q20: DOCTOR WORKLOAD REPORT
SELECT doctor_name, specialization, department,
       total_appointments, completed, upcoming, cancelled, missed
FROM vw_doctor_workload
ORDER BY total_appointments DESC;

-- Q21: PATIENT TRANSFER HISTORY
SELECT *
FROM vw_patient_transfer_history
ORDER BY transfer_date DESC;

-- Q22: FEEDBACK SUMMARY
SELECT *
FROM vw_feedback_summary
ORDER BY feedback_date DESC;

-- Q23: STAFF SUMMARY
SELECT *
FROM vw_staff_summary
ORDER BY department, role;

-- Q24: INVOICE BREAKDOWN BY CHARGE CATEGORY
SELECT *
FROM vw_invoice_breakdown
ORDER BY invoice_id, charge_category;

-- =========================================
-- BLOCK 13: VERIFICATION QUERIES
-- =========================================

SELECT COUNT(*) AS total_tables
FROM user_tables
WHERE table_name IN (
   'WARD',
   'BED',
   'PATIENT',
   'DOCTOR',
   'STAFF',
   'MEDICAL_RECORD',
   'APPOINTMENT',
   'TREATMENT',
   'PRESCRIPTION',
   'MEDICATION',
   'PRESC_MED',
   'SUPPLIER',
   'MED_SUPPLIER',
   'ADMISSION',
   'TRANSFER',
   'INVOICE',
   'INVOICE_LINE',
   'PAYMENT',
   'FEEDBACK'
);

SELECT COUNT(*) AS total_views
FROM user_views
WHERE view_name IN (
   'VW_BED_AVAILABILITY',
   'VW_PATIENT_SUMMARY',
   'VW_CURRENT_ADMISSIONS',
   'VW_DOCTOR_WORKLOAD',
   'VW_LOW_STOCK_ALERT',
   'VW_OUTSTANDING_INVOICES',
   'VW_PRESCRIPTION_STATUS',
   'VW_PATIENT_TRANSFER_HISTORY',
   'VW_FEEDBACK_SUMMARY',
   'VW_STAFF_SUMMARY',
   'VW_INVOICE_BREAKDOWN'
);

-- -----------------------------------------------
-- PATIENT FEEDBACK REPORT
-- Shows feedback submitted by patients
-- -----------------------------------------------

SELECT
    f.feedback_id,
    p.patient_id,
    p.first_name || ' ' || p.last_name AS patient_name,
    f.feedback_date,
    f.category,
    f.comments,
    f.response_status,
    f.resolution,
    s.first_name || ' ' || s.last_name AS resolved_by_staff,
    f.resolution_date
FROM Feedback f
JOIN Patient p 
    ON f.patient_id = p.patient_id
LEFT JOIN Staff s 
    ON f.resolved_by_staff_id = s.staff_id
ORDER BY f.feedback_date DESC;

SELECT sequence_name
FROM user_sequences
ORDER BY sequence_name;