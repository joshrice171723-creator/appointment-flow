require "json"

class PmsSnapshot
  COLUMNS = {
    "clinics" => %w[id name address_line city state phone],
    "patients" => %w[id first_name last_name birthdate wireless_phone email preferred_language guarantor_id],
    "appointments" => %w[
      id patient_id clinic_id provider_name start_at length_minutes procedure_note status updated_at
    ]
  }.freeze

  def initialize(db)
    @db = db
  end

  def refresh
    # The cache rows and freshness timestamp commit or roll back together.
    @db.transaction do
      Database.lock_snapshot
      snapshot = PmsReplica.read
      raise ReminderFlow::Conflict, "Invalid PMS snapshot." unless snapshot.is_a?(Hash)
      COLUMNS.each do |table, columns|
        records = snapshot.fetch(table)
        unless records.is_a?(Array) && records.all? { |record| record.is_a?(Hash) }
          raise ReminderFlow::Conflict, "Invalid PMS snapshot."
        end
        updates = columns.drop(1).map { |name| "#{name}=excluded.#{name}" }.join(",")
        names = columns.join(",")
        execute_sql_rows(<<~SQL, JSON.generate(records))
          INSERT INTO pms.#{table} AS cached (#{names})
          SELECT #{names} FROM json_populate_recordset(NULL::pms.#{table},$1::json)
          ON CONFLICT (id) DO UPDATE SET #{updates} WHERE cached IS DISTINCT FROM excluded
        SQL
      end
      # Demo policy: new contacts start permitted; an existing revocation is never overwritten.
      execute_sql_rows(<<~SQL)
        INSERT INTO desk.people(patient_id,clinic_id,sms,email)
        SELECT DISTINCT a.patient_id,a.clinic_id,true,true
        FROM pms.appointments a JOIN desk.clinic_settings s ON s.clinic_id=a.clinic_id
        ON CONFLICT (patient_id,clinic_id) DO NOTHING
      SQL
      execute_sql_rows(<<~SQL, JSON.generate(snapshot.fetch("appointments").map { |a| a.fetch("id") }))
        -- A row missing from the snapshot is not a scheduling outcome. Mark it
        -- 'missing' so it retires from outreach without counting as rescheduled
        -- or canceled; only a status the PMS actually supplies may do that.
        UPDATE pms.appointments SET status='missing' WHERE status='scheduled'
        AND id NOT IN (SELECT value::bigint FROM json_array_elements_text($1::json))
      SQL
      execute_sql_rows(<<~SQL)
        INSERT INTO desk.source_sync(id,last_synced_at) VALUES(1,clock_timestamp())
        ON CONFLICT(id) DO UPDATE SET last_synced_at=excluded.last_synced_at
      SQL
    end
  rescue KeyError => error
    raise ReminderFlow::Conflict, "PMS snapshot unavailable: #{error.class}."
  end

  private

  def execute_sql_rows(sql, *arguments)
    @db.exec_params(sql, arguments).to_a
  end
end
