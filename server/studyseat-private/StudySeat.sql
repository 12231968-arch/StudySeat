-- CSCI410 Project 2 | Import once in an EMPTY online MySQL 8.0.16+ database.
-- All slot times are campus wall times. Login and security timestamps are UTC.
SET NAMES utf8mb4;

CREATE TABLE users (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(80) NOT NULL,
    email VARCHAR(190) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    role ENUM('student','tutor','admin') NOT NULL,
    verified_at DATETIME NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE subjects (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(80) NOT NULL UNIQUE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tutor_subjects (
    tutor_id INT UNSIGNED NOT NULL,
    subject_id INT UNSIGNED NOT NULL,
    PRIMARY KEY (tutor_id, subject_id),
    FOREIGN KEY (tutor_id) REFERENCES users(id),
    FOREIGN KEY (subject_id) REFERENCES subjects(id)
) ENGINE=InnoDB;

CREATE TABLE rooms (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(60) NOT NULL UNIQUE,
    capacity SMALLINT UNSIGNED NOT NULL,
    CHECK (capacity > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE slots (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    tutor_id INT UNSIGNED NOT NULL,
    subject_id INT UNSIGNED NOT NULL,
    room_id INT UNSIGNED NOT NULL,
    starts_at DATETIME NOT NULL,
    ends_at DATETIME NOT NULL,
    CHECK (ends_at > starts_at),
    FOREIGN KEY (tutor_id,subject_id) REFERENCES tutor_subjects(tutor_id,subject_id),
    FOREIGN KEY (room_id) REFERENCES rooms(id),
    INDEX (tutor_id,starts_at,ends_at),
    INDEX (room_id,starts_at,ends_at),
    INDEX (subject_id,starts_at)
) ENGINE=InnoDB;

CREATE TABLE reservations (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    slot_id INT UNSIGNED NOT NULL,
    student_id INT UNSIGNED NOT NULL,
    reserved_at DATETIME NOT NULL,
    UNIQUE (slot_id,student_id),
    FOREIGN KEY (slot_id) REFERENCES slots(id),
    FOREIGN KEY (student_id) REFERENCES users(id)
) ENGINE=InnoDB;

-- One reminder per person per slot, even for a group tutor.
CREATE TABLE reminders (
    slot_id INT UNSIGNED NOT NULL,
    user_id INT UNSIGNED NOT NULL,
    sent_at DATETIME NOT NULL,
    PRIMARY KEY (slot_id,user_id),
    FOREIGN KEY (slot_id) REFERENCES slots(id),
    FOREIGN KEY (user_id) REFERENCES users(id)
) ENGINE=InnoDB;

CREATE TABLE sessions (
    token_hash CHAR(64) PRIMARY KEY,
    user_id INT UNSIGNED NOT NULL,
    expires_at DATETIME NOT NULL,
    INDEX (expires_at),
    FOREIGN KEY (user_id) REFERENCES users(id)
) ENGINE=InnoDB;

CREATE TABLE captchas (
    id CHAR(32) PRIMARY KEY,
    answer_hash VARCHAR(255) NOT NULL,
    expires_at DATETIME NOT NULL,
    INDEX (expires_at)
) ENGINE=InnoDB;

-- No user account is created until the emailed code is confirmed.
CREATE TABLE email_codes (
    id CHAR(32) PRIMARY KEY,
    email VARCHAR(190) NOT NULL,
    code_hash VARCHAR(255) NOT NULL,
    attempts TINYINT UNSIGNED NOT NULL DEFAULT 0,
    expires_at DATETIME NOT NULL,
    INDEX (expires_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE request_counts (
    bucket CHAR(64) PRIMARY KEY,
    hits INT UNSIGNED NOT NULL,
    expires_at DATETIME NOT NULL,
    INDEX (expires_at)
) ENGINE=InnoDB;

-- A single row serializes the short scheduling transactions in this class app.
CREATE TABLE schedule_lock (id INT PRIMARY KEY) ENGINE=InnoDB;
INSERT INTO schedule_lock VALUES (1);

-- Example subjects and rooms. Capacity is the number of reservable student seats.
INSERT INTO subjects (name) VALUES
('Mobile Applications'),('Data Structures'),('Database Systems'),
('Computer Networks'),('Calculus I'),('Academic Writing');
INSERT INTO rooms (name,capacity) VALUES
('Library 01', 1),('Library 02', 3),('Study Room A', 5),('Lab 204', 8);
