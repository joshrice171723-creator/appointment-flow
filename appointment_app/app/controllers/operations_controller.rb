class OperationsController < ApplicationController
  def operations
    require_access(session[:operations] == true)
    render json: OperationsQuery.call
  end
end
