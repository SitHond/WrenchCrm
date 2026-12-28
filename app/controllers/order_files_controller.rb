class OrderFilesController < ApplicationController
  include OrderFileResponse

  require_permission :manage_orders, except: :show
  before_action :set_work_order
  before_action :set_file, only: %i[ show update destroy ]

  def show
    # Vehicle papers carry the owner's name and address.
    return redirect_to(root_path, alert: t("flash.forbidden")) if @file.vehicle_document? && !current_user.can_view_clients?

    send_order_file(@file)
  end

  def create
    uploads = Array(params[:files]).grep(ActionDispatch::Http::UploadedFile)
    return back(alert: t("order_files.choose")) if uploads.empty?
    return back(alert: t("order_files.too_many", count: OrderFile::MAX_PER_UPLOAD)) if uploads.size > OrderFile::MAX_PER_UPLOAD

    kind = params[:kind].presence_in(OrderFile.kinds.keys) || "other"
    failed = uploads.filter_map do |upload|
      record = @work_order.files.new(kind: kind, caption: params[:caption].presence, visible_to_client: params[:visible_to_client] == "1", file: upload)
      "#{upload.original_filename}: #{record.errors.full_messages.to_sentence}" unless record.save
    end
    saved = uploads.size - failed.size
    back(notice: (t("order_files.saved", count: saved) if saved.positive?), alert: failed.join("; ").presence)
  end

  # Shows the file to the customer or hides it.
  def update
    @file.update!(visible_to_client: params[:visible_to_client] == "1")
    back
  end

  def destroy
    return back(alert: t("order_files.locked")) unless @work_order.editable? || current_user.can_delete_records?

    @file.destroy
    audit(:destroy, @work_order, file: @file.title)
    back(notice: t("order_files.deleted"))
  end

  private
    def set_work_order
      @work_order = WorkOrder.find(params[:work_order_id])
    end

    def set_file
      @file = @work_order.files.find(params[:id])
    end

    def back(**flash)
      redirect_to work_order_path(@work_order, anchor: "files"), status: :see_other, **flash.compact
    end
end
