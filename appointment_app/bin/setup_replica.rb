require "bundler/setup"
require "pg"
require "uri"
require "time"

url = ENV.fetch("PMS_ADMIN_URL", "postgresql://desk@127.0.0.1:55439/apex_pms_contact_demo")
admin = URI(url)
name = admin.path.delete_prefix("/")
admin.path = "/postgres"
PG.connect(admin.to_s) do |db|
  unless db.exec_params("SELECT 1 FROM pg_database WHERE datname=$1", [name]).ntuples.positive?
    db.exec("CREATE DATABASE #{db.quote_ident(name)}")
  end
end

reader = URI(ENV.fetch("PMS_READER_URL", "postgresql://pms_reader@127.0.0.1:55439/apex_pms_contact_demo"))
role = URI.decode_www_form_component(reader.user)
PG.connect(url) do |db|
  db.transaction do
    db.exec(File.read(File.expand_path("../db/replica/schema.sql", __dir__)))
    if db.exec("SELECT 1 FROM pms.clinics LIMIT 1").ntuples.zero?
      seed_at = ENV["SEED_AT"] ? Time.iso8601(ENV.fetch("SEED_AT")) : Time.now
      db.exec_params("SELECT set_config('pms.seed_at',$1,true)", [seed_at.iso8601])
      db.exec(File.read(File.expand_path("../db/replica/seed.sql", __dir__)))
    end
    db.exec("DROP TABLE IF EXISTS pms_demo.outcomes")
    db.exec("DROP SCHEMA IF EXISTS pms_demo")
    unless db.exec_params("SELECT 1 FROM pg_roles WHERE rolname=$1", [role]).ntuples.positive?
      password = reader.password ? " PASSWORD #{db.escape_literal(URI.decode_www_form_component(reader.password))}" : ""
      db.exec("CREATE ROLE #{db.quote_ident(role)} LOGIN#{password}")
    end
    db.exec("GRANT USAGE ON SCHEMA pms TO #{db.quote_ident(role)}")
    db.exec("GRANT SELECT ON ALL TABLES IN SCHEMA pms TO #{db.quote_ident(role)}")
  end
end
