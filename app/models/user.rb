class User < ApplicationRecord
  PERMISSIONS = %i[view_clients manage_clients manage_orders manage_catalog manage_payments manage_finance view_reports manage_site delete_records export_data].freeze
  LOCALES = %w[ru en].freeze

  include TwoFactor

  has_secure_password
  has_many :sessions, dependent: :destroy
  has_one :employee, dependent: :nullify
  has_many :tasks, foreign_key: :assignee_id, dependent: :nullify, inverse_of: :assignee

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  validates :name, presence: true
  validates :email_address, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 8 }, allow_nil: true
  validates :locale, inclusion: { in: LOCALES }

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:name) }

  PERMISSIONS.each do |permission|
    define_method(:"can_#{permission}?") { active? && (admin? || public_send(permission)) }
  end

  # Editing clients makes no sense without seeing them.
  def can_view_clients?
    active? && (admin? || view_clients? || manage_clients?)
  end

  def record_login!
    update_columns(last_login_at: Time.current, login_count: login_count + 1)
  end
end
