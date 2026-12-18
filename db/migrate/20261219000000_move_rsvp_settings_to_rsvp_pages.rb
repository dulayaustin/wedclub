class MoveRsvpSettingsToRsvpPages < ActiveRecord::Migration[8.1]
  def up
    create_table :rsvp_pages do |t|
      t.references :event, null: false, foreign_key: { on_delete: :cascade }, index: { unique: true }
      t.boolean :enabled, default: false, null: false
      t.string :slug, index: { unique: true }
      t.timestamps
    end

    execute <<~SQL
      INSERT INTO rsvp_pages (event_id, enabled, slug, created_at, updated_at)
      SELECT id, rsvp_enabled, rsvp_slug, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
      FROM events
      WHERE rsvp_enabled OR rsvp_slug IS NOT NULL
    SQL

    remove_index :events, :rsvp_slug
    remove_column :events, :rsvp_slug
    remove_column :events, :rsvp_enabled
  end

  def down
    add_column :events, :rsvp_enabled, :boolean, default: false, null: false
    add_column :events, :rsvp_slug, :string
    add_index :events, :rsvp_slug, unique: true

    execute <<~SQL
      UPDATE events
      SET rsvp_enabled = rsvp_pages.enabled, rsvp_slug = rsvp_pages.slug
      FROM rsvp_pages
      WHERE rsvp_pages.event_id = events.id
    SQL

    drop_table :rsvp_pages
  end
end
