module Admin
  class UserPolicy < BasePolicy
    # An admin cannot change their own role, so the last admin cannot lock everyone out.
    def update?
      admin? && record != user
    end
  end
end
