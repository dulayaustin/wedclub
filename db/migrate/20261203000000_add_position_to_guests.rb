class AddPositionToGuests < ActiveRecord::Migration[8.1]
  def up
    add_column :guests, :position, :integer, default: 0, null: false
    add_index :guests, [ :event_id, :position ]

    execute <<~SQL
      UPDATE guests
      SET position = ranked.row_number
      FROM (
        SELECT id, ROW_NUMBER() OVER (PARTITION BY event_id ORDER BY created_at DESC, id DESC) - 1 AS row_number
        FROM guests
      ) AS ranked
      WHERE guests.id = ranked.id
    SQL
  end

  def down
    remove_index :guests, [ :event_id, :position ]
    remove_column :guests, :position
  end
end
