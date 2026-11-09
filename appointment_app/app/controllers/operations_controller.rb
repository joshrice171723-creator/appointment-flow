class OperationsController < ApplicationController
  def operations
    with_database_transaction do |flow|
      require_access(session[:operations] == true)
      OperationsQuery.call(flow)
    end
  end
end
