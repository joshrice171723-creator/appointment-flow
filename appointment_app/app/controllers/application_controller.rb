class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception
  rescue_from ReminderFlow::Conflict do |error|
    render json: { error: error.message }, status: :conflict
  end
  rescue_from ActionController::InvalidAuthenticityToken do
    render json: { error: "Refresh this page and try again." }, status: :unprocessable_entity
  end

  private

  # Source refresh commits separately so a rejected action retains the new cache.
  # The yielded action and its reconciliation then share one app transaction.
  def with_database_transaction(refresh_source: false)
    result = Database.open do |db|
      flow = ReminderFlow.new(db)
      if refresh_source
        begin
          db.transaction do
            refresh_source == :required ? flow.import_snapshot : flow.refresh_snapshot_if_stale
          end
        rescue ReminderFlow::Conflict => error
          if refresh_source == :required
            raise ReminderFlow::Conflict, "Appointment data could not be refreshed. You can still claim work or record a contact attempt."
          end
          Rails.logger.warn(error.message)
        end
      end
      db.transaction { yield flow }
    end
    render json: result unless performed?
  end

  def require_access(value)
    raise ReminderFlow::Conflict, "Open the appropriate workspace first." unless value
  end
end
