class DropVenues < ActiveRecord::Migration[8.1]
  def up
    remove_reference :event_venues, :venue, foreign_key: true, index: true

    # Venue addresses were duplicated onto event_venues when the two models were
    # decoupled; the originals are now orphaned polymorphic rows.
    execute "DELETE FROM addresses WHERE addressable_type = 'Venue'"

    drop_table :venues
  end

  def down
    create_table :venues do |t|
      t.string :name, null: false
      t.integer :venue_type, null: false
      t.string :phone_number
      t.string :website
      t.text :notes
      t.timestamps
      t.index :name, name: "index_venues_on_name"
    end

    add_reference :event_venues, :venue, foreign_key: true, index: true
  end
end
