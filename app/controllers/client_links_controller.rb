# Turns the customer's page for a work order on and off.
class ClientLinksController < ApplicationController
  require_permission :manage_orders
  before_action :set_work_order

  def create
    return redirect_to(@work_order, alert: t("client_link.no_domain")) unless ClientLink.enabled?

    @work_order.create_public_token!
    audit(:update, @work_order, client_link: "on")
    redirect_to work_order_path(@work_order, anchor: "client_link"), notice: t("client_link.created")
  end

  def destroy
    @work_order.revoke_public_token!
    audit(:update, @work_order, client_link: "off")
    redirect_to work_order_path(@work_order, anchor: "client_link"), notice: t("client_link.revoked"), status: :see_other
  end

  private
    def set_work_order
      @work_order = WorkOrder.find(params[:work_order_id])
    end
end
