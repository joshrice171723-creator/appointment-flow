ENV["RAILS_ENV"] = "test"
ENV["RUN_REMINDERS"] = "0"
require_relative "../config/environment"
require "minitest/autorun"
require "rack/test"
require "pg"
require "active_support/testing/time_helpers"

TEST_NOW = Time.iso8601("2026-11-05T10:00:00-06:00")
app_database = URI(ENV.fetch("DENTAL_DATABASE_URL"))
abort "Use a disposable app database ending in _test." unless app_database.path.end_with?("_test")

# Disposable source records are independent of the running demo.
source_admin = URI(ENV.fetch("APP_ADMIN_URL", "postgresql://desk@127.0.0.1:55439/postgres"))
source_admin.path = app_database.path + "_source_test"
source_reader = URI(ENV.fetch("PMS_READER_URL", "postgresql://pms_reader@127.0.0.1:55439/apex_pms_contact_demo"))
source_reader.path = source_admin.path
ENV["PMS_ADMIN_URL"] = source_admin.to_s
ENV["PMS_READER_URL"] = source_reader.to_s
ENV["SEED_AT"] = TEST_NOW.iso8601
# Rebuild source fixtures for each suite so a prior run cannot hide seed changes.
catalog = source_admin.dup
catalog.path = "/postgres"
exists = PG.connect(catalog.to_s) do |db|
  db.exec_params("SELECT 1 FROM pg_database WHERE datname=$1", [source_admin.path.delete_prefix("/")]).ntuples.positive?
end
if exists
  PG.connect(source_admin.to_s) { |db| db.exec("DROP SCHEMA IF EXISTS pms_demo CASCADE; DROP SCHEMA IF EXISTS pms CASCADE") }
end
load Rails.root.join("bin/setup.rb")

class Minitest::Test
  include ActiveSupport::Testing::TimeHelpers

  def with_replica(snapshot)
    original = PmsReplica.method(:read)
    PmsReplica.define_singleton_method(:read) { snapshot }
    yield
  ensure
    PmsReplica.define_singleton_method(:read, original)
  end

  def before_setup
    super
    travel_to(TEST_NOW)
  end

  def after_teardown
    travel_back
    super
  end
end
