class CreateGuestGroups < ActiveRecord::Migration[8.1]
  def change
    create_table :guest_groups do |t|
      t.references :event, null: false, foreign_key: true
      t.string :name, null: false
      t.timestamps
    end
    add_index :guest_groups, [ :event_id, :name ], unique: true

    add_reference :guests, :guest_group, foreign_key: { on_delete: :nullify }
  end
end
