Rails.application.routes.draw do
  # Browser pages share the React app shell.
  root "workspaces#index"
  get "/front-desk",   to: "workspaces#index"
  get "/appointments", to: "workspaces#index"
  get "/work/:id",     to: "workspaces#index"
  get "/patient",      to: "workspaces#index"
  get "/operations",   to: "workspaces#index"
  get "/demo",         to: "workspaces#index"

  # API: workspace selection
  get  "/api/workspaces", to: "workspaces#workspaces"
  post "/api/enter",      to: "workspaces#enter"

  # API: front desk
  get  "/api/appointments", to: "desk#appointments"
  get  "/api/board",        to: "desk#board"
  get  "/api/work/:id",     to: "desk#case_detail"
  post "/api/work/:id",     to: "desk#work"

  # API: patient inbox and replies
  get  "/api/patient",                 to: "patients#patient_inbox"
  post "/api/patient/messages/:token", to: "patients#reply"

  # API: leadership
  get "/api/operations", to: "operations#operations"

  # API: demo controls
  get  "/api/demo", to: "demo#demo"
  post "/api/demo", to: "demo#demo_action"
end
