module Admin
  class AssessmentPolicy < BasePolicy
    def activate?
      admin?
    end
  end
end
