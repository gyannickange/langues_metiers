module Admin
  # Back-office access: only admins, for every action. Resource policies inherit it and add
  # their own extra actions or restrictions.
  class BasePolicy
    attr_reader :user, :record

    def initialize(user, record)
      @user = user
      @record = record
    end

    %i[index? show? new? create? edit? update? destroy?].each do |action|
      define_method(action) { admin? }
    end

    private

    def admin?
      user.present? && user.admin?
    end

    class Scope
      def initialize(user, scope)
        @user = user
        @scope = scope
      end

      def resolve
        @user.present? && @user.admin? ? @scope.all : @scope.none
      end
    end
  end
end
