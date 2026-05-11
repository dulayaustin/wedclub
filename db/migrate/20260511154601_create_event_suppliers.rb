class CreateEventSuppliers < ActiveRecord::Migration[8.1]
  def change
    create_table :event_suppliers do |t|
      t.references :event,             null: false, foreign_key: true
      t.references :supplier_category, null: true,  foreign_key: true
      t.string     :name,              null: false
      t.decimal    :actual_cost,       precision: 10, scale: 2
      t.integer    :status,            null: false, default: 0
      t.datetime   :booked_at
      t.datetime   :cancelled_at

      t.timestamps
    end

    add_index :event_suppliers, [ :event_id, :name ], unique: true
  end
end
