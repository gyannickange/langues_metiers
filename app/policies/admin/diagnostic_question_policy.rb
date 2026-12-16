module Admin
  class DiagnosticQuestionPolicy < BasePolicy
    def history?
      admin?
    end

    def reorder?
      admin?
    end
  end
end
