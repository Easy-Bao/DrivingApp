CREATE TABLE pricing_settings (
    id smallint PRIMARY KEY DEFAULT 1,
    config jsonb NOT NULL,
    updated_by integer,
    updated_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pricing_settings_single_row_check CHECK (id = 1),
    CONSTRAINT pricing_settings_config_object_check CHECK (jsonb_typeof(config) = 'object'),
    CONSTRAINT pricing_settings_admin_fk
        FOREIGN KEY (updated_by) REFERENCES users (id) ON DELETE SET NULL
);
