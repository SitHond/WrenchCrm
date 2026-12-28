class ClientsController < ApplicationController
  before_action :set_client, only: %i[ show edit update destroy ]
  require_permission :view_clients
  require_permission :manage_clients, only: %i[ new create edit update ]
  require_permission :delete_records, only: :destroy

  def index
    scope = Client.search(params[:q])
    scope = scope.without_personal_data_consent if params[:consent] == "missing"
    scope = scope.where(ad_source_id: params[:ad_source_id]) if params[:ad_source_id].present?
    scope = params[:status] == "inactive" ? scope.inactive : scope.active
    respond_to do |format|
      format.html { @pagy, @clients = pagy(scope.ordered.includes(:vehicles), limit: 25) }
      format.csv do
        require_permission(:export_data)
        next if performed?

        attr = ->(name) { Client.human_attribute_name(name) }
        send_csv("clients", [ attr[:name], attr[:kind], attr[:phone], attr[:phone2], attr[:email], attr[:inn], attr[:address],
                              attr[:ad_source], attr[:vehicles], attr[:created_at] ],
                 scope.ordered.includes(:vehicles, :ad_source).map { |c|
                   [ c.display_name, helpers.enum_label(Client, :kind, c.kind), c.phone, c.phone2, c.email, c.inn, c.address,
                     c.ad_source&.name, c.vehicles.map(&:label).join("; "), c.created_at.to_date ]
                 })
      end
    end
  end

  def show
    audit(:view, @client)
    @work_orders = @client.work_orders.includes(:vehicle).limit(20)
    @consents = @client.consents.includes(:recorded_by, :withdrawn_by).order(given_at: :desc)
    @debt = @client.debt
    @notes = @client.notes.visible_to(current_user).recent_first.includes(:author)
  end

  def new
    @client = Client.new(kind: params[:kind].presence_in(Client.kinds.keys) || "individual")
    if (lead = Lead.find_by(id: params[:lead_id]))
      @client.assign_attributes(last_name: lead.name, phone: lead.phone, ad_source: lead.ad_source)
    end
  end

  def create
    @client = Client.new(client_params)
    if @client.save
      audit(:create, @client)
      Lead.where(id: params[:lead_id], client_id: nil).update_all(client_id: @client.id)
      redirect_to params[:with_vehicle] ? new_vehicle_path(client_id: @client.id) : @client,
                  notice: t("flash.created", model: Client.model_name.human)
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @client.update(client_params)
      audit(:update, @client, fields: audit_changes(@client))
      redirect_to @client, notice: t("flash.updated", model: Client.model_name.human)
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    if @client.destroy
      audit(:destroy, nil, client: @client.display_name)
      redirect_to clients_path, notice: t("flash.destroyed", model: Client.model_name.human), status: :see_other
    else
      redirect_to @client, alert: @client.errors.full_messages.to_sentence, status: :see_other
    end
  end

  private
    def set_client
      @client = Client.find(params[:id])
    end

    def client_params
      params.expect(client: [
        :kind, :last_name, :first_name, :middle_name, :company_name, :inn, :phone, :phone2,
        :email, :address, :discount_percent, :discount_mode, :ad_source_id, :deactivated_on
      ])
    end
end
