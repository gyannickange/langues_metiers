require "test_helper"

class PaymentsControllerTest < ActionDispatch::IntegrationTest
  TURBO_STREAM = { "Accept" => "text/vnd.turbo-stream.html" }.freeze

  def setup
    @user = User.create!(email: "pay#{SecureRandom.hex(4)}@test.com", password: "password123",
                         first_name: "Pay", last_name: "User", city: "Cotonou",
                         country: "BJ", diploma: "Licence", employment_status: "Étudiant")
    @diagnostic = Diagnostic.create!(user: @user, status: :pending_payment)
    @payment = Payment.create!(user: @user, diagnostic: @diagnostic, provider: :pawapay, status: :pending,
                               provider_payment_id: "dep_#{SecureRandom.hex(4)}")
    sign_in @user
  end

  test "a pending payment shows the waiting screen that polls for updates" do
    get status_payment_path(@payment)

    assert_response :success
    assert_select "#payment-status", count: 1
    assert_select "#payment-status[data-controller='poll']"
    assert_select "h1", text: "Vérifiez votre téléphone"
    assert_select "[role='status']", text: /En attente de confirmation/
    assert_select "dd", text: "Mobile Money"
    assert_select "a[href='#{pay_diagnostic_path(@diagnostic)}']", text: "Changer de moyen de paiement"
  end

  test "polling a failed payment stops waiting and offers to try again" do
    @payment.update!(status: :failed)

    get status_payment_path(@payment, format: :turbo_stream), headers: TURBO_STREAM

    assert_response :success
    assert_includes response.body, "Le paiement n&#39;a pas abouti"
    assert_not_includes response.body, "data-controller=\"poll\""
  end

  test "a confirmed payment links to the results" do
    @payment.update!(status: :confirmed)

    get status_payment_path(@payment)

    assert_select "#payment-status", count: 1
    assert_select "h1", text: "Paiement confirmé"
    assert_select "a[href='#{results_diagnostic_path(@diagnostic)}']"
  end

  test "another user's payment is not found" do
    other = User.create!(email: "other#{SecureRandom.hex(4)}@test.com", password: "password123")
    other_payment = Payment.create!(user: other, diagnostic: Diagnostic.create!(user: other, status: :pending_payment),
                                    provider: :pawapay, status: :pending)

    get status_payment_path(other_payment)

    assert_response :not_found
  end

  private

  def sign_in(user)
    post user_session_path, params: { user: { email: user.email, password: "password123" } }
  end
end
