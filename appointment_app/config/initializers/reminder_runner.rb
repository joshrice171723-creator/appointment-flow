if ENV["RUN_REMINDERS"] == "1"
  Rails.application.config.after_initialize do
    Thread.new do
      loop do
        begin
          Rails.application.executor.wrap do
            ReminderRunner.tick
          end
        rescue StandardError => error
          ReminderRunner.log_failure(error, context: "Reminder runner")
        end
        sleep(ReminderRunner::REFRESH_INTERVAL - Time.current.to_i % ReminderRunner::REFRESH_INTERVAL)
      end
    end
  end
end
