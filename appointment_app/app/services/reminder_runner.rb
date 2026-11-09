class ReminderRunner
  REFRESH_INTERVAL = 5.minutes

  def self.tick
    Database.open do |db|
      flow = ReminderFlow.new(db)
      batches = flow.due_batches.to_h
      refreshed = true
      begin
        db.transaction { flow.import_snapshot }
      rescue ReminderFlow::Conflict => error
        refreshed = false
        Rails.logger.warn(error.message)
      end

      Clinic.messaging_enabled.each do |clinic|
        id = clinic.id
        begin
          db.transaction do
            if refreshed && batches.key?(id)
              ReminderFlow.new(db).run_daily_batch(id, batches.fetch(id))
            else
              ReminderFlow.new(db).run(id, send_reminders: false)
            end
          end
        rescue StandardError => error
          log_failure(error, context: "Reminder work failed for clinic #{id}")
        end
      end
    end
  end

  def self.log_failure(error, context:)
    # Exception messages can contain SQL values or patient text. Locations are safe diagnostics.
    cause = error.cause
    summary = "#{context}: #{error.class}"
    summary += " (caused by #{cause.class})" if cause
    Rails.logger.error([summary, *Array(error.backtrace).first(8)].join("\n"))
  end
end
