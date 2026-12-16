module Admin
  class BaseController < ApplicationController
    layout "admin"

    include Pagy::Backend
    include Pundit::Authorization

    ADMIN_SESSION_TIMEOUT = 30.days

    before_action :authenticate_user!
    before_action :require_admin!
    before_action :enforce_admin_session_timeout
    before_action { PaperTrail.request.whodunnit = current_user&.id }
    after_action :verify_authorized
    after_action :verify_policy_scoped, only: :index

    rescue_from Pundit::NotAuthorizedError, with: :forbidden

    private

    # Admin policies live under app/policies/admin.
    def authorize_admin(record, query = nil)
      authorize([ :admin, record ], query)
    end

    def admin_scope(scope)
      policy_scope([ :admin, scope ])
    end

    def forbidden
      redirect_to admin_root_path, alert: t("flash.forbidden")
    end

    def require_admin!
      redirect_to root_path, alert: I18n.t("unauthorized", default: "Unauthorized") unless current_user&.admin?
    end

    def enforce_admin_session_timeout
      last_seen = session[:admin_last_seen_at]

      if last_seen && Time.zone.parse(last_seen) < ADMIN_SESSION_TIMEOUT.ago
        reset_session
        redirect_to new_user_session_path, alert: t("flash.session_expired")
        return
      end

      session[:admin_last_seen_at] = Time.zone.now.to_s
    end
  end
end
