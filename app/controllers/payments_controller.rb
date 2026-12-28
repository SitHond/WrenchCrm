class PaymentsController < ApplicationController
  require_permission :manage_payments
  # Deleting is for typing errors only: money given back is a refund and stays in the history.
  require_permission :delete_records, only: :destroy
  before_action :set_work_order

  def create
    payment = @work_order.payments.new(payment_params)
    saved = @work_order.with_lock do
      if !@work_order.accepts_payments? || !payment.amount.to_d.positive?
        payment.errors.add(:base, t("payments.not_accepted"))
        false
      else
        payment.save
      end
    end
    finish(payment, saved, :payment, t(@work_order.estimate? ? "payments.prepaid" : "payments.created"))
  end

  def refund
    payment = @work_order.payments.new(payment_params)
    amount = payment.amount.to_d
    saved = @work_order.with_lock do
      paid = @work_order.payments.sum(:amount)
      if payment.comment.blank?
        payment.errors.add(:base, t("payments.refund_reason_needed"))
        false
      elsif !amount.positive? || amount > paid
        payment.errors.add(:base, t("payments.refund_limit", amount: helpers.money(paid)))
        false
      else
        payment.amount = -amount
        payment.save
      end
    end
    finish(payment, saved, :refund, t("payments.refunded", amount: helpers.money(amount)))
  end

  def destroy
    payment = @work_order.payments.find(params[:id])
    deleted = @work_order.with_lock do
      # A payment already given back must stay, or the order would owe money it never received.
      next false if (@work_order.payments.sum(:amount) - payment.amount).negative?

      payment.destroy
    end
    if deleted
      audit(:payment_deleted, @work_order, amount: payment.amount.to_s("F"), method: payment.payment_method, paid_at: payment.paid_at.iso8601)
      redirect_to order_payments_path, notice: t("flash.destroyed", model: Payment.model_name.human), status: :see_other
    else
      redirect_to order_payments_path, alert: t("payments.delete_blocked"), status: :see_other
    end
  end

  private
    def set_work_order
      @work_order = WorkOrder.find(params[:work_order_id])
    end

    def payment_params
      params.expect(payment: [ :amount, :payment_method, :cash_account_id, :comment ])
    end

    def order_payments_path = work_order_path(@work_order, anchor: "payments")

    def finish(payment, saved, action, notice)
      if saved
        audit(action, @work_order, amount: payment.amount.abs.to_s("F"), method: payment.payment_method, comment: payment.comment.presence)
        redirect_to order_payments_path, notice: notice
      else
        redirect_to order_payments_path, alert: payment.errors.full_messages.to_sentence
      end
    end
end
