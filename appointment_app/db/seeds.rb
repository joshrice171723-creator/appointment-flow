setup_file = ENV["CLINIC_SETUP_FILE"].presence
setup = setup_file ? JSON.parse(File.read(setup_file)) : {}

Database.open do |db|
  db.transaction do
    Database.lock_snapshot
    ReminderFlow.new(db).import_snapshot

    setup.fetch("reporting_clinics", []).each do |clinic|
      ReportingClinicZone.find_or_create_by!(clinic_id: clinic.fetch("id")) do |zone|
        zone.timezone = Time.find_zone!(clinic.fetch("timezone")).name
      end
    end

    setup.fetch("messaging_clinics", []).each do |clinic|
      clinic_id = clinic.fetch("id")
      ClinicSetting.find_or_create_by!(clinic_id: clinic_id) do |setting|
        setting.timezone = Time.find_zone!(clinic.fetch("timezone")).name
        setting.sender = clinic.fetch("sender")
      end
      clinic.fetch("staff").each do |name|
        StaffMember.find_or_create_by!(clinic_id: clinic_id, name: name)
      end
    end
  end
end
