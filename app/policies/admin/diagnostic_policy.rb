module Admin
  class DiagnosticPolicy < BasePolicy
    # CSV export of the dashboard period: candidates' personal data, admins only.
    def export?
      admin?
    end
  end
end
