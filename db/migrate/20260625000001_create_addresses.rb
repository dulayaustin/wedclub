class CreateAddresses < ActiveRecord::Migration[8.1]
  def up
    create_table :addresses do |t|
      t.references :addressable, polymorphic: true, null: false,
                   index: { unique: true, name: "index_addresses_on_addressable" }
      t.text   :line1
      t.text   :line2
      t.string :city
      t.string :state
      t.string :country

      t.timestamps
    end

    # Backfill: move each venue's inline address into an addresses row,
    # skipping venues with no address data so no empty rows are created.
    # Guarded so re-running after the columns are dropped is a no-op.
    return unless column_exists?(:venues, :address_line1)

    say_with_time "Backfilling addresses from venues" do
      execute <<~SQL.squish
        INSERT INTO addresses
          (addressable_type, addressable_id, line1, line2, city, state, country, created_at, updated_at)
        SELECT 'Venue', id, address_line1, address_line2, city, state, country, NOW(), NOW()
        FROM venues
        WHERE COALESCE(address_line1, address_line2, city, state, country) IS NOT NULL
      SQL
    end
  end

  def down
    drop_table :addresses
  end
end
