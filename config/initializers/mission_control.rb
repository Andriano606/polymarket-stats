Rails.application.configure do
  # API-only apps use ActionController::API which cannot render HTML views.

  # API-only apps use ActionController::API which cannot render HTML views.
  # Mission Control's UI engine needs ActionController::Base to serve its pages.
  config.mission_control.jobs.base_controller_class = "ActionController::Base"
end
