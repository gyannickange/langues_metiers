require "test_helper"

class Diagnostics::AffirmationDeckTest < ActiveSupport::TestCase
  def setup
    user = User.create!(email: "deck#{SecureRandom.hex(3)}@test.com", password: "password123")
    @diagnostic = Diagnostic.create!(user: user)
    @c1 = Career.create!(title: "A #{SecureRandom.hex(3)}", status: :published, affirmations: %w[a1 a2 a3 a4])
    @c2 = Career.create!(title: "B #{SecureRandom.hex(3)}", status: :published, affirmations: %w[b1 b2 b3 b4])
  end

  test "contains every finalist affirmation" do
    items = Diagnostics::AffirmationDeck.new(@diagnostic, [ @c1, @c2 ]).items
    assert_equal %w[a1 a2 a3 a4 b1 b2 b3 b4], items.map(&:text).sort
  end

  test "keeps each affirmation tied to its career and index" do
    items = Diagnostics::AffirmationDeck.new(@diagnostic, [ @c1, @c2 ]).items
    b3 = items.find { |item| item.text == "b3" }
    assert_equal [ @c2.id, 2 ], [ b3.career_id, b3.index ]
  end

  test "keeps the same order for the same diagnostic" do
    first  = Diagnostics::AffirmationDeck.new(@diagnostic, [ @c1, @c2 ]).items.map(&:text)
    second = Diagnostics::AffirmationDeck.new(@diagnostic.reload, [ @c1, @c2 ]).items.map(&:text)
    assert_equal first, second
  end

  test "does not group affirmations by career" do
    diagnostic = Diagnostic.create!(id: "00000000-0000-4000-8000-000000000001", user: @diagnostic.user)
    texts = Diagnostics::AffirmationDeck.new(diagnostic, [ @c1, @c2 ]).items.map(&:text)
    assert_not_equal %w[a1 a2 a3 a4 b1 b2 b3 b4], texts
  end
end
