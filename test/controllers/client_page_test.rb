require "test_helper"

class ClientPageTest < ActionDispatch::IntegrationTest
  PNG = Base64.decode64("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==")

  setup do
    @saved = ENV.to_h.slice("SITE_HOST", "CRM_HOST")
    ENV["SITE_HOST"] = nil
    ENV["CRM_HOST"] = "crm.gayka.ru"
    host! "crm.gayka.ru"
    @order = work_orders(:open_order)
  end

  teardown do
    ENV["SITE_HOST"] = @saved["SITE_HOST"]
    ENV["CRM_HOST"] = @saved["CRM_HOST"]
  end

  test "without a domain there is no link and no page" do
    @order.create_public_token!
    ENV["CRM_HOST"] = nil
    get "/order/#{@order.public_token}"
    assert_response :not_found
    sign_in_as users(:advisor)
    get work_order_path(@order)
    assert_select "#client_link", count: 0
    assert_select "#files"
    other = work_orders(:closed_order)
    post work_order_client_link_path(other)
    assert_nil other.reload.public_token
  end

  test "with a website the page lives on the site host only" do
    @order.create_public_token!
    ENV["SITE_HOST"] = "gayka.ru"
    assert_equal "gayka.ru", URI(ClientLink.url_for(@order)).host
    get "/order/#{@order.public_token}"
    assert_response :not_found
    host! "gayka.ru"
    get "/order/#{@order.public_token}"
    assert_response :success
  end

  test "staff create and revoke the link, the page opens without signing in" do
    sign_in_as users(:advisor)
    post work_order_client_link_path(@order)
    token = @order.reload.public_token
    assert_operator token.length, :>=, 32
    get work_order_path(@order)
    assert_match ClientLink.url_for(@order), response.body
    sign_out
    old = WorkOrder.create!(vehicle: vehicles(:solaris), mileage: 80_000)
    old.labor_lines.create!(name: "Замена ремня", price: 5000)
    old.update_columns(status: WorkOrder.statuses[:closed], closed_at: 1.year.ago)

    get client_order_path(token)
    assert_response :success
    assert_equal "noindex, nofollow", response.headers["X-Robots-Tag"]
    [ "Hyundai Solaris", "В работе", "Диагностика", "Замена ремня", "5 300,00" ].each { |text| assert_match text, response.body }

    %w[work_order acceptance invoice].each do |doc|
      get client_order_document_path(token, doc)
      assert_response :success, doc
      assert_no_match "/shop_settings", response.body
    end
    %w[act upd estimate secret].each do |doc|
      get client_order_document_path(token, doc)
      assert_response :not_found, doc
    end

    get client_order_path("wrong")
    assert_response :not_found
    sign_in_as users(:advisor)
    delete work_order_client_link_path(@order)
    get client_order_path(token)
    assert_response :not_found
  end

  test "page expires after handover" do
    token = @order.create_public_token!
    @order.update_columns(status: WorkOrder.statuses[:closed], closed_at: 89.days.ago)
    get client_order_path(token)
    assert_response :success
    get client_order_document_path(token, "act")
    assert_response :success
    @order.update_columns(closed_at: 91.days.ago)
    get client_order_path(token)
    assert_response :not_found
  end

  test "client approves an estimate, a later change asks for approval again" do
    estimate = WorkOrder.create!(vehicle: vehicles(:polo), status: :estimate, created_by: users(:advisor))
    line = estimate.labor_lines.create!(name: "Замена ремня", price: 5000)
    token = estimate.create_public_token!
    get client_order_path(token)
    digest = css_select("input[name=digest]").first["value"]

    line.update!(price: 6000)
    post approve_client_order_path(token), params: { digest: digest }
    assert_nil estimate.reload.client_approved_at

    get client_order_path(token)
    assert_difference(-> { Task.count }) { approve(token) }
    estimate.reload
    assert estimate.estimate?, "staff start the work themselves"
    assert estimate.estimate_approved_by_client?
    assert_equal estimate.total, estimate.client_approved_total
    assert_equal users(:advisor), Task.last.assignee
    assert AuditEvent.exists?(action: "client_approved", subject: estimate)
    get client_order_path(token)
    assert_match "Вы согласовали смету", response.body
    get client_order_document_path(token, "estimate")
    assert_response :success

    line.reload.update!(price: 7000)
    assert_not WorkOrder.find(estimate.id).estimate_approved_by_client?
    sign_in_as users(:advisor)
    get work_order_path(estimate)
    assert_match "потом она изменилась", response.body
  end

  test "approval form works with forgery protection on" do
    ActionController::Base.allow_forgery_protection = true
    estimate = WorkOrder.create!(vehicle: vehicles(:polo), status: :estimate)
    estimate.labor_lines.create!(name: "Замена ремня", price: 5000)
    token = estimate.create_public_token!
    get client_order_path(token)
    assert_equal "same-origin", response.headers["Referrer-Policy"]
    fields = css_select(".client-approve input[type=hidden]").to_h { |input| [ input["name"], input["value"] ] }
    post approve_client_order_path(token), params: fields, headers: { "Origin" => "http://crm.gayka.ru" }
    assert estimate.reload.estimate_approved_by_client?
  ensure
    ActionController::Base.allow_forgery_protection = false
  end

  test "client approves only the selected extra lines" do
    labor = @order.labor_lines.create!(name: "Замена колодок", price: 2000)
    part = @order.part_lines.create!(name: "Колодки", price: 3000)
    foreign = WorkOrder.create!(vehicle: vehicles(:polo), status: :in_progress).labor_lines.create!(name: "Чужая", price: 1)
    assert_not labor.approved?
    token = @order.create_public_token!
    get client_order_path(token)
    assert_match "Нужно ваше согласие", response.body
    approve(token)
    assert_not labor.reload.approved?
    get client_order_path(token)
    approve(token, "work_order_labor-#{labor.id}", "work_order_labor-#{foreign.id}")
    assert labor.reload.approved?
    assert_equal "online", labor.approval_method
    assert_not part.reload.approved?
    assert_not foreign.reload.approved?
    sign_in_as users(:advisor)
    get work_order_path(@order)
    assert_match "клиентом по ссылке", response.body
    patch approve_work_order_work_order_part_path(@order, part), params: { approval_method: "online" }
    assert_not part.reload.approved?
  end

  test "files: upload, checks, client visibility and papers" do
    sign_in_as users(:advisor)
    post work_order_order_files_path(@order), params: { kind: "damage", caption: "Царапина", visible_to_client: 1, files: [ upload(PNG, "scratch.png") ] }
    damage = @order.files.sole
    assert damage.image?
    post work_order_order_files_path(@order), params: { kind: "vehicle_document", files: [ upload(PNG, "sts.png") ] }
    papers = @order.files.vehicle_document.sole
    assert_no_difference(-> { OrderFile.count }) do
      post work_order_order_files_path(@order), params: { kind: "other", files: [ upload("<script>alert(1)</script>", "evil.png") ] }
      post work_order_order_files_path(@order), params: { kind: "other" }
    end
    assert flash[:alert].present?

    get work_order_path(@order)
    assert_select "#files .file-card", count: 2
    get print_work_order_path(@order, doc: "acceptance")
    assert_select ".print-photos img", count: 1
    get vehicle_path(vehicles(:solaris))
    assert_match "sts.png", response.body
    get work_order_order_file_path(@order, damage)
    assert_equal PNG, response.body.b
    assert_equal "image/png", response.media_type

    token = @order.create_public_token!
    sign_out
    get work_order_order_file_path(@order, damage)
    assert_redirected_to new_session_path
    get client_order_path(token)
    assert_select ".file-card", count: 1
    get client_order_file_path(token, damage)
    assert_response :success
    get client_order_file_path(token, papers)
    assert_response :not_found
    get client_order_document_path(token, "acceptance")
    assert_select ".print-photos img[src=?]", client_order_file_path(token, damage)

    sign_in_as users(:mechanic)
    get work_order_order_file_path(@order, papers)
    assert_redirected_to root_path
    get work_order_order_file_path(@order, damage)
    assert_response :success
    delete work_order_order_file_path(@order, damage)
    assert OrderFile.exists?(damage.id)

    sign_in_as users(:advisor)
    patch work_order_order_file_path(@order, damage, visible_to_client: 0)
    assert_not damage.reload.visible_to_client?
    delete work_order_order_file_path(@order, damage)
    assert_not OrderFile.exists?(damage.id)
  end

  test "anonymizing the client removes files and the link" do
    @order.create_public_token!
    @order.files.create!(kind: :vehicle_document, file: { io: StringIO.new(PNG), filename: "sts.png" })
    clients(:petrov).anonymize!(reason: "Заявление")
    assert_empty @order.files.reload
    assert_nil @order.reload.public_token
  end

  private
    def approve(token, *ids)
      post approve_client_order_path(token), params: { digest: css_select("input[name=digest]").first["value"], line_ids: ids }
    end

    def upload(content, name)
      file = Tempfile.new([ "upload", File.extname(name) ], binmode: true)
      file.write(content)
      file.rewind
      Rack::Test::UploadedFile.new(file.path, "image/png", true, original_filename: name)
    end
end
