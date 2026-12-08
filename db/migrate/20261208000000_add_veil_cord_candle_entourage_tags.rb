class AddVeilCordCandleEntourageTags < ActiveRecord::Migration[8.1]
  NEW_TAGS = [ "Veil", "Cord", "Candle" ].freeze

  def up
    tag_values = NEW_TAGS.map { |name| connection.quote(name) }.join(", ")
    execute <<~SQL
      INSERT INTO entourage_tags (event_id, name, created_at, updated_at)
      SELECT events.id, tag.name, NOW(), NOW()
      FROM events
      CROSS JOIN unnest(ARRAY[#{tag_values}]) WITH ORDINALITY AS tag(name, ordinal)
      ORDER BY events.id, tag.ordinal
      ON CONFLICT (event_id, name) DO NOTHING
    SQL
  end

  def down
    tag_values = NEW_TAGS.map { |name| connection.quote(name) }.join(", ")
    execute <<~SQL
      DELETE FROM entourage_tags
      WHERE name IN (#{tag_values})
        AND NOT EXISTS (
          SELECT 1 FROM guest_entourage_tags
          WHERE guest_entourage_tags.entourage_tag_id = entourage_tags.id
        )
    SQL
  end
end
