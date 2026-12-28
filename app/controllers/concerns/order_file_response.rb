# Sends an order photo or document from storage after the controller has checked access.
module OrderFileResponse
  extend ActiveSupport::Concern

  private
    def send_order_file(order_file)
      response.headers["Cache-Control"] = "private, no-store"
      response.headers["X-Content-Type-Options"] = "nosniff"
      send_data order_file.file.download, filename: order_file.file.filename.to_s, type: order_file.file.content_type, disposition: :inline
    end
end
