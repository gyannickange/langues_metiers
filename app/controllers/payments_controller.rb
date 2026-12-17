# app/controllers/payments_controller.rb
class PaymentsController < ApplicationController
  before_action :authenticate_user!
  helper_method :status_partial, :status_locals

  def status
    @payment = current_user.payments.find(params[:id])

    respond_to do |format|
      format.html
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace("payment-status", partial: status_partial, locals: status_locals)
      end
      format.json { render json: { status: @payment.status } }
    end
  end

  private

  def status_partial
    return "payments/confirmed" if @payment.confirmed?
    return "payments/failed" if @payment.failed?

    "payments/waiting"
  end

  def status_locals
    @payment.confirmed? ? { diagnostic: @payment.diagnostic } : { payment: @payment }
  end
end
