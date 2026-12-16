module Admin
  class DashboardController < BaseController
    # The dashboard shows admin-only aggregates over every diagnostic: authorized, not scoped.
    skip_after_action :verify_policy_scoped

    def index
      authorize_admin :dashboard
      @stats = Admin::DashboardStats.new(period: params[:period])
    end

    # The diagnostics created in the dashboard's period, as a CSV file.
    def export
      authorize_admin Diagnostic, :export?
      stats = Admin::DashboardStats.new(period: params[:period])
      csv = Admin::DiagnosticsCsv.new(admin_scope(stats.scope)).to_csv

      send_data csv, type: "text/csv; charset=utf-8",
                     filename: "diagnostics-#{stats.period}-#{Date.current.iso8601}.csv"
    end
  end
end
