require_relative "test_helper"

class CleanupTest < Minitest::Test
  include Rack::Test::Methods

  def app = Rails.application

  def setup
    Database.open { |db| db.transaction { ReminderFlow.new(db).restore_demo } }
    get "/"
    header "X-CSRF-Token", last_response.body[/name="csrf-token" content="([^"]+)"/, 1]
    header "Content-Type", "application/json"
  end

  def test_wording_does_not_control_contact_work
    Database.open do |db|
      db.transaction do
        flow = ReminderFlow.new(db)
        flow.reconcile_appointments(1)
        visit = flow.load_visits(1).find { |row| row["patient_id"] == 104 }
        assert_equal :no_contact, flow.hold_code(visit)
        flow.define_singleton_method(:hold) { |_record, **_options| "Contact details are unavailable." }
        flow.run(1)
        issue = flow.execute_sql_first_row("SELECT code,reason FROM desk.issues WHERE visit_id=$1", visit.id)
        assert_equal ["contact", "No valid phone or email on file."], issue.values_at("code", "reason")
        assert_nil flow.execute_sql_first_row("SELECT 1 FROM desk.message_items WHERE visit_id=$1", visit.id)
      end
    end
  end

  def test_invalid_snapshot_preserves_cached_records_and_freshness
    Database.open do |db|
      flow = ReminderFlow.new(db)
      snapshot = PmsSnapshot::COLUMNS.to_h { |table, _| [table, flow.execute_sql_rows("SELECT * FROM pms.#{table}")] }
      before = flow.execute_sql_rows("SELECT * FROM pms.clinics ORDER BY id")
      synced_at = flow.sync_status.fetch("last_synced_at")
      snapshot.fetch("clinics").first["name"] = "Must not be saved"
      invalid_payloads = [nil, [], snapshot.merge("patients" => ["bad record"]),
                          snapshot.merge("appointments" => [false])]

      invalid_payloads.each do |payload|
        with_replica(payload) do
          # Import owns atomicity even when its caller supplies no transaction.
          assert_raises(ReminderFlow::Conflict) { PmsSnapshot.new(db).refresh }
        end
        assert_equal before, flow.execute_sql_rows("SELECT * FROM pms.clinics ORDER BY id")
        assert_equal synced_at, flow.sync_status.fetch("last_synced_at")
      end
    end
  end

  def test_flow_uses_real_time
    Database.open { |db| assert_equal TEST_NOW, ReminderFlow.new(db).now }
    travel_to(TEST_NOW + 1.hour)
    Database.open { |db| assert_equal TEST_NOW + 1.hour, ReminderFlow.new(db).now }
  end

  def test_inbox_only_returns_the_selected_conversation
    post "/api/enter", JSON.generate(workspace: "patient")
    get "/api/patient"
    directory = JSON.parse(last_response.body)
    assert_empty directory.fetch("messages")
    assert_empty directory.fetch("patients")
    get "/api/patient", clinic: 1, patient: 102
    assert_equal 200, last_response.status
    inbox = JSON.parse(last_response.body)
    assert_equal [102], inbox.fetch("messages").map { |message| message.fetch("patient_id") }.uniq
    tokens = inbox.fetch("messages").map { |message| message.fetch("token") }
    assert inbox.fetch("replies").all? { |reply| tokens.include?(reply.fetch("token")) }
    get "/api/patient", clinic: 5, patient: 102
    assert_equal 409, last_response.status
  end

  def test_upgrade_preserves_recorded_history_and_removes_retired_fields
    Database.open do |db|
      ApplicationRecord.connection.begin_transaction
      ApplicationRecord.connection.materialize_transactions
      begin
        db.exec(<<~SQL)
          ALTER TABLE desk.visits ADD COLUMN token text;
          ALTER TABLE desk.events ADD COLUMN minutes numeric DEFAULT 0;
          ALTER TABLE desk.demo ADD COLUMN now_at timestamptz;
          ALTER TABLE desk.cases ADD COLUMN next_at timestamptz;
          ALTER TABLE desk.messages ADD COLUMN units int NOT NULL DEFAULT 1,
            ADD COLUMN cost numeric(12,6) NOT NULL DEFAULT 0;
          CREATE TABLE desk.outcomes (appointment_id bigint PRIMARY KEY);
          CREATE TABLE desk.features (key text PRIMARY KEY);
          CREATE TABLE desk.rollouts (feature text REFERENCES desk.features);
          ALTER TABLE desk.cases DROP CONSTRAINT cases_state_check;
          UPDATE desk.cases SET state='waiting' WHERE state='attention';
        SQL
        before = db.exec("SELECT (SELECT count(*) FROM desk.messages) AS messages,(SELECT count(*) FROM desk.events) AS events").first
        db.exec(File.read(Rails.root.join("db/upgrade.sql")))
        after = db.exec("SELECT (SELECT count(*) FROM desk.messages) AS messages,(SELECT count(*) FROM desk.events) AS events").first
        assert_equal before, after
        assert_nil db.exec("SELECT to_regclass('desk.rollouts')").first.values.first
        assert_nil db.exec("SELECT to_regclass('desk.features')").first.values.first
        assert_nil db.exec("SELECT to_regclass('desk.outcomes')").first.values.first
        assert_equal 0, db.exec("SELECT 1 FROM desk.cases WHERE state='waiting'").ntuples
        assert_equal 0, db.exec(<<~SQL).ntuples
          SELECT 1 FROM information_schema.columns WHERE table_schema='desk'
            AND (table_name,column_name) IN (('visits','token'),('events','minutes'),('demo','now_at'),('cases','next_at'),
              ('messages','units'),('messages','cost'))
        SQL
      ensure
        ApplicationRecord.connection.rollback_transaction
      end
    end
  end
end
