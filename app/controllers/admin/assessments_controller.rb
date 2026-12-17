# app/controllers/admin/assessments_controller.rb
class Admin::AssessmentsController < Admin::BaseController
  before_action :set_assessment, only: [ :edit, :update, :destroy, :activate ]

  def index
    authorize_admin Assessment
    @pagy, @assessments = pagy(admin_scope(Assessment).includes(:diagnostic_questions).order(created_at: :desc))
  end

  def new
    @assessment = Assessment.new
    authorize_admin @assessment
  end

  def edit; end

  def create
    @assessment = Assessment.new(assessment_params)
    authorize_admin @assessment
    @assessment.save ? redirect_to(admin_assessments_path, notice: t("flash.assessment_created")) : render(:new, status: :unprocessable_entity)
  end

  def update
    @assessment.update(assessment_params) ? redirect_to(admin_assessments_path, notice: t("flash.assessment_updated"), status: :see_other) : render(:edit, status: :unprocessable_entity)
  end

  def destroy
    @assessment.destroy
    redirect_to admin_assessments_path, notice: t("flash.assessment_deleted"), status: :see_other
  end

  def activate
    @assessment.update!(active: true)
    redirect_to admin_assessments_path, notice: t("flash.assessment_activated"), status: :see_other
  end

  private

  def set_assessment
    @assessment = Assessment.find(params[:id])
    authorize_admin @assessment
  end

  def assessment_params
    params.require(:assessment).permit(:title, :description, :active)
  end
end
