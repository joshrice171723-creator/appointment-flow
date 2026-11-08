require "bundler/setup"
require "rails"
require "active_record"
require "action_controller/railtie"

module AppointmentFlow
  class Application < Rails::Application
    config.load_defaults 8.1
    config.eager_load = false
    config.secret_key_base = ENV.fetch("SECRET_KEY_BASE") { SecureRandom.hex(64) }
    config.session_store :cookie_store, key: "_appointment_flow", same_site: :lax
    config.public_file_server.enabled = true
    config.filter_parameters += %i[body note key token]
    config.logger = ActiveSupport::Logger.new($stderr)
  end
end
