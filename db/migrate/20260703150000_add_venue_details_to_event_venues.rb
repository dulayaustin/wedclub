class AddVenueDetailsToEventVenues < ActiveRecord::Migration[8.1]
  def up
    add_column :event_venues, :name, :string
    add_column :event_venues, :venue_type, :integer
    add_column :event_venues, :phone_number, :string
    add_column :event_venues, :website, :string

    change_column_null :event_venues, :venue_id, true

    backfill_from_venues

    change_column_null :event_venues, :name, false
    change_column_null :event_venues, :venue_type, false
  end

  def down
    change_column_null :event_venues, :venue_id, false
    remove_column :event_venues, :name
    remove_column :event_venues, :venue_type
    remove_column :event_venues, :phone_number
    remove_column :event_venues, :website
  end

  private

  # Copy each event_venue's descriptive fields from its associated venue, and
  # duplicate the venue's address as a new polymorphic address owned by the
  # event_venue. The venue and its own address row are left untouched.
  def backfill_from_venues
    say_with_time "Backfilling venue details onto event_venues" do
      select_all(<<~SQL).each do |row|
        SELECT ev.id AS event_venue_id,
               v.name, v.venue_type, v.phone_number, v.website,
               a.line1, a.line2, a.city, a.state, a.country
        FROM event_venues ev
        JOIN venues v ON v.id = ev.venue_id
        LEFT JOIN addresses a
          ON a.addressable_type = 'Venue' AND a.addressable_id = v.id
      SQL
        update <<~SQL
          UPDATE event_venues SET
            name = #{quote(row["name"])},
            venue_type = #{quote(row["venue_type"])},
            phone_number = #{quote(row["phone_number"])},
            website = #{quote(row["website"])}
          WHERE id = #{quote(row["event_venue_id"])}
        SQL

        next if [ row["line1"], row["line2"], row["city"], row["state"], row["country"] ].all?(&:blank?)

        now = quote(Time.current)
        execute <<~SQL
          INSERT INTO addresses
            (addressable_type, addressable_id, line1, line2, city, state, country, created_at, updated_at)
          VALUES
            ('EventVenue', #{quote(row["event_venue_id"])},
             #{quote(row["line1"])}, #{quote(row["line2"])}, #{quote(row["city"])},
             #{quote(row["state"])}, #{quote(row["country"])}, #{now}, #{now})
        SQL
      end
    end
  end
end
