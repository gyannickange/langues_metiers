require "test_helper"

class Admin::BasePolicyTest < ActiveSupport::TestCase
  setup do
    @admin = User.create!(email: "admin#{SecureRandom.hex(4)}@test.com", password: "password123", role: :admin)
    @member = User.create!(email: "user#{SecureRandom.hex(4)}@test.com", password: "password123", role: :user)
  end

  ACTIONS = %i[index? show? new? create? edit? update? destroy?].freeze

  test "an admin may do every action" do
    policy = Admin::CareerPolicy.new(@admin, Career)
    ACTIONS.each { |action| assert policy.public_send(action), "expected #{action} allowed" }
  end

  test "a regular user may do nothing" do
    policy = Admin::CareerPolicy.new(@member, Career)
    ACTIONS.each { |action| assert_not policy.public_send(action), "expected #{action} denied" }
  end

  test "no user may do nothing" do
    assert_not Admin::DiagnosticPolicy.new(nil, Diagnostic).index?
  end

  test "the scope returns everything for an admin and nothing otherwise" do
    assert_equal User.count, Admin::UserPolicy::Scope.new(@admin, User).resolve.count
    assert_empty Admin::UserPolicy::Scope.new(@member, User).resolve
    assert_empty Admin::UserPolicy::Scope.new(nil, User).resolve
  end

  test "an admin cannot update their own account but can update others" do
    assert_not Admin::UserPolicy.new(@admin, @admin).update?
    assert Admin::UserPolicy.new(@admin, @member).update?
    assert Admin::UserPolicy.new(@admin, @admin).show?
  end

  test "extra actions follow the admin rule" do
    assert Admin::AssessmentPolicy.new(@admin, Assessment).activate?
    assert_not Admin::AssessmentPolicy.new(@member, Assessment).activate?
    assert Admin::DiagnosticQuestionPolicy.new(@admin, DiagnosticQuestion).reorder?
    assert_not Admin::DiagnosticQuestionPolicy.new(@member, DiagnosticQuestion).history?
    assert Admin::DiagnosticPolicy.new(@admin, Diagnostic).export?
    assert_not Admin::DiagnosticPolicy.new(@member, Diagnostic).export?
  end
end
