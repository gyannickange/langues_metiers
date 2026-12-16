module Admin
  class DashboardController < BaseController
    def index
      @stats = Admin::DashboardStats.new(period: params[:period])
    end
  end
end
