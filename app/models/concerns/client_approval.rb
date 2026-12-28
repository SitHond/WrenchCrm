# The customer's own page for a work order and their approval given there.
module ClientApproval
  extend ActiveSupport::Concern

  class_methods do
    def find_by_public_token(token)
      order = find_by(public_token: token) if token.present?
      order if order&.client_link_active?
    end
  end

  def create_public_token!
    update_column(:public_token, SecureRandom.urlsafe_base64(24)) if public_token.blank?
    public_token
  end

  def revoke_public_token!
    update_column(:public_token, nil)
  end

  def client_link_active?
    finished_at = closed? ? closed_at || updated_at : (updated_at if cancelled?)
    finished_at.nil? || finished_at > ClientLink::AVAILABLE_FOR.ago
  end

  # Fingerprint of what the customer sees and agrees to: any change to lines or prices alters it.
  def approval_digest
    lines = (labor_lines.reload.sort_by(&:id) + part_lines.reload.sort_by(&:id)).map do |line|
      [ line.class.name, line.id, line.name, line.quantity.to_s, line.price.to_s, line.approved? ]
    end
    reset_vat_lines!
    Digest::SHA256.hexdigest([ status, total.to_s, lines ].to_json)
  end

  # The estimate exactly as it stands now was approved by the customer on their page.
  def estimate_approved_by_client?
    estimate? && client_approved_at.present? && client_approved_digest == approval_digest
  end

  # Returns the names approved, or nil when the order changed since the page was opened.
  # An approved estimate stays an estimate: staff start the work, because that moves stock.
  def approve_by_client!(digest:, line_ids: [], ip: nil)
    with_lock do
      return unless ActiveSupport::SecurityUtils.secure_compare(digest.to_s, approval_digest)

      if estimate?
        return [] if estimate_approved_by_client? || (labor_lines.empty? && part_lines.empty?)

        update_columns(client_approved_at: Time.current, client_approved_total: total, client_approved_digest: approval_digest, client_approved_ip: ip)
        notify_client_approval!
        [ number ]
      elsif editable?
        lines = pending_lines.select { |line| line_ids.include?("#{line.model_name.element}-#{line.id}") }
        lines.each { |line| line.approve!(method: :online, note: ip) }
        notify_client_approval! if lines.any?
        lines.map(&:name)
      else
        []
      end
    end
  end

  private
    def notify_client_approval!
      key = estimate? ? "client_page.task_estimate" : "client_page.task_lines"
      assignee = advisor&.user || created_by
      tasks.create!(title: I18n.t(key, number: number), assignee: assignee, created_by: created_by, due_on: Date.current)
    end
end
