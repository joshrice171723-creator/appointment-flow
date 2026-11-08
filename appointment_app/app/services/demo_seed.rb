class DemoSeed
  def self.load(db, now: Time.current)
    db.exec_params("SELECT set_config('app.seed_at',$1,true)", [now.iso8601])
    db.exec(File.read(Rails.root.join("db/desk_seed.sql")))
    db.exec("CREATE TEMP TABLE seed_contacts(patient_id bigint,clinic_id bigint,recipient_id bigint,phone text,email text) ON COMMIT DROP")
    flow = ReminderFlow.new(db)
    ClinicSetting.all.each do |setting|
      ContactProfilesQuery.call(setting.clinic_id).each do |patient|
        permission = patient.contact_permission_for(setting.clinic_id)
        contact = flow.contact_policy.recipient(patient: patient, permission: permission, timezone: setting.timezone)
        next unless contact && flow.message_language(contact.language)

        phone = contact.phone if permission&.sms
        email = contact.email if permission&.email
        next unless phone || email

        db.exec_params("INSERT INTO seed_contacts VALUES($1,$2,$3,$4,$5)",
                       [patient.id, setting.clinic_id, contact.id, phone, email])
      end
    end
    db.exec(File.read(Rails.root.join("db/message_seed.sql")))

    # Seed receipts use the same translations as live reminders.
    message_items = MessageItem.includes(:message).group_by(&:visit_id)
    flow.clinics.each do |clinic|
      flow.load_visits(clinic.fetch("id"), current: false).each do |visit|
        contact = flow.recipient(visit)
        message_items.fetch(visit.id, []).each do |item|
          message = item.message
          body = flow.message_body(visit, message.channel, ["initial"], language: contact&.language)
          message.update!(body: body)
        end
      end
    end
    # Seed a real STOP transition so the opt-out has a receipt and patient history.
    stop_receipt = Message.sent.where(channel: "SMS")
      .where.not(patient_id: [102, 106, 107, 109, 110, 111, 161])
      .order(created_at: :desc, id: :desc).first
    if stop_receipt
      ReceiveReply.new(now: now).reply(
        visit: stop_receipt.visits.first, text: "STOP", receipt: stop_receipt,
        request_key: "seed-stop"
      )
    end
    db.exec(File.read(Rails.root.join("db/link_resolutions.sql")))
    flow.clinics.each { |clinic| flow.run(clinic.fetch("id"), send_reminders: false) }
  end
end
