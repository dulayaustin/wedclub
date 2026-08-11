class CreateBudgetItems < ActiveRecord::Migration[8.1]
  def change
    create_table :budget_items do |t|
      t.references :event, null: false, foreign_key: true
      t.references :supplier_category, foreign_key: true
      t.integer :venue_role
      t.decimal :allocated_cost, precision: 10, scale: 2, null: false
      t.text :notes
      t.integer :position, null: false, default: 0

      t.timestamps
    end

    add_index :budget_items, [ :event_id, :venue_role ],
              unique: true, where: "venue_role IS NOT NULL"
    add_index :budget_items, [ :event_id, :supplier_category_id ],
              unique: true, where: "supplier_category_id IS NOT NULL"
    add_index :budget_items, [ :event_id, :position ]
  end
end
