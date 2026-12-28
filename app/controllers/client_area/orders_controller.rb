module ClientArea
  # The customer's page opened by a secret link: no sign-in, one order and the history of the same car.
  class OrdersController < ActionController::Base
    include OrderFileResponse

    layout "client_area"
    rate_limit to: 20, within: 10.minutes, only: :approve, with: -> { redirect_to client_order_path(params[:token]), alert: t("client_page.rate_limited") }

    around_action :russian
    before_action :set_headers
    before_action :set_order
    helper_method :site, :client_documents

    def show
      @digest = @work_order.approval_digest
      @files = @work_order.files.for_client.with_attached_file
      @history = @work_order.vehicle.work_orders.closed.where(client_id: @work_order.client_id).where.not(id: @work_order.id)
        .includes(:labor_lines, :part_lines).reorder(closed_at: :desc).limit(50)
    end

    def approve
      approved = @work_order.approve_by_client!(digest: params[:digest], line_ids: Array(params[:line_ids]).map(&:to_s), ip: request.remote_ip)
      if approved.nil?
        redirect_to client_order_path(params[:token]), alert: t("client_page.changed"), status: :see_other
      elsif approved.empty?
        redirect_to client_order_path(params[:token]), alert: t("client_page.nothing_selected"), status: :see_other
      else
        AuditEvent.record!(:client_approved, subject: @work_order, user: nil, ip: request.remote_ip, lines: approved)
        redirect_to client_order_path(params[:token]), notice: t("client_page.approved"), status: :see_other
      end
    end

    def document
      document = params[:doc].presence_in(client_documents)
      return not_found unless document

      @client_view = true
      AuditEvent.record!(:print, subject: @work_order, user: nil, ip: request.remote_ip, document: document, by: "client link")
      render "work_orders/documents/#{document}", layout: "print"
    end

    def file
      record = @work_order.files.for_client.find_by(id: params[:id])
      record ? send_order_file(record) : not_found
    end

    private
      def set_headers
        response.headers["X-Robots-Tag"] = "noindex, nofollow"
        # Keeps the secret address from other sites; "no-referrer" would break the approval form (null Origin).
        response.headers["Referrer-Policy"] = "same-origin"
        response.headers["Cache-Control"] = "private, no-store"
      end

      def set_order
        @work_order = WorkOrder.find_by_public_token(params[:token])
        @shop = ShopSetting.current
        not_found unless @work_order
      end

      def not_found
        render "client_area/orders/not_found", status: :not_found
      end

      def client_documents
        return %w[estimate] if @work_order.estimate?
        return [] if @work_order.cancelled?

        %w[work_order acceptance invoice] + (@work_order.ready? || @work_order.closed? ? %w[act] : [])
      end

      def site = @site ||= SiteSetting.current

      def russian(&action) = I18n.with_locale(:ru, &action)
  end
end
