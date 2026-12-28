# Clients who owe the shop, and deposits to return for cancelled orders.
class DebtsController < ApplicationController
  before_action :require_money_access

  def index
    @report = Report::Debts.new
    respond_to do |format|
      format.html
      format.csv do
        require_permission(:export_data)
        next if performed?

        attr = ->(name) { WorkOrder.human_attribute_name(name) }
        send_csv("debts", [ Client.model_name.human, Client.human_attribute_name(:phone), "№", attr[:closed_at], attr[:total], t("work_orders.totals.paid"), t("debts.debt") ],
                 @report.orders.map { |o| [ helpers.client_label(o.client), (o.client.phone if helpers.can?(:view_clients)), o.number, o.closed_at&.to_date, o.total, o.paid_total, o.balance ] })
      end
    end
  end

  private
    def require_money_access
      return if current_user.can_manage_payments? || current_user.can_manage_finance? || current_user.can_view_reports?

      require_permission(:manage_payments)
    end
end
