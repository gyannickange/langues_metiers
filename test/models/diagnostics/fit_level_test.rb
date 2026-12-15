require "test_helper"

class Diagnostics::FitLevelTest < ActiveSupport::TestCase
  test "matrix: affinity and skills both at 60 or more give tres_forte" do
    assert_equal "tres_forte", Diagnostics::FitLevel.for(affinity: 60, skills: 60)
    assert_equal "tres_forte", Diagnostics::FitLevel.for(affinity: 70, skills: 75)
  end

  test "matrix: enough affinity with skills to develop gives forte" do
    assert_equal "forte", Diagnostics::FitLevel.for(affinity: 90, skills: 59.99)
    assert_equal "forte", Diagnostics::FitLevel.for(affinity: 60, skills: 0)
  end

  test "matrix: low affinity gives a_explorer, even with every skill" do
    assert_equal "a_explorer", Diagnostics::FitLevel.for(affinity: 59.99, skills: 100)
    assert_equal "a_explorer", Diagnostics::FitLevel.for(affinity: nil, skills: nil)
  end

  test "affinity alone is described with the 75 and 60 thresholds" do
    assert_equal "tres_forte", Diagnostics::FitLevel.affinity_level(75)
    assert_equal "forte",      Diagnostics::FitLevel.affinity_level(74.99)
    assert_equal "forte",      Diagnostics::FitLevel.affinity_level(60)
    assert_equal "a_explorer", Diagnostics::FitLevel.affinity_level(59.99)
  end

  test "skills are ready from 60" do
    assert Diagnostics::FitLevel.skills_ready?(60)
    assert_not Diagnostics::FitLevel.skills_ready?(59.99)
    assert_equal "Déjà là", Diagnostics::FitLevel.skills_label(true)
    assert_equal "À développer", Diagnostics::FitLevel.skills_label(false)
  end

  test "badge labels and classes" do
    assert_equal "Très forte", Diagnostics::FitLevel.label("tres_forte")
    assert_equal "À explorer", Diagnostics::FitLevel.label("a_explorer")
    assert_equal "bg-fit-good-bg text-fit-good", Diagnostics::FitLevel.badge_class("forte")
  end

  test "the ranking rule names the thresholds" do
    assert_match(/Classement par affinité/, Diagnostics::FitLevel.rule)
    assert_match(/60/, Diagnostics::FitLevel.rule)
  end
end
