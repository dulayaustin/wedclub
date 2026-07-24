class CreateChecklistItems < ActiveRecord::Migration[8.1]
  def change
    create_table :checklist_items do |t|
      t.references :checklist, null: false, foreign_key: true
      t.references :checklist_group, null: true, foreign_key: true
      t.text :content, null: false
      t.boolean :done, null: false, default: false
      t.integer :position, null: false, default: 0
      t.date :due_date
      t.string :assigned_to

      t.timestamps
    end

    add_index :checklist_items, [ :checklist_id, :position ]
  end
end
