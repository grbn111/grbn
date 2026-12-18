BEGIN;

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sc_operator') THEN
        CREATE ROLE sc_operator LOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sc_observer') THEN
        CREATE ROLE sc_observer LOGIN;
    END IF;
END
$$;

REVOKE ALL ON DATABASE service_center_db FROM PUBLIC;  -- CONNECT и TEMPORARY
REVOKE ALL ON SCHEMA service_center FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA service_center FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA service_center FROM PUBLIC;

GRANT CONNECT ON DATABASE service_center_db TO sc_operator;
GRANT USAGE ON SCHEMA service_center TO sc_operator;
GRANT SELECT ON ALL TABLES IN SCHEMA service_center TO sc_operator;
GRANT INSERT, UPDATE ON service_center.orders TO sc_operator;
GRANT INSERT, UPDATE ON service_center.order_items TO sc_operator;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA service_center TO sc_operator;

GRANT CONNECT ON DATABASE service_center_db TO sc_observer;
GRANT USAGE ON SCHEMA service_center TO sc_observer;
GRANT SELECT ON ALL TABLES IN SCHEMA service_center TO sc_observer;

COMMIT;
