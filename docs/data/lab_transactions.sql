-- Set de date pentru experimentarea tranzacțiilor, nivelurilor de izolare,
-- blocărilor și concurenței în PostgreSQL (Laboratorul 7).

CREATE TABLE lab_accounts (
    id SERIAL PRIMARY KEY,
    code VARCHAR(16) UNIQUE NOT NULL,
    team_name TEXT NOT NULL,
    balance NUMERIC(10, 2) NOT NULL CHECK (balance >= 0)
);

CREATE TABLE equipment_stock (
    id SERIAL PRIMARY KEY,
    code VARCHAR(16) UNIQUE NOT NULL,
    name TEXT NOT NULL,
    available_qty INTEGER NOT NULL CHECK (available_qty >= 0),
    unit_price NUMERIC(10, 2) NOT NULL CHECK (unit_price > 0)
);

CREATE TABLE transfers (
    id SERIAL PRIMARY KEY,
    from_account_id INTEGER NOT NULL REFERENCES lab_accounts(id),
    to_account_id INTEGER NOT NULL REFERENCES lab_accounts(id),
    amount NUMERIC(10, 2) NOT NULL CHECK (amount > 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (from_account_id <> to_account_id)
);

CREATE TABLE equipment_orders (
    id SERIAL PRIMARY KEY,
    account_id INTEGER NOT NULL REFERENCES lab_accounts(id),
    equipment_id INTEGER NOT NULL REFERENCES equipment_stock(id),
    qty INTEGER NOT NULL CHECK (qty > 0),
    total_cost NUMERIC(10, 2) NOT NULL CHECK (total_cost > 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Conturi inițiale pentru echipele și fondul laboratorului
INSERT INTO lab_accounts (code, team_name, balance)
VALUES
    ('TEAM-ALPHA', 'RoboExplorers', 2000.00),
    ('TEAM-BETA', 'AeroDrones', 1500.00),
    ('TEAM-GAMMA', 'QuantumBots', 800.00),
    ('LAB-FUND', 'Fondul Laboratorului', 5000.00);

-- Stoc inițial de echipamente
INSERT INTO equipment_stock (code, name, available_qty, unit_price)
VALUES
    ('LIDAR-01', 'RPLIDAR A2M8', 10, 450.00),
    ('MCU-STM32', 'STM32F4 Discovery', 25, 120.00),
    ('CAM-STEREO', 'Intel RealSense D435', 6, 900.00),
    ('BATT-LIPO', 'Acumulator LiPo 4S', 15, 180.00);

-- Transferuri inițiale înregistrate în istoric
INSERT INTO transfers (from_account_id, to_account_id, amount)
SELECT src.id, dst.id, 500.00
FROM lab_accounts AS src, lab_accounts AS dst
WHERE src.code = 'LAB-FUND' AND dst.code = 'TEAM-ALPHA';

INSERT INTO transfers (from_account_id, to_account_id, amount)
SELECT src.id, dst.id, 300.00
FROM lab_accounts AS src, lab_accounts AS dst
WHERE src.code = 'LAB-FUND' AND dst.code = 'TEAM-BETA';
