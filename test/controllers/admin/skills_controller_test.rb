require "test_helper"

class Admin::SkillsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @admin = User.create!(email: "admin#{SecureRandom.hex(4)}@test.com", password: "password123", role: :admin)
    post user_session_path, params: { user: { email: @admin.email, password: "password123" } }
    @skill = Skill.create!(name: "Skill #{SecureRandom.hex(4)}", slug: "skill-#{SecureRandom.hex(4)}")
  end

  test "index renders without missing translations" do
    get admin_skills_path

    assert_response :success
    assert_no_match "translation missing", response.body
  end

  test "show renders version history after an update" do
    @skill.update!(name: "Compétences numériques")

    get admin_skill_path(@skill)

    assert_select "h2", text: "Historique des modifications"
  end

  test "update stores the situation shown to the candidate" do
    patch admin_skill_path(@skill), params: { skill: { situation: "Présenter un projet devant un groupe." } }

    assert_equal "Présenter un projet devant un groupe.", @skill.reload.situation
  end
end
