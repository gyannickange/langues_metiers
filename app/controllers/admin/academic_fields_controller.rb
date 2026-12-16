module Admin
  class AcademicFieldsController < BaseController
    before_action :set_academic_field, only: %i[ show edit update destroy ]

    def index
      authorize_admin AcademicField
      @pagy, @academic_fields = pagy(admin_scope(AcademicField).order(:position))
    end

    def show
    end

    def new
      @academic_field = AcademicField.new
      authorize_admin @academic_field
    end

    def edit
    end

    def create
      @academic_field = AcademicField.new(academic_field_params)
      authorize_admin @academic_field

      if @academic_field.save
        redirect_to admin_academic_field_path(@academic_field), notice: t("flash.academic_field_created")
      else
        render :new, status: :unprocessable_entity
      end
    end

    def update
      if @academic_field.update(academic_field_params)
        redirect_to admin_academic_field_path(@academic_field), notice: t("flash.academic_field_updated"), status: :see_other
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @academic_field.destroy!
      redirect_to admin_academic_fields_path, notice: t("flash.academic_field_deleted"), status: :see_other
    end

    private

    def set_academic_field
      @academic_field = AcademicField.find(params[:id])
      authorize_admin @academic_field
    end

    def academic_field_params
      params.require(:academic_field).permit(:name)
    end
  end
end
