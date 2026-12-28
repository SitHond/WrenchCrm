module ApplicationHelper
  include Pagy::Frontend

  def enum_label(model_class, attribute, value)
    return if value.blank?

    t("activerecord.enums.#{model_class.model_name.i18n_key}.#{attribute}.#{value}")
  end

  def enum_options(model_class, attribute)
    model_class.public_send(attribute.to_s.pluralize).keys.map { |key| [ enum_label(model_class, attribute, key), key ] }
  end

  def nav_link(label, path, active_prefix: path)
    active = request.path == path || (active_prefix != "/" && request.path.start_with?(active_prefix))
    link_to label, path, class: [ "nav-link", ("active" if active) ]
  end

  def page_header(title, &actions)
    content_for(:title, title)
    tag.div(class: "page-header") do
      safe_join([ tag.h1(title), (tag.div(capture(&actions), class: "actions") if actions) ].compact)
    end
  end

  def detail_row(label, value)
    return if value.blank?

    safe_join([ tag.dt(label), tag.dd(value) ])
  end

  # "Мастер-приёмщик Марина Орлова" for signature lines.
  def signer(employee)
    return unless employee

    [ enum_label(Employee, :position, employee.position), employee.name ].compact.join(" ")
  end

  def warranty_text(line)
    return unless line.warranty?

    [ (t("warranty.months", count: line.warranty_months) if line.warranty_months),
      (t("warranty.km", km: number_with_delimiter(line.warranty_km)) if line.warranty_km) ].compact.join(" / ")
  end

  def phone_link(phone)
    link_to(phone, "tel:#{phone.gsub(/[^\d+]/, "")}") if phone.present?
  end

  def money(amount)
    number_to_currency(amount || 0, unit: Rails.configuration.x.currency_unit, format: "%n %u", precision: 2)
  end

  def quantity_with_unit(quantity, unit)
    "#{number_with_precision(quantity, precision: 3, strip_insignificant_zeros: true)} #{t("parts.units.#{unit}")}"
  end

  def number(value)
    number_with_precision(value, precision: 2, strip_insignificant_zeros: true)
  end

  def status_badge(work_order)
    tag.span(enum_label(WorkOrder, :status, work_order.status), class: "badge status-#{work_order.status}")
  end

  def can?(permission)
    permission == :admin ? current_user&.admin? : current_user&.public_send(:"can_#{permission}?")
  end

  # Client's name for people allowed to see it.
  def client_label(client)
    can?(:view_clients) ? client.display_name : t("clients.hidden")
  end

  def client_link(client)
    can?(:view_clients) ? link_to(client.display_name, client) : tag.span(t("clients.hidden"), class: "muted")
  end

  def see_debts?
    can?(:manage_payments) || can?(:manage_finance) || can?(:view_reports)
  end

  def vehicle_select(form)
    if can?(:view_clients)
      form.grouped_collection_select :vehicle_id, Client.active.ordered.includes(:vehicles).select { |c| c.vehicles.any? },
        :vehicles, :display_name, :id, :label, { include_blank: true }, required: true
    else
      form.collection_select :vehicle_id, Vehicle.where(client: Client.active).ordered, :id, :label, { include_blank: true }, required: true
    end
  end

  # Where a photo or document is served from: the CRM or the customer's page.
  def order_file_path(order_file)
    @client_view ? client_order_file_path(params[:token], order_file) : work_order_order_file_path(order_file.work_order_id, order_file)
  end

  def audit_subject_link(event)
    case event.subject
    when User then link_to(event.subject_label, edit_admin_user_path(event.subject))
    when Client, Vehicle, WorkOrder, Lead then link_to(event.subject_label, event.subject)
    else event.subject_label
    end
  end

  def task_subject_label(subject)
    case subject
    when Client then client_label(subject)
    when Vehicle then subject.label
    when WorkOrder then t("work_orders.title", number: subject.number)
    when Lead then "#{Lead.model_name.human}: #{can?(:view_clients) ? subject.display_name : t("clients.hidden")}"
    else subject.try(:display_name) || subject.to_s
    end
  end

  def pagination(pagy)
    render "shared/pagination", pagy: pagy if pagy.pages > 1
  end

  def status_filter_options
    [ [ t("status.active"), "active" ], [ t("status.inactive"), "inactive" ] ]
  end
end
