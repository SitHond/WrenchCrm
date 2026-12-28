require "test_helper"

class ClientAccessTest < ActionDispatch::IntegrationTest
  test "without the permission client pages are closed and names are hidden elsewhere" do
    order = work_orders(:open_order)
    Lead.create!(phone: "+7 999 000-00-01", name: "Секретов")
    Appointment.create!(vehicle: vehicles(:solaris), starts_at: Date.current.in_time_zone.change(hour: 12), duration_minutes: 60)
    sale = Sale.create!(payment_method: :cash, client: clients(:petrov), lines_attributes: [ { part_id: parts(:oil).id, quantity: 1 } ])
    Task.create!(title: "Позвонить", assignee: users(:mechanic), subject: clients(:petrov))
    sign_in_as users(:mechanic)

    [ clients_path, client_path(clients(:petrov)), clients_path(format: :csv), leads_path, board_leads_path, lead_path(Lead.last),
      service_reminders_path, print_work_order_path(order), work_orders_path(format: :csv), debts_path, debts_path(format: :csv),
      print_client_consents_path(clients(:petrov), kind: "personal_data") ].each do |path|
      get path
      assert_redirected_to root_path, path
    end

    [ root_path, work_orders_path, board_work_orders_path, work_order_path(order), vehicles_path, vehicle_path(vehicles(:solaris)),
      appointments_path, appointment_path(Appointment.last), calendar_path, sales_path, sale_path(sale), tasks_path ].each do |path|
      get path
      assert_response :success, path
      assert_no_match(/Петров|555-12-34|Секретов/, response.body, path)
    end

    get vin_decode_path(vin: vehicles(:solaris).vin), as: :json
    assert_no_match "Петров", response.body
    get work_orders_path(q: "Петров")
    assert_select "a", text: order.number, count: 0
    assert_no_difference(-> { Note.count }) { post client_notes_path(clients(:petrov)), params: { note: { body: "x" } } }
  end

  test "forms for staff who manage orders but do not see clients list vehicles only" do
    users(:mechanic).update!(manage_orders: true, manage_payments: true)
    sign_in_as users(:mechanic)
    [ new_work_order_path, new_appointment_path, new_sale_path, edit_work_order_path(work_orders(:open_order)) ].each do |path|
      get path
      assert_response :success, path
      assert_no_match "Петров", response.body, path
    end
  end

  test "viewing does not allow exporting" do
    sign_in_as users(:viewer)
    get clients_path
    assert_response :success
    assert_select "a[href*='.csv']", count: 0
    [ clients_path(format: :csv), work_orders_path(format: :csv) ].each do |path|
      get path
      assert_redirected_to root_path
    end
    users(:viewer).update!(export_data: true)
    get clients_path(format: :csv)
    assert_match "Петров", response.body
    get work_orders_path(format: :csv, status: "all")
    assert_match "555-12-34", response.body
  end
end
