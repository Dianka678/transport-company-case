-- =====================================================
-- Обработка заявок на перевозку
-- =====================================================

-- Удаление таблиц (если существуют)
DROP TABLE IF EXISTS trips CASCADE;
DROP TABLE IF EXISTS invoices CASCADE;
DROP TABLE IF EXISTS requests CASCADE;
DROP TABLE IF EXISTS vehicles CASCADE;
DROP TABLE IF EXISTS logisticians CASCADE;
DROP TABLE IF EXISTS managers CASCADE;
DROP TABLE IF EXISTS clients CASCADE;

-- =====================================================
-- Таблица: CLIENTS (Клиенты)
-- =====================================================
CREATE TABLE clients (
    client_id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    phone VARCHAR(20),
    email VARCHAR(100),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE clients IS 'Клиенты транспортной компании';
COMMENT ON COLUMN clients.client_id IS 'Уникальный идентификатор клиента';
COMMENT ON COLUMN clients.name IS 'Наименование клиента (ООО/ИП)';
COMMENT ON COLUMN clients.phone IS 'Контактный телефон';
COMMENT ON COLUMN clients.email IS 'Электронная почта';
COMMENT ON COLUMN clients.created_at IS 'Дата регистрации клиента';

-- =====================================================
-- Таблица: MANAGERS (Менеджеры)
-- =====================================================
CREATE TABLE managers (
    manager_id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100),
    phone VARCHAR(20),
    department VARCHAR(50)
);

COMMENT ON TABLE managers IS 'Менеджеры по продажам';
COMMENT ON COLUMN managers.manager_id IS 'Уникальный идентификатор менеджера';
COMMENT ON COLUMN managers.name IS 'ФИО менеджера';
COMMENT ON COLUMN managers.email IS 'Корпоративная почта';
COMMENT ON COLUMN managers.phone IS 'Внутренний номер';
COMMENT ON COLUMN managers.department IS 'Отдел (Sales/Support)';

-- =====================================================
-- Таблица: LOGISTICIANS (Логисты)
-- =====================================================
CREATE TABLE logisticians (
    logistician_id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    phone VARCHAR(20),
    email VARCHAR(100)
);

COMMENT ON TABLE logisticians IS 'Логисты компании';
COMMENT ON COLUMN logisticians.logistician_id IS 'Уникальный идентификатор логиста';
COMMENT ON COLUMN logisticians.name IS 'ФИО логиста';
COMMENT ON COLUMN logisticians.phone IS 'Контактный телефон';
COMMENT ON COLUMN logisticians.email IS 'Электронная почта';

-- =====================================================
-- Таблица: REQUESTS (Заявки)
-- =====================================================
CREATE TABLE requests (
    request_id SERIAL PRIMARY KEY,
    client_id INTEGER NOT NULL REFERENCES clients(client_id),
    manager_id INTEGER NOT NULL REFERENCES managers(manager_id),
    created_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    cargo_description TEXT,
    pickup_address VARCHAR(255),
    delivery_address VARCHAR(255),
    status VARCHAR(50) DEFAULT 'new' CHECK (status IN ('new', 'confirmed', 'in_progress', 'done', 'cancelled'))
);

COMMENT ON TABLE requests IS 'Заявки на перевозку грузов';
COMMENT ON COLUMN requests.request_id IS 'Уникальный номер заявки';
COMMENT ON COLUMN requests.client_id IS 'Ссылка на клиента (FK)';
COMMENT ON COLUMN requests.manager_id IS 'Ответственный менеджер (FK)';
COMMENT ON COLUMN requests.created_date IS 'Дата создания заявки';
COMMENT ON COLUMN requests.cargo_description IS 'Описание груза';
COMMENT ON COLUMN requests.pickup_address IS 'Адрес забора груза';
COMMENT ON COLUMN requests.delivery_address IS 'Адрес доставки';
COMMENT ON COLUMN requests.status IS 'Статус заявки';

-- =====================================================
-- Таблица: INVOICES (Счета)
-- =====================================================
CREATE TABLE invoices (
    invoice_id SERIAL PRIMARY KEY,
    request_id INTEGER NOT NULL REFERENCES requests(request_id),
    amount DECIMAL(10,2) NOT NULL CHECK (amount > 0),
    issue_date DATE NOT NULL DEFAULT CURRENT_DATE,
    due_date DATE NOT NULL,
    payment_date DATE,
    status VARCHAR(20) DEFAULT 'unpaid' CHECK (status IN ('paid', 'unpaid', 'overdue'))
);

COMMENT ON TABLE invoices IS 'Счета на оплату услуг';
COMMENT ON COLUMN invoices.invoice_id IS 'Уникальный номер счета';
COMMENT ON COLUMN invoices.request_id IS 'Ссылка на заявку (FK)';
COMMENT ON COLUMN invoices.amount IS 'Сумма к оплате (руб)';
COMMENT ON COLUMN invoices.issue_date IS 'Дата выставления счета';
COMMENT ON COLUMN invoices.due_date IS 'Срок оплаты';
COMMENT ON COLUMN invoices.payment_date IS 'Фактическая дата оплаты';
COMMENT ON COLUMN invoices.status IS 'Статус оплаты';

-- =====================================================
-- Таблица: VEHICLES (Транспортные средства)
-- =====================================================
CREATE TABLE vehicles (
    vehicle_id SERIAL PRIMARY KEY,
    type VARCHAR(50),
    license_plate VARCHAR(20) UNIQUE,
    capacity DECIMAL(5,2),
    status VARCHAR(20) DEFAULT 'available' CHECK (status IN ('available', 'busy', 'maintenance'))
);

COMMENT ON TABLE vehicles IS 'Транспортные средства компании';
COMMENT ON COLUMN vehicles.vehicle_id IS 'Уникальный идентификатор ТС';
COMMENT ON COLUMN vehicles.type IS 'Тип транспортного средства';
COMMENT ON COLUMN vehicles.license_plate IS 'Государственный номер';
COMMENT ON COLUMN vehicles.capacity IS 'Грузоподъемность (тонн)';
COMMENT ON COLUMN vehicles.status IS 'Текущий статус ТС';

-- =====================================================
-- Таблица: TRIPS (Рейсы)
-- =====================================================
CREATE TABLE trips (
    trip_id SERIAL PRIMARY KEY,
    request_id INTEGER NOT NULL REFERENCES requests(request_id),
    vehicle_id INTEGER NOT NULL REFERENCES vehicles(vehicle_id),
    driver_name VARCHAR(100),
    start_date TIMESTAMP,
    end_date TIMESTAMP,
    status VARCHAR(50) DEFAULT 'planned' CHECK (status IN ('planned', 'in_transit', 'completed', 'cancelled')),
    distance_km DECIMAL(8,2)
);

COMMENT ON TABLE trips IS 'Рейсы по перевозке грузов';
COMMENT ON COLUMN trips.trip_id IS 'Уникальный номер рейса';
COMMENT ON COLUMN trips.request_id IS 'Ссылка на заявку (FK)';
COMMENT ON COLUMN trips.vehicle_id IS 'Назначенное ТС (FK)';
COMMENT ON COLUMN trips.driver_name IS 'ФИО водителя';
COMMENT ON COLUMN trips.start_date IS 'Дата и время начала рейса';
COMMENT ON COLUMN trips.end_date IS 'Дата и время завершения рейса';
COMMENT ON COLUMN trips.status IS 'Статус рейса';
COMMENT ON COLUMN trips.distance_km IS 'Пройденное расстояние (км)';

-- =====================================================
-- Индексы для ускорения поиска
-- =====================================================
CREATE INDEX idx_requests_client_id ON requests(client_id);
CREATE INDEX idx_requests_manager_id ON requests(manager_id);
CREATE INDEX idx_requests_status ON requests(status);
CREATE INDEX idx_invoices_request_id ON invoices(request_id);
CREATE INDEX idx_invoices_status ON invoices(status);
CREATE INDEX idx_invoices_due_date ON invoices(due_date);
CREATE INDEX idx_trips_request_id ON trips(request_id);
CREATE INDEX idx_trips_vehicle_id ON trips(vehicle_id);
CREATE INDEX idx_trips_status ON trips(status);

-- =====================================================
-- Представления (Views)
-- =====================================================

-- Активные заявки
CREATE VIEW v_active_requests AS
SELECT 
    r.request_id,
    c.name AS client_name,
    m.name AS manager_name,
    r.created_date,
    r.cargo_description,
    r.status
FROM requests r
JOIN clients c ON r.client_id = c.client_id
JOIN managers m ON r.manager_id = m.manager_id
WHERE r.status IN ('new', 'confirmed', 'in_progress')
ORDER BY r.created_date DESC;

-- Просроченные счета
CREATE VIEW v_overdue_invoices AS
SELECT 
    i.invoice_id,
    r.request_id,
    c.name AS client_name,
    i.amount,
    i.due_date,
    CURRENT_DATE - i.due_date AS days_overdue
FROM invoices i
JOIN requests r ON i.request_id = r.request_id
JOIN clients c ON r.client_id = c.client_id
WHERE i.payment_date IS NULL 
  AND i.due_date < CURRENT_DATE
ORDER BY days_overdue DESC;


SELECT 'Schema created successfully!' AS status;