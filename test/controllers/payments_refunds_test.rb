require "test_helper"

class PaymentsRefundsTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:advisor)
    @order = work_orders(:open_order)
  end

  test "prepayment for an estimate, then cancellation needs confirmation and a refund" do
    estimate = WorkOrder.create!(vehicle: vehicles(:polo), status: :estimate)
    get work_order_path(estimate)
    assert_match "Принять предоплату", response.body
    pay estimate, 2000
    assert_equal 2000, estimate.reload.paid_total

    patch status_work_order_path(estimate, status: "cancelled")
    assert estimate.reload.estimate?
    assert_match "2 000,00", flash[:alert]
    patch status_work_order_path(estimate, status: "cancelled", confirmed: 1)
    assert estimate.reload.cancelled?
    get debts_path
    assert_select "a", text: estimate.number
    pay estimate, 10
    assert_equal 2000, estimate.reload.paid_total

    refund estimate, 2000, "Отказ от ремонта"
    assert_equal 0, estimate.reload.paid_total
    assert_equal [ 2000, -2000 ], estimate.payments.map(&:amount).map(&:to_i)
    assert Payment.last.cash_operation.client_refund?
    assert_equal 0, cash_accounts(:cash).balance
    assert AuditEvent.exists?(action: "refund", subject: estimate)
    get work_order_path(estimate)
    assert_response :success
  end

  test "refund after full payment has limits and needs a reason" do
    pay @order, @order.total
    refund @order, 100, ""
    refund @order, @order.total + 1, "Ошибка"
    refund @order, -5, "Ошибка"
    assert_equal 1, @order.payments.count
    refund @order, 300, "Скидка"
    assert_equal 300, @order.reload.balance
    get work_order_path(@order)
    assert_match "Возврат", response.body
  end

  test "payments cannot be negative and deleting needs a permission and is logged" do
    pay @order, -100
    assert_empty @order.payments
    pay @order, 500
    payment = @order.payments.sole
    delete work_order_payment_path(@order, payment)
    assert Payment.exists?(payment.id)

    sign_in_as users(:admin)
    refund @order, 200, "Часть"
    delete work_order_payment_path(@order, payment)
    assert Payment.exists?(payment.id), "a refunded payment stays"
    delete work_order_payment_path(@order, @order.payments.reload.last)
    delete work_order_payment_path(@order, payment)
    assert_empty @order.payments.reload
    assert_equal 2, AuditEvent.where(action: "payment_deleted", subject: @order).count
  end

  test "handing over with a debt needs confirmation and lands in the debtors list" do
    @order.change_status!("ready")
    patch status_work_order_path(@order, status: "closed")
    assert @order.reload.ready?
    pay @order, 300
    patch status_work_order_path(@order, status: "closed", confirmed: 1)
    assert @order.reload.closed?
    get debts_path
    assert_select "a", text: "Петров Алексей"
    assert_match "5 000,00", response.body
    get client_path(clients(:petrov))
    assert_match "5 000,00", response.body
    get root_path
    assert_match "долги клиентов", response.body
    pay @order, 5000
    assert_equal 0, Report::Debts.new.total
    pay @order, 1
    assert_equal 5300, @order.reload.paid_total
  end

  test "debts respect discounts and VAT on top" do
    @order.update_columns(discount_amount: 300, vat_rate: 22, vat_included: false)
    @order.change_status!("ready")
    @order.change_status!("closed")
    @order.reload
    assert_equal 6100, @order.total
    @order.payments.create!(amount: 6099.5, payment_method: :cash)
    assert_equal 0.5, Report::Debts.new(client: clients(:petrov)).total
    @order.payments.create!(amount: 0.5, payment_method: :cash)
    assert_empty Report::Debts.new.orders
  end

  test "debts csv" do
    users(:advisor).update!(export_data: true)
    @order.change_status!("ready")
    @order.change_status!("closed")
    get debts_path(format: :csv)
    assert_match "Петров Алексей", response.body
  end

  private
    def pay(order, amount)
      post work_order_payments_path(order), params: { payment: { amount: amount, payment_method: "cash" } }
    end

    def refund(order, amount, reason)
      post refund_work_order_payments_path(order), params: { payment: { amount: amount, payment_method: "cash", comment: reason } }
    end
end
