Database = Database or {}

function Database.Init()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `m_propcreator_props` (
            `id` VARCHAR(64) NOT NULL,
            `label` VARCHAR(128) NOT NULL DEFAULT 'Prop',
            `model` VARCHAR(128) NOT NULL,
            `coord_x` FLOAT NOT NULL DEFAULT 0,
            `coord_y` FLOAT NOT NULL DEFAULT 0,
            `coord_z` FLOAT NOT NULL DEFAULT 0,
            `heading` FLOAT NOT NULL DEFAULT 0,
            `freeze` TINYINT(1) NOT NULL DEFAULT 1,
            `collision` TINYINT(1) NOT NULL DEFAULT 1,
            `show_blip` TINYINT(1) NOT NULL DEFAULT 1,
            `blip_sprite` INT NOT NULL DEFAULT 1,
            `blip_color` INT NOT NULL DEFAULT 3,
            `blip_scale` FLOAT NOT NULL DEFAULT 0.7,
            `category` VARCHAR(64) NOT NULL DEFAULT 'general',
            `enabled` TINYINT(1) NOT NULL DEFAULT 1,
            `created_by` VARCHAR(64) NULL,
            `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (`id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ]])
    Utils.Debug('Database ready')
end
