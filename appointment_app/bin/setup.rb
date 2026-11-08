require_relative "../config/environment"
require "uri"
require_relative "setup_replica"

url = ENV.fetch("DENTAL_DATABASE_URL", Database::APP_URL)
runtime = URI(url)
name = runtime.path.delete_prefix("/")
role = URI.decode_www_form_component(runtime.user)
admin = URI(ENV.fetch("APP_ADMIN_URL", "postgresql://desk@127.0.0.1:55439/postgres"))
Database.provision(admin.to_s) do |db|
  unless db.exec_params("SELECT 1 FROM pg_roles WHERE rolname=$1", [role]).ntuples.positive?
    password = runtime.password ? " PASSWORD #{db.escape_literal(URI.decode_www_form_component(runtime.password))}" : ""
    db.exec("CREATE ROLE #{db.quote_ident(role)} LOGIN#{password}")
  end
  unless db.exec_params("SELECT 1 FROM pg_database WHERE datname=$1", [name]).ntuples.positive?
    db.exec("CREATE DATABASE #{db.quote_ident(name)} OWNER #{db.quote_ident(role)}")
  end
end

# Upgrade ownership only inside the app database; the runtime role has no PMS source privileges.
admin.path = runtime.path
Database.provision(admin.to_s) do |db|
  db.transaction do
    db.exec("ALTER DATABASE #{db.quote_ident(name)} OWNER TO #{db.quote_ident(role)}")
    db.exec("SELECT schema_name FROM information_schema.schemata WHERE schema_name IN ('pms','desk')").each do |row|
      db.exec("ALTER SCHEMA #{db.quote_ident(row['schema_name'])} OWNER TO #{db.quote_ident(role)}")
    end
    db.exec(<<~SQL).each do |row|
      SELECT n.nspname,c.relname,c.relkind FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
      WHERE n.nspname IN ('pms','desk') AND c.relkind IN ('r','p','v')
    SQL
      kind = row["relkind"] == "v" ? "VIEW" : "TABLE"
      db.exec("ALTER #{kind} #{db.quote_ident(row['nspname'])}.#{db.quote_ident(row['relname'])} OWNER TO #{db.quote_ident(role)}")
    end
  end
end

Database.open do |db|
  db.transaction do
    Database.lock_snapshot
    db.exec(File.read(Rails.root.join("schema.sql")))
    db.exec(File.read(Rails.root.join("db/upgrade.sql")))
    db.exec(File.read(Rails.root.join("db/link_resolutions.sql")))
    if db.exec("SELECT 1 FROM desk.demo LIMIT 1").ntuples.zero?
      ReminderFlow.new(db).import_snapshot
      DemoSeed.load(db)
    end
  end
end
