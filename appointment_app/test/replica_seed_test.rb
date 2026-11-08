require_relative "test_helper"

class ReplicaSeedTest < Minitest::Test
  def test_relative_seed_handles_weekends_month_boundaries_and_other_years
    url = ENV.fetch("PMS_ADMIN_URL")
    abort "Use a disposable PMS database ending in _test." unless URI(url).path.end_with?("_test")
    PG.connect(url) do |db|
      db.type_map_for_results = PG::BasicTypeMapForResults.new(db)
      db.set_notice_processor { |_message| }
      ["2027-02-28T23:45:00-06:00", "2030-03-10T08:00:00-05:00", "2027-05-31T14:00:00-05:00"].each do |seed_at|
        db.exec("BEGIN")
        begin
          db.exec("TRUNCATE pms.appointments,pms.patients,pms.clinics CASCADE")
          db.exec_params("SELECT set_config('pms.seed_at',$1,true)", [seed_at])
          db.exec(File.read(File.expand_path("../db/replica/seed.sql", __dir__)))
          ids = db.exec("SELECT min(id), max(id), count(*) FROM pms.patients").first
          assert_equal [1, ids.fetch("count")], ids.values_at("min", "max"), seed_at
          assert_equal 0, db.exec("SELECT id FROM pms.patients WHERE (first_name,last_name) <> ('Demo','Patient')").ntuples, seed_at
          invalid_days = db.exec(<<~SQL).ntuples
            SELECT clinic_id,start_at::date FROM pms.appointments GROUP BY clinic_id,start_at::date
            HAVING count(*)<>5 OR extract(isodow FROM start_at::date)=7
          SQL
          assert_equal 0, invalid_days, seed_at
          assert_equal 0, db.exec(<<~SQL).ntuples, seed_at
            SELECT patient_id FROM pms.appointments GROUP BY patient_id HAVING count(*)>6
          SQL
          upcoming = db.exec_params(<<~SQL, [seed_at]).first.fetch("count")
            SELECT count(*) FROM pms.appointments WHERE id IN (102,103,104,106,107,110,123,101161,101167,101168)
              AND status='scheduled' AND (start_at AT TIME ZONE 'America/Chicago')>$1::timestamptz
          SQL
          assert_equal 10, upcoming, seed_at
          assert_equal "complete", db.exec("SELECT status FROM pms.appointments WHERE id=109").first.fetch("status")
          assert_equal 3, db.exec_params(<<~SQL, [seed_at]).first.fetch("count"), seed_at
            SELECT count(*) FROM pms.patients WHERE id IN (161,167,168)
              AND birthdate>($1::timestamptz AT TIME ZONE 'America/Chicago')::date-interval '18 years'
          SQL
        ensure
          db.exec("ROLLBACK")
        end
      end
    end
  end
end
