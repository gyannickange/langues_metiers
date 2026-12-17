class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  before_action :ensure_onboarded!, unless: :devise_controller?

  private

  # Returns the value when it is a path on this site, nil otherwise ("//host", "/\\host", full URLs).
  def safe_redirect_path(value)
    path = value.to_s
    return if path.blank? || !path.start_with?("/") || path.start_with?("//", "/\\")

    uri = URI.parse(path)
    path if uri.host.nil? && uri.scheme.nil?
  rescue URI::InvalidURIError
    nil
  end

  def ensure_onboarded!
    if user_signed_in? && !current_user.onboarded?
      redirect_to onboarding_path, notice: t("flash.profile_required")
    end
  end
end
