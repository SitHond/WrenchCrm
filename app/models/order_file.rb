# A photo or document of a work order: damage at intake, defects found, vehicle papers.
# Served only through controllers that check access, never by a public storage URL.
class OrderFile < ApplicationRecord
  IMAGE_TYPES = %w[image/jpeg image/png image/webp].freeze
  TYPES = (IMAGE_TYPES + %w[application/pdf]).freeze
  MAX_SIZE = 15.megabytes
  MAX_PER_UPLOAD = 20

  enum :kind, { damage: 0, defect: 1, vehicle_document: 2, other: 3 }

  belongs_to :work_order
  belongs_to :created_by, class_name: "User", optional: true
  has_one_attached :file

  validate :file_is_allowed

  before_create { self.created_by ||= Current.user }

  scope :chronological, -> { order(:created_at, :id) }
  scope :for_client, -> { where(visible_to_client: true) }

  def image? = file.content_type.in?(IMAGE_TYPES)

  def title = caption.presence || file.filename.to_s

  private
    def file_is_allowed
      return errors.add(:file, :blank) unless file.attached?

      errors.add(:file, :invalid) unless file.content_type.in?(TYPES) && content_matches_type?
      errors.add(:file, :too_large) if file.blob.byte_size > MAX_SIZE
    end

    # The declared type and the extension can lie, so a new file is recognised by its first bytes.
    def content_matches_type?
      attachable = attachment_changes["file"]&.attachable
      io = attachable.is_a?(Hash) ? attachable[:io] : attachable
      return true unless io.respond_to?(:read)

      io.rewind
      Marcel::MimeType.for(io).in?(TYPES)
    ensure
      io.rewind if io.respond_to?(:rewind)
    end
end
