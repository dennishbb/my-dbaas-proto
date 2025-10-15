class FtsTriggerAndIndexes < ActiveRecord::Migration[7.1]
  def up
    enable_extension 'pg_trgm' unless extension_enabled?('pg_trgm')
    enable_extension 'unaccent' unless extension_enabled?('unaccent')
    execute "ALTER DATABASE #{connection.current_database} SET search_path TO public,dbaasinv;"

    execute <<~SQL
      ALTER TABLE dbaasinv.db_inventory
        ADD COLUMN IF NOT EXISTS tsv_document tsvector;
    SQL

    execute <<~SQL
      CREATE OR REPLACE FUNCTION dbaasinv.tsv_update_db_inventory() RETURNS trigger AS $$
      DECLARE
        v_endpoint_norm text := unaccent(regexp_replace(NEW.attributes->>'endpoint',       '[._-]', ' ', 'g'));
        v_class_norm    text := unaccent(regexp_replace(NEW.attributes->>'instance_class', '[._-]', ' ', 'g'));
        v_ha_norm       text := unaccent(regexp_replace(NEW.attributes->>'ha_mode',        '[._-]', ' ', 'g'));
        v_engine_norm   text := unaccent(coalesce(NEW.attributes->>'engine','') || ' ' || coalesce(NEW.attributes->>'engine_version',''));
      BEGIN
        NEW.tsv_document :=
            setweight(to_tsvector('simple',   coalesce(NEW.resource_name,'')), 'A')
          || setweight(to_tsvector('simple',   coalesce(NEW.app_name,'')),      'B')
          || setweight(to_tsvector('english',  v_engine_norm), 'C')
          || setweight(to_tsvector('simple',   coalesce(v_endpoint_norm,'')), 'D')
          || setweight(to_tsvector('simple',   coalesce(v_class_norm,'')),   'D')
          || setweight(to_tsvector('simple',   coalesce(v_ha_norm,'')),      'D');
        RETURN NEW;
      END
      $$ LANGUAGE plpgsql;
    SQL

    execute "DROP TRIGGER IF EXISTS trg_db_inventory_tsv ON dbaasinv.db_inventory;"
    execute <<~SQL
      CREATE TRIGGER trg_db_inventory_tsv
      BEFORE INSERT OR UPDATE OF resource_name, app_name, attributes
      ON dbaasinv.db_inventory
      FOR EACH ROW EXECUTE FUNCTION dbaasinv.tsv_update_db_inventory();
    SQL

    execute <<~SQL
      CREATE INDEX IF NOT EXISTS idx_db_inventory_tsv
        ON dbaasinv.db_inventory USING GIN (tsv_document);
    SQL

    execute <<~SQL
      CREATE INDEX IF NOT EXISTS idx_db_inventory_resource_name_trgm
        ON dbaasinv.db_inventory USING GIN (resource_name gin_trgm_ops);
    SQL

    execute <<~SQL
      CREATE INDEX IF NOT EXISTS idx_db_inventory_env_type
        ON dbaasinv.db_inventory(environment, resource_type) WHERE deleted = false;
    SQL
  end

  def down
    execute "DROP TRIGGER IF EXISTS trg_db_inventory_tsv ON dbaasinv.db_inventory;"
    execute "DROP FUNCTION IF EXISTS dbaasinv.tsv_update_db_inventory();"
    execute "DROP INDEX IF EXISTS idx_db_inventory_tsv;"
    execute "DROP INDEX IF EXISTS idx_db_inventory_resource_name_trgm;"
    execute "DROP INDEX IF EXISTS idx_db_inventory_env_type;"
  end
end
