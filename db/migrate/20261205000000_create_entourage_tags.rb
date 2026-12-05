class CreateEntourageTags < ActiveRecord::Migration[8.1]
  DEFAULT_TAGS = [
    "Primary Sponsor", "Secondary Sponsor", "Mother", "Father", "Ninong", "Ninang",
    "Best Man", "Groomsmen", "Maid of Honor", "Bridesmaid", "Flower Girl", "Ring Bearer",
    "Coin Bearer", "Bible Bearer", "Junior Groomsmen", "Junior Bridesmaid"
  ].freeze

  def up
    create_table :entourage_tags do |t|
      t.references :event, null: false, foreign_key: true
      t.string :name, null: false
      t.timestamps
    end
    add_index :entourage_tags, [ :event_id, :name ], unique: true

    create_table :guest_entourage_tags do |t|
      t.references :guest, null: false, foreign_key: true
      t.references :entourage_tag, null: false, foreign_key: true
      t.timestamps
    end
    add_index :guest_entourage_tags, [ :guest_id, :entourage_tag_id ], unique: true

    tag_values = DEFAULT_TAGS.map { |name| connection.quote(name) }.join(", ")
    execute <<~SQL
      INSERT INTO entourage_tags (event_id, name, created_at, updated_at)
      SELECT events.id, tag.name, NOW(), NOW()
      FROM events
      CROSS JOIN unnest(ARRAY[#{tag_values}]) WITH ORDINALITY AS tag(name, ordinal)
      ORDER BY events.id, tag.ordinal
    SQL
  end

  def down
    drop_table :guest_entourage_tags
    drop_table :entourage_tags
  end
end
