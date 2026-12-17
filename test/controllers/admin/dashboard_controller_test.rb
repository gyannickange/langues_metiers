require "test_helper"

class Admin::DashboardControllerTest < ActionDispatch::IntegrationTest
  include ActiveSupport::Testing::TimeHelpers

  def setup
    @admin = User.create!(email: "admin#{SecureRandom.hex(4)}@test.com", password: "password123", role: :admin)
    post user_session_path, params: { user: { email: @admin.email, password: "password123" } }
  end

  test "admin session stays alive within the idle timeout window" do
    get admin_root_path
    assert_response :success

    travel 10.days do
      get admin_root_path
      assert_response :success
    end
  end

  test "admin session expires after 30 days of inactivity" do
    get admin_root_path
    assert_response :success

    travel 31.days do
      get admin_root_path
      assert_redirected_to new_user_session_path
      assert_equal "Session expirée, merci de vous reconnecter.", flash[:alert]
    end
  end

  test "expired admin session is fully reset, not just redirected" do
    get admin_root_path

    travel 31.days do
      get admin_root_path
      assert_redirected_to new_user_session_path
    end

    get admin_root_path
    assert_redirected_to new_user_session_path
  end

  test "dashboard shows the diagnostic quality indicators" do
    user = User.create!(email: "kpi#{SecureRandom.hex(3)}@test.com", password: "password123")
    Diagnostic.create!(user: user, status: :paid, completed_at: Time.current, feedback: "pas_vraiment",
                       score_data: { "retained_careers" => [ { "fit_level" => "tres_forte" } ],
                                     "quality" => { "needs_review" => true } })
    Diagnostic.create!(user: user, status: :paid, completed_at: Time.current, feedback: "oui",
                       score_data: { "retained_careers" => [ { "fit_level" => "forte" } ], "quality" => { "needs_review" => false } })

    get admin_root_path

    assert_response :success
    assert_select "h1", text: "Tableau de bord"
    assert_select "#kpi-started", text: "2"
    assert_select "#kpi-feedback", text: "50\u00a0%"
    assert_select "#todo-needs-review", text: "1"
    assert_select "#quality-disagreements", text: "1"
    assert_select "[data-level='tres_forte']", text: "1"
    assert_select "[data-funnel-step='paid']", text: "2"
    assert_select "a[href=?]", admin_diagnostic_path(Diagnostic.order(:created_at).last)
  end

  test "dashboard shows no positive-feedback rate before any answer" do
    get admin_root_path
    assert_select "#kpi-feedback", text: "—"
  end

  test "dashboard period links mark the chosen period and ignore unknown values" do
    get admin_root_path(period: "90")
    assert_select "a[aria-current='page']", text: "90 j"
    assert_includes response.body, "90 derniers jours"

    get admin_root_path(period: "bogus")
    assert_response :success
    assert_select "a[aria-current='page']", text: "30 j"
  end

  test "exports the period's diagnostics as CSV" do
    user = User.create!(email: "cand#{SecureRandom.hex(3)}@test.com", password: "password123")
    Diagnostic.create!(user: user, status: :in_progress)
    Diagnostic.create!(user: user, status: :in_progress, created_at: 10.days.ago)

    get admin_dashboard_export_path(period: "7", format: :csv)

    assert_response :success
    assert_equal "text/csv", response.media_type
    assert_match(/attachment; filename="diagnostics-7-#{Date.current.iso8601}\.csv"/, response.headers["Content-Disposition"])
    lines = response.body.delete_prefix("\uFEFF").lines
    assert_equal 2, lines.size
    assert_includes lines.last, user.email
  end

  test "the dashboard links to the export of the chosen period" do
    get admin_root_path(period: "90")

    assert_select "a[href=?]", admin_dashboard_export_path(period: "90", format: :csv)
  end

  test "a non-admin cannot export" do
    member = User.create!(email: "member#{SecureRandom.hex(3)}@test.com", password: "password123")
    delete destroy_user_session_path
    post user_session_path, params: { user: { email: member.email, password: "password123" } }

    get admin_dashboard_export_path(format: :csv)

    assert_response :redirect
    assert_not_equal "text/csv", response.media_type
  end
end
