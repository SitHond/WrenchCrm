class AddClientAccessPaymentsAndFiles < ActiveRecord::Migration[8.1]
  def up
    change_table :users, bulk: true do |t|
      t.boolean :view_clients, null: false, default: false
      t.boolean :export_data, null: false, default: false
    end
    # People who already work with clients, orders or payments keep seeing client contacts.
    # Exporting the client base is granted by an admin only.
    execute "UPDATE users SET view_clients = TRUE WHERE manage_clients OR manage_orders OR manage_payments"

    # Link for the customer: status, approval, documents.
    change_table :work_orders, bulk: true do |t|
      t.string :public_token
      t.datetime :client_approved_at
      t.decimal :client_approved_total, precision: 12, scale: 2
      t.string :client_approved_digest
      t.string :client_approved_ip
    end
    add_index :work_orders, :public_token, unique: true

    create_table :order_files do |t|
      t.references :work_order, null: false, foreign_key: { on_delete: :cascade }
      t.references :created_by, foreign_key: { to_table: :users, on_delete: :nullify }
      t.integer :kind, null: false, default: 0
      t.string :caption
      t.boolean :visible_to_client, null: false, default: false
      t.timestamps
    end
  end

  def down
    drop_table :order_files
    remove_columns :work_orders, :public_token, :client_approved_at, :client_approved_total, :client_approved_digest, :client_approved_ip
    remove_columns :users, :view_clients, :export_data
  end
end
