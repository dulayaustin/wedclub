class CreateChecklistGroups < ActiveRecord::Migration[8.1]
  def change
    create_table :checklist_groups do |t|
      t.references :checklist, null: false, foreign_key: true
      t.string :name, null: false
      t.integer :position, null: false, default: 0

      t.timestamps
    end

    add_index :checklist_groups, [ :checklist_id, :position ]
  end
end
