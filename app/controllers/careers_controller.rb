class CareersController < ApplicationController
  def index
    careers = Career.published.order(:title)
    # Only fields that have published careers are offered as filters.
    @fields = AcademicField.where(slug: careers.reorder(nil).where.not(academic_field_slug: nil).select(:academic_field_slug)).order(:position).to_a
    @field = @fields.find { |field| field.slug == params[:field].to_s }
    @careers = @field ? careers.where(academic_field_slug: @field.slug) : careers
  end
end
