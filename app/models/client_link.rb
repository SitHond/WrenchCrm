# Address of the customer's order page. Works only when a domain is set up: on SITE_HOST,
# or on CRM_HOST when there is no website host.
module ClientLink
  module_function

  # How long the page stays available after the car is handed over or the order is cancelled.
  AVAILABLE_FOR = 90.days

  def host = SiteHost.host || ENV["CRM_HOST"].to_s.strip.downcase.presence

  def enabled? = host.present?

  def matches?(request)
    return false unless enabled?

    SiteHost.configured? ? SiteHost.site_request?(request) : request.host.to_s.downcase == host
  end

  def url_for(work_order)
    return unless enabled? && work_order.public_token.present?

    protocol = Rails.configuration.force_ssl || Rails.configuration.assume_ssl ? "https" : "http"
    Rails.application.routes.url_helpers.client_order_url(work_order.public_token, host: host, protocol: protocol)
  end
end
