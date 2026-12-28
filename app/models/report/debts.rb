module Report
  # Handed-over orders that are not fully paid, by client, and money to return for cancelled orders.
  class Debts
    Row = Struct.new(:client, :orders, :total)

    # Highest possible order total (no discounts), so SQL can skip paid orders before totals are computed.
    # VAT on top is rounded per line, hence the extra ruble.
    UNPAID_SQL = <<~SQL.squish.freeze
      COALESCE((SELECT SUM(amount) FROM payments WHERE payments.work_order_id = work_orders.id), 0) <
      (COALESCE((SELECT SUM(ROUND(quantity * price, 2)) FROM work_order_labors l WHERE l.work_order_id = work_orders.id AND l.approved_at IS NOT NULL), 0)
       + COALESCE((SELECT SUM(ROUND(quantity * price, 2)) FROM work_order_parts p WHERE p.work_order_id = work_orders.id AND p.approved_at IS NOT NULL), 0))
      * CASE WHEN work_orders.vat_included THEN 1 ELSE 1 + COALESCE(work_orders.vat_rate, 0) / 100.0 END
      + CASE WHEN work_orders.vat_included THEN 0 ELSE 1 END
    SQL

    def initialize(client: nil)
      @client = client
    end

    def orders
      @orders ||= scope(WorkOrder.closed.where(UNPAID_SQL)).select { |order| order.balance.positive? }
    end

    def rows
      @rows ||= orders.group_by(&:client).map { |client, list| Row.new(client, list, list.sum(&:balance)) }.sort_by { |row| -row.total }
    end

    def total = orders.sum(&:balance)

    # Cancelled orders where the client's money is still with the shop.
    def refunds
      @refunds ||= scope(WorkOrder.cancelled.where(id: Payment.group(:work_order_id).having("SUM(amount) > 0").select(:work_order_id))).to_a
    end

    def refunds_total = refunds.sum(&:paid_total)

    private
      def scope(orders)
        orders = orders.where(client: @client) if @client
        orders.includes(:client, :vehicle, :labor_lines, :payments, part_lines: :part).order(Arel.sql("COALESCE(work_orders.closed_at, work_orders.created_at)"))
      end
  end
end
