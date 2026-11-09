class DemoController < ApplicationController
  def demo
    with_database_transaction do |flow|
      require_access(session[:demo])
      DemoState.find(1).attributes.slice("seeded_at")
    end
  end

  def demo_action
    with_database_transaction do |flow|
      require_access(session[:demo])
      raise ReminderFlow::Conflict, "Choose Reset demo to restore examples." unless params[:action_name] == "reset"

      dataset = DemoState.find_by(id: 1)&.dataset
      raise ReminderFlow::Conflict, "Reset is only available for the synthetic demo." unless dataset == "apex-flow"

      flow.restore_demo
      { message: "Synthetic walkthrough restored." }
    end
  end
end
