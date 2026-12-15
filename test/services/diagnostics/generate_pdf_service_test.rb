# test/services/diagnostics/generate_pdf_service_test.rb
require "test_helper"

class Diagnostics::GeneratePdfServiceTest < ActiveSupport::TestCase
  def setup
    @user    = User.create!(email: "pdf#{SecureRandom.hex(4)}@test.com", password: "password123", first_name: "Test", last_name: "User", city: "Test City", country: "CI", diploma: "Master", employment_status: "En emploi")
    @profile = Career.create!(
      title: "Analyste & Veille",
      status: :published,
      description: "Expert en analyse stratégique.",
      required_skills: [ "analyse_donnees", "communication_ecrite" ],
      first_action: "Réalisez une analyse sectorielle.",
      premium_pitch: "Découvrez le Roadmap Premium."
    )
    @profile.trajectories.create!(
      axe_1: "ONG / Institution", axe_2: "Secteur privé", axe_3: "Expert long terme",
      active: true
    )
    @complementary = Career.create!(title: "Coordinateur", status: :published)
    @diagnostic = Diagnostic.create!(
      user: @user, status: :completed,
      primary_career: @profile, complementary_career: @complementary,
      score_data: { @profile.id => 8, @complementary.id => 5 }
    )
  end

  test "attaches PDF to diagnostic" do
    Diagnostics::GeneratePdfService.call(@diagnostic)
    @diagnostic.reload
    assert @diagnostic.pdf_report.attached?
    assert @diagnostic.pdf_generated?
  end

  test "generated file is a valid PDF" do
    Diagnostics::GeneratePdfService.call(@diagnostic)
    data = @diagnostic.pdf_report.download
    assert data.start_with?("%PDF")
    assert data.length > 500
  end

  test "generates a valid PDF when optional diagnostic data is missing" do
    sparse_diagnostic = Diagnostic.create!(
      user: @user,
      status: :completed,
      primary_career: Career.create!(
        title: "Métier avec un titre très long #{'international ' * 12}",
        status: :published
      ),
      score_data: nil
    )

    Diagnostics::GeneratePdfService.call(sparse_diagnostic)

    assert sparse_diagnostic.reload.pdf_generated?
    assert sparse_diagnostic.pdf_report.download.start_with?("%PDF")
  end

  test "the PDF palette follows the site tokens" do
    css = Rails.root.join("app/assets/tailwind/application.css").read
    root = css[/^:root\s*\{(.*?)^\}/m, 1]
    token = ->(name) { root[/--#{name}:\s*#([0-9a-fA-F]{6})\s*;/, 1].upcase }

    assert_equal token.("primary"),    Diagnostics::GeneratePdfService::ACCENT
    assert_equal token.("highlight"),  Diagnostics::GeneratePdfService::HIGHLIGHT
    assert_equal token.("secondary"),  Diagnostics::GeneratePdfService::BRAND
    assert_equal token.("background"), Diagnostics::GeneratePdfService::BG_LIGHT
  end

  test "renders on one page with fit levels, other tracks and long texts" do
    others = Array.new(3) { |i| Career.create!(title: "Piste #{i} #{'très longue ' * 6}", status: :published) }
    @diagnostic.update!(
      completed_at: Time.current,
      score_data: {
        "retained_careers" => [
          { "career_id" => @profile.id, "fit_level" => "tres_forte", "affirmation_level" => "tres_forte", "skills_ready" => true },
          { "career_id" => @complementary.id, "fit_level" => "forte", "affirmation_level" => "forte", "skills_ready" => false },
          *others.map { |career| { "career_id" => career.id, "fit_level" => "a_explorer", "affirmation_level" => "a_explorer", "skills_ready" => false } }
        ],
        "other_tracks" => others.map(&:id)
      }
    )

    Diagnostics::GeneratePdfService.call(@diagnostic)

    data = @diagnostic.reload.pdf_report.download
    assert data.start_with?("%PDF")
    assert_equal 1, data.scan(%r{/Type /Page\b(?!s)}).size
  end
end
