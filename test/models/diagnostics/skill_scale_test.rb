require "test_helper"

class Diagnostics::SkillScaleTest < ActiveSupport::TestCase
  test "four levels from 0 to 3" do
    assert_equal [ "Jamais fait", "Avec de l'aide", "Seul(e)", "Avec aisance" ], Diagnostics::SkillScale.labels
    assert_equal 3, Diagnostics::SkillScale::MAX
    assert Diagnostics::SkillScale.valid?(0)
    assert Diagnostics::SkillScale.valid?(3)
    assert_not Diagnostics::SkillScale.valid?(4)
    assert_not Diagnostics::SkillScale.valid?(nil)
    assert_not Diagnostics::SkillScale.valid?("2")
  end

  test "score is the mean level scaled to 100" do
    assert_in_delta 66.67, Diagnostics::SkillScale.score([ 3, 1 ]), 0.01
    assert_equal 100.0, Diagnostics::SkillScale.score([ 3, 3 ])
    assert_equal 0.0, Diagnostics::SkillScale.score([])
  end
end
