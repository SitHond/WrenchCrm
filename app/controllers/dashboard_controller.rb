class DashboardController < ApplicationController
  def show
    @status_counts = WorkOrder.unfinished.group(:status).count
    @estimates_count = WorkOrder.estimate.count
    @ready_orders = WorkOrder.ready.includes(:client, :vehicle).order(:completed_at).limit(10)
    @due_orders = WorkOrder.unfinished.where(promised_at: ..Date.current.end_of_day).includes(:client, :vehicle).order(:promised_at).limit(10)
    @revenue_month = Payment.in_period(Date.current.all_month).sum(:amount)
    @revenue_today = Payment.in_period(Date.current.all_day).sum(:amount)
    @orders_month = WorkOrder.where(created_at: Date.current.all_month).count
    @appointments_today = Appointment.on_day(Date.current).busy.includes(:client, :vehicle, :bay).chronological
    @my_tasks = Task.for_user(current_user).open.where(due_on: [ nil, ..Date.current ]).includes(:subject).by_due.limit(8)
    see_clients = current_user.can_view_clients?
    @due_reminders_count = see_clients ? ServiceReminder.due.size : 0
    @new_leads_count = see_clients ? Lead.fresh.count : 0
    @leads_to_contact = see_clients ? Lead.to_contact.includes(:client).order(:next_contact_on).limit(8) : []
    @debts = Report::Debts.new if helpers.see_debts?
    @low_stock = Part.low_stock.ordered.limit(10)
  end
end
