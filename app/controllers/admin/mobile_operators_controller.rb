# app/controllers/admin/mobile_operators_controller.rb
class Admin::MobileOperatorsController < Admin::BaseController
  before_action :set_operator, only: [ :edit, :update, :destroy ]

  def index
    authorize_admin MobileOperator
    @pagy, @operators = pagy(admin_scope(MobileOperator).order(:country_code, :name))
  end

  def new
    @operator = MobileOperator.new
    authorize_admin @operator
  end

  def edit; end

  def create
    @operator = MobileOperator.new(operator_params)
    authorize_admin @operator
    @operator.save ? redirect_to(admin_mobile_operators_path, notice: t("flash.operator_created")) : render(:new, status: :unprocessable_entity)
  end

  def update
    @operator.update(operator_params) ? redirect_to(admin_mobile_operators_path, notice: t("flash.operator_updated"), status: :see_other) : render(:edit, status: :unprocessable_entity)
  end

  def destroy
    @operator.destroy
    redirect_to admin_mobile_operators_path, notice: t("flash.operator_deleted"), status: :see_other
  end

  private

  def set_operator
    @operator = MobileOperator.find(params[:id])
    authorize_admin @operator
  end
  def operator_params = params.require(:mobile_operator).permit(:name, :code, :country_code, :logo_url, :active)
end
