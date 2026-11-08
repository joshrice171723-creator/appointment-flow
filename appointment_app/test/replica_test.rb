require_relative "test_helper"

class ReplicaTest < Minitest::Test



  def setup
    @url = ENV.fetch("PMS_READER_URL")
    abort "Use a disposable PMS database ending in _test." unless URI(@url).path.end_with?("_test")
  end

  def test_supplied_schema_and_read_only_role
    expected = {
      "clinics" => ["id:bigint:NO", "name:text:NO", "address_line:text:YES", "city:text:YES", "state:character:YES", "phone:text:YES"],
      "patients" => ["id:bigint:NO", "first_name:text:NO", "last_name:text:NO", "birthdate:date:YES", "wireless_phone:text:YES", "email:text:YES", "preferred_language:text:YES", "guarantor_id:bigint:YES"],
      "appointments" => ["id:bigint:NO", "patient_id:bigint:NO", "clinic_id:bigint:NO", "provider_name:text:YES", "start_at:timestamp without time zone:NO", "length_minutes:integer:YES", "procedure_note:text:YES", "status:text:NO", "updated_at:timestamp without time zone:YES"]
    }
    PG.connect(@url) do |db|
      expected.each do |table, columns|
        actual = db.exec_params(<<~SQL, [table]).map { |row| row.values.join(":") }
          SELECT column_name,data_type,is_nullable FROM information_schema.columns
          WHERE table_schema='pms' AND table_name=$1 ORDER BY ordinal_position
        SQL
        assert_equal columns, actual
        assert_raises(PG::InsufficientPrivilege) { db.exec("UPDATE pms.#{table} SET id=id WHERE false") }
      end
      assert_equal "2", db.exec("SELECT character_maximum_length FROM information_schema.columns WHERE table_schema='pms' AND table_name='clinics' AND column_name='state'").first.values.first
      constraints = db.exec(<<~SQL).map { |row| row.values.join(":") }
        SELECT c.relname,k.contype FROM pg_constraint k JOIN pg_class c ON c.oid=k.conrelid
        JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='pms'
        AND k.contype IN ('p','f') ORDER BY c.relname,k.contype
      SQL
      assert_equal %w[appointments:f appointments:f appointments:p clinics:p patients:f patients:p], constraints
    end
  end

  def test_snapshot_reads_only_supplied_tables_and_preserves_source
    before = PG.connect(@url) { |db| db.exec("SELECT md5(string_agg(row_to_json(a)::text,',' ORDER BY id)) AS checksum FROM pms.appointments a").first["checksum"] }
    initial = PmsReplica.read
    assert_equal %w[appointments clinics patients], initial.keys.sort
    travel_to(Time.current + 60.days)
    assert_equal initial, PmsReplica.read
    PG.connect(@url) { |db| assert_nil db.exec("SELECT to_regclass('pms_demo.outcomes')").first.values.first }
    after = PG.connect(@url) { |db| db.exec("SELECT md5(string_agg(row_to_json(a)::text,',' ORDER BY id)) AS checksum FROM pms.appointments a").first["checksum"] }
    assert_equal before, after
  end
end
